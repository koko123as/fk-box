use crate::service::core::{ensure_core_sha256_configured, release_managed_core_on_shutdown};
use crate::service::hub::serve_incoming;
use crate::service::logs::log_message;

use anyhow::{bail, Context, Result};
use std::ffi::{OsStr, OsString};
use std::fs;
use std::io::{Error, ErrorKind};
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::Duration;
use tokio::net::{UnixListener, UnixStream};
use tokio::runtime::Runtime;
use tokio::signal::unix::{signal, SignalKind};

const UNIT_PATH: &str = env!("HELPER_UNIT_PATH");
const SOCKET_PATH: &str = env!("HELPER_SOCKET_PATH");
const OWNER_UID_ENV: &str = "MEWBOX_HELPER_OWNER_UID";
const OWNER_GID_ENV: &str = "MEWBOX_HELPER_OWNER_GID";
const SOCKET_MODE: u32 = 0o660;
const ACCEPT_RETRY_DELAY: Duration = Duration::from_secs(1);

#[derive(Debug, PartialEq, Eq)]
enum ServiceCommand {
    Run,
    Install,
    Uninstall,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct Owner {
    uid: u32,
    gid: u32,
}

pub fn main() -> Result<()> {
    match service_command(std::env::args_os().skip(1))? {
        ServiceCommand::Run => run_service(),
        ServiceCommand::Install => install_service(),
        ServiceCommand::Uninstall => uninstall_service(),
    }
}

fn service_command(args: impl IntoIterator<Item = OsString>) -> Result<ServiceCommand> {
    let mut args = args.into_iter();
    let command = match args.next().as_deref() {
        None => ServiceCommand::Run,
        Some(value) if value == OsStr::new("install") => ServiceCommand::Install,
        Some(value) if value == OsStr::new("uninstall") => ServiceCommand::Uninstall,
        Some(value) => bail!("unknown helper command: {}", value.to_string_lossy()),
    };
    if args.next().is_some() {
        bail!("helper accepts at most one command");
    }
    Ok(command)
}

pub(super) fn core_owner() -> Result<(u32, u32), Error> {
    let owner = owner_from_env().map_err(Error::other)?;
    Ok((owner.uid, owner.gid))
}

pub(super) fn ensure_owner_run(directory: &str) -> Result<(), Error> {
    let owner = owner_from_env().map_err(Error::other)?;
    let held = fs::symlink_metadata(directory)?;
    if !is_owned_directory(held.is_dir(), held.uid(), held.mode(), owner.uid) {
        return Err(Error::other(
            "sing-box directory is not the Helper owner's alone",
        ));
    }
    Ok(())
}

pub(super) fn ensure_owner_config(config: &fs::Metadata) -> Result<(), Error> {
    let owner = owner_from_env().map_err(Error::other)?;
    if config.uid() != owner.uid {
        return Err(Error::other(
            "sing-box config is not a file of the Helper owner",
        ));
    }
    Ok(())
}

/// `release/config/sing-box.service` less `CAP_SYS_PTRACE` and
/// `CAP_DAC_READ_SEARCH`, which would let the owner read anything via the Core.
const CORE_CAPABILITIES: [u32; 3] = [
    10, // CAP_NET_BIND_SERVICE
    12, // CAP_NET_ADMIN
    13, // CAP_NET_RAW
];

const CAPABILITY_VERSION_3: u32 = 0x2008_0522;

#[repr(C)]
#[allow(dead_code)]
struct CapabilityHeader {
    version: u32,
    pid: libc::c_int,
}

#[repr(C)]
#[allow(dead_code)]
struct CapabilityData {
    effective: u32,
    permitted: u32,
    inheritable: u32,
}

fn capability_mask(capabilities: &[u32]) -> u32 {
    capabilities
        .iter()
        .fold(0, |mask, capability| mask | 1u32 << capability)
}

fn check(result: libc::c_int) -> Result<(), Error> {
    if result == 0 {
        Ok(())
    } else {
        Err(Error::last_os_error())
    }
}

/// Runs in the forked child before exec, so raw syscalls only.
pub(super) fn become_core_owner(uid: u32, gid: u32) -> Result<(), Error> {
    let mask = capability_mask(&CORE_CAPABILITIES);
    let header = CapabilityHeader {
        version: CAPABILITY_VERSION_3,
        pid: 0,
    };
    let data = [
        CapabilityData {
            effective: mask,
            permitted: mask,
            inheritable: mask,
        },
        CapabilityData {
            effective: 0,
            permitted: 0,
            inheritable: 0,
        },
    ];
    // SAFETY: plain syscalls on this process; the pointers outlive the calls.
    unsafe {
        let none: libc::c_ulong = 0;
        let keep = libc::prctl(libc::PR_SET_KEEPCAPS, 1 as libc::c_ulong, none, none, none);
        check(keep)?;
        check(libc::setgroups(0, std::ptr::null()))?;
        check(libc::setresgid(gid, gid, gid))?;
        check(libc::setresuid(uid, uid, uid))?;
        let header: *const CapabilityHeader = &header;
        let capset = libc::syscall(libc::SYS_capset, header, data.as_ptr());
        check(capset as libc::c_int)?;
        for capability in CORE_CAPABILITIES {
            let raised = libc::prctl(
                libc::PR_CAP_AMBIENT,
                libc::PR_CAP_AMBIENT_RAISE as libc::c_ulong,
                capability as libc::c_ulong,
                none,
                none,
            );
            check(raised)?;
        }
    }
    Ok(())
}

fn is_root_locked(uid: u32, mode: u32) -> bool {
    uid == 0 && mode & 0o022 == 0
}

pub(super) fn ensure_root_locked(metadata: &fs::Metadata) -> Result<(), Error> {
    if is_root_locked(metadata.uid(), metadata.mode()) {
        Ok(())
    } else {
        Err(Error::other(
            "the Core must be owned by root and not writable by group or others",
        ))
    }
}

fn first_unlocked_ancestor(
    path: &Path,
    stat: impl Fn(&Path) -> Result<(u32, u32), Error>,
) -> Result<Option<PathBuf>, Error> {
    for ancestor in path.ancestors() {
        let (uid, mode) = stat(ancestor)?;
        if !is_root_locked(uid, mode) {
            return Ok(Some(ancestor.to_path_buf()));
        }
    }
    Ok(None)
}

fn lstat_owner(path: &Path) -> Result<(u32, u32), Error> {
    let metadata = fs::symlink_metadata(path)?;
    Ok((metadata.uid(), metadata.mode()))
}

/// Whoever can rename a directory above `directory` can put another tree there.
pub(super) fn ensure_root_locked_tree(directory: &Path) -> Result<(), Error> {
    let directory = fs::canonicalize(directory)?;
    match first_unlocked_ancestor(&directory, lstat_owner)? {
        None => Ok(()),
        Some(path) => Err(Error::other(format!(
            "{} must be owned by root and not writable by group or others",
            path.display()
        ))),
    }
}

fn is_owned_directory(is_directory: bool, uid: u32, mode: u32, owner: u32) -> bool {
    is_directory && uid == owner && mode & 0o022 == 0
}

fn owner_from_env() -> Result<Owner> {
    Ok(Owner {
        uid: read_id_env(OWNER_UID_ENV)?,
        gid: read_id_env(OWNER_GID_ENV)?,
    })
}

fn read_id_env(name: &str) -> Result<u32> {
    let value = std::env::var(name).with_context(|| format!("{name} is not set"))?;
    parse_owner_id(&value).with_context(|| format!("{name} is not a usable ID"))
}

/// Root owns the Core already; an owner of 0 would mean the service is running
/// for nobody and would hand the Core the credentials it is trying to avoid.
fn parse_owner_id(value: &str) -> Result<u32> {
    let id: u32 = value.trim().parse().context("expected an unsigned ID")?;
    if id == 0 {
        bail!("expected a non-root ID");
    }
    Ok(id)
}

/// pkexec and sudo both name the user who asked for the elevation; without one
/// there is nobody to grant the socket to, so installation has no owner.
fn invoking_owner() -> Result<Owner> {
    let uid = ["PKEXEC_UID", "SUDO_UID"]
        .into_iter()
        .find_map(|name| std::env::var(name).ok())
        .context("neither PKEXEC_UID nor SUDO_UID is set; run the installer through pkexec")?;
    let uid = parse_owner_id(&uid).context("the invoking user ID is not usable")?;
    let gid = parse_owner_id(&invoking_gid(uid)?).context("the invoking group is not usable")?;
    Ok(Owner { uid, gid })
}

fn invoking_gid(uid: u32) -> Result<String> {
    let output = Command::new("id")
        .args(["-g", &uid.to_string()])
        .output()
        .context("query the invoking user")?;
    if !output.status.success() {
        bail!("id -g {uid} failed with {}", output.status);
    }
    let value = String::from_utf8(output.stdout)
        .context("id returned invalid UTF-8")?
        .trim()
        .to_string();
    if value.is_empty() {
        bail!("id -g {uid} returned nothing");
    }
    Ok(value)
}

/// systemd splits `ExecStart=` on whitespace and expands `%` specifiers, so the
/// path travels double-quoted with its quotes, backslashes and `%` escaped.
fn quoted_unit_argument(path: &Path) -> String {
    let mut quoted = String::from("\"");
    for character in path.to_string_lossy().chars() {
        match character {
            '"' | '\\' => {
                quoted.push('\\');
                quoted.push(character);
            }
            '%' => quoted.push_str("%%"),
            _ => quoted.push(character),
        }
    }
    quoted.push('"');
    quoted
}

fn unit_contents(executable: &Path, owner: Owner) -> String {
    format!(
        "[Unit]\n\
         Description=MewBox Helper starts the MewBox Core with the privileges TUN mode needs.\n\
         After=nftables.service iptables.service\n\
         StartLimitIntervalSec=60\n\
         StartLimitBurst=5\n\
         \n\
         [Service]\n\
         Type=simple\n\
         ExecStart={executable}\n\
         Group={gid}\n\
         Environment={OWNER_UID_ENV}={uid}\n\
         Environment={OWNER_GID_ENV}={gid}\n\
         RuntimeDirectory={runtime_directory}\n\
         RuntimeDirectoryMode=0755\n\
         Restart=on-failure\n\
         RestartSec=5\n\
         \n\
         [Install]\n\
         WantedBy=multi-user.target\n",
        executable = quoted_unit_argument(executable),
        uid = owner.uid,
        gid = owner.gid,
        runtime_directory = runtime_directory(),
    )
}

fn unit_name() -> &'static str {
    UNIT_PATH.rsplit('/').next().unwrap_or(UNIT_PATH)
}

