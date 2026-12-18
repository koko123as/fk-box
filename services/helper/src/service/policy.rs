//! The rules sing-box's own daemon (`experimental/boxdd`, Insecure Mode off)
//! holds an elevated Core to: no feature that reaches past sing-box itself,
//! and no file outside the working directory. boxdd checks inside the Core;
//! the Helper runs the release binary, so it reads the config first.

use serde_json::Value;
use std::path::{Component, Path, PathBuf};

#[derive(Debug, PartialEq, Eq)]
pub(super) enum Violation {
    /// The feature as sing-box names it in its refusal.
    InsecureFeature(String),
    /// The path as the config wrote it.
    ExternalPath(String),
}

/// Keys that name a file or directory sing-box opens through its file
/// manager wherever they appear.
const PATH_KEYS: [&str; 16] = [
    "cache_path",
    "certificate_directory_path",
    "certificate_path",
    "client_certificate_path",
    "client_key_path",
    "config_path",
    "credential_path",
    "data_directory",
    "external_ui",
    "initial_path",
    "key_path",
    "mesh_psk_file",
    "private_key_path",
    "state_directory",
    "taildrop_directory",
    "usages_path",
];

const OPENCONNECT_WRAPPERS: [&str; 3] = ["csd", "hip", "tncc"];

pub(super) fn check_config(config: &Value, root: &Path) -> Result<(), Violation> {
    check_features(config)?;
    let root = Root::new(root);
    let mut paths = Vec::new();
    collect_keyed_paths(config, &mut paths);
    collect_placed_paths(config, &mut paths);
    for path in paths {
        if !root.holds(&path) {
            return Err(Violation::ExternalPath(path));
        }
    }
    Ok(())
}

fn check_features(config: &Value) -> Result<(), Violation> {
    let ntp = &config["ntp"];
    if ntp["enabled"] == true && ntp["write_to_system"] == true {
        return Err(feature("NTP `write_to_system`"));
    }
    if typed(&config["outbounds"], "tor").next().is_some() {
        return Err(feature("Tor outbound"));
    }
    if typed(&config["endpoints"], "tailscale")
        .any(|endpoint| endpoint["ssh_server"]["enabled"] == true)
    {
        return Err(feature("Tailscale `ssh_server`"));
    }
    find_wrapper(config)
}

fn feature(name: &str) -> Violation {
    Violation::InsecureFeature(name.to_string())
}

fn find_wrapper(value: &Value) -> Result<(), Violation> {
    match value {
        Value::Object(object) => {
            for name in OPENCONNECT_WRAPPERS {
                if object
                    .get(name)
                    .is_some_and(|wrapper| non_empty(&wrapper["wrapper_path"]))
                {
                    return Err(Violation::InsecureFeature(format!(
                        "OpenConnect `{name}.wrapper_path`"
                    )));
                }
            }
            object.values().try_for_each(find_wrapper)
        }
        Value::Array(items) => items.iter().try_for_each(find_wrapper),
        _ => Ok(()),
    }
}

fn non_empty(value: &Value) -> bool {
    value.as_str().is_some_and(|text| !text.is_empty())
}

fn typed<'a>(list: &'a Value, kind: &'a str) -> impl Iterator<Item = &'a Value> + 'a {
    list.as_array()
        .into_iter()
        .flatten()
        .filter(move |item| item["type"] == kind)
}

fn collect_keyed_paths(value: &Value, paths: &mut Vec<String>) {
    match value {
        Value::Object(object) => {
            for (key, child) in object {
                if PATH_KEYS.contains(&key.as_str()) {
                    push_strings(child, paths);
                } else {
                    collect_keyed_paths(child, paths);
                }
            }
        }
        Value::Array(items) => items
            .iter()
            .for_each(|item| collect_keyed_paths(item, paths)),
        _ => {}
    }
}

