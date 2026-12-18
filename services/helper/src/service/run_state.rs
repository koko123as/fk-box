//! An ordinary sing-box run shares its working directory with an elevated one,
//! as sing-box keeps one `tailscale` state directory and one cache file there
//! whoever runs it. The Core the Linux Helper starts writes as root, so once it
//! stops what it wrote there is handed back to the Helper owner. The run is
//! also kept on disk, so a Core lost with the Helper (SIGKILL, a power cut) is
//! handed back when the Helper starts again.

use crate::service::logs::{lock_surviving_poison, log_message};

use serde::{Deserialize, Serialize};
use std::ffi::{CStr, CString};
use std::fs::{DirBuilder, File, OpenOptions};
use std::io::{Error, ErrorKind, Write};
use std::os::fd::{AsRawFd, FromRawFd};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{DirBuilderExt, MetadataExt, OpenOptionsExt};
use std::path::{Path, PathBuf};
use std::sync::Mutex;

/// What sing-box writes in its working directory by default: the state of a
/// tailscale endpoint without `state_directory`, and `cache.db`.
const SHARED_STATE: [&str; 2] = ["tailscale", "cache.db"];

/// tsnet keeps its state flat; the limit only bounds a hostile tree.
const MAX_DEPTH: usize = 8;

/// UID 0, which the Core's files carry while it runs with root's effective UID.
const CORE_UID: u32 = 0;

const RECORD_PATH: &str = "/var/lib/mewbox/helper-last-run.json";

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub(super) struct Recipient {
    pub(super) uid: u32,
    pub(super) gid: u32,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
struct LastRun {
    directory: PathBuf,
    recipient: Recipient,
}

static LAST_RUN: Mutex<Option<LastRun>> = Mutex::new(None);

/// The run directory of the Core just started and the owner it belongs to,
/// read back by [`return_shared_state`] when that Core is gone.
pub(super) fn remember_run(directory: &str, recipient: Recipient) {
    let run = LastRun {
        directory: PathBuf::from(directory),
        recipient,
    };
    if let Err(error) = write_record(Path::new(RECORD_PATH), &run) {
        log_message(format!("Helper could not record the sing-box run: {error}"));
    }
    *lock_surviving_poison(&LAST_RUN) = Some(run);
}

/// Hands the shared state of the last run back to its owner; nothing when no
/// run was remembered or it left nothing behind.
pub(super) fn return_shared_state() {
    let mut last = lock_surviving_poison(&LAST_RUN);
    if last.is_none() {
        *last = match read_record(Path::new(RECORD_PATH)) {
            Ok(run) => run,
            Err(error) => {
                log_message(format!("Helper could not read the sing-box run: {error}"));
                None
            }
        };
    }
    let Some(LastRun {
        directory,
        recipient,
    }) = last.clone()
    else {
        return;
    };
    drop(last);
    let returned = return_state_of(&directory, CORE_UID, recipient, &fchown_to);
    if let Err(error) = returned.into_result() {
        log_message(format!(
            "Helper could not return the sing-box state to its owner: {error}"
        ));
    }
}

pub(super) fn forget_run() {
    return_shared_state();
    *lock_surviving_poison(&LAST_RUN) = None;
    let record = Path::new(RECORD_PATH);
    for removed in [
        std::fs::remove_file(record),
        record.parent().map_or(Ok(()), std::fs::remove_dir),
    ] {
        if let Err(error) = removed {
            if error.kind() != ErrorKind::NotFound {
                log_message(format!("Helper could not remove its run record: {error}"));
            }
        }
    }
}

/// Written beside itself and renamed over, so a power cut leaves the old record
/// or the new one, never half of one.
fn write_record(path: &Path, run: &LastRun) -> Result<(), Error> {
    let parent = path
        .parent()
        .ok_or_else(|| Error::other("no record directory"))?;
    DirBuilder::new()
        .recursive(true)
        .mode(0o700)
        .create(parent)?;
    let staged = path.with_extension("tmp");
    let mut file = OpenOptions::new()
        .write(true)
        .create(true)
        .truncate(true)
        .mode(0o600)
        .custom_flags(libc::O_NOFOLLOW)
        .open(&staged)?;
    file.write_all(&serde_json::to_vec(run).map_err(Error::other)?)?;
    file.sync_all()?;
    std::fs::rename(&staged, path)?;
    File::open(parent)?.sync_all()
}

fn read_record(path: &Path) -> Result<Option<LastRun>, Error> {
    match std::fs::read(path) {
        Ok(bytes) => serde_json::from_slice(&bytes)
            .map(Some)
            .map_err(Error::other),
        Err(error) if error.kind() == ErrorKind::NotFound => Ok(None),
        Err(error) => Err(error),
    }
}

/// What a walk changed, and every entry it could not hand back.
#[derive(Debug, Default)]
struct Returned {
    count: usize,
    errors: Vec<String>,
}

impl Returned {
    fn fail(&mut self, path: &Path, error: impl std::fmt::Display) {
        self.errors.push(format!("{}: {error}", path.display()));
    }

    fn into_result(self) -> Result<usize, Error> {
        if self.errors.is_empty() {
            Ok(self.count)
        } else {
            Err(Error::other(format!(
                "{} returned, {} failed: {}",
                self.count,
                self.errors.len(),
                self.errors.join("; ")
            )))
        }
    }
}

type Chown = dyn Fn(&File, &Path, Recipient) -> Result<(), Error>;

fn fchown_to(entry: &File, _path: &Path, recipient: Recipient) -> Result<(), Error> {
    std::os::unix::fs::fchown(entry, Some(recipient.uid), Some(recipient.gid))
}

/// Chowns what [`SHARED_STATE`] names in `directory` from `core_uid` to
/// `recipient`. An entry that fails is recorded and the walk goes on.
///
/// Everything is opened relative to the run directory without following a
/// symlink, the run directory must be the recipient's alone, a symlink is left
/// alone, and a file with a second hard link is skipped, so the owner cannot
/// point the Helper at a file outside the directory.
fn return_state_of(
    directory: &Path,
    core_uid: u32,
    recipient: Recipient,
    chown: &Chown,
) -> Returned {
    let mut returned = Returned::default();
    let run = match OpenOptions::new()
        .read(true)
        .custom_flags(libc::O_DIRECTORY | libc::O_NOFOLLOW)
        .open(directory)
    {
        Ok(run) => run,
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => return returned,
        Err(error) => {
            returned.fail(directory, error);
            return returned;
        }
    };
    let held = match run.metadata() {
        Ok(held) => held,
        Err(error) => {
            returned.fail(directory, error);
            return returned;
        }
    };
    if !held.is_dir() || held.uid() != recipient.uid || held.mode() & 0o022 != 0 {
        returned.fail(directory, "not the Helper owner's alone");
        return returned;
    }
    for name in SHARED_STATE {
        let path = directory.join(name);
        let name = CString::new(name).expect("no NUL in a fixed name");
        return_entry(
            &run,
            &name,
            &path,
            Walk {
                core_uid,
                recipient,
                chown,
            },
            0,
            &mut returned,
        );
    }
    returned
}

#[derive(Clone, Copy)]
struct Walk<'a> {
    core_uid: u32,
    recipient: Recipient,
    chown: &'a Chown,
}