/// systemd creates `RuntimeDirectory=` under /run, and the socket is bound inside it.
fn runtime_directory() -> &'static str {
    SOCKET_PATH
        .strip_prefix("/run/")
        .and_then(|path| path.rsplit_once('/'))
        .map(|(directory, _)| directory)
        .expect("the Helper socket sits in a directory under /run")
}

/// The unit runs this binary as root at every boot, so one the invoking user
/// could overwrite would turn a single polkit approval into standing root.
fn ensure_root_owned(executable: &Path) -> Result<()> {
    let executable = fs::canonicalize(executable)
        .with_context(|| format!("inspect {}", executable.display()))?;
    let unlocked = first_unlocked_ancestor(&executable, lstat_owner)
        .with_context(|| format!("inspect {}", executable.display()))?;
    if let Some(path) = unlocked {
        bail!(
            "{} must be owned by root and not writable by group or others to run as a service; \
             install the package instead of running an unpacked bundle",
            path.display()
        );
    }
    Ok(())
}

fn installed_owner_uid(unit: &str) -> Option<u32> {
    let prefix = format!("Environment={OWNER_UID_ENV}=");
    unit.lines()
        .find_map(|line| line.strip_prefix(prefix.as_str()))
        .and_then(|value| value.trim().parse().ok())
}

