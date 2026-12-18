//! The bytes the policy passed are the bytes the Core gets, on the standard
//! input `sing-box run -c stdin` reads (`cmd/sing-box/cmd_run.go`
//! `readConfigAt`); a SIGHUP reload finds it closed and keeps the config.

use std::fs::{File, Metadata, OpenOptions};
use std::io::{Error, Read, Write};
use std::path::Path;
use std::process::Child;
use std::thread;

pub(super) const MAX_CONFIG_BYTES: u64 = 64 * 1024 * 1024;

pub(super) fn read_run_config(path: &Path) -> Result<(Vec<u8>, Metadata), Error> {
    let file = open_no_follow(path)?;
    let metadata = file.metadata()?;
    if !is_plain_file(&metadata) {
        return Err(Error::other("sing-box config is not a regular file"));
    }
    if metadata.len() > MAX_CONFIG_BYTES {
        return Err(Error::other("sing-box config is too large"));
    }
    let mut bytes = Vec::with_capacity(metadata.len() as usize);
    file.take(MAX_CONFIG_BYTES + 1).read_to_end(&mut bytes)?;
    if bytes.len() as u64 > MAX_CONFIG_BYTES {
        return Err(Error::other("sing-box config is too large"));
    }
    Ok((bytes, metadata))
}

#[cfg(target_os = "linux")]
fn open_no_follow(path: &Path) -> Result<File, Error> {
    use std::os::unix::fs::OpenOptionsExt;

    OpenOptions::new()
        .read(true)
        .custom_flags(libc::O_NOFOLLOW | libc::O_NONBLOCK)
        .open(path)
}

#[cfg(windows)]
fn open_no_follow(path: &Path) -> Result<File, Error> {
    use std::os::windows::fs::OpenOptionsExt;
    use windows_sys::Win32::Storage::FileSystem::FILE_FLAG_OPEN_REPARSE_POINT;

    OpenOptions::new()
        .read(true)
        .custom_flags(FILE_FLAG_OPEN_REPARSE_POINT)
        .open(path)
}

#[cfg(all(unix, not(target_os = "linux")))]
fn open_no_follow(path: &Path) -> Result<File, Error> {
    use std::os::unix::fs::MetadataExt;

    let file = OpenOptions::new().read(true).open(path)?;
    let opened = file.metadata()?;
    let named = std::fs::symlink_metadata(path)?;
    if named.file_type().is_symlink()
        || (opened.dev(), opened.ino()) != (named.dev(), named.ino())
    {
        return Err(Error::other("sing-box config is a symlink"));
    }
    Ok(file)
}

#[cfg(windows)]
fn is_plain_file(metadata: &Metadata) -> bool {
    use std::os::windows::fs::MetadataExt;
    use windows_sys::Win32::Storage::FileSystem::FILE_ATTRIBUTE_REPARSE_POINT;

    metadata.is_file() && metadata.file_attributes() & FILE_ATTRIBUTE_REPARSE_POINT == 0
}

#[cfg(not(windows))]
fn is_plain_file(metadata: &Metadata) -> bool {
    metadata.file_type().is_file()
}

/// On Windows this runs once the Core has been resumed in its job.
pub(super) fn feed_config(child: &mut Child, config: Vec<u8>) -> Result<(), Error> {
    let Some(mut stdin) = child.stdin.take() else {
        return Err(Error::other("Core has no standard input"));
    };
    thread::Builder::new()
        .name("core-config".to_string())
        .spawn(move || {
            let _ = stdin.write_all(&config);
        })?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::PathBuf;

    struct Scratch(PathBuf);

    impl Scratch {
        fn new(name: &str) -> Self {
            let root =
                std::env::temp_dir().join(format!("mewbox-config-{name}-{}", std::process::id()));
            let _ = std::fs::remove_dir_all(&root);
            std::fs::create_dir_all(&root).unwrap();
            Self(root)
        }
    }

    impl Drop for Scratch {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.0);
        }
    }

    #[test]
    fn reads_the_bytes_of_a_plain_config() {
        let scratch = Scratch::new("plain");
        let path = scratch.0.join("config.json");
        std::fs::write(&path, br#"{"log":{}}"#).unwrap();

        let (bytes, metadata) = read_run_config(&path).unwrap();

        assert_eq!(bytes, br#"{"log":{}}"#);
        assert!(metadata.is_file());
    }

    #[test]
    fn refuses_a_directory_in_place_of_the_config() {
        let scratch = Scratch::new("directory");
        let path = scratch.0.join("config.json");
        std::fs::create_dir(&path).unwrap();

        assert!(read_run_config(&path).is_err());
    }

    #[cfg(unix)]
    #[test]
    fn refuses_a_config_that_is_a_symlink() {
        let scratch = Scratch::new("symlink");
        let target = scratch.0.join("elsewhere.json");
        std::fs::write(&target, b"{}").unwrap();
        let path = scratch.0.join("config.json");
        std::os::unix::fs::symlink(&target, &path).unwrap();

        assert!(read_run_config(&path).is_err());
    }
}