/// `path` and `output` also name URL paths and the like, so only where
/// sing-box reads them as files.
fn collect_placed_paths(config: &Value, paths: &mut Vec<String>) {
    let output = &config["log"]["output"];
    if output != "stderr" && output != "stdout" {
        push_strings(output, paths);
    }
    push_strings(&config["experimental"]["cache_file"]["path"], paths);
    let route = &config["route"];
    for rule_set in route["rule_set"].as_array().into_iter().flatten() {
        push_strings(&rule_set["path"], paths);
    }
    push_strings(&route["geoip"]["path"], paths);
    push_strings(&route["geosite"]["path"], paths);
    for hosts in typed(&config["dns"]["servers"], "hosts") {
        push_strings(&hosts["path"], paths);
    }
    for service in config["services"].as_array().into_iter().flatten() {
        push_strings(&service["dashboard"]["path"], paths);
    }
    for inbound in config["inbounds"].as_array().into_iter().flatten() {
        match &inbound["masquerade"] {
            Value::String(url) => {
                if let Some(directory) = url.strip_prefix("file://") {
                    paths.push(directory.to_string());
                }
            }
            masquerade => {
                if masquerade["type"] == "file" {
                    push_strings(&masquerade["directory"], paths);
                }
            }
        }
    }
}

fn push_strings(value: &Value, paths: &mut Vec<String>) {
    match value {
        Value::String(path) if !path.is_empty() => paths.push(path.clone()),
        Value::Array(items) => items.iter().for_each(|item| push_strings(item, paths)),
        _ => {}
    }
}

struct Root {
    lexical: PathBuf,
    resolved: Option<PathBuf>,
}

impl Root {
    fn new(root: &Path) -> Self {
        Self {
            lexical: clean(root),
            resolved: std::fs::canonicalize(root).ok(),
        }
    }

    /// boxdd's `checkPath`: inside the root as written, and inside it again
    /// once the part that exists has its symlinks resolved.
    fn holds(&self, raw: &str) -> bool {
        let mut written = vec![raw.to_string()];
        if raw.contains('$') {
            written.push(expand_env(raw));
        }
        written.iter().all(|path| self.holds_one(path))
    }

    fn holds_one(&self, path: &str) -> bool {
        let path = clean(&self.lexical.join(path));
        if !within(&path, &self.lexical) {
            return false;
        }
        let Some(resolved_root) = &self.resolved else {
            return false;
        };
        let mut existing = path.as_path();
        loop {
            if std::fs::symlink_metadata(existing).is_ok() {
                break;
            }
            match existing.parent() {
                Some(parent) => existing = parent,
                None => return false,
            }
        }
        let Ok(resolved) = std::fs::canonicalize(existing) else {
            return false;
        };
        let rest = path.strip_prefix(existing).unwrap_or(Path::new(""));
        within(&clean(&resolved.join(rest)), resolved_root)
    }
}

fn clean(path: &Path) -> PathBuf {
    let mut cleaned = PathBuf::new();
    for component in path.components() {
        match component {
            Component::CurDir => {}
            Component::ParentDir => {
                if matches!(cleaned.components().next_back(), Some(Component::Normal(_))) {
                    cleaned.pop();
                }
            }
            other => cleaned.push(other.as_os_str()),
        }
    }
    cleaned
}

fn within(path: &Path, root: &Path) -> bool {
    if cfg!(windows) {
        let lower = |path: &Path| PathBuf::from(path.to_string_lossy().to_lowercase());
        lower(path).starts_with(lower(root))
    } else {
        path.starts_with(root)
    }
}

