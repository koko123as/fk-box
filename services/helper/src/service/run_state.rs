//! An ordinary sing-box run shares its working directory with an elevated one,
//! as sing-box keeps one `tailscale` state directory and one cache file there
//! whoever runs it. The Core the Linux Helper starts writes as root, so once it
//! stops what it wrote there is handed back to the Helper owner.

use crate::service::logs::{lock_surviving_poison, log_message};

use std::ffi::{CStr, CString};
use std::fs::{File, OpenOptions};
use std::io::Error;
use std::os::fd::{AsRawFd, FromRawFd};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{MetadataExt, OpenOptionsExt};
use std::path::{Path, PathBuf};
use std::sync::Mutex;

/// What sing-box writes in its working directory by default: the state of a
/// tailscale endpoint without `state_directory`, and `cache.db`.
const SHARED_STATE: [&str; 2] = ["tailscale", "cache.db"];

/// tsnet keeps its state flat; the limit only bounds a hostile tree.
const MAX_DEPTH: usize = 8;

/// UID 0, which the Core's files carry while it runs with root's effective UID.
const CORE_UID: u32 = 0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) struct Recipient {
    pub(super) uid: u32,
    pub(super) gid: u32,
}

static LAST_RUN: Mutex<Option<(PathBuf, Recipient)>> = Mutex::new(None);

/// The run directory of the Core just started and the owner it belongs to,
/// read back by [`return_shared_state`] when that Core is gone.
pub(super) fn remember_run(directory: &str, recipient: Recipient) {
    *lock_surviving_poison(&LAST_RUN) = Some((PathBuf::from(directory), recipient));
}

/// Hands the shared state of the last run back to its owner; nothing when no
/// run was remembered or it left nothing behind.
pub(super) fn return_shared_state() {
    let Some((directory, recipient)) = lock_surviving_poison(&LAST_RUN).clone() else {
        return;
    };
    if let Err(error) = return_state_of(&directory, CORE_UID, recipient) {
        log_message(format!(
            "Helper could not return the sing-box state to its owner: {error}"
        ));
    }
}

/// Chowns what [`SHARED_STATE`] names in `directory` from `core_uid` to
/// `recipient`, and says how many entries it changed.
///
/// Everything is opened relative to the run directory without following a
/// symlink, the run directory must be the recipient's alone, a symlink is left
/// alone, and a file with a second hard link is skipped, so the owner cannot
/// point the Helper at a file outside the directory.
fn return_state_of(directory: &Path, core_uid: u32, recipient: Recipient) -> Result<usize, Error> {
    let run = match OpenOptions::new()
        .read(true)
        .custom_flags(libc::O_DIRECTORY | libc::O_NOFOLLOW)
        .open(directory)
    {
        Ok(run) => run,
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => return Ok(0),
        Err(error) => return Err(error),
    };
    let held = run.metadata()?;
    if !held.is_dir() || held.uid() != recipient.uid || held.mode() & 0o022 != 0 {
        return Err(Error::other(
            "sing-box directory is not the Helper owner's alone",
        ));
    }
    let mut returned = 0;
    for name in SHARED_STATE {
        let name = CString::new(name).expect("no NUL in a fixed name");
        returned += return_entry(&run, &name, core_uid, recipient, 0)?;
    }
    Ok(returned)
}

fn return_entry(
    parent: &File,
    name: &CStr,
    core_uid: u32,
    recipient: Recipient,
    depth: usize,
) -> Result<usize, Error> {
    let flags =
        libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_NONBLOCK | libc::O_NOCTTY | libc::O_CLOEXEC;
    // SAFETY: `parent` is an open directory and `name` a NUL-terminated name.
    let fd = unsafe { libc::openat(parent.as_raw_fd(), name.as_ptr(), flags) };
    if fd < 0 {
        // Missing, a symlink (ELOOP), or nothing a file can open: not ours.
        return Ok(0);
    }
    // SAFETY: `fd` was just opened and is owned by nothing else.
    let entry = unsafe { File::from_raw_fd(fd) };
    let held = entry.metadata()?;
    let written = held.uid() == core_uid;
    let mut returned = 0;
    if held.is_dir() {
        if written {
            std::os::unix::fs::fchown(&entry, Some(recipient.uid), Some(recipient.gid))?;
            returned += 1;
        }
        if depth < MAX_DEPTH {
            for child in entry_names(&entry)? {
                returned += return_entry(&entry, &child, core_uid, recipient, depth + 1)?;
            }
        }
    } else if held.is_file() && held.nlink() == 1 && written {
        std::os::unix::fs::fchown(&entry, Some(recipient.uid), Some(recipient.gid))?;
        returned += 1;
    }
    Ok(returned)
}