fn ensure_unit_is_free_for(owner: Owner) -> Result<()> {
    let existing = match fs::read_to_string(UNIT_PATH) {
        Ok(contents) => contents,
        Err(error) if error.kind() == ErrorKind::NotFound => return Ok(()),
        Err(error) => return Err(error).with_context(|| format!("read {UNIT_PATH}")),
    };
    match installed_owner_uid(&existing) {
        Some(uid) if uid != owner.uid => bail!(
            "the Helper is already installed for UID {uid}; \
             run `{} uninstall` as that user first",
            env!("HELPER_SERVICE_NAME")
        ),
        _ => Ok(()),
    }
}

fn install_service() -> Result<()> {
    let executable = std::env::current_exe().context("resolve helper executable path")?;
    ensure_root_owned(&executable)?;
    let owner = invoking_owner()?;
    ensure_unit_is_free_for(owner)?;

    fs::write(UNIT_PATH, unit_contents(&executable, owner))
        .with_context(|| format!("write {UNIT_PATH}"))?;
    fs::set_permissions(UNIT_PATH, fs::Permissions::from_mode(0o644))
        .with_context(|| format!("secure {UNIT_PATH}"))?;

    run_systemctl(&["daemon-reload"])?;
    run_systemctl(&["enable", unit_name()])?;
    run_systemctl(&["restart", unit_name()])
}

