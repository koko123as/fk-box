use http::uri::Authority;
use serde::{Deserialize, Serialize};
use std::ffi::OsStr;
use std::path::{Component, Path};

const RUN_DIRECTORY_NAME: &str = "sing-box";
const RUN_CONFIG_NAME: &str = "config.json";

pub(super) const PROTOCOL_VERSION_HEADER: &str = "x-mewbox-helper-protocol";
#[cfg(windows)]
pub(super) const PROTOCOL_VERSION: &str = "11";
#[cfg(not(windows))]
pub(super) const PROTOCOL_VERSION: &str = "8";
pub(super) const MAX_REQUEST_BODY_BYTES: u64 = 4096;

#[derive(Debug, Deserialize, Serialize, Clone)]
#[serde(deny_unknown_fields)]
pub struct StartParams {
    #[serde(rename = "sessionId")]
    pub session_id: String,
    pub config: String,
    pub directory: String,
}

#[derive(Debug, Deserialize, Serialize, Clone)]
#[serde(deny_unknown_fields)]
pub struct StopParams {
    #[serde(rename = "sessionId")]
    pub session_id: String,
}

#[derive(Debug, PartialEq, Eq)]
pub(super) struct PingParams {
    pub(super) core_sha256: String,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub(super) struct StartResponse {
    pub(super) session_id: String,
    pub(super) pid: u32,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub(super) struct StopResponse {
    pub(super) session_id: String,
    pub(super) stopped: bool,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub(super) reason: Option<&'static str>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub(super) struct ErrorDetails {
    pub(super) os_error: i32,
}

#[derive(Serialize)]
pub(super) struct ErrorResponse {
    pub(super) code: &'static str,
    pub(super) message: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub(super) details: Option<ErrorDetails>,
}

#[derive(Debug, PartialEq, Eq)]
pub(super) enum StopDecision {
    NotRunning,
    Stop,
    SessionMismatch,
}

pub(super) fn is_allowed_host(host: Option<&str>) -> bool {
    host.is_none_or(|host| {
        host.parse::<Authority>().is_ok_and(|authority| {
            ["127.0.0.1", "localhost", env!("HELPER_SERVICE_NAME")]
                .iter()
                .any(|allowed| authority.host().eq_ignore_ascii_case(allowed))
        })
    })
}

pub(super) fn parse_ping_query(query: Option<&str>) -> Option<PingParams> {
    let query = query?;
    if query.is_empty() || query.contains('&') {
        return None;
    }
    let (key, value) = query.split_once('=')?;
    if key != "coreSha256" {
        return None;
    }
    let core_sha256 = percent_decode_form_value(value)?;
    Some(PingParams { core_sha256 })
}

fn percent_decode_form_value(input: &str) -> Option<String> {
    let bytes = input.as_bytes();
    let mut decoded = Vec::with_capacity(bytes.len());
    let mut index = 0;
    while index < bytes.len() {
        match bytes[index] {
            b'+' => {
                decoded.push(b' ');
                index += 1;
            }
            b'%' => {
                if index + 2 >= bytes.len() {
                    return None;
                }
                let hi = hex_nibble(bytes[index + 1])?;
                let lo = hex_nibble(bytes[index + 2])?;
                decoded.push((hi << 4) | lo);
                index += 3;
            }
            byte => {
                decoded.push(byte);
                index += 1;
            }
        }
    }
    String::from_utf8(decoded).ok()
}

fn hex_nibble(byte: u8) -> Option<u8> {
    match byte {
        b'0'..=b'9' => Some(byte - b'0'),
        b'a'..=b'f' => Some(byte - b'a' + 10),
        b'A'..=b'F' => Some(byte - b'A' + 10),
        _ => None,
    }
}

/// A caller cannot point the elevated Core at any other file.
pub(super) fn is_allowed_run(config: &str, directory: &str) -> bool {
    let directory = Path::new(directory);
    directory.is_absolute()
        && directory.file_name() == Some(OsStr::new(RUN_DIRECTORY_NAME))
        && directory.components().all(is_plain)
        && Path::new(config) == directory.join(RUN_CONFIG_NAME)
}

fn is_plain(component: Component<'_>) -> bool {
    match component {
        Component::Prefix(_) | Component::RootDir | Component::Normal(_) => true,
        Component::CurDir | Component::ParentDir => false,
    }
}

pub(super) fn core_arguments<'a>(config: &'a str, directory: &'a str) -> [&'a str; 6] {
    ["run", "-c", config, "-D", directory, "--disable-color"]
}

pub(super) fn is_valid_session_id(value: &str) -> bool {
    value.len() == 32
        && value
            .bytes()
            .all(|byte| byte.is_ascii_digit() || (b'a'..=b'f').contains(&byte))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn protocol_uses_lowercase_session_ownership() {
        assert_eq!(PROTOCOL_VERSION, if cfg!(windows) { "11" } else { "8" });
        assert!(is_valid_session_id("0123456789abcdef0123456789abcdef"));
        assert!(!is_valid_session_id("ABCDEF0123456789abcdef0123456789"));
        assert!(!is_valid_session_id("0123456789abcdef"));
    }

    #[test]
    fn ping_query_requires_only_core_sha256() {
        assert_eq!(
            parse_ping_query(Some("coreSha256=abc123")),
            Some(PingParams {
                core_sha256: "abc123".to_string()
            })
        );
        assert_eq!(
            parse_ping_query(Some("coreSha256=")),
            Some(PingParams {
                core_sha256: String::new()
            })
        );
        assert_eq!(parse_ping_query(None), None);
        assert_eq!(parse_ping_query(Some("")), None);
        assert_eq!(parse_ping_query(Some("coreSha256=abc&extra=1")), None);
        assert_eq!(parse_ping_query(Some("other=abc")), None);
        assert_eq!(parse_ping_query(Some("coreSha256=%ZZ")), None);
    }

    #[test]
    fn allowed_host_accepts_only_local_authorities() {
        assert!(is_allowed_host(None));
        assert!(is_allowed_host(Some("127.0.0.1:47890")));
        assert!(is_allowed_host(Some("localhost:47890")));
        assert!(is_allowed_host(Some(env!("HELPER_SERVICE_NAME"))));
        assert!(!is_allowed_host(Some("attacker.test:47890")));
        assert!(!is_allowed_host(Some("127.0.0.1.evil.test")));
        assert!(!is_allowed_host(Some("[invalid")));
    }

    #[cfg(not(windows))]
    const RUN_DIRECTORY: &str = "/home/user/.local/share/MewBox/sing-box";
    #[cfg(windows)]
    const RUN_DIRECTORY: &str = r"C:\Users\user\AppData\Roaming\MewBox\sing-box";

    fn config_in(directory: &str) -> String {
        Path::new(directory)
            .join("config.json")
            .to_str()
            .unwrap()
            .to_string()
    }

    #[test]
    fn runs_only_the_config_in_the_apps_sing_box_directory() {
        assert!(is_allowed_run(&config_in(RUN_DIRECTORY), RUN_DIRECTORY));
        let other = Path::new(RUN_DIRECTORY).with_file_name("other");
        let other = other.to_str().unwrap();
        assert!(!is_allowed_run(&config_in(other), other));
        let check = Path::new(RUN_DIRECTORY).join("check.json");
        assert!(!is_allowed_run(check.to_str().unwrap(), RUN_DIRECTORY));
        assert!(!is_allowed_run("config.json", "sing-box"));
        let climbing = Path::new(RUN_DIRECTORY).join("..").join("sing-box");
        let climbing = climbing.to_str().unwrap();
        assert!(!is_allowed_run(&config_in(climbing), climbing));
    }

    #[test]
    fn builds_the_sing_box_run_command_line() {
        assert_eq!(
            core_arguments("/d/sing-box/config.json", "/d/sing-box"),
            [
                "run",
                "-c",
                "/d/sing-box/config.json",
                "-D",
                "/d/sing-box",
                "--disable-color",
            ]
        );
    }
}