fn entry_names(directory: &File) -> Result<Vec<CString>, Error> {
    // SAFETY: duplicating an open descriptor; the copy is closed by closedir.
    let copy = unsafe { libc::fcntl(directory.as_raw_fd(), libc::F_DUPFD_CLOEXEC, 0) };
    if copy < 0 {
        return Err(Error::last_os_error());
    }
    // SAFETY: `copy` is an open directory descriptor this call takes over.
    let stream = unsafe { libc::fdopendir(copy) };
    if stream.is_null() {
        let error = Error::last_os_error();
        // SAFETY: fdopendir failed, so `copy` is still ours to close.
        unsafe { libc::close(copy) };
        return Err(error);
    }
    let mut names = Vec::new();
    loop {
        // SAFETY: `stream` is open until closedir below.
        let entry = unsafe { libc::readdir(stream) };
        if entry.is_null() {
            break;
        }
        // SAFETY: readdir returns a NUL-terminated name valid until the next call.
        let name = unsafe { CStr::from_ptr((*entry).d_name.as_ptr()) };
        if name.to_bytes() != b"." && name.to_bytes() != b".." {
            names.push(name.to_owned());
        }
    }
    // SAFETY: `stream` came from fdopendir and is closed once.
    unsafe { libc::closedir(stream) };
    Ok(names)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::os::unix::fs::{symlink, PermissionsExt};

    struct Fixture {
        root: PathBuf,
    }

    impl Fixture {
        fn new(name: &str) -> Self {
            let root = std::env::temp_dir()
                .join(format!("mewbox-run-state-{name}-{}", std::process::id()));
            let _ = std::fs::remove_dir_all(&root);
            std::fs::create_dir_all(root.join("sing-box")).unwrap();
            std::fs::set_permissions(
                root.join("sing-box"),
                std::fs::Permissions::from_mode(0o755),
            )
            .unwrap();
            Self { root }
        }

        fn run(&self) -> PathBuf {
            self.root.join("sing-box")
        }
    }

    impl Drop for Fixture {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.root);
        }
    }

    /// The test process stands in for the Core: chowning to itself is allowed
    /// without root, so the count says which entries would change hands.
    fn me() -> (u32, Recipient) {
        // SAFETY: geteuid/getegid have no preconditions.
        let (uid, gid) = unsafe { (libc::geteuid(), libc::getegid()) };
        (uid, Recipient { uid, gid })
    }

    #[test]
    fn returns_the_tailscale_state_and_the_cache_file() {
        let fixture = Fixture::new("returns");
        let run = fixture.run();
        std::fs::create_dir_all(run.join("tailscale").join("certs")).unwrap();
        std::fs::write(run.join("tailscale").join("tailscaled.state"), b"{}").unwrap();
        std::fs::write(run.join("tailscale").join("certs").join("a"), b"").unwrap();
        std::fs::write(run.join("cache.db"), b"").unwrap();
        std::fs::write(run.join("config.json"), b"{}").unwrap();
        let (core, recipient) = me();

        assert_eq!(return_state_of(&run, core, recipient).unwrap(), 5);
    }

    #[test]
    fn leaves_what_another_user_wrote() {
        let fixture = Fixture::new("other");
        let run = fixture.run();
        std::fs::create_dir_all(run.join("tailscale")).unwrap();
        std::fs::write(run.join("cache.db"), b"").unwrap();
        let (core, recipient) = me();

        assert_eq!(return_state_of(&run, core + 1, recipient).unwrap(), 0);
    }

    #[test]
    fn follows_no_symlink_and_no_second_hard_link() {
        let fixture = Fixture::new("links");
        let run = fixture.run();
        let outside = fixture.root.join("outside");
        std::fs::create_dir_all(outside.join("tailscale")).unwrap();
        std::fs::write(outside.join("secret"), b"").unwrap();
        symlink(outside.join("tailscale"), run.join("tailscale")).unwrap();
        std::fs::hard_link(outside.join("secret"), run.join("cache.db")).unwrap();
        let (core, recipient) = me();

        assert_eq!(return_state_of(&run, core, recipient).unwrap(), 0);

        std::fs::remove_file(run.join("tailscale")).unwrap();
        std::fs::create_dir(run.join("tailscale")).unwrap();
        symlink(
            outside.join("secret"),
            run.join("tailscale").join("tailscaled.state"),
        )
        .unwrap();

        assert_eq!(return_state_of(&run, core, recipient).unwrap(), 1);
    }

    #[test]
    fn refuses_a_run_directory_others_may_write() {
        let fixture = Fixture::new("open");
        let run = fixture.run();
        std::fs::set_permissions(&run, std::fs::Permissions::from_mode(0o777)).unwrap();
        let (core, recipient) = me();

        assert!(return_state_of(&run, core, recipient).is_err());
        let other = Recipient {
            uid: recipient.uid + 1,
            gid: recipient.gid,
        };
        std::fs::set_permissions(&run, std::fs::Permissions::from_mode(0o755)).unwrap();
        assert!(return_state_of(&run, core, other).is_err());
    }

    #[test]
    fn a_missing_run_directory_has_nothing_to_return() {
        let fixture = Fixture::new("missing");
        let (core, recipient) = me();

        assert_eq!(
            return_state_of(&fixture.root.join("gone"), core, recipient).unwrap(),
            0
        );
    }

    #[test]
    fn a_symlinked_run_directory_is_refused() {
        let fixture = Fixture::new("linked-run");
        let linked = fixture.root.join("linked");
        symlink(fixture.run(), &linked).unwrap();
        let (core, recipient) = me();

        assert!(return_state_of(&linked, core, recipient).is_err());
    }
}