fn uninstall_service() -> Result<()> {
    silence_systemctl(&["disable", "--now", unit_name()]);
    crate::service::run_state::forget_run();
    match fs::remove_file(UNIT_PATH) {
        Ok(()) => {}
        Err(error) if error.kind() == ErrorKind::NotFound => return Ok(()),
        Err(error) => return Err(error).with_context(|| format!("remove {UNIT_PATH}")),
    }
    run_systemctl(&["daemon-reload"])
}

/// A package removal runs this twice, so the second `disable` reporting a unit
/// that is already gone is expected rather than something to print.
fn silence_systemctl(arguments: &[&str]) {
    let _ = Command::new("systemctl")
        .args(arguments)
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .status();
}

fn run_systemctl(arguments: &[&str]) -> Result<()> {
    let status = Command::new("systemctl")
        .args(arguments)
        .status()
        .with_context(|| format!("run systemctl {}", arguments.join(" ")))?;
    if !status.success() {
        bail!("systemctl {} failed with {status}", arguments.join(" "));
    }
    Ok(())
}

fn run_service() -> Result<()> {
    ensure_core_sha256_configured()?;
    let owner = owner_from_env()?;
    crate::service::run_state::return_shared_state();
    let runtime = Runtime::new().context("create helper runtime")?;
    runtime.block_on(async move {
        let mut terminate = signal(SignalKind::terminate()).context("listen for SIGTERM")?;
        let mut interrupt = signal(SignalKind::interrupt()).context("listen for SIGINT")?;
        let shutdown = async move {
            tokio::select! {
                _ = terminate.recv() => {}
                _ = interrupt.recv() => {}
            }
        };
        let listener = bind_helper_socket()?;
        serve_incoming(|| accept_authorized(&listener, owner), shutdown).await;
        release_managed_core_on_shutdown();
        Ok(())
    })
}

/// Connections are filtered by peer credential rather than by the socket mode
/// alone: a supplementary group membership is enough to reach a `0660` socket,
/// and only the installing user may drive a Core that runs as root.
async fn accept_authorized(listener: &UnixListener, owner: Owner) -> Option<UnixStream> {
    loop {
        match listener.accept().await {
            Ok((stream, _)) => {
                if is_authorized_peer(&stream, owner) {
                    return Some(stream);
                }
            }
            Err(error) => {
                log_message(format!("Helper could not accept a connection: {error}"));
                tokio::time::sleep(ACCEPT_RETRY_DELAY).await;
            }
        }
    }
}

fn bind_helper_socket() -> Result<UnixListener> {
    if Path::new(SOCKET_PATH).exists() {
        fs::remove_file(SOCKET_PATH).with_context(|| format!("remove stale {SOCKET_PATH}"))?;
    }
    let listener =
        UnixListener::bind(SOCKET_PATH).with_context(|| format!("bind {SOCKET_PATH}"))?;
    fs::set_permissions(SOCKET_PATH, fs::Permissions::from_mode(SOCKET_MODE))
        .with_context(|| format!("secure {SOCKET_PATH}"))?;
    Ok(listener)
}