fn return_entry(
    parent: &File,
    name: &CStr,
    path: &Path,
    walk: Walk<'_>,
    depth: usize,
    returned: &mut Returned,
) {
    let flags =
        libc::O_RDONLY | libc::O_NOFOLLOW | libc::O_NONBLOCK | libc::O_NOCTTY | libc::O_CLOEXEC;
    // SAFETY: `parent` is an open directory and `name` a NUL-terminated name.
    let fd = unsafe { libc::openat(parent.as_raw_fd(), name.as_ptr(), flags) };
    if fd < 0 {
        let error = Error::last_os_error();
        // Missing, a symlink (ELOOP), or a socket (ENXIO): not ours.
        if !matches!(
            error.raw_os_error(),
            Some(libc::ENOENT | libc::ELOOP | libc::ENXIO)
        ) {
            returned.fail(path, error);
        }
        return;
    }
    // SAFETY: `fd` was just opened and is owned by nothing else.
    let entry = unsafe { File::from_raw_fd(fd) };
    let held = match entry.metadata() {
        Ok(held) => held,
        Err(error) => return returned.fail(path, error),
    };
    let written = held.uid() == walk.core_uid;
    let hand_back = written && (held.is_dir() || (held.is_file() && held.nlink() == 1));
    if hand_back {
        match (walk.chown)(&entry, path, walk.recipient) {
            Ok(()) => returned.count += 1,
            Err(error) => returned.fail(path, error),
        }
    }
    if !held.is_dir() {
        return;
    }
    if depth >= MAX_DEPTH {
        return returned.fail(path, "deeper than the Helper walks");
    }
    let names = match entry_names(&entry) {
        Ok(names) => names,
        Err(error) => return returned.fail(path, error),
    };
    for child in names {
        let child_path = path.join(std::ffi::OsStr::from_bytes(child.to_bytes()));
        return_entry(&entry, &child, &child_path, walk, depth + 1, returned);
    }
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

    fn walk(directory: &Path, core: u32, recipient: Recipient) -> Result<usize, Error> {
        return_state_of(directory, core, recipient, &fchown_to).into_result()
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

        assert_eq!(walk(&run, core, recipient).unwrap(), 5);
    }

    #[test]
    fn leaves_what_another_user_wrote() {
        let fixture = Fixture::new("other");
        let run = fixture.run();
        std::fs::create_dir_all(run.join("tailscale")).unwrap();
        std::fs::write(run.join("cache.db"), b"").unwrap();
        let (core, recipient) = me();

        assert_eq!(walk(&run, core + 1, recipient).unwrap(), 0);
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

        assert_eq!(walk(&run, core, recipient).unwrap(), 0);

        std::fs::remove_file(run.join("tailscale")).unwrap();
        std::fs::create_dir(run.join("tailscale")).unwrap();
        symlink(
            outside.join("secret"),
            run.join("tailscale").join("tailscaled.state"),
        )
        .unwrap();

        assert_eq!(walk(&run, core, recipient).unwrap(), 1);
    }

    #[test]
    fn refuses_a_run_directory_others_may_write() {
        let fixture = Fixture::new("open");
        let run = fixture.run();
        std::fs::set_permissions(&run, std::fs::Permissions::from_mode(0o777)).unwrap();
        let (core, recipient) = me();

        assert!(walk(&run, core, recipient).is_err());
        let other = Recipient {
            uid: recipient.uid + 1,
            gid: recipient.gid,
        };
        std::fs::set_permissions(&run, std::fs::Permissions::from_mode(0o755)).unwrap();
        assert!(walk(&run, core, other).is_err());
    }

    #[test]
    fn a_missing_run_directory_has_nothing_to_return() {
        let fixture = Fixture::new("missing");
        let (core, recipient) = me();

        assert_eq!(
            walk(&fixture.root.join("gone"), core, recipient).unwrap(),
            0
        );
    }

    #[test]
    fn a_symlinked_run_directory_is_refused() {
        let fixture = Fixture::new("linked-run");
        let linked = fixture.root.join("linked");
        symlink(fixture.run(), &linked).unwrap();
        let (core, recipient) = me();

        assert!(walk(&linked, core, recipient).is_err());
    }

    #[test]
    fn a_failed_entry_leaves_the_rest_returned_and_is_reported() {
        let fixture = Fixture::new("partial");
        let run = fixture.run();
        std::fs::create_dir_all(run.join("tailscale")).unwrap();
        std::fs::write(run.join("tailscale").join("tailscaled.state"), b"{}").unwrap();
        std::fs::write(run.join("tailscale").join("derpmap.cached.json"), b"{}").unwrap();
        std::fs::write(run.join("cache.db"), b"").unwrap();
        let (core, recipient) = me();
        let refuse_state = |entry: &File, path: &Path, recipient: Recipient| {
            if path.ends_with("tailscaled.state") {
                Err(Error::from_raw_os_error(libc::EPERM))
            } else {
                fchown_to(entry, path, recipient)
            }
        };

        let returned = return_state_of(&run, core, recipient, &refuse_state);

        assert_eq!(returned.count, 3);
        assert_eq!(returned.errors.len(), 1);
        assert!(returned.errors[0].contains("tailscaled.state"));
        let error = returned.into_result().unwrap_err().to_string();
        assert!(error.contains("3 returned, 1 failed"), "{error}");
    }

    #[test]
    fn the_last_run_survives_on_disk() {
        let fixture = Fixture::new("record");
        let record = fixture.root.join("state").join("last-run.json");
        let (_, recipient) = me();
        assert_eq!(read_record(&record).unwrap(), None);

        let first = LastRun {
            directory: fixture.run(),
            recipient,
        };
        write_record(&record, &first).unwrap();
        let second = LastRun {
            directory: fixture.root.join("other"),
            recipient,
        };
        write_record(&record, &second).unwrap();

        assert_eq!(read_record(&record).unwrap(), Some(second));
        let mode = |path: &Path| std::fs::metadata(path).unwrap().mode() & 0o777;
        assert_eq!(mode(&record), 0o600);
        assert_eq!(mode(record.parent().unwrap()), 0o700);
        assert!(!record.with_extension("tmp").exists());
    }

    #[test]
    fn a_tree_past_the_depth_limit_is_reported_not_dropped() {
        let fixture = Fixture::new("deep");
        let run = fixture.run();
        let mut deep = run.join("tailscale");
        for level in 0..=MAX_DEPTH {
            deep = deep.join(format!("d{level}"));
        }
        std::fs::create_dir_all(&deep).unwrap();
        std::fs::write(run.join("cache.db"), b"").unwrap();
        let (core, recipient) = me();

        let returned = return_state_of(&run, core, recipient, &fchown_to);

        assert_eq!(returned.count, MAX_DEPTH + 2);
        assert_eq!(returned.errors.len(), 1);
    }
}