/// Go's `os.ExpandEnv`: `$NAME` and `${NAME}`, an unset name expanding to
/// nothing.
fn expand_env(text: &str) -> String {
    let mut expanded = String::new();
    let mut rest = text;
    while let Some(at) = rest.find('$') {
        expanded.push_str(&rest[..at]);
        let after = &rest[at + 1..];
        let (name, next) = if let Some(braced) = after.strip_prefix('{') {
            match braced.find('}') {
                Some(end) => (&braced[..end], &braced[end + 1..]),
                None => ("", after),
            }
        } else {
            let end = after
                .find(|character: char| !(character.is_ascii_alphanumeric() || character == '_'))
                .unwrap_or(after.len());
            (&after[..end], &after[end..])
        };
        if name.is_empty() {
            expanded.push('$');
        } else {
            expanded.push_str(&std::env::var(name).unwrap_or_default());
        }
        rest = next;
    }
    expanded.push_str(rest);
    expanded
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    struct Fixture {
        root: PathBuf,
    }

    impl Fixture {
        fn new(name: &str) -> Self {
            let root =
                std::env::temp_dir().join(format!("mewbox-policy-{name}-{}", std::process::id()));
            let _ = std::fs::remove_dir_all(&root);
            std::fs::create_dir_all(root.join("sing-box")).unwrap();
            Self { root }
        }

        fn run(&self) -> PathBuf {
            self.root.join("sing-box")
        }

        fn inside(&self, name: &str) -> String {
            self.run().join(name).to_string_lossy().into_owned()
        }

        fn outside(&self, name: &str) -> String {
            self.root.join(name).to_string_lossy().into_owned()
        }

        fn check(&self, config: Value) -> Result<(), Violation> {
            check_config(&config, &self.run())
        }
    }

    impl Drop for Fixture {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.root);
        }
    }

    fn insecure(name: &str) -> Result<(), Violation> {
        Err(Violation::InsecureFeature(name.to_string()))
    }

    #[test]
    fn the_app_config_passes() {
        let fixture = Fixture::new("app");
        let config = json!({
            "log": {"level": "info"},
            "experimental": {
                "cache_file": {"enabled": true, "path": fixture.inside("cache.db")},
                "clash_api": {"external_controller": "127.0.0.1:9090"},
            },
            "inbounds": [{"type": "tun", "tag": "tun-in"}],
            "outbounds": [{
                "type": "vless",
                "transport": {"type": "ws", "path": "/ws"},
                "tls": {"enabled": true},
            }],
            "endpoints": [{"type": "tailscale", "tag": "ts"}],
            "route": {"rule_set": [{"type": "local", "tag": "a", "path": "rule-sets/a.srs"}]},
            "dns": {"servers": [{"type": "https", "server": "1.1.1.1", "path": "/dns-query"}]},
        });

        assert_eq!(fixture.check(config), Ok(()));
    }

    #[test]
    fn ntp_may_not_set_the_system_clock() {
        let fixture = Fixture::new("ntp");

        assert_eq!(
            fixture.check(json!({"ntp": {"enabled": true, "write_to_system": true}})),
            insecure("NTP `write_to_system`")
        );
        assert_eq!(
            fixture.check(json!({"ntp": {"enabled": true, "server": "time.apple.com"}})),
            Ok(())
        );
        assert_eq!(
            fixture.check(json!({"ntp": {"enabled": false, "write_to_system": true}})),
            Ok(())
        );
    }

    #[test]
    fn a_tor_outbound_is_refused() {
        let fixture = Fixture::new("tor");

        assert_eq!(
            fixture.check(json!({"outbounds": [{"type": "direct"}, {"type": "tor"}]})),
            insecure("Tor outbound")
        );
    }

    #[test]
    fn tailscale_ssh_is_refused() {
        let fixture = Fixture::new("ssh");

        assert_eq!(
            fixture.check(json!({"endpoints": [{
                "type": "tailscale",
                "ssh_server": {"enabled": true},
            }]})),
            insecure("Tailscale `ssh_server`")
        );
        assert_eq!(
            fixture.check(json!({"endpoints": [{
                "type": "tailscale",
                "ssh_server": {"enabled": false},
            }]})),
            Ok(())
        );
    }

    #[test]
    fn every_openconnect_wrapper_is_refused() {
        let fixture = Fixture::new("openconnect");
        for name in OPENCONNECT_WRAPPERS {
            let config = json!({"endpoints": [{
                "type": "openconnect",
                name: {"wrapper_path": "/usr/libexec/openconnect/csd-post.sh"},
            }]});

            assert_eq!(
                fixture.check(config),
                insecure(&format!("OpenConnect `{name}.wrapper_path`"))
            );
        }
        assert_eq!(
            fixture.check(json!({"endpoints": [{
                "type": "openconnect",
                "csd": {"wrapper_path": ""},
            }]})),
            Ok(())
        );
    }

    #[test]
    fn every_path_key_stays_in_the_working_directory() {
        let fixture = Fixture::new("keys");
        for key in PATH_KEYS {
            let outside = fixture.outside("elsewhere");
            let nested = json!({"outbounds": [{"type": "trojan", "tls": {key: outside}}]});
            assert_eq!(
                fixture.check(nested),
                Err(Violation::ExternalPath(outside.clone())),
                "{key}"
            );
            let listed = json!({"certificate": {key: ["inside", outside]}});
            assert_eq!(
                fixture.check(listed),
                Err(Violation::ExternalPath(outside)),
                "{key}"
            );
            let inside = json!({"outbounds": [{"tls": {key: fixture.inside("x")}}]});
            assert_eq!(fixture.check(inside), Ok(()), "{key}");
        }
    }

    #[test]
    fn placed_paths_stay_in_the_working_directory() {
        let fixture = Fixture::new("placed");
        let outside = fixture.outside("elsewhere");
        let configs = [
            json!({"log": {"output": outside}}),
            json!({"experimental": {"cache_file": {"path": outside}}}),
            json!({"route": {"rule_set": [{"type": "local", "path": outside}]}}),
            json!({"route": {"geoip": {"path": outside}}}),
            json!({"route": {"geosite": {"path": outside}}}),
            json!({"dns": {"servers": [{"type": "hosts", "path": ["hosts", outside]}]}}),
            json!({"services": [{"type": "api", "dashboard": {"path": outside}}]}),
            json!({"inbounds": [{"type": "hysteria2", "masquerade": {"type": "file", "directory": outside}}]}),
            json!({"inbounds": [{"type": "hysteria2", "masquerade": format!("file://{outside}")}]}),
        ];
        for config in configs {
            assert_eq!(
                fixture.check(config.clone()),
                Err(Violation::ExternalPath(outside.clone())),
                "{config}"
            );
        }
    }

    #[test]
    fn log_to_the_standard_streams_is_no_file() {
        let fixture = Fixture::new("log");

        assert_eq!(fixture.check(json!({"log": {"output": "stderr"}})), Ok(()));
        assert_eq!(fixture.check(json!({"log": {"output": "stdout"}})), Ok(()));
        assert_eq!(fixture.check(json!({"log": {"output": "box.log"}})), Ok(()));
    }

    #[test]
    fn a_url_path_is_no_file() {
        let fixture = Fixture::new("url");
        let config = json!({
            "outbounds": [{"type": "http", "path": "/proxy", "transport": {"type": "ws", "path": "/ws"}}],
            "dns": {"servers": [{"type": "https", "path": "/dns-query"}]},
            "inbounds": [{"type": "hysteria2", "masquerade": "https://example.com"}],
        });

        assert_eq!(fixture.check(config), Ok(()));
    }

    #[test]
    fn a_relative_path_may_not_climb_out() {
        let fixture = Fixture::new("climb");

        assert_eq!(
            fixture.check(json!({"log": {"output": "../box.log"}})),
            Err(Violation::ExternalPath("../box.log".to_string()))
        );
        assert_eq!(
            fixture.check(json!({"log": {"output": "logs/../box.log"}})),
            Ok(())
        );
    }

    #[test]
    fn an_environment_variable_is_checked_as_it_expands() {
        let fixture = Fixture::new("env");
        std::env::set_var("MEWBOX_POLICY_TEST_OUT", fixture.outside(""));

        assert_eq!(
            fixture.check(json!({"endpoints": [{"type": "tailscale", "state_directory": "$MEWBOX_POLICY_TEST_OUT/ts"}]})),
            Err(Violation::ExternalPath("$MEWBOX_POLICY_TEST_OUT/ts".to_string()))
        );
        assert_eq!(
            expand_env("${MEWBOX_POLICY_TEST_UNSET}/a$"),
            "/a$".to_string()
        );
        std::env::remove_var("MEWBOX_POLICY_TEST_OUT");
    }

    #[cfg(unix)]
    #[test]
    fn a_symlink_out_of_the_working_directory_is_followed() {
        let fixture = Fixture::new("symlink");
        std::fs::create_dir_all(fixture.root.join("etc")).unwrap();
        std::os::unix::fs::symlink(fixture.root.join("etc"), fixture.run().join("etc")).unwrap();

        assert_eq!(
            fixture.check(json!({"log": {"output": "etc/new.log"}})),
            Err(Violation::ExternalPath("etc/new.log".to_string()))
        );
        std::os::unix::fs::symlink(fixture.run().join("real"), fixture.run().join("loop")).unwrap();
        std::fs::create_dir_all(fixture.run().join("real")).unwrap();
        assert_eq!(
            fixture.check(json!({"log": {"output": "loop/a.log"}})),
            Ok(())
        );
    }
}