fn is_authorized_peer(stream: &UnixStream, owner: Owner) -> bool {
    matches!(stream.peer_cred(), Ok(credentials) if credentials.uid() == owner.uid)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn installs_and_listens_where_the_app_looks() {
        assert_eq!(UNIT_PATH, env!("HELPER_UNIT_PATH"));
        assert_eq!(SOCKET_PATH, env!("HELPER_SOCKET_PATH"));
    }

    #[test]
    fn a_sing_box_directory_is_the_owners_and_closed_to_writes_by_others() {
        assert!(is_owned_directory(true, 1000, 0o040_755, 1000));
        assert!(is_owned_directory(true, 1000, 0o040_700, 1000));
        assert!(!is_owned_directory(true, 1000, 0o040_775, 1000));
        assert!(!is_owned_directory(true, 1000, 0o041_777, 1000));
        assert!(!is_owned_directory(true, 1001, 0o040_755, 1000));
        assert!(!is_owned_directory(false, 1000, 0o120_755, 1000));
    }

    #[test]
    fn the_core_keeps_only_the_network_capabilities() {
        assert_eq!(
            capability_mask(&CORE_CAPABILITIES),
            1 << 10 | 1 << 12 | 1 << 13
        );
    }

    #[test]
    fn every_ancestor_must_be_roots_alone() {
        let modes = |path: &Path| -> Result<(u32, u32), Error> {
            Ok(match path.to_str().unwrap() {
                "/opt/MewBox/helper" => (0, 0o100_755),
                "/opt/MewBox" => (0, 0o040_755),
                "/opt" => (1000, 0o040_755),
                "/" => (0, 0o040_755),
                other => panic!("unexpected {other}"),
            })
        };
        assert_eq!(
            first_unlocked_ancestor(Path::new("/opt/MewBox/helper"), modes).unwrap(),
            Some(PathBuf::from("/opt"))
        );
        let writable = |path: &Path| -> Result<(u32, u32), Error> {
            Ok(if path == Path::new("/") {
                (0, 0o041_777)
            } else {
                (0, 0o040_755)
            })
        };
        assert_eq!(
            first_unlocked_ancestor(Path::new("/opt/MewBox"), writable).unwrap(),
            Some(PathBuf::from("/"))
        );
        let locked = |_: &Path| -> Result<(u32, u32), Error> { Ok((0, 0o040_755)) };
        assert_eq!(
            first_unlocked_ancestor(Path::new("/opt/MewBox/helper"), locked).unwrap(),
            None
        );
    }

    #[test]
    fn walks_the_real_tree_up_to_the_root() {
        assert!(ensure_root_locked_tree(Path::new("/usr/bin")).is_ok());
        let scratch = std::env::temp_dir().join(format!("mewbox-tree-{}", std::process::id()));
        fs::create_dir_all(&scratch).unwrap();
        let refused = ensure_root_locked_tree(&scratch);
        fs::remove_dir_all(&scratch).unwrap();
        assert!(refused.is_err());
    }

    #[test]
    fn parses_service_commands() {
        assert_eq!(service_command([]).unwrap(), ServiceCommand::Run);
        assert_eq!(
            service_command([OsString::from("install")]).unwrap(),
            ServiceCommand::Install
        );
        assert_eq!(
            service_command([OsString::from("uninstall")]).unwrap(),
            ServiceCommand::Uninstall
        );
    }

    #[test]
    fn rejects_unknown_or_extra_service_commands() {
        assert!(service_command([OsString::from("unknown")]).is_err());
        assert!(service_command([OsString::from("install"), OsString::from("extra")]).is_err());
    }

    #[test]
    fn rejects_owner_ids_that_cannot_own_a_core() {
        assert_eq!(parse_owner_id(" 1000\n").unwrap(), 1000);
        assert!(parse_owner_id("0").is_err());
        assert!(parse_owner_id("-1").is_err());
        assert!(parse_owner_id("nobody").is_err());
    }

    #[test]
    fn unit_names_the_owner_and_the_helper_it_starts() {
        let unit = unit_contents(
            Path::new("/opt/MewBox/MewBoxHelperService"),
            Owner {
                uid: 1000,
                gid: 1001,
            },
        );

        assert!(unit.contains("ExecStart=\"/opt/MewBox/MewBoxHelperService\"\n"));
        assert!(unit.contains("Group=1001\n"));
        assert!(unit.contains("Environment=MEWBOX_HELPER_OWNER_UID=1000\n"));
        assert!(unit.contains("Environment=MEWBOX_HELPER_OWNER_GID=1001\n"));
        let directory = Path::new(SOCKET_PATH).parent().unwrap();
        let directory = directory.strip_prefix("/run").unwrap().display();
        assert!(unit.contains(&format!("RuntimeDirectory={directory}\n")));
        assert!(unit.contains("Restart=on-failure\n"));
        assert!(unit.contains("StartLimitBurst=5\n"));
        assert!(!unit.contains("network-online.target"));
    }

    #[test]
    fn unit_argument_survives_whitespace_and_specifiers() {
        assert_eq!(
            quoted_unit_argument(Path::new("/home/u/My Apps/100%/a\"b\\c")),
            r#""/home/u/My Apps/100%%/a\"b\\c""#
        );
    }

    #[test]
    fn reads_the_owner_back_out_of_an_installed_unit() {
        let unit = unit_contents(
            Path::new("/opt/MewBox/MewBoxHelperService"),
            Owner {
                uid: 1000,
                gid: 1001,
            },
        );

        assert_eq!(installed_owner_uid(&unit), Some(1000));
        assert_eq!(installed_owner_uid("[Unit]\n"), None);
    }
}
