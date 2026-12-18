# Architecture

## Core Integration

The Core is the official sing-box release (1.14.9), run unmodified. MewBox keeps no core sources: desktop bundles the
`sing-box` binary from the release archive, and Android links libbox (`io.nekohasekai:libbox`) through the `:singbox`
Gradle module. `lib/core/singbox/` is the whole integration:

- `platform.dart` builds `singBoxBackend`, the only `CoreBackend` (`lib/core/backend.dart`). `CoreController`
  (`lib/core/controller.dart`) always runs it; there is no core selection.
- `backend.dart` (`SingBoxBackend`) owns the lifecycle. `start`, `restart` and `close` are serialized behind one
  queue and carry a lifecycle revision. `applyProfile` reads the profile file, builds the run config
  (`buildSingBoxConfig`, see Profile Config Pipeline) and hands it to the engine; an empty profile stops sing-box,
  and on Android ends the VPN run with it (see Android Service Lifecycle).
  `startEngine`/`stopEngine` say whether the app listens: on desktop sing-box runs only while it does, on Android it
  follows the VPN service. A run that ends without being asked to reaches `CoreManager` through `crashes`.
- `engine.dart` is the platform seam. `DesktopSingBoxEngine` runs the bundled binary through
  `SingBoxDesktopRunner` (`desktop_runner.dart`): one child process at a time, the config written to `config.json` in
  the sing-box directory, a reload by SIGHUP where there is one (a restart on Windows), stop by SIGTERM and a kill past
  the timeout, and `sing-box check` for validation, whose last output line is the reported error.
  `AndroidSingBoxEngine` goes through `SingBoxAndroidBridge` (`android_bridge.dart`, the `com.season.box/singbox`
  MethodChannel: `checkConfig`, `start`, `reload`, `stop`, `status`), and sing-box runs inside the VPN service on the
  tunnel descriptor it opens.
- Tailscale comes from the profile's own `tailscale` endpoints or from the app's `TailscaleSettings`
  (`lib/models/tailscale.dart`, `Config.tailscale`, `tailscaleSettingProvider`): with them on and a profile that has no
  tailscale endpoint, `withSingBoxTailnet` (`tailscale.dart`) adds endpoint `mewbox-tailscale`, DNS server
  `mewbox-tailscale-dns` (and a `local` server first when the profile has none), a `preferred_by` DNS rule and a
  `preferred_by` route rule placed after the leading sniff/resolve/hijack-dns rules. A profile's own endpoint wins and
  the settings do not touch it. The endpoint's `detour` is the outbound saved for that profile id
  (`TailscaleSettings.detours`), dropped when the config has no such tag. Rules, `route.final` and group members named
  `TAILSCALE` resolve to the first tailscale endpoint (`resolveTailscaleTargets`), or are dropped without one, unless an
  outbound carries that tag itself. A selector or urltest left with no member is dropped too, as sing-box refuses an
  empty group, and so on up through the groups holding it; a rule naming a dropped group goes, and a `final`, group
  `default` or `detour` naming one is unset. The node is added in `_profileOf` after the per-profile extension, so it reaches the
  validation and the run alike. A backup leaves the auth key out and a restore keeps the one on the device.
  On Android `SingBoxAndroidBridge` is also `SingBoxTailnetHost`: the `com.season.box/singbox/tailscale`
  EventChannel streams libbox's `SubscribeTailscaleStatus` and the `tailscaleExitNode`, `tailscaleLogout` and
  `tailscalePing` methods call the matching `CommandClient` commands (Kotlin `TailscaleCommands`, a standalone client on
  the command socket). `tailscale.dart` maps each `TailscaleEndpointStatus` onto `MeshStatus` (Unix seconds become
  milliseconds; a NeedsLogin `AuthURL` is the login link, which sing-box requests itself). `tailnetEndpointsProvider`
  reads the endpoint tags from the applied config and the pages show the first one. On desktop, which has no
  CommandClient, a config with a tailscale endpoint also gets sing-box's `api` service (`services`, tag `mewbox-api`,
  127.0.0.1 on `SingBoxInjection.apiServicePort`, the Clash API secret, which `withSecret` renews with it), and
  `SingBoxApiTailnet` (`tailnet_api.dart`) is the `SingBoxTailnetHost`: it calls `daemon.StartedService`'s
  `SubscribeTailscaleStatus`, `SetTailscaleExitNode`, `TailscaleLogout` and `StartTailscalePing` as gRPC-Web over
  HTTP/1.1 and decodes the protobuf replies into the maps the Android bridge sends. The app's node sets no
  `state_directory`, so sing-box keeps its state in `tailscale` under the working directory (`-D`), the same for an
  elevated (TUN) run and an ordinary one, as sing-box itself and its official clients do, except under a setuid
  sing-box (Desktop below); a profile's own
  `state_directory` is kept as written. The entry and the dashboard card show on every platform. The settings page
  (`lib/views/config/tailscale.dart`, FlClash's layout) asks before a change reconnects a running managed node; an exit
  node picked on the status page is set live and written back to the settings.
- `singbox_core_api.dart` (`SingBoxCoreApi`) implements the shared `CoreApi` over sing-box's Clash API
  (`clash_api.dart`, `SingBoxClashApi`), which the config pipeline injects at a loopback port with a fresh secret per
  app run. The API attaches once the Clash API answers (`waitForSingBoxClashApi`) and detaches when sing-box stops;
  on Android a session that finds the VPN service already running sing-box attaches to that run's controller and
  secret (see Android Service Lifecycle);
  while detached a call fails as a Core out of reach and a feed stays idle, except three answers read off the config
  `SingBoxBackend` stages with `SingBoxCoreApi.stage`: the proxy listing, a selector pick (kept for the next run's
  `_settle`, as FlClash and SFA take a pick made while stopped) and an outbound's definition. What sing-box does not offer, such as
  rule set dumps or Tailscale without a `SingBoxTailnetHost`, throws a `CoreMethodException` with code `unsupported`; streams sing-box never reports
  (DNS queries, core events) stay open and quiet.
- `probe.dart` runs the outbound IP and service checks in Dart: a plain GET through the config's first mixed inbound
  (`HttpClient` proxied to `127.0.0.1:<listen_port>`), or out of the device's own route (the TUN while it runs) when
  the config has none, and DIRECT always goes straight out. The outbound IP lookup asks `ipInfoSources` in order, each
  with at most half the timeout while another remains, and takes the first 200 whose body `acceptIpInfoBody` parses;
  it answers `timeout` only when every source timed out. A service is reachable on any HTTP answer except 403/451
  (`blocked`) and 5xx (`unavailable`); a `cdn-cgi/trace` page also gives the region and address, and ChatGPT seen from
  a region OpenAI does not serve is `unsupported-region`. No other region scraping. The chain comes from the newest
  `/connections` entry to the host, read while the request is still open. sing-box cannot pin one request to a node,
  so a pinned node (anything but the routed lookup or `DIRECT`) answers `unsupported`. While sing-box is stopped
  the routed lookup and `DIRECT` leave straight out and show the device's own exit, as FlClash does; a pinned node
  fails as `core_unavailable`.
- `clash_mapping.dart` turns Clash API answers into app models: selectors are select groups, urltest outbounds url-test
  groups, sing-box's `GLOBAL` stand-in is no outbound; `configProxyGroupsOf` lists a stopped config's outbounds the same
  way, a selector on the saved pick, else its `default`, else its first member, a urltest group on none, and `ConnectionIds` gives sing-box's connection UUIDs the int ids
  the app keys connections by.
- `run_feed.dart` re-opens a feed for each run, so a stream opened before sing-box starts follows it instead of
  failing.

Android:

- The `:singbox` module (`android/singbox`) holds `BoxService`, which runs one sing-box instance from JSON through
  libbox's `CommandServer`, and `LibboxPlatform`, the platform interface libbox calls back for the tunnel, socket
  protection, the default network and package lookups. `SingBoxEngine` and `SingBoxPlugin` in
  `android/app/src/singbox/` drive it; `SingBoxEngine` checks each config Dart sends with libbox's `checkConfig` before a
  running sing-box reloads it, and keeps in the app's files only one that passed and, while a run is up, that the run
  took, so a run the system starts after the process restarted (boot, the quick settings tile, always-on VPN) runs
  sing-box from the last config that could run.
- The libbox integration follows SFA 1.14.9 (`clients/android` of the sing-box tag) wherever SFA has a counterpart;
  check a change to `:singbox` against SFA's `Application.setupLibbox`, `bg/BoxService.kt`, `bg/VPNService.kt`,
  `bg/PlatformInterfaceWrapper.kt`, `bg/DefaultNetworkMonitor.kt`, `bg/DefaultNetworkListener.kt` and
  `bg/LocalResolver.kt`. `BoxService.setup` passes SFA's `SetupOptions` (`fixAndroidStack` for debug builds, API
  24–25 and API 28+; base path `filesDir`, working path the external files directory, falling back to
  `<files>/sing-box`). `BoxService.start` keeps SFA's order: command server, then the default network monitor, then
  `startOrReloadService`, then the Wi-Fi permission check; its stop closes the TUN descriptor first. The default
  network is reported to sing-box at once on the thread that asks, and is only ever a network with
  `NET_CAPABILITY_NOT_VPN` (SFA's `DefaultNetworkListener` request): the app's own traffic is routed into its own TUN,
  so a request that admits a VPN reports MewBox's TUN as the interface sing-box dials out of, which loops every
  outbound, the remote rule-set downloads during the start among them. `DefaultNetworkMonitorTest` pins it. What SFA has and MewBox does not: root (shell,
  bridge, neighbor table, and with it `auto_redirect`), and the OOM and power report screens.
- SFA's own service options live natively in `SfaSettings` (`android/common`), since the VPN builder, libbox's setup,
  the notification and the receivers read them without Flutter. Flutter reads and writes them over
  `${packageName}/sfa_settings` (`SfaSettingsPlugin`, `lib/plugins/sfa_settings.dart`), shown by `SfaServiceSection`
  in Tools → General, between Connection and Logs and diagnostics (`GeneralView` takes its host, so tests pass a
  fake). Its rows carry no descriptions: the managed toggle's title carries the number of managed apps the last TUN
  really kept out (`LibboxPlatform.openTun` counts the `addDisallowedApplication` calls that took a managed name and
  stores it as `SfaSettings.perAppManagedExcluded`; the section reads it again when a run starts), and only the plain
  title while that is 0. The memory limit row shows its value. A change follows B-box's `settings.set`: `allow_bypass` and
  `dynamic_notification` rerun a running sing-box at once and are put back if the rerun fails
  (`ServiceSettingsChange`); every change reloads libbox's setup options (`Libbox.reloadSetupOptions`); the managed
  per-app mode and the memory options otherwise wait for the next start, which the page says. One change is applied
  at a time, so every row, the memory limit's input included, is disabled until it answers. Managed mode replaces
  the app list only while access control is on (SFA's `getEffectivePerAppProxyList`). The system HTTP proxy is a
  run state, not a setting: it shows only while sing-box reports it available and toggles through the command
  client, as SFA's dashboard does. The notification's rate subscription follows the screen. An app update starts the
  VPN again when it was running before (`UpdateRestoreReceiver`, SFA's `BootReceiver` on `MY_PACKAGE_REPLACED`).
  The desktop has no `SfaSettings` and shows neither group: `sfaSettingsHost` is null there. Its counterparts are
  FlClash's own: the system proxy and TUN switches, the macOS menu bar speed, the start/stop hotkey and tray item.
  Its in-app update on Windows and macOS quits with `resumeAfterUpdateKey` stamped when a run was on, and
  `SetupAction.restoreService` takes that stamp once, within `resumeAfterUpdateWindow`, as if auto-run were on. The
  stamp carries the version that quit (`resumeAfterUpdateVersionKey`) and resumes only a relaunch on another version,
  as SFA resumes on `MY_PACKAGE_REPLACED`, so an install that failed or was cancelled starts nothing; a macOS install
  failure `settle` reports also clears it.
- `sing-box://import-remote-profile` links and files opened with MewBox reach Dart through `LinkPlugin` like any
  link (the desktop takes the same links through `desktopLinks`, and opens no files); a file arrives as a `file://` copy in the cache's `import` directory. `readImportedProfile` reads it as SFA's
  `BoxProfiles.decode` does: a JSON document is a local config, anything else goes to libbox's
  `decodeProfileContent` (`.bpf`), which `LinkPlugin.decodeProfile` runs only on a file in that directory.
- sing-box's own log reaches logcat under the `sing-box` tag through a log subscription on the command socket while a
  service runs (a debug build's libbox writes it there itself); its warnings and errors also reach the app log as
  `[APP] sing-box: …`. A start libbox refuses logs `Log.e` and carries libbox's message to Dart.
- CI builds `libbox.aar` from the official sing-box tag with gomobile (`.github/actions/build-libbox`) and publishes it
  to `android/singbox/libs/maven`; `settings.gradle.kts` includes `:singbox` only when it is there. Without it the app
  builds `src/nosingbox/`, whose plugin answers that sing-box is unavailable.
- Lifecycle commands still cross the `${packageName}/service` MethodChannel through `lib/plugins/service.dart` and
  `ServicePlugin`. sing-box runs in the application process, so application RSS includes it.
- Flutter runs the UI isolate on Android's main thread, so main-thread work anywhere in the process costs frames. Only
  sending to Dart needs that thread; a `MethodChannel.Result` may be answered from any thread.

Desktop:

- `sing-box` runs from `appPath.singBoxPath` beside the executable, with its working directory, `config.json` and
  `cache.db` under `<home>/sing-box`. A config without a TUN inbound runs as an unprivileged child process of the app.
- A config with a TUN inbound needs sing-box elevated. On Windows and on Linux with systemd the runner asks the
  Helper (`SingBoxElevation`, `HelperSingBoxElevation`) whenever it is ready, which reads
  `<home>/sing-box/config.json` once and starts `sing-box run -c stdin -D <home>/sing-box --disable-color` on those
  bytes, as SYSTEM on Windows and as the owner with the network capabilities on Linux; see Helper below. On macOS, and
  on Linux without systemd, sing-box is made setuid root once (`CorePrivilege.authorizeCore`) and the app starts it
  directly. Elevated or not, a run uses the one working directory and its one `cache.db` and `tailscale` state, as
  sing-box keeps one of each there. What the Helper's Core writes as root the Helper hands back to its owner once that
  Core stops (Helper below). A setuid sing-box runs every config as root, so the runner (`runsSetuid`, the
  `CorePrivilege.checkIsAdmin` stat check, asked at each start; `setuid_state.dart`) starts it with `SUDO_UID` and
  `SUDO_GID` set to the user, which sing-box's command line turns into a chown of every file it creates through its
  file manager (`cmd/sing-box/cmd.go`, sing's `filemanager.WithDefault`), so `cache.db` stays the user's. tsnet writes
  its state past that file manager, so a tailscale endpoint without `state_directory` gets `tailscale-elevated` under a
  setuid run. A run as the user (the binary lost setuid after an update or reinstall, or an ordinary run beside the
  Linux Helper whose hand-back never came) first renames a `cache.db` or `tailscale` another user owns to
  `<name>.root-<ms>` and starts fresh beside it, as it could not open them. `config.json` and each `check-<n>.json` are
  written beside and renamed over, `0600` outside Windows, as they carry the Clash API secret and the auth key.
  A setuid sing-box (`runsSetuid`) runs every config as root without the Helper, so the runner holds each config it
  starts or reloads there to the Helper's policy (`elevated_policy.dart`, the same rules as `policy.rs`; keep the two
  in step) and throws `SingBoxException` `insecureFeature`/`externalPath`, worded as the Helper's 403 is
  (`elevatedInsecureFeatureTip`, `elevatedExternalPathTip`). The Helper reaps a run that ends on its own without telling the app, so the runner watches that
  pid every two seconds with `isProcessAlive` (`lib/core/desktop/process_probe.dart`, FlClash's launcher probe) and
  reports its end as a child's exit with no exit code (`singBoxHelperExitedTip`), asking the Helper to release the
  session; a pid the app cannot see, as under Linux `hidepid`, goes unwatched.
- The runner checks a config against the policy before it writes it, and keeps the run it started in
  `<home>/sing-box/run.json` (its pid, and the Helper session of an elevated run) until it sees that run stop. Nothing
  ends sing-box with an app that crashed or was killed, so the next start first stops a run the record names: through
  the Helper by its session, or, for a direct child, by signalling the pid once `isSingBoxRun` confirms it still runs
  this sing-box on this directory. A run it cannot stop fails the start with `stopFailed`.
- `SingBoxCoreInstaller` (`core_install.dart`) keeps the pinned release (`singBoxVersion`) at `appPath.singBoxPath`:
  when the desktop runner is first made, it asks `sing-box version` and, when the binary is missing or reports
  another version, downloads `sing-box-<version>-<os>-<arch>` (`tar.gz`, or `zip` on Windows) from the SagerNet
  GitHub release, checks it against `singBoxReleaseSha256` (the same sums as `tool/singbox/sing-box-<version>.sha256`)
  and unpacks it beside the app. A failed update keeps the binary that is there; with none there, the start fails.
  There is no UI for it.
- The setup build hook stages the binary (see Build System); `tool/singbox/fetch.sh` downloads and checksums the
  release first.

### Helper

`services/helper` is a small Rust service (`MewBoxHelperService`): a Windows service listening on loopback, or a
systemd unit on a Unix socket on Linux, that only the user who installed it may drive. The setup build hook builds it
for Windows and Linux pinned to the SHA-256 of the bundled sing-box (`CORE_SHA256`, also written as `coreSha256` in the
artifact manifest the app reads), so it starts only that binary, from beside itself (a Program Files copy on
Windows). `POST /start` takes a session ID, `config` and `directory`; it accepts only `config.json` inside a directory
named `sing-box` given as a plain absolute path, and on Linux only one owned by the owner and not writable by others.
It reads the config once, refusing a symlink or reparse point, checks those bytes and runs `sing-box run -c stdin -D
<directory> --disable-color` on them through standard input (`cmd/sing-box/cmd_run.go` reads `stdin` as a config
path), so a file swapped after the check never reaches the Core, and a SIGHUP reload finds standard input closed and
keeps the running config. It keeps the process until `POST /stop` with the same session. A reload through the Helper
is a stop and start.

## Profile Config Pipeline

A profile is a `file` or `url` `ProfileType`, and either way its file on disk holds a native sing-box JSON config,
named `profiles/<id>.json` with its optional override and extension beside it as `profiles/<id>.override.json` and
`profiles/<id>.extend.json` (backed up, cleaned up and deleted with the profile); the config handed to
the Core is `config.json` and an export is offered as `<label>.json`. `parseSingBoxProfile`
(`lib/core/singbox/config.dart`) refuses an empty file, a share link, text that is not a JSON object and a Clash config
(`proxies`, `proxy-groups`, `proxy-providers` or `rule-providers` at the top level). Each refusal, like every override
and script failure, is a `ProfileConfigException` carrying a `ProfileConfigError` kind and the parser's or sing-box's
own detail; `userFacingErrorMessage` words the kind through l10n, so no message is written in code.

The merge runs in Dart and only the script runs in Rust. `scriptSingBoxProfile` merges an optional JSON override over
the profile with `mergeSingBoxJson`: objects merge key by key, anything else, arrays included, replaces what is there,
and a `null` removes its key at any depth, also inside an object the profile did not have, so no `null` reaches
sing-box. Then, when the profile has a script selected (`Profile.scriptId`, carried in `SetupState.scriptId` and
picked on the profile detail sheet, where the scripts sit in their own section below None), it hands the merged config
to the script's `main(config)` and takes the object it returns as the whole config (see Profile Script Engine). Last,
as FlClash adds a profile's rules after its script, `extendSingBoxJson` puts in the extension: one list of JSON objects
per `SingBoxAddition` (`outbounds`, `endpoints`, `route.rules`, `route.rule_set`, `dns.servers`, `dns.rules`). Route
and DNS rules go ahead of the profile's own, so they match first; every other entry is added after the profile's and
replaces the one with its `tag`. Added route rules go after the profile's leading run of `sniff`, `resolve` and
`hijack-dns` rules: sing-box 1.14.9 (`route/route.go` `matchRule`) goes on matching past `sniff` and `resolve`, so a
domain rule placed before the sniff never sees the sniffed name, and stops at `hijack-dns`, so a broad rule placed
before it would take port 53 away from the profile's DNS. The global advanced rules are placed the same way. The script never sees the extension and cannot drop it. The override, the script, the
extension and the profile are read afresh on each apply, so the applied MD5 changes whenever any of them does; editing,
deleting or picking a script, and saving an override or extension, call `applyProfileDebounce` for the current profile.
An apply reads the override, the extension, `global_advanced.json` and the script once, as `ProfileSources`, and
keeps that text in the applied inputs, so a start finds one changed since and applies again (see
`.agents/setting-changes.md`).
The override, the extension, `global_advanced.json`, a subscription's profile file, an imported rule set and the
desktop `config.json` are written to a temporary sibling and renamed over the file (`writeAsStringAtomically`,
`writeAsBytesAtomically` in `lib/common/file.dart`), as sing-box's desktop daemon writes its config with
`atomicfile.WriteFile` (`experimental/boxdd/desktop_service.go`), so a kill or power loss mid-write leaves the old file.
The desktop `config.json` and each `check-N.json` carry the Clash API secret, proxy credentials and a Tailscale auth
key, so they are written 0600 (`private: true`), as that daemon writes its config 0600; Windows keeps the ACL the
directory gives.
`buildSingBoxConfig` then writes what the app needs over the result, so neither an override, a script nor an
extension can move these:

- `log.level`;
- `experimental.clash_api` with `external_controller` at `127.0.0.1:<port>` and `secret`, a port `pickLoopbackPort`
  chose and a secret `newClashApiSecret` made for this app run, so a profile can never choose the controller address or
  its secret;
- `experimental.cache_file`, `enabled` and `path` only, at `<home>/sing-box/cache.db`; sing-box keeps a selector's
  pick there whenever the cache file is enabled, and 1.14 refuses unknown fields such as `store_selected`;
- on Android, a TUN inbound (`tun-in`) the VpnService opens when the profile has none; access control's packages
  reach the TUN as libbox's `OverrideOptions`, added to the profile's own lists as SFA's per-app proxy adds them;
- on desktop, read from `SingBoxCoreApi.localInbounds` at each build: a mixed inbound (`mewbox-mixed-in`) on
  `127.0.0.1:<mixed port>` when the profile has no mixed inbound, which the system proxy points at, and, while the TUN
  switch is on and granted, a TUN inbound (`tun-in`, `auto_route`, `strict_route`, sing-box's default stack) when the
  profile has none, with `route.auto_detect_interface` unless the profile sets it. A patch that changes either calls
  `SingBoxBackend.reinject`, which builds the applied profile again and runs it if the config changed.
- while Network's TUN DNS hijack switch (`NetworkProps.tunDnsHijack`, on by default, read at each build through
  `SingBoxInjection.hijackDns`) is on and the run has a TUN, FlClash's `dns-hijack: [any:53]`: two route rules ahead of
  the profile's, a DNS-only `sniff` of the TUNs' port 53 and a `protocol: dns` `hijack-dns`, both limited to the TUNs'
  tags, an untagged TUN taking a free one. sing-box sets `protocol` only from a sniff, and an unscoped sniff would sniff
  every connection of the profile. A profile with any `hijack-dns` rule of its own gets neither. On Android a proxy-only
  run drops the TUN, which leaves the two rules matching nothing. Flipping the switch has `CoreManager` call
  `CoreApi.reinject`, as traffic statistics does.

The profile menu's More > Extend (`ProfileExtendView`, `lib/views/profiles/extend.dart`) is MewBox's form of FlClash's
Extend page, which holds a profile's script and its added rules: a row per addition opening that list in the editor,
the JSON override, and the script picker. Each save first builds the run it would make through
`ProfilesAction.checkExtension` (the same `_SetupProfileBuilder.merge` an apply uses) and has sing-box check it, so the
editor stays open on a refusal and nothing is written. The add menu's Custom (`CustomProfileEditor`,
`lib/views/profiles/custom.dart`) is SFA's Local > Create New: a name (asked for when the title is left blank) and a
JSON editor, saved as a `file` profile only once sing-box accepts it. Both live in the shared Dart pipeline, so the
override, script and extension reach the desktop run (`config.json` with the local inbounds, `sing-box check` and the
elevated TUN on Windows, Linux and macOS) exactly as they reach libbox on Android; `config_test.dart` pins both
injections.

FlClash 0.9.6 keeps its global DNS, Added rules, custom proxies and rule providers on Tools > Advanced configuration,
and MewBox keeps them there too: DNS (`DnsView`, `lib/views/config/dns.dart`) and Added rules (`AddedRulesView`,
`added_rules.dart`) beside Network, Proxies (`CustomProxiesView`, `custom_proxies.dart`) and Rule sets (`RuleSetsView`,
`rule_sets.dart`) under Custom. All four write one `SingBoxAdvanced` (`lib/core/singbox/advanced.dart`), kept as
`global_advanced.json` in the home directory (`appPath.singBoxAdvancedPath`, backed up and restored with the profiles)
and read afresh on each apply like the extension. `applySingBoxAdvanced` adds what it holds after the script and before
the profile's extension, so the order is profile, override, script, these pages, extension: as FlClash puts a profile's
added rules ahead of its global ones and both ahead of the profile's own, the extension's route and DNS rules come first
and its entries win on a tag. Each page has its own `enabled` switch, and a page switched off adds nothing. DNS turns
the nameserver list into sing-box 1.14 servers (`singBoxDnsServerOf`: a bare host or `udp`, `tcp`, `tls`, `quic`,
`https`, `h3`, `dhcp://`, `local`) tagged `global-dns-<n>`, the first of them `dns.final`, with the bootstrap server as
the `domain_resolver` of one given by domain; Fake-IP adds a `fakeip` server and an A/AAAA rule ahead, a logical rule
leaving out the excluded suffixes; `strategy`, `disable_cache`, `disable_expire`, `optimistic`, `independent_cache`,
`reverse_mapping`, `cache_capacity`, `timeout` and `client_subnet` are written over the profile's own only once set
(false included); servers and rules typed as JSON are added like the extension's. FlClash's `listen`, hosts, fallback
and its filter, `respect-rules`, the proxy-server and direct nameservers and its nameserver policy have no field of
their own here: sing-box has no DNS listener or fallback, and the rest are DNS rules or servers written as JSON. An
added route rule that names an outbound or rule set the profile lacks is left out of that profile's run, so one global
rule never stops another profile; custom proxies are outbounds and endpoints by tag, optionally added to every
`selector`. Each save goes through `ProfilesAction.saveSingBoxAdvanced`, which has sing-box check the current profile's
run first and applies it after. The pages save one at a time (`SingBoxAdvancedEditor.update`), each change applied to
the file as it then stands, so two quick edits or two open pages never write back over each other.

On desktop the core runs with `-D <home>/sing-box` (`appPath.singBoxDirPath`), and sing-box `chdir`s there, so a
relative rule-set path resolves inside it. A local rule set's Import from file (desktop only) copies the file into
`<home>/sing-box/rule-sets/` (`importSingBoxRuleSet`, reusing a copy with the same bytes and suffixing `-1`, `-2` on a
name taken by other bytes), writes the path relative to the working directory, and takes the format from a `.json` or
`.srs` name: an elevated TUN core, and on macOS one the privacy protection keeps out of the user's Desktop, Documents
and Downloads, reads it there. A path already typed is never rewritten; an absolute one outside that directory
(`singBoxRuleSetOutside`) gets a warning under the list and in the form. Android keeps the typed path only. A backup
carries every file under `rule-sets/` and each `.json` or `.srs` in `<home>/sing-box` that a local rule set of a
profile, its override or extension, or `global_advanced.json` names (`BackupEntries.singBoxFiles`), and a restore puts
them back; the cache and any Tailscale state there stay with the device.

`findClashModes` collects the `clash_mode` values of route and DNS rules, nested rules included; those are the modes
the app can switch between, and a profile without any has no mode switch. `SingBoxBackend.validateProfile` runs the
same parse and then sing-box's own check (`sing-box check` on desktop, libbox on Android). The counts the profile list
shows come from the config itself: groups are selector and urltest outbounds, proxies every other outbound except
direct, block and dns.

### Local Trust Boundary

The Clash API listens on loopback only, behind a secret that changes every app run and never reaches the profile. Any
other inbound a profile declares is the profile's own: a config the user wrote or subscribed to may open listeners or
change routing, and that is an accepted boundary for a config the user chose, not a vulnerability.

One platform surface is deliberately left as a documented exception rather than gated out:

- Android's `QuickActionActivity` (`${applicationId}.action.{START,STOP,TOGGLE}`) stays exported without a caller
  permission or per-install secret so third-party automation tools (Tasker, MacroDroid, external shortcut launchers) can
  start, stop or toggle the tunnel. Its reach is bounded to toggling the user's own configured profile through
  `ServiceState`; it carries no configuration input and exposes no app data. As SFA's exported `ShortcutActivity`
  toggles only once `requestDismissKeyguard` succeeds, an outside caller acts only on an unlocked device. The tile, the
  notification and the dynamic shortcuts open the unexported alias `QuickActionInternal` instead (`Components`,
  `QuickAction.quickIntent`), which acts at once, locked or not: a shortcut and a `PendingIntent` start it as the app.

## Lifecycle Ownership And Convergence

### Shared Flutter Layer

`CoreController.start()`, `restart()`, and `close()` are the only shared lifecycle facade. `close()` is terminal;
callers must not try to reuse a closed platform implementation.

`CoreAction` in `lib/providers/actions/core.dart` owns the user-facing Core status, and `SetupAction` in
`lib/providers/actions/setup.dart` owns what runs on the Core, restarts (`setup_restart.dart`) included:

- `startCore()` publishes `connecting`, starts the platform Core, publishes `connected`, then initializes Core state. A
  startup error publishes `disconnected` and displays the error.
- A TUN failure changes only this run's effective value, never the saved setting. `tunAuthorizationStateProvider`
  holds where the run stands (`TunUnasked`, `TunAsking`, `TunGrant`, `TunDisabled`); it is kept alive, not persisted,
  and only `SetupAction` writes it. A refused authorization (`AuthorizeCode.error`) and a TUN fault from the Core
  (`CoreManager._onEngineStatus`, desktop only) both end in `disableTunThisRun`. The TUN value sent to the Core is
  the saved setting and `SetupAction._admitsTun()` together, which holds while the run has a `TunGrant`: sing-box
  takes the TUN with each config it builds, and `SingBoxBackend.reinject` restarts it elevated or as the user as the
  TUN requires, so a grant needs no fresh Core of its own. Once disabled,
  `requestAdmin` passes without asking again, and the failure banner shows once, when it flips. Turning TUN off and on
  again does not clear it; a restart of the app retries. The copy says TUN is not used this run, never that the
  switch was turned off.
- `SetupAction.restartCore()`, which `CoreAction.restartCore()` forwards to, coalesces overlapping callers behind one
  worker and one `CoreRestart`; every caller waits for its final result. `CoreAction` takes part only to replace the
  Core (`_relaunch`) and to show a restart that threw as stopped (`_markStopped`). What is pending is one step:
  nothing, a reapply, or a fresh Core; a fresh Core outranks a reapply. A close issued while the lifecycle restart
  runs supersedes it, which ends the worker. Each fresh desktop Core restores listeners for the latest running request
  at preload. A reapply on that Core does not open them again.
- A desktop Core being replaced or initialized can refuse listener commands. `_acrossRestart` retries a refused
  command once after the restart ends, provided the request is still current. Commands the restart itself awaits
  bypass this retry. Android resumes by revision and consumes an explicit VPN restart at dispatch.
- A grant is claimed in the step that publishes it (`requestAdmin`'s `onGrant`): one a restart asks for before it
  relaunches, or its own apply makes, belongs to that restart. A restart that does not succeed takes back the grants
  it holds before it reports, and no later one. A grant an apply or patch outside a restart makes is the run's.
- An initializing run lives until the one that began it ends it (`_endStart`, rollback included), and bootstrap's
  `initStatus` waits for that. A restart applies the run under way or begins its own, which it ends before it
  reports.
- When the TUN is on and the Helper grants it (authorized this run, or its service registered: the unit file on
  Linux, the service key on Windows unless it is disabled or marked for deletion), a launch waits for the Helper within
  `waitForHelperService`'s deadline, which also bounds each probe's read of the Core manifest.
- The provider is an orchestration and presentation layer, not a process owner. Platform lifecycle code remains responsible
  for determining whether a Core process/service is actually running.

Application exit is centralized in `SystemAction` and `SystemExitCoordinator`:

1. Optionally save config and clean up DNS, system proxy, and tray resources in parallel.
2. Close the desktop window.
3. Call terminal `CoreController.close()`.
4. Exit the application exactly once.

The coordinator is idempotent, continues later cleanup steps after an earlier error, preserves the first error for the
caller, and uses a three-second watchdog as an emergency application-exit path. `Application.dispose()` and
`CoreManager.onCrash()` do not independently destroy Core; this avoids competing shutdown owners.

### Applying Setting Changes

A changed setting is patched live through `ConfigPatch`, re-applied with the profile, or, for the Android VPN, left
to a restart the user confirms. [setting-changes.md](setting-changes.md) says which path each setting takes and how to
choose one for a new setting.

### Desktop Lifecycle

`SingBoxBackend` is the desktop lifecycle owner: every start, restart, close, apply and listener change runs in order
behind its one queue, and each public lifecycle call takes a new revision.

- A start prepares the engine and reports `applied`, or `coalesced` when the backend is already started. sing-box
  itself runs only once a profile is applied while the app listens (`startEngine`); `stopEngine` and a restart stop
  the process.
- `SingBoxDesktopRunner` owns at most one process. A config change while it runs is a reload: SIGHUP on macOS and
  Linux, a stop and start on Windows, through the Helper, or when the TUN turns on or off. A stop sends SIGTERM and kills the process past the runner's timeout; a stop that
  cannot confirm the exit throws `SingBoxStopException`. The runner keeps a run it could not stop (the Helper refused,
  or the process outlived the kill), and `start` then throws `SingBoxError.stopFailed` instead of starting a second
  sing-box beside one that may still hold the TUN, routes and ports. A Helper run whose pid is seen gone counts as
  stopped, as FlClash's launcher releases a Core an unreachable Helper took with it.
- An exit nobody asked for detaches the Clash API and reports the exit code through `crashes`, which takes the normal
  UI recovery path.
- `close()` is terminal: it stops sing-box, drops the engine's listener and closes the backend's streams.

sing-box runs as the user unless the config has a TUN inbound; see Desktop under Core Integration.

### Android Service Lifecycle

Android publishes the service state to Flutter on the service observation EventChannel.

- `ServiceStateMachine.publish` samples intent, policy pause, current controller, transition, held run and failure
  under the intent lock. The tile takes the phase from that publication. The platform thread rechecks the attachment,
  listener, publication and service ownership before sending. A replaced handler rejects commands, including syncs.
  Submitted jobs stay with the host. A stop report carries only the operation and controller numbers to their
  original live attachment. Failures travel with the observation.
- `SetupAction` accepts increasing snapshots for the current listener after the host has seen the issued commands.
  The switch anticipates a tap visually and merges further start taps until confirmation. A confirmed intent allows
  an immediate stop. Only a held run supplies the clock, start time and actual options. A policy pause keeps the
  switch on. Unknown observations retain the last display and HTTP routing choice while Flutter resubscribes.
  SSID changes still submit conditional pause and resume requests for the host to check.
- A disconnected Dart session leaves a live service running. The main action stops it. The error card reconnects
  Dart and a same-mode adoption keeps the run clock. App HTTP keeps the local proxy through disconnection and
  listener startup, with the usual direct path before startup and while paused.
- A stop can withdraw consent before configuration returns. Idle edits need a settled observation and no pending
  stop receipt. The binding stays visible through listener release. Each submitted job also counts until it
  finishes, including a failed setup that never bound. Stopping an unbound offer or claim also counts through
  service and listener cleanup. Only a submitted successor can take over that work. Stops never wait for setup.
- Flutter sends `claim` before reading options or building a profile. The service channel takes intent changes
  immediately. A conditional rollback checks the current controller. Once the host has taken a start,
  `restore` waits for that job across setup, consent and establishment. Only the observing channel still attached to the
  same request may take over its committed run. Flutter waits outside the listener queue.
- `ServiceState` owns the latest `RunRequest` and the shared configuration. Identity checks discard obsolete work.
  `startPreparationLock` serializes permission/setup preparation and `transitionLock` serializes actual service
  transitions.
- `RunState` is derived, never assigned by a step: `ServiceStateMachine.publish` computes it from the transition in
  flight, the latest intent, and `runtime`. A service that is up under a stop intent reads `STOPPING`, a start still
  waiting on a permission reads `STARTING`, and `STARTED` needs both a running intent and a runtime. The tile reads this
  value and `restore` reads the same `runtime`, so they cannot disagree with the service.
- Each fact about a run has one owner. `ServiceStateMachine` holds the newest intent, the committed `runtime` (which
  run, the options it runs on, since when, and the request it `satisfiedBy`) and the published state; `ManagedRuns`
  holds what a service took for a run and whether it has ended it; `ServiceRunner`'s binding holds whether it was ever
  lost, which a reconnection does not undo.
- `ServiceRunner` (plain Kotlin; `ServiceController` only supplies the Android binding, `stopService` and the Core's
  listener through `ServiceSystem`) owns exactly one binding, selects `VpnService` or `ProxyService` from the run's
  `ServiceMode`, binds with a five-second connection timeout, and starts each run as a `RunId`: a per-process random
  generation and a serial. Everything that changes the binding runs inside the machine's transition lock. A binding
  being replaced loses its say before it is torn down, so its loss during the teardown cannot refuse the new start.
- The machine's one short lock covers taking an intent, committing a run, adopting it, dropping it and publishing, so
  none of them can land between another's check and write; nothing long runs inside it. A start asks whether it is
  still wanted before it starts the service, again before the Core is handed the tunnel, and a last time when it is
  committed, so a start superseded on the way hands over nothing and commits nothing: a newer start brings up its own
  run and only adopts one already committed. A run counts only while the service still holds it on a binding never
  lost, and replies, `restore` and the published state all read it that way. A revoke or a lost binding drops
  `runtime`, settles the request it satisfied and publishes before it returns; releasing what the run held waits for
  the transition in flight. The tile collects the state on
  `Dispatchers.Main`, never inline, so its `updateTile` call runs after the lock is left. Each update also sets the
  tile's icon (`ic_tile`), label and content description (the app label), because SystemUI may keep those of the
  version the tile was added under; the subtitle stays unset so the system shows the on and off state under the name.
  The service's notification small icon and the files provider's root icon are `ic_service`, the same white MewBox
  silhouette as `ic_tile`; `AppTray.getTrayIcon` picks the desktop `status_1`–`status_4` tray icons drawn from it
  (see App and tray icons in [commands.md](commands.md)).
- Both services keep their run in `ManagedRuns`. `end()` (a stop, a revoke, `onDestroy`) ends the run at once,
  without waiting for a start in flight, and hands the release of only what that run took, its modules and the
  tunnel the Core holds, to a background thread: `onRevoke` and `onDestroy` run on the main thread and never wait for
  libbox to start or close. A tunnel released after a newer run took sing-box over stops only the sing-box it
  started. A tunnel opened for a run ended or no longer wanted meanwhile is discarded, never handed to the Core.
  Closing Dart's side never ends the run: Android keeps an
  established `VpnService` alive through its own connection, so a binding dropped on exit left a tunnel that was
  reported as running but that neither a stop nor a revoke could reach.
- `quickSetup` applies the config. Only `ServiceRunner` explicitly opens the Core's listeners, after the service
  accepts the run and before commit. A failed commit releases the binding and closes the listeners. Stopping
  also closes them for proxy-only runs, which have no tunnel to close. A failed start reconciles the service even
  if no runtime was committed. Flutter may already be gone when that happens.
- `publish` reports `STARTED` only while the run still counts and `runtime.satisfiedBy` is the newest request,
  so a run the service has already ended is never announced; a run that an older request
  brought up reads as `STARTING` until the newest one adopts or replaces it. A run request reads as `STARTING` until it
  is settled, even with nothing running, so the tile never offers a stopped toggle while a start is on its way. A
  restart (`StartKind.RESTART`) is one request: it stops and starts inside a single transition.
- `VpnOptions` reach the service through `SharedState` only. Flutter syncs before its `start` or `restart` command, and
  a new run is established with the options last synced when that command arrives. A start on a run of
  the same mode reuses it without restarting, through the one test (`ServiceStateMachine.adopt`) both the repeat and the
  adoption take. A VPN banner restart names the expected RunId and controller. Only a live match exchanges
  the native intent at delivery. The command gets its own operation number and retains the controller so that
  a pause or conditional rollback can still reach the run after a lost reply.
- Every `SharedState` sync is the whole state, applied on the platform thread as it arrives or rejected when it fails
  to parse. A start from preferences takes the last sync, and the stored preferences only when there was none.
- The service channel keeps state snapshots apart from commands. `SharedState` carries only fields where the newest
  value is all that counts and a replay changes nothing, and `syncState` answers once the sync is applied. A switch
  with a side effect the caller must know took effect is its own command, answered once carried out and sent only
  after the one before was answered.
- Each explicit start gets a new request. A stable run keeps its previous owner until adoption, so its revoke
  cannot cancel the new preparation. A read failure can adopt that run with its actual options. A stop clears
  `satisfiedBy` immediately. That run awaits teardown and cannot be adopted, even if superseded before teardown.
- Generic service creation/destruction is lifecycle evidence, not user intent. New commands must flow through
  `ServiceStateMachine`'s named entries (`claimStart`, `take`, `pause`, `resume`, `restore`, `restart`, `requestStop`) or the
  explicit system-action handlers instead of inferring intent from a callback.

Quick Settings, notification, revoke, and Always-on VPN paths converge on the same owner:

- The shortcut and broadcast callbacks submit the intent before queuing work. With an engine attached, the
  service channel wakes `AndroidManager`. Its `take` consumes the current offer once. Rejection only releases the
  original unanswered offer. Detaching releases that channel's pending work. Submitted starts belong to the host.
  Without Flutter the machine takes one shared state snapshot and prepares the Core itself.
- Boot restoration uses the final options to check VPN permission silently before native setup. That operation
  follows the offer through its first policy pause. An ordinary start can replace it and ask for permission.
  A boot broadcast never replaces an existing request. Committing the first run ends boot preparation.
  Such a start runs sing-box from the config Dart last sent, which `SingBoxEngine` keeps in the app's files; what
  needs the app, such as pausing on an excluded Wi-Fi or updating subscriptions, waits until it opens.
- An engine that attaches to a run the service already has, started that way or outliving the last engine, adopts it:
  `SetupAction.initStatus` pushes the profile only when it now builds differently from the config the running
  sing-box took, because pushing the same config again reloads sing-box and every url-test group starts over on an
  unmeasured pick.
  The Clash API port and secret are made per Flutter session, so the new session learns the run's from the service:
  `SingBoxBackend.start` asks `runningConfig` (`SingBoxEngine.runningConfig`, the config the running sing-box took)
  before anything is applied, attaches the API to its controller and secret once it answers, and keeps them for the
  session's later builds. A run the service starts after the session began (the tile, the notification, boot,
  always-on VPN) is reached the same way when its status says it runs: the backend reads `runningConfig` again, adopts
  the run's controller and secret when they differ from the session's config, and retries an attach that does not
  answer up to three times with a growing pause, as SFA's command client dials the service's own command server
  (libbox `CommandClient.dialWithRetry`). As in SFA and B-box, where a UI that comes back reads the run from the service
  (`IService.getStatus`, the command socket), the run's state lives with the service and the UI only reattaches; a
  reattach never stops the run or resets its counters, and `resetTraffic` with nothing attached does nothing. A
  Flutter engine torn down after a newer one attached leaves the newer one's `SingBoxEngine` listeners in place.
- A stop never needs Flutter. `handleStopAction()` stops the service natively whether or not an engine is attached, so
  the tile, the notification action and a revoke work even when Flutter's own idea of the state is wrong.
- The machine associates the current request with its service channel and Flutter revision. A native stop,
  failure, revoke or binding loss reports `stopped` only while its stop still holds. `AndroidManager` forwards
  the report to `SetupAction.resetTrafficOnServiceStop` for a single statistics reset. A successful restart reply
  can separately reset counters before a terminal report. Neither path waits for the Core to write counters.
  Failure banners come from matching current observations. Resuming requires the accepted predecessor, so a
  native stop wins even before Flutter sees it.
- Bootstrap and Core restart retain the config task through apply. Another start can take over its target up to
  preload. Once preload takes that target, a later start proceeds independently. A failed apply rolls back only
  its own target, following accepted policy changes. The listener queue orders the short receipts and this
  handoff. Android reads options and awaits the run outside the queue. Desktop sends settle inside the queue
  and can retry across Core restart.
- `ServiceController` starts the service with `startForegroundService` and `EXTRA_APP_START` before it binds, as SFA's
  `BoxService.startNow` does, so the service runs as a started foreground service and posts its notification in
  `onStartCommand` at once; the binding still carries the run. A start Android refuses (the app in the background)
  falls back to the binding alone, and a binding that fails or never connects stops the service it started.
  Android ends the whole app when a service started with `startForegroundService` stops before it calls
  `startForeground`, so `ForegroundStarts` counts the starts not yet answered and `stopManagedService` sends such a
  service `EXTRA_APP_STOP` instead of `stopService`: it posts its notification first and then stops itself with
  `stopSelfResult`, which a newer start overrides. A service whose own notification fails still posts a placeholder
  before it stops. SFA has no outside stop of a pending service: it posts in `onStartCommand` and stops from inside.
- Android may create an Always-on `VpnService` through `onStartCommand()` without `EXTRA_APP_START`. The service
  sends the explicit, permission-protected `VPN_START_REQUESTED` broadcast to `ServiceBroadcastReceiver`, which routes it
  through `ServiceStateMachine.handleBroadcast` to `handleStartAction()` so Core/configuration and the normal binding
  are restored before TUN is treated as ready.
- `VpnService.onRevoke()` ends its run in `ManagedRuns`, then sends `VPN_REVOKED` with the `RunId` it ended, encoded by
  `RunId.extras()` and read back by `runIdOf`. `handleRevoke` takes back only the committed run it names: it clears
  `runtime` and drops the intent only when that run's own request is still the newest, so a late broadcast, one
  queued by an earlier process, or one that lands while a newer request waits for consent never cancels the newer
  request. A revoke during establishment ends the run in the service, so nothing is handed over or committed.
- sing-box that can no longer carry its run ends it the same way, as SFA's `stopAndAlert` does: Dart's `stop` (an empty
  profile), a config libbox refuses, or a reload that fails stops sing-box and calls the failure hook the run's tunnel
  was opened with; the refusal or reload error also answers Dart's call, which shows it. `ManagedRuns` ends that run if
  it is still the service's, and the service sends `RUN_FAILED` with its `RunId` and sing-box's message. `handleRevoke`
  takes it back as above, stops the service and publishes the `service` failure, which Flutter shows as its failure
  banner, or a toast when no Flutter is attached. A run that is not committed yet fails its own start instead. Either
  way the observation carries libbox's message as `failureReason`, which the banner shows after "The VPN service
  could not start:" and the app log records.
- Every new request withdraws the VPN consent an older start waits for in the same locked section that mints it, so
  a later start never waits on an earlier dialog and an older request never takes a newer one's wait. A start
  registers its wait only while its request is current.
  The main thread shows nothing for a request already withdrawn, and asks `VpnService.prepare` once: granted, shown,
  or no activity to show it. `VpnConsent` keeps one system dialog at a time, and its answer is only for the request
  that opened it: a request made while it shows waits for it to close and then asks `VpnService.prepare` itself. A
  proxy run asks for no consent.
- `ServiceBroadcastReceiver` uses `goAsync()` and an atomic one-shot completion. Normal completion or a nine-second
  watchdog calls `PendingResult.finish()` exactly once; the watchdog releases Android's broadcast lease and does not
  cancel or redefine the underlying lifecycle intent.

## Core Protocol And Event Delivery

The app reaches sing-box only through its Clash API, over HTTP and WebSocket at the controller and secret the config
pipeline injected (`SingBoxClashApi`). `CoreApi` returns the decoded result or throws a `CoreMethodException`
(`lib/core/api/errors.dart`); a Clash API answer other than 2xx is mapped to the app's error, a Core out of reach is
`core_unavailable`, and `isUnansweredCoreError` tells a Core that never answered from one that refused.

Streams replace polling where sing-box offers them, and `CoreManager` opens them when the Core is connected:

- `traffic`, `connections`, `logs` and `memory` are Clash API WebSocket feeds. sing-box writes every open connection
  with its counters at each tick of the `connections` socket (`experimental/clashapi/connections.go`), so `CoreManager`
  opens one `watchConnections` at sing-box's own interval of a second: it sends the whole set as each run starts and
  then what changed, counters included; a stop empties the set. `ConnectionBook` folds it into the open set.
  `SingBoxClashApi.watch` decodes a message of `clashOffloadChars` or more off the UI isolate, keeping the order.
- A log watch carries what is at the level asked for or more severe, whatever the config's `log.level`
  (`getLogs` in `experimental/clashapi/server.go`; the clash API makes every entry observable), and nothing while
  sing-box is stopped. `CoreManager` asks for the logs page's level and opens the watch again when it changes. Its
  lines carry no time, so the app stamps them as they arrive; `CoreManager` therefore closes the watch while the app is
  out of sight and opens it on return, since a paused watch would list everything sent meanwhile as arriving then. A
  line is only listed, an error too: as in SFA, an error banner is for a run that fails to start or a service that
  fails, never for one connection's error. On Android the CommandClient's warnings and errors reach the app log as
  `sing-box:` lines whether or not the app is in sight. The desktop does the same with the stderr of a sing-box it
  runs unelevated: `singBoxLineLevel` reads each line's level and only warnings, errors and lines with no level reach
  the app log, at their own level. While either holds (`SingBoxCoreApi.hostLogsIssues`) the log watch leaves those
  levels out, so each line is listed once; a run the Helper elevates has no stderr here and the watch keeps them.
- The proxy listing is `GET /proxies`, read on listening, after a pick, a delay test or an attach, and every
  `proxyPollInterval`, and sent only when it differs; while sing-box is stopped it lists the staged config's groups
  without delays, and empty with none staged. `ProxyBook` folds it into
  what `ProxiesAction` shows.
- A delay test is the Clash API's delay endpoint; sing-box reads `timeout` as int16, which caps a single test.
- `closeConnections` with no ids closes all, which also resets sing-box's network as its Clash API does;
  `clearDnsCache` is the Clash API's DNS flush endpoint.

Keep arguments, results and event data as structured JSON values rather than pre-encoded JSON strings.

Android and desktop listener dispatch isolate listener exceptions so one faulty observer does not prevent the remaining
events/listeners from running.

## User-Facing Core And Delay Feedback

`LiveStatusButton` in `lib/views/dashboard/widgets/live_status.dart` is the dashboard's one status surface, shown
outside edit mode. It wears the most important live status (the Core's phase, services that did not start, an app
update, config warnings, a tailnet; `liveStatusSources` in `live_status.dart` lists them) and
opens the deck of them in `live_status_deck.dart`. The deck takes an alert's scrim and motion through
`AlertMotionRouteMixin.scaleOrigin`; its front card sits where a phone's alert sits, or under the bar at the right edge
on a desktop, and a card with a list opens it in place while the rest of the deck steps away. A Core in its own process
(`separateCoreProvider`) adds its starting and running phases; an in-app Core only ever shows having stopped:

- `coreStatusProvider` remains authoritative. `heldCoreStatusProvider` (`HeldCoreStatus` in
  `lib/providers/state/system.dart`) wraps it in a shared display-only hold so a fast `connecting -> connected` transition
  still shows at least `HeldCoreStatus.minimumStart` (1,500 milliseconds) of progress on both the button and an open deck
  instead of flashing.
- The hold arms only after an observed transition to `connecting`; watching while already connecting does not invent a
  new delay. A real `disconnected` transition cancels the hold immediately so failure is never hidden, while a
  long-running connecting state remains visible after the timer expires.
- A tap always opens the deck. The Core's card restarts a stopped Core at once and asks before force restarting a
  running one, delegating both to `CoreAction`; a starting Core's card has no action. The widgets never start Core
  directly.

Proxy delay testing follows the same failure-safe UI rule. `ProxiesAction._runDelayTests` marks its keys in
`pendingDelayTestsProvider` and releases each as its call settles, and a test the Core does not answer leaves the last
measurement in place; the delay-test bullets under Core API Safety in `.agents/rules.md` give the reasons. A key stays
`queued` until the window actually runs it, so node cards animate a loader for at most `maxConcurrentDelayTests` nodes
(more only for single nodes tapped meanwhile) and show a static glyph for the rest; a loader on every queued node made
fast scrolling drop frames. Results and phases reach the providers as they arrive and the framework folds what lands
within a frame into one rebuild; only `trayDelaysProvider`, which walks every listed proxy and rebuilds the native menu,
takes them once per `renderThrottleDuration`. A group's delay
test button, the tab page's action and the list page's group header alike, spins while `delayTestingGroupsProvider`
holds the group; `delayTestPageGroup` marks it, ignores a second request for the same group, and clears it in `finally`,
so an RPC failure cannot leave the button spinning and remounting a header does not lose the state.

The deck ranks its statuses in the order of `liveStatusSources`: a stopped or starting Core, services that did not
start, an app update, config warnings, a tailnet, then a running Core. The bar
button wears the first one's glyph and, with more than one, the total count. An action that needs confirming, such as a
force restart, does not open an alert over the deck: its card swaps its foot in place, with a cross-fade, for the
question and a Cancel and confirm pair of equal width, at the same size.

The dashboard's probe cards, `ServiceStatusCard` and the status card's `ExitStatusContent`, hold nothing back
themselves: a card shows its cache entry as it is. What keeps one from flashing a failure through a start and taking
it back is in the cache (Route Consistency): no probe leaves on the tap, since `proxied` turns with the Core's epoch
once the listeners are up, and a failure that came back before its deadline stays checking until a second attempt
agrees.

The status card, `StatusCard`, takes two settings that combine freely. `AppSettingProps.statusCardStyle` is how it
looks: its backdrop and start button. `statusCardExitAddress` is what it says: `ExitStatusContent` with the exit
address, or `RunTimeStatusContent` with the run time over the profile and the outbound mode. The second is for a user
who wants no exit address looked up: it never reads `outboundIpProbeProvider`, so nothing it shows may come to depend
on a probe, and the previews in the settings sheet draw `ExitStatusPreview` for the same reason. Both contents lay out
by `statusMetricsOf` and stand equally tall. The card holds the start button and is never removed, so in the
dashboard's edit mode it wears `StatusSettingsBadge` where another card wears its remove badge.

An edit badge hangs `DashboardEditBadge.overhang` past its card's corner, and a tap outside a render box reaches
nothing. So each box in `DashboardFlow` is `DashboardEditBadge.room` larger than its card, editing or not, which keeps
the cards from moving as an edit begins; the gap between boxes and the page's padding are that much smaller.

## Route Consistency

A probe result on the dashboard — the exit IP, a node's exit IP, a service check — either describes the route in
force or is being asked again. The mechanism has three parts.

- The Core API is the source of truth for the route: `CoreApi.watchRoute` carries an epoch, a reset no answer
  outlives (a config apply, a start or a stop, a network change), and a route version, a move that may send a host to
  another exit (a pick changing, a mode switch), each with `running`, whether the Core was up as of the last reset.
  Every probe answer carries the counters it started under. sing-box's Clash API reports no such counters, so
  `SingBoxCoreApi.watchRoute` keeps its own: attach and detach move the epoch; a pick, a mode switch, a config apply,
  or a selector or urltest group moving on its own (`GET /proxies` read every `proxyPollInterval`) moves the version.
  The probe cache's settle and throttle debounce those moves.
- `routeTrackerProvider` in `lib/providers/route_state.dart` merges that with the host's side: a host epoch that a
  connectivity event moves, and `synced`, which is false until `route.watch` has returned a snapshot and again after
  a Core disconnect. `proxied`, which decides whether the routed target is asked through the rules or pinned to
  `DIRECT`, follows the Core's `running`. Android can accept a start intent before the VPN exists.
  Probes sent at that point can leave ahead of the route they describe. Only safe mode, which never starts the listeners, follows the run the app shows. Nothing is fresh while
  unsynced, so a cache never judges
  answers against counters it made up. The tracker subscribes when the first target is watched and releases the Core
  when the last one goes; an answer newer than the state means an event was evicted, and the cache asks for a resync.
  It also releases the Core while the app is hidden and reads it again on return, keeping `synced`: the Core and its
  counters are the same ones, so the fresh snapshot invalidates only what moved. On Android the Core drops the watch
  itself when the event listener is cleared, because an engine that goes away never releases the watch.
- `RoutedProbe` in `lib/providers/routed_probe.dart` is the one cache both `OutboundIpProbe` and `ServiceStatus` mix
  in. A widget `watch`es the target it shows and `unwatch`es on the way out; only watched targets are probed, one
  request in flight per target. An answer is stamped with the Core's counters and the host state at launch. A reset (`RouteState.hasMovedSince`: the Core epoch, the host epoch or `proxied`) invalidates everything:
  every watched target, whatever it holds or waits for, shows as checking at once and is asked again after
  `probeMoveSettleDuration`, overtaking a probe still out and the throttle, since resets
  come in bursts: a network switch reports more than once, and a launch applies the config and starts the
  listeners back to back. A new route version may have moved any exit, so every watched answer made under an
  earlier one shows as checking and is asked again, and an answer that lands under another version than the state
  is not shown but asked again. These asks wait out the same `probeMoveSettleDuration`, a fixed window the first
  change opens and later ones join, so a burst of moves is asked once at the version it ends on. An ask
  that is not the user's or a reset's waits out `probeThrottleDuration` since the target's last probe, so a config
  load whose providers, rule sets and url-test picks land over a few seconds costs a target one probe per
  throttle. A `refresh` waits for neither, and an unwatched entry is dropped by a new route version. A target
  waits under one reason at a time (`_Ask`, lowest first), and a waiting one gives way only to a higher: a move
  takes over what a resume or a watcher asked and makes it settle, a reset takes over a move, and neither takes
  the user's switch or `refresh` off the target, so a refresh asked before the first snapshot still runs at once
  and for a target since unwatched. A proxy the
  user switched is
  no churn either: `ProxiesAction.changeProxy` marks it (`RouteTracker.markPicked`) after the connection reset that
  follows, which closes the routed probes too, and the cache then ends the wait for the route to settle, asks again at once for
  every watched target with no answer on show (a probe still out, which may hang on the node just left, or a
  failure), and lets one probe per target past the throttle. Nothing launches
  while the app is hidden: what falls due waits for it to be shown.
  A failure is a verdict only when the route held still for it. One that came back before its deadline — a refused
  or closed connection, a failed lookup, a Core that gave no answer — may be the route still settling or a
  connection something else closed (`closeConnections` after a proxy switch closes the routed probes too), so a watched
  target stays checking and is asked once more after `probeConfirmDelay`, an ask the throttle does not hold back
  and no watcher's or resume's ask replaces; it shows as failed when the
  second attempt agrees under the same route version, and a failure that spent its whole deadline (`ProbeAnswer.timedOut`) shows at once.
  A watched service can recover on the same route. After a failure is displayed, the first automatic recheck
  runs one minute later. Continued failures wait two minutes, then five minutes after each result. The previous
  status stays visible during these checks. Hiding or locking the app cancels service retry timers, and a result
  arriving while hidden starts none. Showing the app rearms watched failures. On resume, `markResumed` can ask
  sooner, once the normal five-second `probeThrottleDuration` since the last check expires. Success, route invalidation
  and releasing the last watcher clear the backoff. Outbound IP failures keep their existing event-driven retries.
  A reset or a new route version makes the next early failure one to confirm again. `refresh` is the user's own request and
  runs for unwatched targets too: the service sheet reads the cache and never watches its rows, because one service
  check is one to four full HTTPS fetches where a delay test is a single empty request.

`ipQuality(ip)` in `lib/providers/ip_quality.dart` is keyed by the outbound IP found, so a route change reaches it as
a new IP and an unchanged IP reuses the result. A lookup asks every source that reports VPN, proxy and Tor and waits
for all of them, so an address scores the same whichever answers first; the other sources are asked only while the
type is still unknown, and cannot give a score unless they report those three. The score (`IpQualityExt` in
`lib/models/ip_quality.dart`) is the app's own: 100, less points for the address type and each flag, VPN and proxy in
proportion to the sources reporting them, Tor and abuse in full for any one. No third-party score is read:
Scamalytics' terms forbid scraping its pages, and its API quota cannot serve every install from one key. A success is
saved to the `IpQualities` table and answers for that IP, across restarts, until `ipQualityMaxAge` (three days) has
passed; a shown result is asked again when it expires, and invalidating the provider (the sheet's check again) skips
the saved record. A record an older build saved fails to decode and is asked again. A failure is not saved, and
Riverpod's automatic retry is off because a retry after an HTTP 429 spends the same per-outbound-IP quota again.

## UI Layer

The UI comes in two layers, plus the app's own widgets:

- `prism_ui`, a path dependency on the submodule `plugins/prism_ui` (repository `chen08209/prism_ui`), is the UI library; `prism_ui/lib/` paths in these docs are in that submodule: the components and design tokens that know nothing of MewBox. Shapes,
  surfaces, motion, colors, the scaffold's layout (`PrismScaffold`, `ScaffoldBar`, `AppBar`), sheets, popups, list rows and groups, buttons, glass, and the glyph engine with the few
  glyphs the components draw themselves (`Glyphs`). It ships no app assets and names nothing from the app; its own
  shader goes with it as `packages/prism_ui/shaders/liquid_glass.frag`. A change to it lands and publishes there
  first, then this app moves its version constraint. Its `pubspec.yaml`
  is the boundary: it cannot import `package:mew_box`, Riverpod, or
  anything else it does not declare.
- `lib/ui/` is what MewBox adds on top: the app's glyphs (`AppGlyphs`), the fonts it bundles (`FontFamily`,
  `toJetBrainsMono`), the illustrations of its empty pages (`NullStatusIllustration`), the delay colors,
  `ProfileIdProvider`, and the page chrome built on the package's slots: `Scaffold` in `ui/scaffold/` (search, sort
  mode, keywords, action folding, form sheet foot) and `ListItem` (rows that open a page, menu or dialog). Its barrel `ui/ui.dart` re-exports `prism_ui`, and `ui/icons/icons.dart` re-exports the
  package's icons, so app code imports one barrel for both layers.
- Code ported from other packages keeps only what the app uses, under its upstream license header:
  `prism_ui/lib/hct/` (material_color_utilities, the three scheme variants at standard contrast),
  `lib/shapes/` (material_new_shapes) and `lib/sliver_list/` (super_sliver_list) in the package, and the QR encoder
  `lib/ui/qr_matrix.dart` in the app. What belongs to the app's own content stays out of the package: QR codes
  and the emoji pattern live in `lib/ui/`, and `PrismApp.emojiFont` hands the pattern down. The package has no native code: the app reads the
  system's colors through `plugins/dynamic_color` and hands them down as seeds.
- `lib/widgets/` holds the components built from them that read a provider or a model: settings rows, subscription
  and profile pieces. `widgets/widgets.dart` re-exports `ui/ui.dart`.

A component that decides what a page does rather than how it lays out belongs in `lib/ui/`, on the slots the package
exposes: `PrismScaffold` takes a bar, header, foot and foot actions and knows nothing of what fills them.

Where the package needs something only the app knows, it takes it from above instead of naming it: `EmojiFont`
gives `EmojiText` the emoji font, which the app passes `PrismApp` as the bundled Twemoji, and `NullStatus` draws any
`Illustration`, which `NullStatusIllustration` implements.

`test/lint/ui_layering_test.dart` walks the imports of every file under `lib/ui`. Nothing they reach may leave
`lib/ui` and `prism_ui`, except `lib/common` files whose own imports stay out of the app, never the `common.dart`
barrel, and none may import Riverpod. A component that needs app state reads what the app provides above its
navigator:

- `ViewScope` (`prism_ui/lib/view_scope.dart`): the window size, whether the layout is mobile, and the window controls
  over a page. `AppViewScope` in `lib/manager/theme_manager.dart` fills it from `viewSizeProvider`,
  `isMobileViewProvider` and `versionProvider`. It is an `InheritedModel`, so a reader of one value does not rebuild
  when another changes; `context.isMobileView` reads it without listening.
- `MeasureScope` (`prism_ui/lib/measure.dart`): the `Measure` `PrismApp` builds at the app text scale, which
  `ThemeManager` also assigns to `globalState.measure`.
- The `MediaQuery` text scaler that `PrismApp` sets from its `textScale`: the app text scale behind `.ap(context)`, `.mAp(context)` and
  the `...Of(context)` paddings in `prism_ui/lib/metrics.dart`. Reading it there makes a widget sized by them rebuild when the
  scale changes; a global copy or a top-level final would keep the scale it was first read at.
- `UiLocalizations` (`prism_ui/lib/l10n.dart`): the strings the components show themselves. `AppUiLocalizations.delegate`
  in `lib/common/app_localizations.dart` serves them from the ARB strings; a new one needs a getter on both.

A test that builds its own app registers `appLocalizationsDelegate` and `AppUiLocalizations.delegate` and returns `wrapAppScopes` from
`test/helpers/test_app.dart` in its builder, as `TestApp` does.

## Icons

`prism_ui/lib/icons/` holds the glyph engine and `lib/ui/icons/` the app's glyphs; between them they hold
every icon the app shows. Nothing in `lib/` uses the Material icon font, and
`test/lint/material_icons_test.dart` fails on any `Icons.*` or `AnimatedIcons.*`, so every icon shares one stroke and
can animate its shape.
A `Glyph` is a list of shapes on a 24-unit grid, stroked at `Glyph.strokeWidth` with round caps and joins and
superellipse corners; a curve the primitive shapes cannot draw is a `GlyphPath`, SVG path data traced along the
stroke's center. Each shape has a role that decides its filled form, the way SF Symbols and Fluent pair an
outlined icon with its filled variant:

- `body` fills;
- `detail` is cut out of the fill, and a `solid` detail such as a dot is cut as an area;
- `line` stays a stroke, for parts that belong to no body, like a handle or a link between nodes; it thickens from
  `Glyph.strokeWidth` toward 2.2 as the glyph fills, so a glyph of lines alone still carries weight in a filled button.
  A `solid` line, such as the dots of `AppGlyphs.more`, scales by the same ratio.

`GlyphPainter` paints any point between the two forms. Each body fills inward from its outline, reaching half its
shorter side, which no point of the body lies beyond, as `fill` reaches 1. Details thin away over the first half and
return as cutouts over the second, so a detail is never a stroke and a cutout at once. The glyph is painted opaque into
one layer that carries the color's alpha: a translucent color, such as a disabled one, then stays even where strokes
cross the fill, and a cutout clears only the glyph's own pixels. `GlyphIcon` shows a glyph at a fixed `fill`, taking
its size, color, and fill from `IconTheme` unless it is given its own, as `Icon` does, and mirroring it in right-to-left
text when `Glyph.matchTextDirection` is set.
`AnimatedGlyph` drives a `GlyphIcon` from its `filled` flag and pops briefly when it fills. A glyph whose shape follows
some other state, like the sidebar toggle that tracks the pane's width, is a builder such as
`Glyphs.sidebar(progress)`. A glyph a `prism_ui` component draws goes in `Glyphs`, which `AppGlyphs` forwards under
the same name; any other glyph goes in `AppGlyphs`. Either way it goes in the list `test/icons/glyph_painter_test.dart` runs
through its checks; it is named for what it means in the app, one glyph per meaning, with SF Symbols and Fluent as the
reference for the metaphor. Tests find one with `find.byGlyph` from `test/helpers/glyph_finders.dart`.

Icons are outlined by default and filled inside a filled button: `IconButton.filled` and
`FilledButton.icon` draw their glyph with `fill: 1`, because an outline on a tinted container reads weaker than
the container it sits in. A glyph with no body only thickens its lines and still takes
`fill: 1`, so the rule holds if the glyph later gains one. `test/lint/filled_button_glyphs_test.dart` checks every
`GlyphIcon` written inside such a button; an icon that reaches the button from elsewhere, as through a helper that picks
the button variant, gets its fill by hand or from `IconThemeData.fill`. Everywhere else fill marks state only: the
selected destination, a pinned window, a lit torch. The phone's floating navigation bar is the one exception: like an iOS
tab bar it fills every destination and marks the selected one by colour alone.

The theme's "filled prefix icons" switch (`ThemeProps.filledPrefixIcons`, off by default, read only by Flutter so it
takes no path and applies live) puts the row prefix glyphs on colored plates: `AppViewScope` gives `ListLeadingStyle`
the table `glyphToneOf` when it is on, and `ListRow` does the swap. Keep the glyph-to-function mapping in
`lib/ui/icons/glyph_tones.dart`, with connections and routing as the fallback. `seededColorScheme` builds the
four plate and ink pairs once per scheme. `GlyphBadge` reads the pair for its group. See Filled prefix icons in
`surfaces.md` for the section rules. Rows with an existing badge or well keep it.

Framework widgets that draw their own icon take it from the theme: a `DropdownMenu` is given its chevrons. The bar's
back and close buttons are the scaffold's own, with `Glyphs.backFor` picking the platform's back glyph. A framework widget added later that paints a Material icon needs the same treatment.

Empty states draw no image assets either. `NullStatus` in `prism_ui/lib/null_status.dart` shows the glyph of
its `Illustration` (for the app's pages, a `NullStatusIllustration` in `lib/ui/null_status_illustration.dart`) filled
on a shape and among accent marks, each picked at random when it mounts: a circle, a scallop (`cookie9Sided`,
`cookie12Sided`) or a rounded square, as a freer shape cuts in too close to the glyph, and one of
eight arrangements of marks. It enters with one of three choreographies, also picked at random: the shape spins in,
morphs out of a circle, or springs in while the accents orbit into place. It takes one color, `primary` or `error`:
the shape is that color at 15%, the glyph and strong marks the color itself.

`CaptionIcon` is the one icon that does not follow the glyph grid: the window caption buttons keep the one pixel,
pixel-aligned stroke of Windows' 10-pixel caption glyphs on every platform.

## App Bar Actions

`Scaffold` (`lib/ui/scaffold/`) keeps at most three buttons in sight in its bar, the overflow menu button included. A page hands it
what may fold as data: `primaryAction`, `iconActions`, `menuItems`, and `searchActions` while searching; custom widgets
passed through `actions` never fold. Past three, two buttons stay beside the overflow menu: the search button when
there is one, then foldable actions, primary action first;
everything else goes into one overflow menu, primary action first, and a folded action that is loading shows as a
disabled item. The bar reads as one button group of two beside a single button: the overflow menu button when
something folds, otherwise the last action, so the proxies list shows a search and delay test group beside the menu.
The bar holds `primaryAction` everywhere, a phone's home page above the fixed navigation bar included, and nothing in
the app floats an action button: a secondary action such as selecting every app goes into `menuItems`. Saving or
confirming, in a page, a side sheet or a form, is a check in `confirmationAction`, never among `iconActions`: it ends
the bar and never folds, and only a form sheet moves it to its foot (Forms). Bar buttons are glyphs with tooltips,
select all included. A text button is a filled button in `actions`, and is never a save. Actions on a
multi-selection, such as delete and select all, go into `selectionActions` instead: the bar keeps them in sight as
one button group that takes a single slot beside the search button, so they never fold. A sheet's close button
always leads its bar, whatever actions follow, as SwiftUI places a close in `.cancellationAction`; a pushed page puts
its back button there instead. A report of the page's state, such as the dashboard's config warnings count, goes in
`statusActions`, which stand before every button and never fold, so an action such as edit keeps the bar's end.

The search button opens its field in place, as iOS 27 does on a page above a tab bar, measured in the simulator: the
button's group grows into the field on one spring while what it covers fades out, and the selection and
`searchActions` buttons lead the field. A compact bar, a phone's or a side sheet's, gives the field its whole width,
title and back or close button included, and ends it with a cancel button that clears the query and closes it; a
regular bar keeps its title and opens a 280 dp field at its end, as iPadOS does, which folds back once it is left empty
and loses focus. Closing, the field settles on the button group before it fades, so the group's glyphs come up inside
one pill. A bottom sheet, and a phone page pushed over the one with the tab bar, keep their field docked over their foot
instead, as iOS 27 docks the search of a page with no tab bar under it: in sight at rest, with a cancel button beside
it while the field has focus or a query, under a bar that keeps its own buttons. The buttons beside a field share its
`TextFieldTapRegion`, since a mouse press anywhere else takes the field's focus before the button sees a tap.

Every search field is a `SearchField`: iOS 27's glyph and filled clear button, and a focus ring only where a key or a
remote moved focus. The bar's field, the docked one and the editor's find bar stand with the buttons beside them on one
`GooSurface` (`prism_ui/lib/goo.dart`), which draws its `GooPane`s, pills in rows, as one fill or one pane of glass. A field
swells and stretches under a finger as a button does, and a pressed pane flows into its neighbors in the row, as iOS
merges glass that shares a container; at rest the blend reaches no further than buttons stand apart, so nothing bulges.
The buttons beside a bar's or a sheet's field grow out of its ends as it opens and sink back as it closes. Under a
`GooSurface`, `TonalButtonTheme` puts each icon button on a pane and `TonalButtonGroup` its group on one; every button
beside a search field is a bar button that way, the docked field's cancel in `TonalButtonSize.docked`, as tall as the
field, never a bare Material one. The outline is a path built from the same smooth minimum the glass shader blends with
(`gooGeometry`), so the clip and the bevel agree.

Actions on what the page edits as a whole, such as renaming it or viewing its final config, go into
`titleMenuItems` rather than the bar: the title shows a chevron and opens them, as an iOS document's title menu does.
The menu opens from the title's start edge (`PopupPlacement.overAnchorStart`), since the bar's own menus, which open
from their end edge, would cover the back button there. The title has no glass at rest (`PopupAnchor.bare`), so its
drop of glass stands 12 by 6 dp clear of the text and fades in over 100 ms and out as the return is absorbed.

A bar under a sheet drops its actions and keeps its title and back or close button. `Scaffold` fades the actions
out with the entrance of a sheet laid over its page, or over the sheet it is a page of, so none on the layer below
reads as an action of the sheet on top; `sheetCoverOf` in `prism_ui/lib/sheet_navigator.dart` reads that entrance, which a sheet route hands
down through `SheetCoverRouteMixin`, as `SnapSheetRoute` and `ModalSideSheetRoute` do.

## Liquid Glass

`ThemeProps.liquidGlass` picks a `LiquidGlassMode`, `none` by default, and reaches widgets as `LiquidGlassScope`, on for
`standard` and `ultra` with that `LiquidGlassQuality`, from `PrismApp`'s `liquidGlass`. With it on, `Scaffold`
passes `glass` to the bar's `TonalButtonTheme`,
which puts a `LiquidGlass` pane behind each button through `ButtonStyle.backgroundBuilder` and one behind a
`TonalButtonGroup`; the navigation dock's bar and lifted lens become panes as well, and so do a `GooSurface`, which
holds the bar's search and a docked search,
the cards of a `PopupMenu`, and an `AlertDialog`. The dashboard's buttons, the start button among them, keep their
fills: each pane would add its area to a capture retaken whenever the dashboard redraws, which it does often, and the
start button's morph alone retook one every frame it moved. Each still swells on its own under `ElasticPress`, and a
`DashboardConnectedGroup` paints the button pressed last over the neighbours it swells past. A `Switch`, which
every switch in the app is, is a pane only while held and while its thumb crosses to a value it was not dragged to,
such as one a tap on the switch or on its row set: the thumb lifts out past the solid track and turns into a clear lens
over it, as iOS's does, and lets go 0.2 s after the change, as LiquidGlassKit's replica of the iOS 26 switch does.
`prism_ui/lib/liquid_glass.dart` holds the rest:

- A `LiquidGlassHost` over the app (`prism_ui/lib/liquid_glass_capture.dart`, after g1455's atlas proxy) draws its panes
  without reading the backdrop. As the frame is composited, before its children, it redraws onto one small image what
  each pane under it would read: the layers painted before the pane, within its reach, shrunk as far as a sigma of the
  pane's frost still spans two of the image's pixels, twice where g1455 records its regular finish, and never past
  eight screen pixels to one, the coarsest g1455 measured, with that frost blurred in by the engine. A pane without frost, the dock's lens, keeps the screen's resolution, as g1455 keeps its clear finish.
  A pane with a `haze` takes a second slot in the same image, shrunk and blurred for its far wider `hazeBlur`, and
  mixes the two.
  Each pane paints the shader over its part of that image as an ordinary paint, one read a sample where its frost is
  even. No pane ends the frame's render pass or copies the surface, and the glass never trails the content by a frame.
  A pane outside any host draws only its tint and rim.
- `ultra` draws all of the glass below. `standard` leaves out what costs most for least: a haze becomes the whole frost,
  so the dock takes one shrunken slot in place of a sharp one at the screen's resolution, and its text no longer shows
  faintly through; a lens's rim parts no colors; and the lifted lens's copy goes unwarped, tinted with the light its
  pane would add. The host applies the style changes to every pane it draws, the dock the rest. A popup's drop of glass
  traces its outline (`gooPairOutline`) on 64 rays to 0.15 dp rather than 128 to 0.05, at half the cost and a few pixels
  off along its neck at density 3. On the SwiftShader emulator (1080×2400 at density 420, ms a
  frame over glass off, median of three alternating runs), `ultra` and `standard` add 11.6 and 7.5 scrolling under the
  bar and the dock, 34.5 and 16.5 dragging the lens, 10.1 and 9.0 opening and closing a menu, 20.4 and 16.0 scrolling
  under it, 15.8 and 10.9 under the docked search, 12.1 and 7.5 flipping a switch and 26.5 and 23.4 opening and closing
  an alert. Of the lens's extra 18, the warped copy takes 13, the rim blur's taps 11 and the parted colors 7, which
  overlap; the haze adds 3 to 5 wherever content moves under the dock or the docked search and 8 under the lens. Nothing
  else is worth leaving to `ultra`: the contrast and frost taps, the line and the highlight each cost under a
  millisecond in every scene, and the rim blur and the shadows of the lens, menus and alerts 1 to 3.5 ms for 14 to
  81/255 of change. What `standard` still adds is the shader drawing each pane, about as dear there with one sample as
  with all of it, and a capture of 2.5 to 4.7 ms each frame content moves under a pane; an alert also fades through an
  offscreen layer (6.5 ms).
- A pane over one painted before it in the same root reads a second image, a level up, with the first drawn in as
  glass, unless both stand in one `LiquidGlassGroup`: as iOS's GlassEffectContainer keeps glass from sampling glass,
  the later one there reads what lies under the first, on the same level. Over means within 2.5 sigmas of its frost
  and as far as it bends, where a pane takes under 1% of what it reads, rather than the 3 sigmas and 2 dp its slot
  holds: the bar's buttons stand 8 dp apart, inside the slot of the overflow button, which went up a level and cost a
  second image every frame content moved under the bar. A pane's
  root is the host or its nearest ancestor that draws offscreen: as a backdrop filter would there, it
  sees only that ancestor's content, without the ancestor's own effect, and replaces what it covers. A
  `LiquidGlassFade` is no root: as Core Animation fades a layer, its panes still read what lies behind it and fade with
  the rest. A level keeps its image while what it drew, the same pictures under the same transforms, clips and
  effects, stays the same, so a still screen redraws its glass without a capture and content scrolling under glass
  captures once a frame. Within an image each band of slots that blur alike keeps its pixels the same way, copied
  from the last image rather than drawn and blurred again, and a slot without frost is a band of its own: dragging
  the lens redraws only its copy's slot, not the dock's haze or the buttons' frost. Not on Skia: an image there keeps
  what it was drawn from as long as it lives, so each capture copied from the last would hold every one before it,
  and memory grows by a capture a frame. A pane gives up its capture, picture and shader both, once it lies out of
  the host's reach or leaves the tree, as under a route that covers it, which keeps it alive while it is not drawn: the
  shader holds the image it last sampled. The dark line along the rim darkens the blurred capture there rather than the
  sharp backdrop, a pixel or two wide.
- A capture holds still while what it shows moves by part of one of its pixels. Impeller blurs a sigma over about
  5.7 pixels from a copy shrunk to what the layer covers, so a band clears all of its rect before its slots draw: when
  it covered only its content, a slot growing or shrinking by a pixel as its pane moved, or one cut off by the screen's
  edge, shrank that copy by other than half, and at density 3 the docked search's standard frost jumped by 1.5/255 every
  1.3 dp it moved. Each picture also lands on a whole pixel of the capture, as text rounds each line to one: otherwise a
  list under the glass moving by part of a pixel jumps its lines one at a time while their rows glide, and the frost
  shimmers every frame (up to 3.6/255 at density 2); rounded, it steps once a pixel of the capture, by under 0.7.
- Measured on an Android emulator rendering in software (SwiftShader, 1080×2400 at density 420), as raster-thread time a
  frame counting the captures that FrameTiming's raster span leaves out, median of three runs, each capture against
  none in a run of its own: scrolling Tools takes 43 ms with none, 6 more with a sigma over one pixel of the capture and
  11 over three; scrolling the dashboard 64, 9 and 19; switching to Proxies 34, 15 and 25; opening a menu 42, 9 and 13;
  closing it 41, 1 and 3; dragging the dock's lens 39, 38 and 42. One pixel adds about half what three do while
  content scrolls, and about as much while a page switches, where the capture's size is not what costs, or while the
  lens moves, which both capture at full resolution. Three was measured before a menu's capture was held to eight
  screen pixels to one, and two, which glass uses, has not been timed. Reading the backdrop under each pane
  instead adds 27 to 61 ms to the same frames. A software renderer weighs passes and texture reads unlike a
  phone's GPU, so the figures rank the captures rather than price them. On a Snapdragon 888 phone (Vulkan, 120 Hz) they
  do not carry over: a trial that drew every band of a capture in one blur pass cut an alert's offscreen passes from
  about 14 to 4 yet saved only 0.35 ms of waiting before the frame started, with raster time, dropped frames and GPU
  work unchanged. What costs there is shading the panes: GPU work (busy share times clock) is about 145 on a still
  page without glass and 375 to 404 with an alert open, of which the alert's pane takes about 110 and its shadow 39.
  A still screen draws no frames.
- Rendered under `flutter test --enable-impeller` at density 3, against a capture with a sigma over three pixels, one
  pixel blurs text under the dark dock into blocks that set 16% of its pixels apart side by side (CIEDE2000 above 2),
  and two sets 0.5% apart. Reading a coarse capture through a bicubic filter barely helps: the blocks are in the
  capture.
- Where a pane's frost is uneven, as along a rim that softens, the shader reads what the capture does not hold as the
  engine's Gaussian, in device pixels, on a Vogel disc of 16 taps up to a sigma of 2 pixels, 32 up to 3.5 and 64
  past it, so no taps lie further apart than 64 leave them at the widest; rendered at density 2.625 the lens moves by
  at most 12/255 on a few pixels from 64 taps throughout.
- The shader works a pane's rim out only where it reaches. `liquidGlassInner` gives the rectangle deeper in than the
  bevel and all the rim draws (the highlight and its tail, the line, the parted colors, the shine's bands), where
  every one of those sums comes to nothing; a pixel inside it takes its sample, tint, contrast and glow by the same
  sums and skips the rest, so a frame is what it was, bit for bit. A lens bends to its middle and a shaded end fades
  without end, so they have no such rectangle; goo takes its first pill. On a
  Snapdragon 888 phone a frame with an alert open takes 17 to 23 of about 375 units less GPU work (busy share times
  clock), a still page 3 to 4 of about 200, and the slowest tenth of the frames of an alert's entry finish 0.5 to
  1.7 ms sooner.
- Glass builds no pipelines ahead of use. A warm-up that rendered panes offscreen once the first frame landed was
  dropped: after an install, with no pipeline cache on disk, it compiled on the raster thread just as the app was first
  used, to spare the first menu and lens only a few pipelines.
- A pane is a rounded rectangle, each corner with its own radius, or the pills of a `GooSurface`.
- Without Impeller's shader filters (Skia on the Intel macOS build and under plain `flutter test`) a pane frosts from
  its capture: blur, saturation, brightness, tint, and a rim, with no refraction; the tint is not thickened there, as it
  is where a pane has no capture, since the capture holds the blur. `flutter test --enable-impeller` runs the shader, so
  `toImage` shows the real glass.
- A popup grows out of its anchor on a platter (`AnchoredPopupRoute`). On glass the platter is a `LiquidGlassPane`
  easing from the button's `regular` glass to the thicker `menu` glass, and the menu's cards stand `bare` while it
  shows, opening and returning, so one pane bends the backdrop at a time. The platter takes the `menu` glass's frost
  from the start and, as the cards do, paints with a `hold` over all it may sweep: the host captures that once and
  keeps it while the pane moves inside, its frost neither grows nor falls by a tenth, as a folding sub menu's glass
  does, and the page holds still, so a menu opening and closing each capture twice rather than every frame.
  On the SwiftShader emulator that cut a menu's frames from 17 render passes to 12.4, against 11.1 without glass, but
  saved time only within noise: what glass still adds there, about half again a frame, is the shader over the
  growing platter. Every pane casts its shadow after itself, over its capture rather than in it: a shadow moving with a
  held pane would renew the capture, and a lens, which reads past its edge, drew speckles and pale arcs from its own.
  `GooSurface` alone draws its shadows before its pane: no caller gives it both glass and shadows, and one that did
  would have to move them after it. Once the returning platter is inside its button, the glass eases back to the button's frost so
  the last frame is the button itself; a falling frost would renew the capture each tenth, about a dozen times, so the
  pane holds one taken at the button's frost (`holdFrost`) and the shader frosts past it until the two meet. Skia has
  no shader to frost past a capture and renews it as before. The anchor's snapshot is taken under
  `LiquidGlass.withoutPanes`: offscreen a pane has no backdrop and would come out a flat tint. A menu opened at a point fades out under the layer a `LiquidGlassFade`
  pushes, so its glass keeps reading the page as it goes.
- The edit menu of a touch selection fades under a `LiquidGlassFade`, as a plain `Opacity` would be a root with nothing
  to read until fully opaque, and its color jumped there. It holds over all it will cover under `steadyFrost`, and both
  keep its haze as well, so it captures once as it opens and not at all as it is pressed or closes. The hold reaches
  past all a press may swell the bar to.
- An alert on glass takes the `alert` glass, the `menu` glass frosted wider, under the `AlertDialog`'s surface, which it lays
  out itself. Its route fades it under a
  `LiquidGlassFade`, so the glass keeps its full blur and fades with the text, as UIKit fades an alert and its glass
  on one layer. Its scrim is a `LiquidGlassVeil`, which the host leaves out of the capture of a pane above it where it
  lies evenly over all the slot shows, under no effect or narrower clip, with nothing drawn over it before the pane:
  the shader lays its color over what the samples come to, the same as blurring it in, since an even color blurs to
  itself. The glass holds its capture over all a press may cover (`hold`), and keeps its frost at 16 dp of the screen
  as it grows in from 1.2 times its size and swells under a press (`steadyFrost`), where it would have frosted up to a
  fifth more while the alert is all but clear, so it captures once as it opens, rather than every frame its scrim
  fades and its size moves, and not at all as it is pressed or closes. Its shadow lies over its capture, as every
  pane's does, which leaves its rim's outermost pixels up to 15/255 lighter and the rest within 2/255 of before. On
  the SwiftShader emulator, median of three alternating runs, that took opening and closing an alert from 45.2 to 42.2
  ms a frame and pressing it from 44.4 to 41.4, in either tier within half a millisecond. Its plain buttons and fields
  fill with `glassFillOf`, black or in dark mode white at 13%: iOS 27 shifts them from the glass under them by about
  30/255, darker or lighter, a blend Flutter has no mode for, which 13% meets over the glass an alert shows on a page.
  Its route dims by `alertScrim`, iOS's fifth in light mode and near half in dark mode, not Material's third, so the
  glass reads the backdrop iOS's reads; under Material's a light alert came out grey. Measured against UIKit over the
  same page, the title sits 21 dp down, a message 6 dp under it and a field 16, the buttons 20 under either; plain
  button labels take the medium weight, and a light message takes `onSurfaceVariant` at 85%, as light as iOS's vibrant
  secondary label. UIKit sets a title with no message centred in the body weight, so an alert with fields
  (`hasFields`) does too, with room for a trailing control's width kept on both sides to hold the title on the alert's
  centre. A destructive action takes `ColorScheme.destructive`, iOS's systemRed: Material's `error` read dull in light
  mode and pink at tone 80 on dark glass.
- A press anywhere on an alert swells the whole alert, glass and content, as UIKit swells it, measured at 4 pt on its
  320 width, and a drag past its edges stretches it about 3 pt; the button under the finger does not swell, it fades
  its fill to 40%, or a dark default button's to 50%, while a dark plain button keeps its fill. `ElasticPress` takes
  the swell and the pull in dp and finds the surface through `panelOf`, since the `AlertDialog` inside spans the screen
  around it.
- The `menu` and `alert` glass follow iOS 27's menus and alerts as the simulator showed them over solid, striped and
  split grounds, keeping the scheme's tint: in light mode the glass passes the backdrop at 45%, doubled in saturation
  and a tenth brighter, within 2/255 of iOS; in dark mode iOS keeps each colour's hue and chroma while it compresses
  white to mid grey and lifts black to 32/255, which the shader matches over solid grounds, within 4/255 and 11 at
  worst, by thickening the scheme's highest container over a light backdrop. The dark fit weighs black and dark grey
  most, the grounds a dark page puts behind it. That `contrast` reads the whole pane's backdrop, not each pixel, so
  over half black, half white the white half shows lighter than iOS's. It reads five points, each as four taps a frost
  sigma apart so that a glyph passing under one does not flicker the tint, but once under a haze or a frost of 8 dp
  or more, which blur a glyph past flickering. iOS frosts an alert at a sigma of about 13 dp
  and a menu at 10 to 13, with no sharp share like the dock's.
- The `menu` glass leaves its rim to a `LiquidGlassRim`, which alerts, menu cards and the platter as it lands draw
  around their panes: the line on the canvas outside the pane, and the highlight in the pane's shader, band by band
  and turn by turn as the fallback draws it in nine even-odd rings, within 12/255 of those. It is shaded unlike the
  bars' rim: as iOS 27 draws it around both, measured in the simulator, the dark
  line lies just outside the glass, darkest along the sides, and the highlight is light added to the glass, brightest
  at the middle of the top and bottom, about half as bright where a corner begins, a fifth where it ends and gone
  down the sides, fading over about 5 dp inward; a menu's line is lighter than an alert's. A menu, glass or solid,
  and a glass alert cast iOS 27's shadow (`menuShadows`) as measured over white below, above and beside them: a
  single wide one set 8 dp down, half again as dark in dark mode. Two blurs of different widths read as a band around
  the card.
- The optics bend with a circular bevel whose width and depth shrink to fit a small pane, so the rim shows the content
  squeezed and mirrored. The materials are iOS 27's as codenameone/CodenameOne#5906 fitted them (`pill` for the dock,
  `regular` for buttons): the backdrop passes through as `offset + scale * saturated backdrop`, the tint at
  `1 - scale` carrying the offset; a dark line takes the outermost pixels because UIKit draws it just outside the
  bounds, on the dock as faint all around as iOS draws it along the top and bottom, since the darker sides iOS draws
  read as brackets on a pale page; a highlight lights the top and bottom, fading over 1.3 dp and, as iOS 27's tab bar
  fades it around its rounded ends, with the square of the normal's upward part; the lifted lens keeps a narrower band.
  Buttons (`regular`, `tinted`) take the rim of iOS 27's glass and bar buttons, measured in the simulator: the line
  darkens toward the sides with the cube of the normal's sideways part, from nothing along a dark button's top and
  bottom, and the highlight fades over 1.2 dp with a sixth of it in a tail to 4.5 dp, dims round the ends far faster
  than the tab bar's, and is partly added as light, so it lifts a pale button as iOS does.
  The line and the highlight keep to the superellipse the pane is clipped to, which the shader traces after the
  engine's `round_superellipse_param.cc`: the circles the optics bend by lie up to half a dp outside it where a long
  side runs into its end, and a line on them breaks there. A test holds the traced curve to the engine's path.
  In dark mode the tint is
  the scheme's `surfaceContainerHighest` at iOS's alpha: iOS's mid grey lifts a dark page into a grey haze. The tint
  thickens over content much darker than it, or with a negative `contrast` much lighter.
- A banner (`BannerHost`, `prism_ui/lib/banner.dart`, which `PrismApp` mounts) takes the `banner` glass,
  fitted to iOS 27's notification banner in the simulator: it lets a 10 dp stripe through at about a quarter of the
  contrast it passes a solid ground at, the share the `pill` keeps sharp, so it takes the pill's haze, under a tint with
  no `contrast`, since iOS's banner passes the backdrop's lightness through where the buttons' glass thickens over it.
  Over black and white it fills at 131 and 252 in light mode and 29 and 177 in dark mode, against iOS's 131.5, 252, 31
  and 180; iOS's dark banner lifts mid grey further than a tint can. Its rim is the buttons'. A success, warning or
  error banner tints it with the level's container colour at 80%, as a solid banner fills with that colour: the fill
  alone tells the levels apart.
- The `pill`'s frost, line and shadow follow iOS 27's tab bar at rest, measured in the simulator over solid fills and a
  black and white split: 28% of the backdrop shows sharp and 72% through a blur of 15.6 dp, so a stripe under the bar
  spreads over its neighbours; iOS mixes the two brighter toward white, as if it blurred in linear light, which the
  engine's blur cannot. Dark mode draws no line, as iOS draws none along a dark bar's top and bottom. iOS's glass bars
  cast 1.3% black blurred 3.8 dp and dropped 6.5 dp, shading only below and by 3/255 at most in both modes; the glass
  dock, docked search and foot bar leave it out, as it cost 1 to 4 ms a frame on the SwiftShader emulator, and the
  solid dock keeps its wider shadow. The sharp part needs no blur pass of its own, but it is captured at the screen's
  resolution, which is what the haze costs. Its colors are deliberately not iOS's: iOS's
  bar takes no `contrast`, its selection platter is a color matrix of the bar and its icons are vibrant, where the
  dock keeps the theme's.
- The dock and its lens follow UIKit's tab bar as codenameone/CodenameOne#5906 measured it frame by frame: 86 dp a
  destination, a resting lens 8 dp wider, a lift of 16 dp that magnifies what lies inside the lens by 16%, and springs
  taken from the capture; the lens's stretch and squash are a fit to its deformation tables. The lift stays up until it
  has risen fully and the lens has arrived, so a tap pops it all the way, and `ElasticPress` likewise finishes a tap's
  swell on the bar's press spring before it bounces back. The destinations stand on the lifted lens, as iOS draws
  them, so it bends only the bar; what lies inside it is copied, tinted and magnified, into an offscreen layer where
  a second clear pane warps it toward the rim on its own, as liquid_prism read UIKit's displacement inputs on iOS 27.
  The lens follows what iOS 27 shows of it over ramp and line backdrops in the simulator: it reads outward along its
  normal all around, by nothing at the rim and 4.3 dp a 5.5 dp bevel in, easing off toward its middle, so a band
  rings it with what lies right under its rim, drawn out; red and blue part by up to 6.5 dp along its top and bottom
  and about 3.9 dp around its ends, across the band's outer 7 dp. In dark mode both panes brighten what they show by
  a third, as iOS does, and the lens casts a soft shadow 8 dp down. A press lights the bar through `LiquidGlass.glow`:
  a wash over the whole pane, brightest at the finger, that spreads out as it fades. A `pressed` pane, as a glass
  button's or a `TonalButtonGroup`'s is, hears the pointer on what it wraps and lights from the finger the same way.
- A pointer swells the dock to 40% of a press, as iPadOS lifts a bar under its pointer, and a button under
  `TonalButtonTheme` the same way through `ElasticHover`. No Material state layer goes over those buttons: a hover only
  lifts one and a key's focus only rings it. A `TonalButtonGroup` of several also marks the button under the pointer at
  8%, as the dock marks its destination. A hover neither lights the glass nor flows a pane into its neighbors; only a
  press does, so `ElasticPress.liftOf` reads the press alone.

## Tab Switchers

Two controls switch a page between a few views, and each has one place.

- `SegmentedControl` (`prism_ui/lib/segmented_control.dart`) is iOS 27's UISegmentedControl as measured, at 44 tall
  with 15 pt labels (iOS is 32 and 13; Segmented control in `.agents/ios-measurements.md`), and the theme page's
  switcher: the text scale choice, the palette's pickers, the traffic statistics' day, week and month, the requests
  page's connections, HTTP and DNS, the log level filter on desktop, and the tabs of a record's detail
  (`DetailTabs`, full width on a phone, on desktop `140` a tab at most, narrower in a pane that cannot hold them, where
  a label ellipsizes rather than the control scrolling). A page leaves
  `segmentedControlOverhangY` above and below it for the lens. At rest it is solid, a raised track under a `primary`
  thumb with `onPrimary` labels. A press on the thumb lifts it to a droplet that follows the finger and stretches
  with its speed; letting go chooses the segment under the finger. With Liquid Glass on the lifted droplet is the
  dock's `lens`, its fill fading out as it lifts and the labels in it turning `onSurface`; the track stays a plain
  fill, as iOS's is. It parts no colors, unlike the dock's: over the track's edges that drew blotches at its corners.
  On `ultra` a second pane bends the labels at its rim, through `LensContent` (`prism_ui/lib/lens_content.dart`)
  as the dock's lens bends its destinations, but shallower and without magnifying them, as iOS magnifies nothing
  here. The lens casts its shadow through `LiquidGlass.shadows`, which keeps it outside the pane: drawn as a
  decoration under the clear pane it showed through, a grey smudge 15 levels darker than the track on a light page.
- `ConnectedButton` and `ConnectedButtonGroup` are M3 Expressive's connected buttons and stay on the home page's
  dashboard cards (outbound mode, the live connections feed), where the switch is the card's content and may carry a
  glyph or a count. No other page uses them. Do not add a fourth look.
- The proxies page's group tabs are none of these: a strip of chips that scrolls and offers a menu of every group once
  they overflow is navigation among dozens of groups, not a switch between a few views, so it stays a run of choice
  chips (Chosen segment in `.agents/surfaces.md`).

A held or sliding `SegmentedControl` lens reaches past the control, 6.3 above and below and 11.4 past its ends where
it stands, and more when dragged and flicked: up to 10 above and below when it squashes on stopping, and up to 36
past an end it is dragged to while it stretches (segments up to 120 wide; wider ones stretch further).
`segmentedControlOverhangY` is the first of those, and the theme page's text scale control leaves it between itself
and the card under it: a clipping ancestor cuts the lens and a later sibling paints over it. A glass lens's shadow
reaches further than that, past the palette's 16 too, so the text scale control is painted after its card and the
palette's after its picker, and the shadow falls on them. Across, a page margin is 16 to 20, so a lens dragged to an
end goes up to 20 past the screen's edge on a phone.

The control itself is sized by its constraints alone and is its own repaint boundary, so a lens's frames lay out and
repaint nothing outside it, and a frame of a drag on glass takes one snapshot, for the lens and on `ultra` the pane
that bends its labels: `segmented_control_test.dart` in `prism_ui` pins both, with the labels' boundary left
unpainted.

On a Mi 11 (Snapdragon 888 at 120 Hz, release), before `ultra` bent the labels, which adds a pane and an offscreen
layer to every frame of the lens and has not been timed: pressing, dragging and tapping across a three segment control,
2.8 to 3.0% of the frames on `ultra` glass took the raster thread past 8.3 ms, against 1.9 to 2.0% for the earlier control
with a glass track and 0 or 1 frame in 3150 with glass off; `standard` had none. With the GPU's lowest clock raised to
540 MHz `ultra` had 0 or 1 late frame against the earlier control's 26 or 27, and at the default clock leaving the
shadow out changed nothing, so the late frames are put down to the GPU idling at a low clock between gestures. The
clock itself was not sampled, so that is an inference. It is accepted: nothing holds the clock up, and `ultra` keeps
its look.

## Popup Motion

`AnchoredPopupRoute` follows WWDC25's account of iOS 26 menus: one that grows out of a control keeps the two continuous,
so closing returns it into the control on the same platter, its content blurring out first. Apple documents only the
opening; one opened at a point (a context menu) has no control to return into and shrinks toward the point to
`_dismissScale` as it fades, as iOS context menus do.

The opening follows iOS 27 as traced from a bar button's menu. One spring (`_open`, stiffness 400, damping ratio 0.754)
swells a round platter, the size the return ends at, from the control's center into the card: its height eases from
the card's width to its own and its center dips away from the control, further the further the card's center lies.
The control's glass sinks a quarter of the way in as a droplet a quarter its size, flowing into the platter as goo,
and its glyph fades out under the platter's frost within the first quarter of the spring; iOS traces a copy of the
glyph grown with the platter too, but none shows. The corners stay a capsule until a second spring (`_corners`), 70 ms
later, squares them off with a small undershoot. The content fades in with the spring, blurred by 4 dp of what is
left of it and by a bump iOS lays over the whole menu, 1.9 dp at about 70 ms. The opening ends at 450 ms, with every
spring within a dp of rest, rather than once they settle: a card taking over sooner would ride the last undershoot
back up to full size, and its held capture renews whenever its frost grows, so on every frame of that.

A sub menu is a `PopupMenuCard` laid out once at full size. One spring (`_unfold` in `prism_ui/lib/popup.dart`) moves
its surface and clip from the item that opened it to its bounds, recedes the parent, and reveals the items, so a fold
caught mid-unfold turns back with the speed it had. The parent's item hides under the sub menu's header, which draws
it again, and the sub menu is removed only once it stands on that item. A popup closed with a sub menu open returns
that sub menu alone, as iOS does: the platter starts from its card (`_PopupSurface`) and the levels below drop out,
since bare glass cards would show the parent's rows through the sub menu.

A `PopupAnchor` opens on its button's pointer down, as an iOS menu that is a button's primary action does, and the
press carries on into the menu. `_PopupPressRecognizer` claims the pointer then, so the button's own tap and its
tooltip's long press stand down. In a scroll view, as the settings rows are, it first waits `kPressTimeout`, as iOS
scroll views hold back a touch, so a drag from the button scrolls and a quicker tap opens the popup on its release. The
pointer's moves and release keep reaching the button, so the box hands them on (`_CarriedPress`) and lets go of the
`ElasticPress` around it. The menu follows them only once they leave the slop, since it covers the button and a press
let go where it went down would pick what now lies under it, and drives its own `ElasticPress` with them through
`ElasticPress.maybeOf`. The box tells a disabled button by the `onTap` of its first `InkResponse`, and holds the popup's
`placement`, since it opens before the button's `onPressed` would run.

The menu stands in an `ElasticPress` of its own with `pullPastEdges`: it swells under a press and stretches only toward
a finger that strays past it, so sliding over the items or scrolling leaves it in place. A press on a row belongs to the
menu rather than the row's `InkWell`, which keeps only hover, focus, and keys: `_RowPressRecognizer` highlights the row
under the finger as it slides, hit testing where the menu paints (`ElasticPress.paintBoundsOf`), with a selection click
on each change, and picks the one it is let go on, or none off the rows. It claims the pointer only on release, so a
menu long enough to scroll takes a drag first and drops the press. A press that rests for `_dwellDuration` on an item
with a sub menu opens it, and one that rests on an open sub menu's header folds it back, each with a click as the
highlight moves; the finger then stands on the header or on the item it folded into, and letting go there changes
nothing. A tap that opens or folds a sub menu clicks no more than a tap on any item does, as iOS menus give selection
feedback only to a sliding press.

## Row Actions And Sort Mode

A list row or card carries no trailing more button. Its secondary actions go into a `ContextMenuRegion`, which opens
them on a right click, a touch long press, the menu key or Shift+F10 of a focused row, and, under an enabled
`RemoteFocusAdapter` (Android TV), a select key held past the long-press timeout; a short select there still presses
the row, on key up rather than key down. A tap keeps the row's main action. A row whose tap does something other than
open its page, as a profile card's tap selects the profile, may carry a trailing button to that page, as iOS's detail
button does, built as a `DetailButton`, whose icon box is fixed at the `DisclosureIndicator`'s size so it stays on the column the
indicator and the handle share; a trailing button that repeats the row's own tap is never added. A row whose tap opens a page shows
a `DisclosureIndicator` there instead, as a script does.

A long press can mean only one thing on a row. Where rows have no context menu, as in a plain list editor or the
on-demand SSIDs, the row drags from itself and there is no sort button.
Where they have one, the list reorders only in a sort mode. When the list is the page, `Scaffold` owns the mode as
it owns search and selection, and the page passes `canSort` for the toggle in its bar. Changes apply as they are made,
so nothing confirms them: while the mode is on, the bar shows only its toggle, selected, and the back or close button
fades in place rather than offer the same way out twice, as iOS hides its back button while editing; a system back still
ends the mode. A list that is one section of its page keeps its own
`SortModeScope` around its rows and its toggle in its header and leaves the page bar alone, back button included; its
header keeps adding while it sorts, and a system back ends its mode before it leaves the page. Each row sits in a
`SortableItem`, which reads the scope: while it sorts `DecorationListItem` drops its tap and context menu, anywhere on
the row drags it, and `SortableTrailing` springs a `SortHandle` in from the row's trailing edge while the
trailing it replaces shrinks away. The motion is painted, not built, and the row relayouts only while the two widths
differ, since every row on screen animates at once. A page that only reorders, such as the profiles sort sheet or a
group's members, shows its `SortHandle`s without a mode. A row lifts through `ReorderDragStartListener`, by the pointer
and not the platform, the dashboard's edit mode included: every pointer but a mouse or trackpad waits for a long press,
so a swipe that starts on a row or its handle scrolls; those two need none, with a wheel to scroll and a right click for
the menu, so a vertical drag from a row reorders where it would scroll, and a click or a sideways drag still reaches what the row
holds. `BaseScrollBehavior` lets a mouse drag scroll at the same 1 dp, and the row wins that tie only because its
recognizer is nearer the pointer, so a larger threshold would hand the drag to the scroll view. The dashboard
places its cards itself, in one column or two, so `DashboardFlow` holds recognizers of its own, which follow a drag
both ways and keep this rule but for the wait: a touch lifts a card after the tenth of a second the iOS home screen
waits in its edit mode (Home screen edit mode in `ios-measurements.md`). A handle only marks the row, which carries the listener itself, so a press anywhere on the row lifts it. With focus a
select key lifts a handle's row for the up and down keys to move through the enclosing `SliverReorderableList`'s own
`onReorderItem`, which is how a remote sorts.

## Quick Edit

Quick edit, the compose button that opens what a page edits as text in an `EditorPage`, appears only where that text is
the whole of it: a full list or section, or one isolated item, such as the definition of the proxy group or proxy a form
edits. A page that edits only part of something other settings also write offers none, since its document would show a
fragment and reject what it leaves out.

## Where A Route Opens

On desktop each navigation destination has its own `Navigator` (`_NavigationPage` in `lib/pages/home.dart`). A mobile
destination normally opens everything on the root navigator, `rootNavigatorKey` in `prism_ui/lib/navigator.dart`.
When a desktop window narrows, a destination with a route above its first page keeps its navigator through the last
route's exit transition. That preserves the page's state, including unsaved input. While that destination is shown,
both kinds of bottom bar give way and the page gets the full safe area. A desktop-only destination with an open
stack stays in `homePagesProvider` but gains no mobile bar item. Back goes through the shown navigator's `maybePop`
so the page can still decline it. A search layer on the first page alone does not keep the navigator.

A route takes the navigator of the context it opens from: `BaseNavigator.push`, `showExtend`, `showSheet`, `showFormSheet` and
`showSnapSheet` all do, so a page or sheet opened from a destination stays beside the navigation rail, leaves the rail usable, and
stays in that destination's stack when the user switches away and back. `sheetNavigatorOf` lifts a sheet out of a
paged sheet's own `SheetPagesNavigator`, never past the destination.

The root navigator is only for what belongs to no single destination:

- dialogs, which `dialogs` in `lib/common/dialog.dart` hosts on the root unless it is given a context, and the notifier;
- work that starts with no page behind it: a deep link, the tray, a hotkey, the update check.

Never reach for the root to open a page or sheet from a page, whether through `rootNavigatorKey`,
`globalState.navigatorKey`, `rootNavigator: true` or `useRootNavigator: true`, and never push a page from the context of
something on the root, such as a dialog: the page lands on the root too and covers the rail.

The mistake only shows in the desktop layout, and `TestApp` has nothing but the root navigator. A test that guards
where a route opens hosts the page in a nested `Navigator`, as the desktop form sheet case in
`test/features/nested_form_sheet_test.dart` does.

## Settings Rows

`lib/widgets/config_item.dart` holds the shared settings-row vocabulary: `ConfigToggleItem`, `ConfigOptionsItem`,
`ConfigTextItem`, and `ConfigListEditItem`. Each takes a `selector` (a `ProviderListenable`, normally
`someProvider.select(...)`) and an `onChanged(ref, value)` writer, and watches its own selector so changing one setting
rebuilds one row instead of the whole section. Titles and subtitles are `ConfigLabel` callbacks that receive
`AppLocalizations`, which keeps literal labels such as `IPv6` and localized labels in the same shape.

Build settings screens from these directly, or from a file-local helper that binds one provider once — see `_networkToggle`
in `lib/views/config/network.dart` and `_appSettingToggle` in `lib/views/config/general.dart`. Declare a named
`ConsumerWidget` only when a row is genuinely reused across screens. Rows with bespoke behaviour — a custom dialog, a derived value, or a
second provider write — stay hand-written rather than growing extra parameters on the shared items.

In an inset grouped list (`generateSection`, `generateAnimatedSection`), a row's subtitle shows its value or state,
never what the setting does, and holds one piece of information: two facts are never joined into one subtitle with
`·`. Most groups have no `footer`. A footer, when a group has one, is drawn by `ListFooter` and holds only what the
row cannot say and what changes the outcome, one sentence per setting that names it, such as a platform limit; a
note that depends on a state shows only in that state, and steps to install or do something belong in the dialog
that starts them. A list or map edit page is the exception: its description says what to enter and when it takes
effect. A section header carries its title, set as iOS 27 sets a grouped list's header in `headline` and the
footer's `onSurfaceVariant`, and at most a few actions on the group, as `IconButtonData`: `ListHeader` draws them as
36 dp tonal buttons (`TonalButtonSize.section`), the first two grouped,
centered on the title. A header without actions ends its title 6 dp above the group, as iOS does; actions leave the
title where it stands and grow the header so the buttons keep 6 dp clear of the group. No header gains or loses all its
actions while shown. A group with a selection swaps them for delete and select all, never a text button.
`generateSection` is the only section builder. Pages and sheets lay their groups inside `context.listInsets.page()`,
the width rule of the Inset grouped list section in `.agents/ios-measurements.md`, never a literal margin.
Every section keeps the same space above it, `ListSectionGap`, title or not, with its title standing in that space, and
sections are never spaced where they are placed. A page that opens on a section pads its top with `sectionsTopPadding`
rather than `contentTopPadding`, so that space lands the first title or group where every page, the root tabs
included, starts its content; an `ErrorBanner`, which can open such a page, keeps the same space above it.
`generateGroup` gives the rows alone, for a group under a header its caller lays out, such as an `InfoHeader`.
Such self-drawn sections stand `infoSectionSpacing` apart with their content `infoSectionContentGap` below the header,
never `listSectionGap`. A row's own padding starts at `listInsets.leading` and ends a trailing glyph at
`listInsets.trailing` less what its widget leaves beside the glyph (`Checkbox.edgeInset`, `Switch.edgeInset`,
`IconButton.edgeInsetOf`, `MinIconButtonTheme.edgeInsetOf`, `ListItem.chevronInset`). A grid or card whose height is a
row's takes it from `listRowExtent`, the rule `ListRow` lays out by.

A row that opens a page, `ListItem.open`, ends in `AppGlyphs.chevronForward` unless it passes its own
`trailing`, as iOS settings rows do. A row that opens a dialog in place, `ListItem.input`, has no chevron. A setting
that takes one of a few values is an iOS pop-up row, `ListItem.options` or `ConfigOptionsItem`: it ends in its value and
`AppGlyphs.picker`, and a tap anywhere on it opens a `PopupMenu` out of that value with the current option
checked. Its items are text alone, as an iOS picker's are; glyphs belong to menus of actions. One value is never picked
from a radio dialog or a row of selectable chips; a button that picks one, as the theme's scheme variant does, opens the
same menu through a `PopupAnchor`. A pick from a menu that returns into its control runs only once the popup has
landed, so a setting that rebuilds the app, such as the language, never does so under the returning platter; the
control shows its value with `PopupValueText`, which blurs across to the new value while the control eases to its
width. A menu opened at a point, as a context menu or the editor's is, runs its pick at once. A menu capped by
`maxVisibleItems`, such as the proxy group tabs' more menu with every group in it, builds only the rows in view and
takes its width from its labels measured as `EmojiText` lays them out.

Copy calls a proxy a proxy (`Proxy`, 代理) everywhere except a connection's detail and timeline, the one place it
says node (`proxyNode`, 节点). A key names one concept in
every locale, and a key two contexts share is split into two.

## Forms

A form that edits more than one value opens with `showFormSheet` (`prism_ui/lib/sheet.dart`): a bottom sheet in the mobile
layout, and elsewhere a card `FormSheetRoute` centers over the navigator, as iPad and macOS present a form sheet, moving
as an alert does. An open desktop form keeps its card when the window narrows, even while a new form opens as a
bottom sheet over it. Both give the page `SheetType.bottomSheet` or `SheetType.formSheet`, compact sheets that share
`Scaffold`'s sheet bar, so one page serves both: `FormPage` for a plain form, or the page a `NestedPagedSheet`
pushes. Its values sit in `FormRow`s inside `generateSection` groups, each field a
`FormRowTextField`, bare and set against the end in both, so a focused field's only outline is its row's focus ring.
`RenderEditable` ends a field's text short of its end by the caret's margin, so the field ends its hint as short and
reaches as far into the row's padding: the caret follows the hint or the text, and the text ends where another row's
value does. The
save is the scaffold's `confirmationAction`: last in a bottom sheet's bar, and in a form sheet the filled default beside
Cancel, which takes the close's place, in a row of alert buttons at the first page's foot, as SwiftUI places a
confirmation action on macOS; other actions, such as quick edit, stay in the bar. A row cannot hold an error line, so a
save the form refuses marks the row `invalid` and says why in the `ErrorBanner` above the groups, which follows each
edit from then on. A prompt for one value, such as a URL import, a rename or a password, stays an alert (`AlertDialog`,
`InputDialog`), as on every Apple platform; a key with its value, as `MapEditView` adds, is two values and a form.
An alert raised while focus is in a form sheet opens on the sheet's
navigator, centered on the card rather than on the window: `Dialogs` follows the focused route when it is an
`AlertHostRoute`, which the form sheet and every alert are.

## Keyboard Insets

The soft keyboard moves `MediaQuery.viewInsets` on every frame of its animation, so whatever depends on them rebuilds
and relays out at frame rate for a few hundred milliseconds. `ThemeManager` wraps the whole app in a `LayoutBuilder`,
which runs every one of those rebuilds inside the layout phase; in a profile trace they show up there, not under
`BUILD`.

- A page the user is not typing in holds its bottom inset through `KeyboardInsetHold`
  (`prism_ui/lib/keyboard_inset_hold.dart`). Pages under another route and inactive tabs are still laid out, offstage or
  not, and without it every page the app keeps relaid out, and rebuilt under its `LayoutBuilder`s, with each frame of a
  keyboard raised by a dialog or sheet on top. The home route, each home tab, `CardPageRoute`, `FadePageRoute` and
  the open-container route wrap their page in one; a new page route type does the same.
- A widget high in the tree reads the aspect it needs (`MediaQuery.paddingOf`, `viewInsetsOf`, ...), never
  `MediaQuery.of` or `MediaQuery.removePadding(context: ...)` on its own context, which subscribes it to every inset
  change. Move such a read into a small widget of its own below it, as `_AppMediaQuery` in `ThemeManager`,
  `_BodyPadding` in `lib/pages/home.dart`, `_SidePaddingRemoved` in `AppSidebarContainer`, `_KeyboardViewport` in
  `prism_ui/lib/snap_sheet.dart` and the `SafeArea` around the docked search field in `Scaffold` do.
- A bottom sheet makes room for the keyboard itself: the keyboard raises the sheet's foot (Bottom Sheet Motion), and
  `_WithoutKeyboard` removes the bottom inset from the content's `MediaQuery`, so nothing inside a sheet,
  `Scaffold` included, adds keyboard space. A nested sheet must not carry the keyboard through its pages:
  `NavigatorResizable` learns a page's new size a frame late, and the sheet would trail the keyboard by a frame.
- The keyboard moves a bottom sheet as it is painted. `_RenderSheetViewport` lays the surface out as tall as the view
  whatever the keyboard, and a fit sheet keeps the limit its short content was laid out within while the keyboard
  changes the room above it, until the content reaches either (`releaseLimit`). A keyboard frame then lays out and
  paints nothing inside the sheet unless what it shows changes.

## Rebuild Scopes

A `LayoutBuilder` runs the rebuilds of everything under it inside its own layout, so a widget rebuilding there marks
the builder for layout, and that climbs to the nearest relayout boundary. Flutter marks every render object it lays
out for paint, so the nearest repaint boundary above that path repaints too. Under the home shell's `LayoutBuilder`
that was the whole home route: a spinner turning in a page, or the dock's lens moving, relaid out and repainted the
page on every frame, and the glass over it captured every band again, the bar's included, though nothing under the
bar had changed. `Scaffold` itself lays out without one: its body takes the bar's height from the bar's preferred
size, not from a layout.

So the body and the dock each take their rebuilds in a scope of their own: a `LayoutBuilder` under a repaint boundary
that is also a relayout boundary. `Scaffold`'s `_BodyScope` sizes itself to the most the scaffold allows, which
the scaffold never reads back, and lays the body out under it as before; `NavigationDock` sizes itself as it always
was, full width and its bar's height, and lays its boundary out tight. A rebuild inside either relays out and
repaints only that layer.

Inside `_BodyScope`, `PrismScaffold` gives `header`, `body` and `foot` their own `RepaintBoundary` layers (and
`FloatingHeaderBody` and `FloatingFootBar` isolate their floating chrome from their scrolling `body` the same way).
`FloatingScrollbar` and other scroll-driven paint invalidations inside `body` then stay on `body`'s layer instead of
repainting `header` or `foot` on every scroll frame, while `_BodyScope` still absorbs rebuilds from both `body` and
`foot`. A `LiquidGlass` pane inside `foot` marks `alwaysNeedsAddToScene`, so `LiquidGlassHost` still recaptures the
scrolling backdrop at compositing time with zero repaints of `foot`. `test/widgets/scaffold_repaint_test.dart` and
`plugins/prism_ui/test/widgets/scaffold_repaint_test.dart` pin this.

`ThemeManager`'s view-size `LayoutBuilder` encloses the whole app, so every rebuild outside a nearer scope runs in its
layout, among them each route's transition builder on every frame of a push or pop. It sits between two repaint
boundaries, so such a frame repaints that one builder rather than the app from the root. A bar item lifted into an
overlay (`BarItemPresence`) and a row a push opens from (`OpenContainer`) each keep a boundary of their own as well:
the one animates over the routes, and the other's ink keeps spreading through the push, which would otherwise repaint
the overlay or the whole section with them on every frame. `test/widgets/route_transition_repaint_test.dart` pins this.

## Bottom Sheet Motion

`SnapSheetRoute` follows `UISheetPresentationController` as measured on the iOS 27 simulator (a UIKit probe app driven
by the simulator's touch injection, logging the presented view's presentation layer every frame).

- A sheet rests at 9/16 of the view and drags up to 0.9 (`snapSheetDetents` in `prism_ui/lib/snap_sheet.dart`), or
  fits content shorter than that. A sheet that needs other heights passes `SheetProps(detents: ...)` where it is
  shown, never a fixed `SizedBox` or `ConstrainedBox` inside its content.
- One spring moves a sheet: UIKit's mass 3, stiffness 1000, which runs critically damped (ω ≈ 18.26 rad/s, done in
  about 0.5 s). Presenting, closing, a detent change and a spring back all trace it within a point. A release thrown
  toward its target keeps its velocity and lands with UIKit's slight overshoot, about damping ratio 0.8 at full
  strength; a release away from its target loses its velocity and lands dead.
- A release lands on the detent, or the dismissal, nearest to where `UIScrollView.DecelerationRate.fast` projects it.
  With no velocity a sheet closes once it is let go past half of its shortest detent; a flick of 1000 pt/s 85 pt
  down springs back on iOS, one of 1500 pt/s closes.
- The sheet follows the finger one to one below its shortest detent and stops at its tallest, with no stretch.
- On the content, a drag up grows the sheet first and scrolls the content with what is left, in one gesture. A drag
  down moves the sheet only when it began with the content at its top; one that scrolls the content back to its top
  stops there, as iOS bounces it rather than handing it to the sheet.
- The keyboard raises the sheet's foot: a detent keeps what it shows above the keyboard, as a custom detent does on
  iOS, up to a peek below the top. iOS lifts a medium sheet to its large detent instead, which a phone's keyboard,
  about as tall as the gap between them, makes nearly the same. Since the sheet's height is a function of the inset,
  it moves with the keyboard on every frame and lands back where it was.
- Where the keyboard starts or stops carrying the sheet, that function rounds its corner (`_rounded`), so the sheet's
  speed changes smoothly. With a sharp corner a sheet stood still while the keyboard slid over the blank below short
  content and then jumped, and on the way down halted in mid-flight; the tallest detent hit the peek at the keyboard's
  full speed. Short content instead eases into the rise over half its blank, which can leave the sheet up to an eighth of
  the blank higher than its content needs, and the tallest detent slows into the peek over as much keyboard again as
  it takes to get there, up to `_peakEase`.
- Below its tallest detent a sheet floats as a card, as iOS 27's medium sheet does: it shrinks about its top to leave
  `sheetFloatInset` (8 dp) at each side and at its foot and its foot rounds to 38, in step with how far it is from the
  tallest detent (`_SheetModel.float`); the keyboard lifts it to the full width. Its top corners stay 38 at every
  detent, as iOS 27's measure in pixels, or the display's own where those are tighter. Content that fills the sheet
  lays out taller (`slackFor`) so that, shrunk, it still reaches the card's foot. Flutter measures a whole gesture at
  the scale the sheet had when the finger came down, so the model converts drags at that scale (`fingerDown`) and
  hands the content what is left in its pixels now. A bar item lifted out of a floating sheet lays out at its slot's
  size and paints at the slot's scale. A sheet page's bar items ride the page through a push rather than hold still as
  a full screen push's do (`PagedSheetRoute.computeBarItems`): the sheet resizes with the push, and an item held still
  drifted off its slot.

`_SheetModel` keeps the sheet as an activity, resting at a detent, held at a height or settling toward a detent as an
offset from it, and layout resolves the detents again every frame from the view, the keyboard and the content. A
resting or settling sheet therefore follows a page transition's size or the keyboard without being told, where a
stored height would have to be patched after each change. Below the shortest detent a drag moves the route's own
animation, so the barrier, a sheet stepped back behind this one, and the page bar under it follow the finger, and the
close continues from the release on the presentation spring (`createSimulation`).

The page under a sheet is drawn from a snapshot (`SheetCover.snapshotsPage`, with glass off) while the sheet presents or
leaves and while a drag or a settle moves it between detents, which `_SheetModel._activity` tells it through
`SheetCoverRouteMixin`: the presentation animation is complete during a detent change, and the dashboard behind a
sheet, with about 80 more layers and several `saveLayer`s than an empty page, was drawn live and in full on every frame
of it. It is live again once the sheet rests.

## Page Arrival

A pushed page is built, laid out and painted through every frame of its transition. Impeller has no raster cache, and
every offscreen pass is paid again each frame on a phone GPU. Even so, a page loads what it shows as it mounts: content
held back until the route settles slides in as an empty page and pops in once the motion has stopped, which reads worse
than the frames a load costs. What a transition must not carry is work that repeats on every refresh or every frame.

- Loads start as the widget mounts, never behind `whenRouteSettled`. `CommonTargetIcon` and `PackageIcon` show what is
  already in memory at once and load the rest right away; the editor has Rust open its file as it mounts, so the text
  itself never passes through the UI isolate. An icon still loading leaves a blank slot of its size and shows its
  fallback only once the load ends
  without an image, so a grid of placeholders is never painted only to be replaced. `whenRouteSettled`
  (`prism_ui/lib/navigator.dart`) is left for sequencing navigation, such as opening a page once the sheet above it is gone.
- Three views arrive after the motion. `EditorPage` keeps the document it opened until its route has settled and only
  then mounts CodeForge, sliding in with its spinner until then: the mount lays out, folds and highlights a screen of
  text in one frame, which a phone cannot fit in a transition frame whatever the file's size.
  `AccessView` reads the installed apps only once its route has settled and its bar items have faded in
  (`whenNothingAnimates`, not counting its own spinner), and slides in with that spinner when this run has not read
  them yet: a list of apps landing while its page moves reads as dropped frames. The spinner only repaints its own
  boundary. A list already read shows from the first frame.
- A live feed holds its refreshes while its page moves and replays the latest once it is still, so a list does not
  re-rank, reorder or grow under a transition. `RouteMotionHoldMixin` (`prism_ui/lib/route_motion_hold.dart`) holds them
  while `isRouteMoving`: the page's route or a sheet carrying it is pushed, popped or dragged, a page is pushed over it,
  or a sheet covers it (`sheetCoverOf`), and until what the stop set off, such as the bar items fading in, has finished
  (`whenNothingAnimates`). The connections, requests, logs and DNS pages and the dashboard's live connections table use
  it. A feed's first content is no refresh: `showFirstContent` applies it at once while `ArrivalHold` still holds the
  push, and past `arrivalHoldLimit` keeps it until the route has settled, as `RequestsView` does with its first poll. A
  feed that trims at a cap lists through `RecordFeedList`, whose rows follow their keys and keep their stripes, so a
  refresh builds only what it added. Per-frame work spread over frames pauses the same way: the font family page
  switches one name to its own family per frame and stops while `isRouteMoving`.
- A scroll view of image tiles takes `arrivalCacheExtent` from `ArrivalCacheExtentMixin`: the rows past the viewport
  would otherwise be built in the same frame as the ones on screen, which for a screen of icon cards is most of the
  push. The extent widens at the end of the first frame after the route settles that leaves no ticker running: on a
  phone, the rows built ahead as the route settled overran a frame of the bar items still fading in. The icon grids
  (`IconGridScrollView`) and the access control list do this, and so does `ListEditorPage`, whose rows are heavy
  enough that only its list rebuilds as the extent widens, reusing the rows already built.
- A page whose content waits on what it loads (lists read from the database, file sizes, the installed fonts) shows
  nothing of it until all of it is in, then the finished content in one step: `NullStatusSwitcher.isLoading`. Its push
  never waits for the load: the page slides in with the switcher's `loadingStatus`, a page `ActivityIndicator` unless
  the page passes its `NullStatus` illustration, as the font family sheet does. On a pushed page that stays at least
  `minimumLoadingDuration` (400 ms) once shown, so a load that ends just after it appears never flashes it, and the
  content takes its place once the route has settled and nothing else animates; a home page shows it once loaded. The content comes in under a veil of the surface
  color fading off it rather than through an `Opacity` layer, and a page leaving before then never mounts it. Never a
  skeleton screen of placeholder rows: it has to guess how many rows are coming, fills in piece by piece, and rebuilds
  every row it stood in for. `SkeletonText` is for a single value inside a card that is already on screen, such as the
  dashboard's service status.
- `GlyphPainter` paints a translucent glyph through an offscreen layer. A placeholder repeated in every tile blends its
  color over the surface instead of carrying an alpha.
- `PagedSheetRoute` and `CardPageRoute` share `CardRouteMixin` (`prism_ui/lib/page_transition.dart`), iOS 27's push as
  measured on the simulator, so a page moves alike in a sheet and on its own: a critically damped 0.3 s spring set off
  at nine times its distance a second, the page below sliding back three tenths and dimming. A run of the route's
  controller that starts between frames is read a frame ahead (`DeferredPushRouteMixin`), since its first tick would
  show again what is on screen; the value it starts from stays put, as the route below links its secondary animation
  only while the two still meet. A settle or a release that pops ends once it reaches its bound
  (`ArrivingSimulation`): the controller holds an overshoot there, and a page gone off the screen would otherwise
  keep the routes below from taking taps for another half second. A spring back from a drag runs on the drag's
  follower instead, which lets it overshoot past rest as iOS's does.
- A card page going out of view, covered by a push or popping or dragged away, is drawn from a snapshot taken as it
  sets off, and live again once it rests: Impeller would draw it again in full every frame. A page coming into view,
  pushed or uncovered, stays live, since a snapshot of it would hold what it showed when last covered, such as a press
  ripple its stopped tickers froze, until it rests; for the same reason a press surface drops its sparkles once its
  tickers stop. The snapshot has no `LiquidGlassHost` over it, so each page holds one of its own: it takes the page's
  panes while the snapshot is taken, so that glass in the snapshot is drawn from a capture of the page alone, and
  leaves them to the host above while the page is live, which it finds among its parent layers. A bar item lifted into
  its overlay retakes the snapshot of its route (`retakeSnapshot`). The card moves on whole physical pixels so the
  snapshot draws as sharp as the page, and its shadow is the falloff past its leading edge, a gradient, not a blurred
  card. A pop starts at once and snapshots the page leaving even though, on a phone, that snapshot costs the raster
  thread 6 to 13 ms for the custom profile page (since removed), with or without glass: holding the pop still for one or two frames
  first moved its missed vsyncs a frame later without fewer of them, and drawing the leaving page live dropped more.
  `FadePageRoute` fades in place through a plain 200 ms `FadeTransition`.

## Requests Page View State

- `AppSettingProps.requestsView` holds what the requests page shows and how: the status, the connection order, the
  filter conditions and the values picked from a row. The page lists connections only, so it has no segments. It is read as the page is built and
  written as the user changes it (`views/connection/requests_memory.dart`). The search, the scroll position and the
  selection are not kept.
- A dashboard card opens the page on its own list (`RequestsEntry`): that status, newest first and unfiltered, whatever
  was last picked. Opening writes nothing; a change made there writes only what it changed, the status, the order or the
  filter (conditions and picked values together), so changing the filter on a card's list replaces the remembered
  conditions and picked values.
- The page in the navigation and a sheet over the dashboard each read the setting only as they are built, so where both
  change the same part of a segment, the later change is the one remembered.
- A condition on the text shown for a connection without a rule (global, or no rule) holds
  the translated text, so it matches nothing after a language change. The condition block still shows and removes it.
- Conditions hold host names, app names and paths the user picked or typed, and go into backups with the other settings,
  as rules and bypass domains do.

## State Management

Provider files in `lib/providers/`:

- `app.dart`: runtime/UI state, logs, traffic, delays, loading, navigation.
- `config.dart`: persistent config providers, app settings, theme, VPN, proxy style.
- `state.dart`: derived/computed providers, navigation, proxy, tray, color scheme.
  Like `action.dart`, this is an entry point only: the providers live under
  `lib/providers/state/` and are joined with `part` directives, so importing
  `state.dart` still reaches all of them.
  - `state/proxies.dart`: group and proxy lists, filter/sort, delay, selection.
  - `state/navigation.dart`: navigation items, current page, dashboard, more tools.
  - `state/system.dart`: tray, VPN params, access control, hot keys, shared state.
  - `state/theme.dart`: dynamic color, color scheme, brightness.
  - `state/profile.dart`: profiles, current profile, setup state.
- `action.dart`: business logic notifiers, setup, backup, core lifecycle, proxy selection.
- `core.dart`: `coreHandlerProvider`, the container-scoped handle on `CoreController`.
- `route_state.dart` and `routed_probe.dart`: the route tracker and the probe cache; see Route Consistency above.
- `outbound_ip.dart` and `service_status.dart`: the dashboard probes built on them.
- `database.dart`: Drift database provider wrappers.

### Reaching Singletons

`lib/common/` and `lib/core/` publish process-wide singletons (`coreController`,
`system`, `preferences`, `appPath`, `request`, and others). Code that already has a
`Ref` or a `WidgetRef` reads them through a provider instead, so a test can scope a
fake to one `ProviderContainer` rather than swapping a global and relying on a
tearDown to put it back.

`coreHandlerProvider` is the established case. Every call site under
`lib/providers/`, `lib/manager/` and `lib/views/` goes through it; notifiers and
`ConsumerState` classes that touch Core repeatedly hold it as
`CoreController get _core => ref.read(coreHandlerProvider)`.

Tests override it with `coreHandlerProvider.overrideWithValue(CoreController.scoped(fake))`,
which does not claim the singleton, so each `ProviderContainer` stays isolated and a
leftover global read fails instead of resolving to the same fake.

One deliberate exception: `globalState` owns the `ProviderContainer`, so it cannot
itself live in one. Code without a `Ref` reaches providers through
`globalState.container.read(...)`. The remaining call sites are `lib/core/singbox/platform.dart`,
`GlobalState.addLog`, where `lib/common/print.dart` lands through `logPort`, and the
tray `read` callback in `lib/providers/actions/system.dart` — all singletons or
platform callbacks with no `Ref` in scope.

`lib/models/profile.dart` does not reach Core. `Profile.saveFile` and
`Profile.update` take a `ValidateConfig` callback, and every caller passes
`(path) => _core.validateConfig(path)`, keeping the Core handle lazy so a profile
path that never validates never resolves the controller.

The UI layer must not reach a process-wide singleton directly.
`test/lint/ui_layer_singleton_test.dart` scans `lib/ui`, `lib/views`, `lib/widgets`,
`lib/pages` and `lib/features` for `globalState.container`, the bare `coreController`
global, and direct imports of `lib/plugins/app.dart`, failing the run
on any match. Widgets reach Core through `coreHandlerProvider` / `separateCoreProvider`
(typically `CoreController get _core => ref.read(coreHandlerProvider)`) and Android
app plugin methods through `systemActionProvider`.

`globalState.measure` and `globalState.theme` stay global on purpose. Both are
context-derived caches assigned by `ThemeManager`, and tests already scope them by
assigning in the app builder (see `wrapAppScopes` in `test/helpers/test_app.dart`);
moving them into providers would touch every layout call site without changing
behaviour. `prism_ui` cannot read `globalState`, so it takes the same `Measure` from
`MeasureScope`; see UI Layer.

`globalState` in `lib/state.dart` is a singleton holding ambient app state — the
package info, the measure and theme, the container, and the start/stop flags —
plus `safeRun`/`loadingRun`. Startup orchestration is **not** on it: `init` and
`attach` live in `lib/bootstrap.dart`, above `lib/common`, because they drive the
window, the autostart entry, the tray and the permission prompts. Providers are
generated into `lib/providers/generated/`.

The root navigator key lives in `prism_ui/lib/navigator.dart` as `rootNavigatorKey`;
`globalState.navigatorKey` is a getter onto it. `lib/common/dialog.dart` reaches
the key directly and does not import `lib/state.dart`.

### Platform Layering

`lib/common/common.dart` deliberately does not export `tray.dart`, `window.dart`,
`launch.dart`, or `system_dns.dart`. Two of those modules import
`rust_api/tray.dart` and `rust_api/window.dart`, and `launch.dart` writes the
autostart entry; exporting them would put those packages in the compile graph of
every file that imports the barrel for a string helper. Import the specific module instead.

`test/lint/platform_layering_test.dart` enforces four rules. Three are local: the
barrel never re-exports one of those four modules, nothing under `lib/common`,
`lib/enum` or `lib/models` other than those four imports a desktop platform
package, and `lib/common` never imports the `lib/manager/manager.dart` barrel
(import the single manager needed, not the barrel). The fourth walks the barrel's whole transitive
closure and fails if *any* file in it imports one of those packages. That one is
the real invariant — the local rules only stop the shortest path, and every leak
found so far arrived through a longer one.

The shapes that keep the closure small:

- `System.exit` does not touch `window`; the window half of closing and
  exiting lives in `SystemAction`.
- `System` in `lib/common/system.dart` answers what the platform is and what
  it has. Authorizing the Core, with the Helper install on Windows and Linux,
  is `CorePrivilege` in `lib/core/desktop/privilege.dart`; `main` hands
  `system.init` the Android device query, and `bootGuard` is created in
  `lib/plugins/app.dart`, beside the plugin it reads the last exit from.
- `KeyboardModifier.toHotKeyModifier()` lives in
  `lib/manager/hotkey_manager.dart`, its only consumer, not in `lib/enum/enum.dart`.
- Startup orchestration lives in `lib/bootstrap.dart`, not on `GlobalState`.
  `common/print.dart` and `common/request.dart` do not import `state.dart`:
  a log line lands through `logPort`, which `bootstrap.init` binds to
  `GlobalState.addLog`, and `main` hands `request.attach` the proxy lookup and
  the User-Agent.
- `SystemAction` talks to `WindowPort` and `TrayPort` from
  `lib/common/app_ports.dart` instead of importing `common/window.dart` and
  `common/tray.dart`. `lib/bootstrap.dart` binds `windowPort` and `trayPort` to
  the real implementations; both stay null in tests, where every call through
  them is a no-op. A test that needs the real tray assigns `trayPort` itself, as
  `test/common/tray_menu_test.dart` does.
- `lib/providers/providers.dart` re-exports `action.dart`, so `lib/state.dart`
  imports `providers/app.dart` and `providers/config.dart` directly; the barrel
  would reach the whole action layer.
- A data type in a lower layer never holds the widget that renders it, because
  that drags the whole view tree into the barrel's closure. The route table is
  `lib/views/navigation.dart` implementing `NavigationPort`, which
  `providers/state/navigation.dart` reads through and `bootstrap.init` binds;
  unbound it yields no items, so a test that renders navigation assigns
  `navigationPort` itself, as `test/pages/home_test.dart` does. `DashboardWidget`
  is plain data, since it is persisted in the app settings; the card mapping
  lives in `lib/views/dashboard/widget_registry.dart`.

`test/lint/platform_layering_test.dart` also pins that the barrel's closure
contains no `lib/views` file. Data the provider layer needs from the UI layer
goes through a port in `lib/common/app_ports.dart` rather than an import in the
other direction.

`test/lint/layer_direction_test.dart` reads the imports of `lib/common`,
`lib/enum` and `lib/models`: beyond each other they reach only `lib/ui` and
`lib/l10n`. Code there that needs a layer above moves to that layer, as
`lib/providers/http.dart`, `lib/core/error_message.dart` and
`lib/database/backup.dart` did, or that layer binds a port. The imports that still point up are listed in the test, which
fails on a new one and on a listed one that is gone. Inside `lib/common` a file
imports the files it uses, never the barrel.

### High-Frequency Buffers

`logsProvider`, `dnsQueriesProvider` and `trafficsProvider` hold a `FixedList`
(`lib/common/fixed.dart`), which trades a normal copy-on-write for a shared
buffer tagged with a generation counter. `requestsProvider` holds a
`ConnectionLog` (`lib/models/connection_log.dart`), which shares its entries the
same way: `open`, `close`, `poll` and `updateTraffic` change them in place and
return a wrapper one `revision` ahead, and the rules below hold for it too.

- `append` mutates the buffer in place and returns a new wrapper one generation
  ahead. That is what providers publish, so `updateShouldNotify` still fires.
- `list` returns an immutable copy, cached until the next mutation. It must stay
  eager: an older wrapper shares the buffer, so its contents move on. Anything
  that needs a stable view has to read `list` at the moment it is notified, not
  hold the wrapper and read later.
- Consumers that only need to know *that* the buffer changed watch `revision`,
  not `list` — selecting on the list snapshots and deep-compares the whole
  buffer on every arrival, which is what this design exists to avoid. See
  `lib/views/logs.dart` for the pattern: watch the generation, snapshot inside
  the throttled callback.

`add`/`clear` mutate in place without advancing the generation; use them only on
a buffer you own outright (seeding, resets, tests), never on published state.

### Background Work

A proxy client runs for days with nobody looking at it, so work that only feeds the UI stops when the UI cannot be
seen. There are three levels of gating:

- `appVisibleProvider` is false while the desktop window is hidden or the Android activity is in the background
  (`hidden`, `paused`, `detached`). `AppStateManager` writes it. The one-second run-time and traffic ticker in
  `RunClock` follows it. The macOS menu bar title is the exception: it shows the traffic while the window is
  hidden. `RouteTracker` and `RoutedProbe` follow it too, as described under Route Consistency.
- `ActivePollingMixin` is stricter for per-widget polls such as connections and memory. It polls only while the app is
  `resumed`, its home page is the current one, and no opaque route covers its page: the overlay turns tickers off on a
  covered page once the route over it has finished moving in, and the mixin follows `TickerMode`.
- `_NavigationPage` puts every page except the current one under a disabled `TickerMode`. Home pages are kept alive in
  the `PageView`, and Flutter does not mute tickers on a kept-alive page off screen. A spinner left on one would
  otherwise keep scheduling frames.

A provider's own `ref.listen` delivers nothing while no one listens to that provider. That is the usual state of an
action notifier, which is only ever read. A derived provider it listens to is never recomputed, and even a `ref.read`
of it returns a stale value. So an action that has to follow a signal listens to the keep-alive provider that holds
it, as `RunClock` does with `appVisibleProvider`, not to a provider derived from that.

On Android the Core does not react to the screen or to Doze. Doze's firewall keeps apps without an exemption off the
network before their traffic reaches the TUN, so what still arrives is traffic Doze allows, FCM among it; suspending the
tunnel rejects exactly that and stalls push reconnects until their backoff runs out. The VPN service keeps its own
network as a foreground service (`dumpsys netpolicy` shows its `DOZE` block allowed by `FOREGROUND`), so health checks
keep producing real results: holding them blocks the re-test a `urltest` outbound runs, which is how it leaves a dead
node, and hiding their failures hides the truth. Nothing re-probes on resume either. Should a ROM be
shown to cut the VPN's own network while the screen is off, holding back failures measured then needs only a screen
on/off signal.

## Database

The app uses Drift/SQLite in `lib/database/`. `schemaVersion` in `lib/database/database.dart` is 1 and
the database has no migrations, as the Migrations section of `.agents/rules.md` describes.

Traffic statistics live apart in `usage.sqlite` (`lib/database/usage.dart`, its own `schemaVersion`): backups never
carry it, since it names the apps and domains visited, and clearing app data deletes it. Backups of the system leave
`usage.sqlite` and its files out (`res/xml/backup_rules.xml`, `data_extraction_rules.xml`).

The counts come from sing-box's Clash API on every platform. `SingBoxCoreApi.takeUsage` reads `/connections` and hands
it to `ConnectionUsageMeter` (`lib/core/singbox/usage_meter.dart`), which keeps each open connection's last byte counts
and returns what moved since the last read, summed per quarter-hour slot by app (the connection's process or package,
named by sing-box's `find_process`, which the config injects while the switch is on), registrable domain, host, last
outbound and whether it went direct. sing-box lists open connections only, so bytes a connection moves after the last
read before it closes count nowhere; `usageSampleInterval` (15 s) bounds that. A take not yet acked is given again with
what moved since, under a new id, and `stopUsage` drops the meter, so a recording opened again counts from the
connections open then. The connections go with the run, so `SingBoxBackend._halt` calls `keepUsage` before it
detaches the API: a meter that has taken once reads what moved since (one read at a time, a second at most) and owes
it to the next take, which a stopped sing-box still answers. A stop the service makes itself (notification, tile,
revoke) detaches after sing-box has already gone, so up to one interval is still lost there.

`CoreManager` runs one `Timer.periodic(usageSampleInterval)` while the Core is connected, sing-box runs and the switch
is on, on Android too. The Core stays connected while sing-box is stopped, so the run is read from `coreIdleProvider`,
true while `runTime` is null, which follows the service's own run on Android and the run request on desktop, as SFA
samples only in `Status.Started`; `isStartProvider` is the newest intent on Android and is not used. `UsageAction` also
collects as sing-box starts or connects and on return to the foreground, and once as sing-box stops before the timer is
cancelled; a Core is collected once more before it is restarted or closed. The statistics page collects once
each time it is shown. The switch decides every take, so the stats page, the timer, the foreground, a restart and an
exit never reopen a recording that was stopped. Closing the switch takes its last batch and always sends `usage.stop`.
A close made while disconnected takes none and leaves its stop owed in the queue: the first collection after the
reconnect delivers it before it takes anything, and the connect event sends it at once if the switch is still off. A
collection runs only while the Core is connected, and `takeUsage` answers what is owed, or an empty batch, without
a request while sing-box is stopped. Counts the app has not read yet are lost
when the app process dies, which on Android means sampling stops while the system has the Flutter engine suspended.

`UsageAction` asks the Core on Android as on desktop, so closing the switch drops the meter there too; the Android
service keeps no usage of its own.

`ingest` builds its statements `usageIngestSlice` entries at a time, so a large batch never holds the UI isolate for a
frame. As a new day is first recorded, every day before the last `usageKeepDays` (90) is pruned. Per-app traffic is
shown only by the statistics page's own app ranking and detail views; there is no separate per-app page or clear action.

Tables:

- `Profiles`
- `Scripts`
- `IconRecords` (`icon_records`)
- `IconSets` (`icon_sets`)
- `IpQualities` (`ip_qualities`): a cache of IP quality lookups that backups carry and a restore never reads.

`Profiles.type` is `file` or `url`, fixed when the profile is created; either way the profile's file on disk holds the
sing-box JSON a run reads (see Profile Config Pipeline).

`IconSets` and `IconRecords` only feed the proxy-group icon picker. A set is an icon gallery in the format Quantumult X
and Loon subscribe to, kept whole as one JSON column; a record is an icon the user saved on a group, written on save and
never by merely displaying it. A group stores the icon string itself, a URL or a data URI, never a reference to a set,
so renaming, syncing or deleting a set leaves every group as it was.

Generated Drift output lives in `lib/database/generated/database.g.dart`. After schema changes, run code generation and add or update focused database tests under `test/database/` when converter or migration behavior changes.

### Unreadable Stored Data

Preferences, database rows and backups can hold values this build cannot read: an enum a newer build wrote before a
downgrade, a fork sharing the data directory, a hand edit. Reading them gives up the smallest unit it can and never
fails startup or a whole restore.

- `Config.fromJson` and every `safeFromJson` decoder go through `decodeSalvaging`, which keeps each value the strict
  decoder accepts, descending into maps and lists, and leaves the rest at their defaults; a list or section none of
  whose entries can be read falls back to its default rather than to empty. A field's own `fromJson` throws on what it
  cannot read instead of restoring a default for the whole field, so the salvage around it drops just that entry.
- DAO entity queries read through `TableInfo.readable`, which skips a row it cannot map and leaves it in the table. A
  profile's JSON columns that hold selection state, subscription info or overrides fall back to empty instead, so the
  profile stays listed.
- Code that deletes files or rows by comparing against what a query listed must use raw ids (`ProfilesDao.ids`,
  `ScriptsDao.ids`), or it deletes what a skipped row owns. Startup reorders profiles
  with `Profiles.reorder`, which writes rows but never deletes them.

## Manager Stack

Managers are nested `InheritedWidget`/`StatefulWidget` components built by `buildManagerStack()` in `lib/application.dart`:

```text
AppEnvManager > LocaleManager > ThemeManager
  > [Desktop: WindowManager > TrayManager > HotKeyManager > ProxyManager]
    [Mobile:  AndroidManager]
  > AppStateManager > CoreManager > ConnectivityManager
  > [Desktop: WindowHeaderContainer] [Mobile: VpnManager]
  > app content
```

Each manager in `lib/manager/` handles a specific platform concern. The
platform slots are exclusive: no desktop manager appears on mobile and no mobile
manager appears on desktop.

The order is an ownership contract, not a layout detail. `ConnectivityManager`
sits below `CoreManager` because its `onConnectivityChanged` callback reads
Core-backed state, so Core must already be mounted when it fires. `ThemeManager`
sits above the platform managers so a platform manager can read the theme.

The stack is `PrismApp`'s `builder`. `PrismApp` (`prism_ui/lib/app.dart`)
puts the app-wide layers every component expects above it, each from an argument
the app passes: the theme cross-fade, the text scale and its `MeasureScope`, the
`LiquidGlassHost`, the emoji font and the `BannerHost`, whose banners are glass
and scale their text, so they sit inside both. It hands the builder its navigator
already inside `RemoteFocusAdapter` and the root `Overlay`. `ThemeManager` keeps
what follows providers: the view size and `AppViewScope`, the safe-area clamp and
the Android system bars.

`buildManagerStack()` is a pure function of `isDesktop`, the connectivity
callback, and the app content, so `test/application_test.dart` asserts the whole
order by constructing the stack without mounting it. Changing the nesting means
updating both this diagram and that test.

## Core Controller and Actions

`lib/core/controller.dart` (`CoreController`) is a singleton facade over `CoreBackend`. Public methods delegate to its `CoreApi`, which is always `SingBoxCoreApi` over sing-box's Clash API, and its lifecycle to `SingBoxBackend`. It has an `@visibleForTesting` `CoreController.scoped` constructor for test injection via `coreHandlerProvider`.

Wire types become app models only through the functions of `lib/core/api/mapping.dart` (`ModelApi` and `CoreController`
call them and define none), and app models become wire arguments there too (`configPatchOf`, `coreOptionsArgOf`);
the rest of `lib/core/api` stays free of app models. Android sends the same arguments from `Gson().toJson(sharedState.setupParams)`.

`lib/providers/action.dart` is the public library entry point for action
providers. The Riverpod notifier implementations are split by responsibility
under `lib/providers/actions/` and joined to the entry point with `part`
directives, so consumers continue to import the same public API:

- `CommonAction`: update check and common UI operations.
- `SetupAction`: config setup, TUN management, the run intent and the coalesced Core restart. It hands a run to the
  platform through `_RunDispatch` (`setup_run.dart`): the desktop opens the Core's listeners, Android claims and
  finishes a service command.
- `RunClock`: the run time and the traffic feed while a run shows.
- `CoreGeneralAction`: general settings the Core reports back, taken into the saved ones.
- `BackupAction`: backup/restore orchestration over a per-run temp work directory; the view supplies where an archive
  goes (local save, WebDAV upload) or comes from. The archive format lives in `lib/database/backup.dart`, which stages a
  restore without touching the data directory; files, database rows and settings are applied only after the whole
  archive has been read and validated. A restored profile keeps no override or extension its backup lacks, and an
  override restore keeps no `global_advanced.json` the backup lacks.
- `CoreAction`: core lifecycle, initialization, and status.
- `SystemAction`: system integration, tray, coordinated resource cleanup, terminal Core close, exit, and brightness.
- `StoreAction`: profile storage operations.
- `ThemeAction`: theme state updates.
- `ProxiesAction`: group management and proxy selection.
- `ProfilesAction`: profile CRUD, auto-update, import.
- `UpdatingAction`: stale sweep over `UpdatingKeys`.

`UpdatingKeys` in `lib/providers/app.dart` owns every per-entity updating flag; `isUpdatingProvider(key)` is the
read-only view widgets watch. Callers pair `start(key, scope: ...)` with `stop(key, operation)` using the returned
token, so overlapping operations on one key are reference counted and a late `stop` from a superseded operation
cannot clear a newer one. Keys started with `UpdatingScope.core` depend on the Core to make progress, so
`UpdatingKeys` discards them itself when `coreStatusProvider` leaves `connected` — that is the state's own
invariant, not a policy, and it must stay inside the notifier where no warm-up ordering can miss it.
`UpdatingScope.local` keys (profile updates run entirely in Dart) survive a Core restart. `UpdatingAction` holds
only the policy half: the periodic sweep that discards a key stuck past `updatingStaleTimeout`. Do not move the
timeout back into `UpdatingKeys`, and do not widen the disconnect reset to every scope.

## Safe Mode

`--dart-define=SAFE_MODE=true` builds a MewBox that never changes the host network, so a development build can run
next to an installed one. It is a compile-time constant with two faces: `safeModeBuild` in `lib/common/constant.dart`
for the process-wide handles that exist before the provider container, and `safeModeProvider` in
`lib/providers/app.dart` for everything reached through Riverpod, which is also what tests override. Settings are never
rewritten; each owner reads the flag where it would otherwise act:

- sing-box: `SetupAction` never calls `startEngine` or `stopEngine`, for a run or for an on-demand suspension, so on
  desktop sing-box never runs and nothing a profile declares (a TUN inbound, listeners, DNS) reaches the host, while
  `isStartProvider` and `applyProfile` behave as usual. `SetupAction.requestAdmin` skips authorization.
- System proxy: `systemProxyQueue` in `lib/common/proxy.dart` is `null`, so `ProxyManager` and exit cleanup never
  write the OS setting, not even the stop that would clear what the installed app configured.
- System DNS: with sing-box not running nothing registers a resolver, and `restoreLegacySystemDns` does
  not run. The restore matters because a profile or release build shares the preferences of the installed app (only a
  macOS or Android debug build has its own bundle id) and would restore from its record.
- Login item: the `autoLaunch` handle in `lib/common/launch.dart` is `null`, so neither the boot sync nor the setting
  listener registers the build's executable or removes the installed app's entry, which on Windows is the same
  `MewBox` value in the user's Run key.
- Android: `sharedStateProvider` hands the service `VpnOptions.enable: false` and `systemProxy: false`, so the
  foreground service runs without a `VpnService`.
- Wi-Fi SSID: `ConnectivityManager` never reads the SSID and `LocationPermissions.refresh` neither checks
  nor requests location authorization, so `currentSSIDProvider` stays `null` and the excluded-network suspend never
  trips. rust_api's macOS `wifi` module builds its `CLLocationManager` on the first call, so a build that never
  asks never reaches locationd or wifid.
- Global hotkeys: `HotKeyManager` neither subscribes to hotkey events nor registers the configured shortcuts with the
  OS; the in-window `Shortcuts` (close window, escape) stay.
- URL schemes and launcher shortcuts: `Window.init` skips the Windows registry and Linux desktop-entry registration
  of the `registeredUrlSchemes`, and Android never calls `initShortcuts`.
- Presentation: `AppEnvManager` shows a `SAFE MODE` banner ahead of the channel banner, and `TrayState.safeMode` gives
  the tray the `status_4` bug icon and a suffixed tooltip; the menu and the macOS traffic title are the normal ones.

A new host integration, anything that changes the OS's routes, proxy, DNS, login items, privileges or VPN state, or
that asks the OS for a permission, a global shortcut or a registration, must consult the flag at its owner in the same way and get a test that overrides `safeModeProvider`.

## Build System

`tool/package.dart` is the release build orchestrator (see Packaging below): it writes `env.json` (`APP_ENV`, and
`RELEASE_TAG` for a tagged build), runs `flutter build`, and leaves the Core artifacts to the build hook.

The desktop Core is the official sing-box release, staged by `tool/singbox/fetch.sh <linux|windows|macos> <x64|arm64>`
(`make singbox-fetch` for the host): it downloads the release archive from GitHub, checks it against
`tool/singbox/sing-box-<version>.sha256`, and unpacks it into `.singbox/<target>/` without the license file.
`plugins/setup/hook/build.dart` only constructs `CoreBuilder`, a `package:hooks` `Builder` in
`plugins/setup/setup_hooks/`, the same shape `rust_api` uses. Flutter runs it for every platform build and for
`flutter test`, once per target architecture. `CoreBuilder` turns the hook input into a `BuildRequest` (repository
root, `Target`) and hands it to `buildPlatform`, which publishes the staged files and fails naming the fetch command
when nothing is staged. It lives in `setup_hooks` so `dart test` there can cover it; a test run of `plugins/setup`
itself would execute the hook. Android returns without building: libbox comes from the `:singbox` module (see Android
Core Build).

What the hook protocol forces:

- The hook does not know the build mode: the protocol carries none and `linkingEnabled` only says whether link hooks
  run, so nothing in the hook branches on debug versus release. It cannot tell `flutter test` from a build either; the
  `build_assets: false` user-define in the root `pubspec.yaml` is the one switch (see `.agents/commands.md`), and
  `tool/package.dart` refuses to package while it is set.
- The hook declares the files it read, the staging directory, the *directory* it published and the `current` file:
  `hooks_runner` hashes a file by content and a directory by child names, so the set directory catches a removed
  member, and `current`, which installers read to choose the set, reruns the hook when it is removed or changed.
- The runner discards hook output on success, even under `-v`, so the hook mirrors it into
  `.dart_tool/setup_build_cache/hook.log` (rotated at 512 KB), one `===` header per invocation.

Platform projects copy the artifacts out of `libclash/`; application code must not import `plugins/setup`. The hook
publishes each target's artifacts as one set: a directory under `libclash/<target>/` named by the files' content and
modes, written in full under `.partial/` and renamed into place, then a one-line `current` naming it, renamed over the
old one. The set's `manifest.json` lists its members; CMake's `install(CODE)` (CMake 3.19 or later, for
`string(JSON)`) and Xcode's `Stage Core` read `current` once and copy exactly those members, failing on a missing one.
An interrupted publish therefore leaves the last whole set installed. The rename is `MoveFileExW` with
`MOVEFILE_REPLACE_EXISTING` on Windows, which fails while an install holds `current` open; the hook then fails and the
build is rerun. The hook never changes or removes a published set, since nothing knows when the last install reading
it is done: it reuses a set whose members still have their bytes and permissions, and fails naming the directory to
delete when they do not. Old sets stay until someone deletes `libclash/<target>/` (`.agents/commands.md`).

- macOS: `sing-box` in `Contents/MacOS`, from the set `libclash/macos/current` names. `Release.xcconfig` pins release
  and profile `ARCHS` to the host because flutter_tools otherwise builds a universal binary; the packager overrides it
  with `FLUTTER_XCODE_ARCHS` and sets `FLUTTER_MACOS_ARM64_ONLY=false`, and reads the slice back from the app and the
  Core. The `Stage Core` phase copies the set and fails when none is published or a file lacks a slice for `ARCHS`, so
  a skipped hook cannot stage a stale Core silently.
- Linux and Windows: the set under `libclash/<Flutter target platform>/` (`libclash/windows-arm64/`), which CMake reads
  as `libclash/${FLUTTER_TARGET_PLATFORM}`, so building one architecture never rewrites another's artifacts.

`flutter clean` removes `.dart_tool` but leaves `libclash/` and `.singbox/` alone.

### Packaging

`tool/package.dart` (sources in `tool/src/package/`) replaced the forked `flutter_distributor`. It runs one
`flutter build` per platform, then the native tool of each format: Inno Setup's `ISCC` for the installer, `appdmg`,
`dpkg-deb`, `rpmbuild` and `appimagetool`; the portable zip is written in Dart. `--dry-run` prints every artifact name
and step without building, for any platform.

- Inputs stay per format in `<os>/packaging/<format>/make_config.yaml`; the packager reads only the keys it uses. The
  Linux binary name and window class come from `BINARY_NAME` and `APPLICATION_ID` in `linux/CMakeLists.txt`.
  `windows/packaging/exe/inno_setup.iss` takes `{{NAME}}` placeholders, filled by `innoVariables`, and nothing else.
- Names come from `releaseAssetName` in `lib/common/release_asset.dart`, which the in-app updater also uses:
  `MewBox-<version>-<os>-<arch>[-<form>].<ext>`. The version is the `v*` tag on `HEAD` without its `v` and with `+`
  turned into `.` (GitHub rewrites `+` in asset names), else `<pubspec version>-nightly.<commit date>.<sha7>`. The
  packager refuses a tag that is not `vX.Y.Z` or `vX.Y.Z-pre.N[+M]`, such as an old `-rs.N` one. The form is `setup`
  or `portable` on Windows and absent elsewhere.
- Each run writes `dist/manifest.json` and `MewBox-<version>-SHA256SUMS`. The release job merges the per-platform
  runs with `dart run tool/package.dart merge`, checks the result with `check` (Release File Names in `commands.md`),
  and its release notes, Homebrew cask and F-Droid copy read names from the merged manifest.
- Kept from the fork's patches: package trees normalized to 0755/0644 before `dpkg-deb`, `rpmbuild` and
  `appimagetool` (see Linux Helper below); `dpkg-deb -Zxz`, because the dpkg of UOS and other Debian derivatives
  cannot unpack Ubuntu's default zstd; `StartupWMClass` in every desktop entry; an `AppRun` that passes its arguments
  on and appends to `LD_LIBRARY_PATH`; and an AppImage that leaves `libstdc++`, glibc, the GL stack and the other
  libraries in `appImageSystemLibraries` to the host, since a bundled `libstdc++` older than the host's breaks Mesa.

#### Android Core Build

The Gradle build compiles no core. The `:singbox` module (`android/singbox/build.gradle.kts`) depends on
`io.nekohasekai:libbox` at the version in `android/gradle/libs.versions.toml`, which must match the desktop release in
`tool/singbox/`. CI's `libbox` job builds `libbox.aar` from that official sing-box tag with gomobile
(`.github/actions/build-libbox`) and publishes it into `android/singbox/libs/maven`, and
`android/settings.gradle.kts` includes the module only when that directory exists; the app then compiles
`src/singbox/kotlin`, and otherwise `src/nosingbox/kotlin`, whose plugin reports sing-box as unavailable. The module's
unit tests live in `android/tests/singbox`.

## Local Plugins

- `setup`: build-time harness that publishes the staged sing-box release for desktop, driven by a Dart build hook; no
  runtime Dart API.
- `proxy`: system proxy configuration. On Windows the package installer and uninstaller kill the app, and then run
  `MewBox.exe --clear-stale-proxy`, the installer once the new files are in place; the runner hands it to the plugin
  before any engine starts, and it turns off only a proxy still set to MewBox's `127.0.0.1:<port>` with nothing
  listening on that port. In the app `SystemProxyQueue` sets the system proxy when the Core starts with it on, and
  stops it on a stop or exit only when this run set it, since a stop also clears a proxy, PAC or auto-detect setting
  someone else made. Nothing is stored, so a launch leaves alone the proxy a crashed run left.
- `rust_api`: runtime Flutter Rust Bridge FFI package built through Native Assets. See below.
- `window`: desktop window control for Linux, macOS and Windows. Written for MewBox; replaced the
  `window_manager` fork. See below.
- `code_forge`: the text editor behind `EditorPage`, derived from upstream `code_forge`. See below.

## code_forge Plugin

`CodeForgeController` is the document: text lives in the Rust `RopeBridge`, and the controller's methods are split by
concern into `lib/code_forge/controller/` extensions. `CodeForge` builds `_CodeFieldRenderer`, whose painting, layout,
folding, caret, gutter and pointer code sit in `lib/code_forge/code_area/` part files.

- A document arrives as a `CodeForgeDocument`, which `load` swaps in as a copy of its rope that costs nothing to make.
  `openFile` reads the file, checks it is UTF-8 and turns CRLF into LF on a Rust worker thread; `fromText` encodes a
  string of 128K UTF-16 code units or more in an isolate first. Bytes past 256 KiB go over in pieces through
  `RopeUpload`, since the Dart side copies all a call carries in one go. `EditorPage` drops a document that a later one
  supersedes while it builds.
- A text that long is never held as a Dart string. `isModified` compares the rope with a copy of the one loaded inside
  Rust; `readBytes` and `readText` copy it out off the UI isolate; find searches, and replace-all rewrites, a byte copy
  in an isolate, keeps the matches packed in an `Int32List`, and records replace-all as one `DocumentOperation` that
  swaps whole ropes. `EditorPage` hands its callbacks an `EditorContent` to read the text from for the same reason.
- Rust counts offsets in Unicode scalars and Flutter in UTF-16 code units. Convert at the boundary with
  `text_offsets.dart`; a mixed-up offset only shows up with astral characters such as emoji, so tests use them.
- The renderer learns what changed from `takeChange()`, whose `lines` (first line, lines removed, lines inserted) let it
  follow edits without reading the whole text; a whole-text `text =` assignment marks the change `replaced` and resets
  the renderer instead.
- The input method is handed a window of the document around the caret, at most 4096 characters, and its deltas are
  mapped through that window, so the platform has to hold the current one: a caret move that shifts the window, the
  input method's own included, sends it again. A selection can reach past the window; when the platform removes the
  selection it sees, the controller removes the rest with it, as one undo step. Gboard does that by collapsing the
  selection and deleting what it saw, then composes the typed letter before a newly sent window reaches it: deltas
  made on a window already replaced are not mapped through the new one, and only what they typed is kept. A line
  longer than the window gets one cut by character count, which stays where it is until the caret nears an end of it,
  or every key would replace it. A caret move can put a window of the very same text further along; an edit the
  platform then makes at the caret it had is mapped through the window it still holds.
- A selection the input method collapsed is still the one to replace only while the caret rests at the end it was
  left at; Gboard's spacebar caret gesture collapses to the middle and moves on, which lets it go. The platform's own
  cut (Gboard's text-editing panel) arrives as a lone deletion of the live selection and copies only the window's
  part, so the controller rewrites the clipboard with the whole selection. That panel's select-all and copy still
  reach only the window. Gboard types over a selection in two batches, the removal and then the letter: the second
  joins the undo step of the first, and undoing it gives the selection back.
- A composition is drawn over the document and written into it only when it ends, so whatever reads or rewrites the
  document from outside the input method commits it first: saving, leaving the page, accepting a suggestion, a
  snippet, find's replace, and `UndoRedoController`'s `undo`/`redo` through the `settleInput` callback the controller
  registers. Losing focus and a closing connection commit it too rather than drop it. Typing that ends a composition,
  Enter or a bracket, goes through the typing path so it still indents and pairs. Android ends one with an empty
  delta batch when the keyboard is hidden.
- A caret the input method moves has to set `selection` on the change record like any other move, or the renderer
  neither repaints nor follows it.
- A line's fold comes from the renderer's `_computeFoldRangeForLine` up to 10000 lines and from `compute_all` in
  `rust_api`'s `editor/folds.rs` past that, and the two must find the same ranges; `folding_test.dart` compares them on
  one document. The per-line pass reads the lines below a line in batches that grow as it goes: one call into the
  rope per line spends a frame on a key heading thousands of lines. A folded range, and the folded ranges inside it
  that it folds again when it opens, outlive an edit
  only while the text still gives that range. An edit reports the lines it changed, not where in them, so a fold
  heading a line inside an edit that changes the line count is opened rather than guessed at; `replaceText`, which
  find's replace-all uses on a shorter text, rewrites only the span that differs to keep that to the lines between its
  matches.
- The caret never rests on a line a fold hides: folding over it moves it to the heading line, the keyboard steps over
  the fold, and a caret put there any other way opens it.
- The controller reaches the mounted editor only through the `CodeForgeView` it attaches, which the editor's state
  implements by forwarding to its renderer.
- MewBox supplies the suggestion popup, context menu and scrollbar; the package has no built-in versions of them.
  It also passes the vertical scroll controller, `sheetScrollController`, so the editor in a sheet grows and closes
  the sheet as a list does.
- `Rope` keeps its length and line count between its own `insert` and `delete`, which every edit goes through, so
  `core` is only for Rust calls that read.
- Tests live in `test/plugins/code_forge/` at the repository root and need the `rust_api` library.
- `isMobile` comes from `Platform`, so host tests never reach the touch branches (selection handles, long press,
  magnifier); check those on an Android emulator.
- A touch drag that moves the selection (a handle, the gutter, a long press that moves on) is won by
  `_SelectionDragHold`: the scroll views stand aside for it, and a sheet or route around the editor would take it.

## Desktop Window

`package:rust_api/window.dart` exposes `desktopWindow` (`DesktopWindow`) over rust_api's `window/` module, which replaced
the `window` plugin, itself the successor of the `window_manager` fork. `lib/common/window.dart` and
`lib/manager/window_manager.dart` are the only application callers; tests swap in `FakeDesktopWindow`
(`test/helpers/fake_desktop_window.dart`) through `DesktopWindow.instance`. Coordinates and sizes are logical pixels with
a top-left origin on every platform; Windows converts with `GetDpiForWindow`. Events reach `WindowListener`s as
`WindowEvent`s: `close`, `maximize`, `unmaximize`, `minimize`, `restore`, `geometryChanged`, `enterFullScreen`,
`leaveFullScreen`, `shouldTerminate` (macOS) and `activate` (another launch or a Dock reopen asked for the window;
nothing is shown natively).

- Threading: every `api/window.rs` function is an ordinary asynchronous bridge call that hands its work to the
  platform's main thread and waits for it there: a job posted to the top-level window (a registered `mewbox.window.job`
  message) on Windows, the main dispatch queue on macOS, a GLib idle source on Linux. None is `#[frb(sync)]`, though
  Flutter 3.50 runs the UI isolate on that thread: a resize or a drag runs a nested loop that services engine tasks,
  which must not find Dart in the middle of an FFI call. State lives in a thread-local on the main thread in `Cell`s,
  never borrowed across a platform call, because those calls re-enter the module's own handlers synchronously.
- Finding the window and its messages: Windows' runner loads `rust_api.dll` before the engine (`windows/runner/rust_api.h`)
  and keeps it, so Dart's later load gets the same module. `FlutterWindow::MessageHandler` calls the exported
  `mewbox_window_message` after `HandleTopLevelWindowProc`, where a plugin's top-level delegate ran, rather than
  `SetWindowSubclass`, which would run first and consume the minimize `WM_SIZE` before the runner forwards it to the
  engine. The first message records the top-level `HWND`; `ensureInitialized` finds the `FLUTTERVIEW` child. macOS takes
  the `NSApp` window whose content view controller is a `FlutterViewController` and becomes its delegate; the
  `AppDelegate` posts `MewBoxApplicationShouldTerminate` and `MewBoxApplicationReopen` notifications that the module
  observes. Linux takes the toplevel whose child is the `FlView`, connects GTK signals, and adds an `activate-window`
  action to the `GApplication`, which the runner activates when a relaunch reaches the running instance.
- Messages that need an answer at once (`WM_NCCALCSIZE`, `WM_NCHITTEST`, `WM_GETMINMAXINFO`, `WM_CLOSE`,
  `windowShouldClose:`, `delete-event`) are answered in Rust from state Dart set earlier (`setPreventClose`,
  `setMinimumSize`, the title bar style), never by asking Dart.
- Lifecycle: where the engine's view of the window keeps an unseen window rendering, the module sends a lifecycle
  signal and `DesktopWindow` pushes it on `flutter/lifecycle` through `ServicesBinding.channelBuffers`, as the engine
  would. Linux: Wayland has no minimized state, so a focus loss within 500 ms of `minimize`, seen from a
  `window-state-event` handler connected after the engine's, is reported `hidden`. macOS: after every activation change
  the module reports `hidden` while the window is not visible, and `resumed` or `inactive` once `show` or a
  deminiaturize brings it back, since the occlusion notification may never come. Windows: the runner forwards the
  top-level window's `WM_SHOWWINDOW` and `WM_SIZE` to the engine for the view, which it counts as hidden only once
  sized to zero; the module consumes a minimize's `WM_SIZE` so the view keeps its size.
- Focus: while `Window.shown` is false, `HiddenWindowFocusGuard` excludes focus from the whole app. A focus request
  makes the framework ask the engine to focus its view, and on Windows the engine's `SetFocus` activates the hidden
  window and takes the foreground from the app in front, which drops an exclusive full-screen game out of full screen.
  The guard gives back the focus it took once the window shows: the framework's own restore on resume can arrive
  before the frame that lifts the exclusion and would be refused.
- Each platform keeps one style record (title bar style everywhere, rounded corners on Windows, effect, tint and
  brightness on Windows and macOS) and reapplies it whole from a single `apply` routine, so DWM margins on Windows and
  `isOpaque`/effect views on macOS have one writer. Add a visual setting to that record, never a second code path.
- Position and size changes surface as one `geometryChanged` that each platform coalesces natively (150 ms after the
  last `WM_WINDOWPOSCHANGED`, did-move/did-resize, or configure-event); `WindowManager` only debounces the capture on
  top of it.
- `getDisplays` and `getCursorPosition` replace `screen_retriever`. Coordinates have a top-left origin at the primary
  display, in the units `getBounds` uses. On Windows that is physical pixels over the window's current scale for the
  displays, the cursor and the window alike, so they compare directly; a display's own `scaleFactor` only tells what
  size the window takes once it lands there, which `calcWindowPosition` centers with. A move onto a monitor with
  another DPI lets the runner apply the `WM_DPICHANGED` rect and then puts the top-left back where `setBounds` was
  asked to. `restoredWindowPosition` keeps a saved position only while half of its title bar lies in some display's
  work area. GDK names no primary monitor on Wayland, so the first one stands in.
- Windows: with `TitleBarStyle.hidden`, `WM_NCCALCSIZE` takes the frame insets from `AdjustWindowRectExForDpi` and
  keeps the client rect at the top edge (plus the frame height when maximized, so the taskbar stays uncovered; plus
  one physical pixel on Windows 11, which draws the top border only into a non-client strip; none on Windows 10,
  where DWM draws the whole caption over any strip shorter than one). Windows 10 gets its top border the Windows
  Terminal way instead: while no accent effect is on, the DWM frame is extended over the caption height, the module
  places the Flutter view one physical pixel lower, paints that row black, which DWM treats as alpha 0, and hit-tests
  it as `HTTOP`. The module therefore owns the view placement on `WM_SIZE`. On both versions the top resize band is as
  tall as the sizing frame of the other edges: the module subclasses the `FLUTTERVIEW` child, which answers
  `HTTRANSPARENT` inside the band so the top-level window takes the hit test, except over the caption buttons, whose
  width `WindowHeaderBar` reports through `setCaptionButtonsWidth`. Until it does, only the one-pixel row above
  resizes, and on Windows 10 under an accent effect, which has no such row, the top edge does not. Mica extends the
  whole frame, under which DWM would draw its own caption buttons, so a hidden title bar under Mica clears `WS_SYSMENU`.
  Fullscreen is emulated: the module raises `enterFullScreen` and `leaveFullScreen` itself and mutes `WM_SIZE` while it
  is on. Single instance: the runner calls the exported `mewbox_find_running_window`, `mewbox_forward_links` and
  `mewbox_activate_window` before any engine exists; the activate message is registered from the executable path and
  allowed through UIPI, with the links' `WM_COPYDATA`, so a non-elevated launcher reaches an elevated instance.
  `mewbox_find_running_window` first claims a session-local mutex named from the same path: a launch that finds it
  taken waits up to ten seconds for the other instance's window instead of exiting on the data-directory lock with its
  link, and an elevated owner's mutex, which a non-elevated launch is denied, counts as taken. The runner's window
  exists before its engine, and a message it gets until then is dropped with the default answer 0, so each link and the
  activate message are resent until rust_api answers `HANDLED`.
- Links (`package:rust_api/link.dart`, which replaced `app_links`) share one buffer in `window/link.rs`: a link that
  arrives while no Dart listener can take it waits for the next listener, so each is delivered once. The first listen
  adds the process's own `://` arguments on Windows and Linux. A relaunch forwards its arguments: on Windows by
  `WM_COPYDATA` from `mewbox_forward_links`; on Linux the runner's `command_line` handler activates the `open-link`
  action, or holds them under the `mewbox-pending-links` object data until the module adds it. On macOS the app
  delegate installs the `kAEGetURL` handler in `applicationWillFinishLaunching`, holds events until the module calls
  `takePendingLinks`, and posts `MewBoxApplicationOpenLink` after. Android links come from `LinkPlugin`, which holds
  the launch intent and any `onNewIntent` link until Dart calls `takeLinks`. Registering the schemes is not part of
  this; `LinkManager` takes `protocolSchemes`' `install-config` and SFA's `sing-box://import-remote-profile`, and drops
  the rest. The desktop claims `registeredUrlSchemes`, both of them, in the Windows registry, the Linux desktop entry
  and packages and the macOS `CFBundleURLSchemes`; `test/tool/app_identity_test.dart` holds the packages to the list,
  and the installer repoints or removes a `sing-box` registration only while it points into the app.
- Linux: GTK drops the placement of an unmapped window, so `hide` saves the geometry and the `map-event` handler
  applies it, then corrects the placement for 150 ms while the window manager settles (it may place the window
  after the map handler ran). `isPositionSupported` is X11-only; Wayland owns placement and re-shown windows land where
  the compositor puts them. A tray click reaches the app over D-Bus with no input event, so `focus` presents with the X
  server time. `startDragging` uses the press a global `button-press-event` emission hook recorded and sends Flutter
  the release the window manager swallowed. Linux supports no effect: GTK 3 has no desktop-neutral blur protocol.
- macOS: `MainFlutterWindow` hides itself on its first `order` so the window stays hidden until Dart shows it.
  `ensureInitialized` makes an `NSVisualEffectView` the window's content view and the Flutter view its subview, as
  macos_window_utils does for flutter_acrylic: as a sibling beneath the Flutter view it would take the unhandled
  `mouseDown`s first. `none` masks the material out and parks the view. `glass` holds the Flutter view in an
  `NSGlassEffectView` as its `contentView`, with the private variant and adaptive appearance copied off the sidebar of a
  split view laid out offscreen once, so it follows each release's own sidebar; without sidebar glass it is
  unsupported. `ensureInitialized` also installs the back-buffer guard (`.agents/flutter-upgrade.md`).
- Window effects (`blur`, `mica`, `glass`) are capability-gated by `isEffectSupported`; the Flutter content must paint a
  translucent background for them to show. `ThemeProps.sidebarBlur` (off by default) drives them, taking the material
  the same release's system apps give their sidebars: `Window.setBlur` tries `glass` then `blur` on macOS (Liquid Glass
  on 26+, the `.sidebar` vibrancy before) and `mica` then `blur` on Windows (Mica on 11, the accent blur before, since
  Windows 10's acrylic makes the window trail the pointer while dragged), and caches only a successful probe, so a
  platform that answered unsupported is asked again the next time blur is turned on. Linux draws none, as GNOME and KDE
  draw opaque sidebars. `WindowManager` reapplies it whenever the setting or the app brightness changes and records in
  `windowBlurProvider` how opaque the sidebar and caption strip keep their own color over the backdrop, null while
  there is none. Every material keeps that color at 50%, or the rail takes the hue of whatever lies behind the window
  while the content beside it keeps the theme's; the Windows 10 accent blur also takes the same tint natively, as it
  draws nothing without one. Glass, the macOS vibrancy and Mica each go opaque on their own where the system does (an
  inactive window, Reduce Transparency, transparency effects off).
- Releases stored `sidebarBlur: true` while the toggle was hidden, so upgrade 4 in `lib/database/migration.dart` turns it
  off once. With blur off, `WindowManager` still sends its request at startup: the macOS effect view stays active
  from `ensureInitialized` until the first `setEffect`, so the `none` request is what makes the window opaque and
  parks the effect view.

## rust_api Crate Layout

`plugins/rust_api` has no platform folders. `hook/build.dart` is a Dart build hook: Flutter runs it for every platform
build and for `flutter test`, and `flutter_rust_bridge_hooks` (over `native_toolchain_rust`) compiles the crate with
Cargo and registers `librust_api` as a code asset that Flutter bundles and signs. The build runs
`rustup run <channel>`, so `rust/rust-toolchain.toml` must pin an exact channel and list every target the project ships;
the hook refuses `stable` and a target missing from that list. `rustup show` installs the pinned toolchain and those
targets on first use.

`flutter_rust_bridge_codegen generate` (see `.agents/commands.md`) writes `lib/src/rust/frb_generated.dart`,
`frb_generated.io.dart`, `frb_generated.web.dart`, one `lib/src/rust/api/<module>.dart` per Rust API module, and
`rust/src/frb_generated.rs`; none of them is edited by hand. A new Rust function is a public function in `rust/src/api/`,
plus `pub mod <name>;` in `api/mod.rs` and an export from `lib/rust_api.dart` when it starts a new module. `RustLib` is
the singleton entry point: `RustLib.init()` runs before any call and `RustLib.dispose()` on teardown. It is initialized on
the main isolate only, so an isolate hands its result back and the main isolate makes the call.

`plugins/rust_api/rust/src/` separates the bridge boundary from the code behind it:

- `api/` is the only input flutter_rust_bridge parses (`rust_input: crate::api`). Every function there is a thin
  delegation, so the generated bindings stay identical on every platform.
- `script/` runs profile override scripts on QuickJS through `rquickjs`.
- `editor/` backs `plugins/code_forge`: a `ropey` buffer that opens files and UTF-8 bytes and compares and copies its
  text itself, fold ranges and bracket matching, indent guides for the viewport, and completion words. `api/editor.rs` exposes the buffer as the opaque `RopeBridge`; the selection
  stays in Dart. Only the editor imports this module, through `lib/editor.dart`, so `lib/rust_api.dart` keeps its
  generic names such as `GuideBlock` out of app code.
- `hotkey/` registers desktop global shortcuts through `global-hotkey`: `keys` maps Flutter USB HID usages to key
  codes, `owner` runs every registration on the thread the platform binds it to (a dedicated message-loop thread on
  Windows, in place on the main thread on macOS, in place on Linux), and `service` owns the registry and forwards presses
  to Dart. Linux is X11 only; a Wayland session without XWayland gets an error rather than a silent no-op.
- macOS main thread: every entry point that touches AppKit or Carbon is `#[frb(sync)]`, so with Flutter 3.50's
  merged UI and platform threads it already runs on the main thread. `tray/macos` checks `MainThreadMarker` and
  `hotkey/owner` checks `pthread_main_np`, and each refuses an off-thread call instead of dispatching it. Work that
  has to run after the call returns, such as tracking a menu, goes to a main run-loop block, not the main dispatch
  queue, which a nested event loop would hold.
- `tray/` shows the desktop status item behind `lib/tray.dart`, a library of its own whose `Tray` encodes the menu
  with ids assigned in pre-order, suppresses an unchanged payload and turns `TraySignal`s back into item callbacks.
  The calls are synchronous bridge calls, since the UI isolate runs on the platform thread. macOS builds an
  `NSStatusItem` with self-drawn title and menu rows through `objc2`, and starts menu tracking from a main run-loop
  block rather than inside the call, because tracking runs a nested event loop. Windows owns the icon from a hidden
  top-level window on a `tray` thread, which gets `TaskbarCreated`, resume broadcasts and its retry timer there and
  runs `TrackPopupMenu`; `show` and `hide` call `Shell_NotifyIconW` on the caller's thread so that a hide before
  `exit` has landed. Linux exports a StatusNotifierItem and its dbusmenu over D-Bus with `ksni`, on a `tray` thread
  with a current-thread tokio runtime, so it needs neither GTK nor libappindicator: a left click is
  `TrayIconActivated`, the host shows the menu on a right click, and GNOME shows the item only with the AppIndicator
  extension.
- `launch/` covers how the system starts the app. Autostart is the `MewBox` value in the user's Run key plus its
  `StartupApproved\Run` flag on Windows, `SMAppService.mainApp` on macOS 13 and later (nothing on macOS 12), and
  `$HOME/.config/autostart/MewBox.desktop` on Linux: the entries the `launch_at_startup` fork wrote, in its value
  format (the Windows Run value is the bare unquoted path), so an entry an older build registered reads as enabled
  and is removed on disable. `SMAppService` is not tied to a thread, so these are plain worker-pool calls. It also
  registers the `registeredUrlSchemes` under `HKCU\Software\Classes` on Windows, and `readLocalMachineDword` is the
  synchronous HKLM read behind the Helper port and the Smart App Control state. `System.helperServiceInstalled`
  reads the Helper service's `Start` and `DeleteFlag` through it; a key it cannot read counts as no registration. The
  Linux scheme handler stays in `lib/common/protocol.dart`: it is a desktop file and an `xdg-mime` call, with nothing
  native to replace.
- `device/` reports the OS major version `System.init` hands to bootstrap: the macOS major version from
  `NSProcessInfo` and `RtlGetVersion`'s major version on Windows, which is 10 on Windows 11 as well. Android takes the
  API level and whether the device is a TV (`FEATURE_TELEVISION` or `FEATURE_LEANBACK`) from `AppPlugin`'s
  `getDeviceInfo` instead, and Linux reports 0.
- `fonts/` lists the font families the picker offers, each through the API the engine resolves names with:
  CoreText on macOS, the DirectWrite system collection (en-us name, else the first) on Windows, scalable fontconfig
  families on Linux, and the named families of `/system/etc/fonts.xml` on Android. DirectWrite is called through its
  vtable slots, and `libfontconfig.so.1` is opened at run time, so a host without it gets an empty list and a logged
  error rather than a library that fails to load. Hidden (dot-prefixed) names and case-insensitive duplicates are
  dropped and the rest sorted as Dart compares strings.
- `network/` streams `NetworkState` (on Wi-Fi, behind a VPN) to `ConnectivityManager` on the desktop. Windows registers
  `NotifyIpInterfaceChange`, `NotifyUnicastIpAddressChange` and `NotifyRouteChange2`, Linux reads rtnetlink and counts
  only a change in link state, in the address set or in the default routes (wireless events and address lifetime
  refreshes are not one), and macOS combines `nw_path_monitor` with the `SCDynamicStore` global and per-interface
  address keys. A burst is coalesced on a `network-watch` thread, read once 300 ms pass quietly or 1 s after it began,
  and sent even when the state reads the same, because a new address alone still moves the route tracker's host epoch
  and the Core's network change. A VPN is a PPP or tunnel adapter holding a default route on Windows, the main table's
  default PPP, TUN or WireGuard interface on Linux, and never on macOS; the Core's own wintun or TUN is not one. Android
  takes the same events from `DefaultNetworkWatcher` in `AppPlugin`, the app's default network, which is the app's
  own VPN while it runs.
- `wifi/` reads the Wi-Fi SSID for on-demand's excluded networks and asks for the location permission it needs.
  The three calls are async bridge calls, so they run on the flutter_rust_bridge tokio runtime, and each blocking read
  goes to `spawn_blocking`. macOS keeps a `CLLocationManager` and its delegate on the main thread, reached through
  the main dispatch queue, because the prompt and the delegate callbacks need the main run loop; a nested event loop
  that holds the queue only delays the answer. The SSID comes from CoreWLAN, and from macOS 14 only once location is
  authorized. Windows loads `wlanapi.dll` at run time, since an install without the Wireless LAN feature has none
  and a load-time import would stop the app from starting, and from build 26100 (24H2) asks for the `wiFiControl`
  capability through WinRT. Linux asks NetworkManager, iwd and ConnMan over the system D-Bus with `zbus` and needs
  no permission; `nmcli` is not asked, being a client of the same NetworkManager D-Bus service. Android reads the SSID in the app's `WifiSsidPlugin`; `lib/plugins/wifi_ssid.dart`
  picks the host.
- `proxy/` sets the desktop system proxy: `networksetup` for every macOS network service, `gsettings` (GNOME, MATE)
  or `kwriteconfig6`/`kwriteconfig5` (KDE) on Linux, and WinINet for the LAN and every RAS entry on Windows. On Linux
  it only plans the commands (`plan_start_system_proxy`, `plan_stop_system_proxy`) and `_LinuxSystemProxy` in
  `lib/common/proxy.dart` runs them with `Process.run`: while any `dart:io` child is alive, the Dart VM's exit code
  thread (`process_linux.cc`) loops on `wait()` and reaps every child of the app, so a command rust_api started
  itself lost its exit status to `ECHILD`. rust_api starts no child process on Linux for that reason. With
  `NetworkProps.pacMode` on it points the system at a PAC URL instead: `pac` serves `NetworkProps.pacScript`, with
  `%mixed-port%` replaced, from a loopback listener on an ephemeral port that lives as long as the app process, and
  each start adds a new `?v=` query so a system that caches PAC files by URL fetches the edited script. On
  Windows a hidden top-level window on its own thread turns a proxy this run set back off at `WM_ENDSESSION`, since
  shutdown kills the process before the Dart exit path runs. The package installer and uninstaller kill the app and
  then run `MewBox.exe --clear-stale-proxy`, the installer once the new files are in place; the runner loads
  `rust_api.dll` and calls its exported `mewbox_clear_stale_proxy` before any engine starts, which turns off only a
  proxy or `/mewbox.pac` URL still set to MewBox's `127.0.0.1:<port>` with nothing listening on that port. In the app
  `SystemProxyQueue` (`lib/common/proxy.dart`) sets the system proxy when the Core starts with it on, and stops it on
  a stop or exit only when this run set it, since a stop also clears a proxy, PAC or auto-detect setting someone else
  made. Nothing is stored, so a launch leaves alone the proxy a crashed run left.
- `window/` drives the desktop window the Flutter view lives in, one submodule per platform (Win32 and DWM, AppKit
  through `objc2`, GTK through the `-sys` crates). See Desktop Window.

What a platform does not use, it does not compile. `tokio` and `global-hotkey` are declared under
`cfg(not(target_os = "android"))`, `objc2` and its framework crates only for macOS, `ksni` and `zbus` only for Linux
and `windows` only for Windows, and `hotkey/mod.rs`, `tray/mod.rs` and `wifi/mod.rs` swap in their
`unsupported.rs` on Android, which loads the Core in-process, has no global shortcuts or status item, and reads the
SSID in Kotlin. Adding a capability follows the same shape: implement it in its own module, gate the dependency by
target, and keep the `api/` entry point unconditional so one set of bindings still serves every platform.

`RustLib.init()` runs on every platform in `main`, because the script engine and the editor are shared; the editor
shows its unavailable state when `RustLib` is not initialized rather than loading the library itself.

## Profile Script Engine

`lib/common/javascript.dart` sends the sing-box config, with its JSON override already merged on, to `evaluate_script`,
which runs `main(config)` on QuickJS and returns the JSON the script produced. Nothing about the script runs in Dart.
The contract is `function main(config) { return config; }` (an arrow `const main`, or an `async` one, works too):
`main` must return a JSON object, which replaces the config whole. Anything else, a forgotten `return`, `null`, an
array or a value whose `toJSON` is not an object included, is refused in Rust (`main() must return a JSON object`)
rather than guessed at. `handleEvaluate` turns that into a `ProfileConfigException` of kind `scriptNotObject`, output
that is not JSON into `scriptNotJson`, and every other engine error into `scriptFailed` with the engine's text as its
detail; the app words each kind through l10n, and the apply fails the same way a bad profile does. The app's own entries (log level, Clash API,
cache file, TUN, per-app packages) are written after the script, and sing-box's check runs on the result as usual.

- QuickJS is compiled from source for the target being built, which is what removed the prebuilt `quickjs-c-bridge`
  binaries: `flutter_js` shipped x64 Windows and desktop-only libraries, so Windows ARM64 could not start.
- `rquickjs` carries pre-generated bindings for every target this project builds except the Android ones, so Android
  builds enable its `bindgen` feature. That needs the NDK's own libclang and sysroot: `native_toolchain_rust` exports
  the sysroot through `BINDGEN_EXTRA_CLANG_ARGS_<target>`, and `hook/build.dart` adds `LIBCLANG_PATH` from the NDK
  toolchain Flutter hands the hook, because bindgen otherwise loads whatever libclang the host has, or none.
- Evaluation is bounded: an interrupt deadline, a memory ceiling and an output limit, each sized by the profile handed
  in (`Budget::for_input`), because a script that never returns would otherwise hold the profile forever. `console` is
  installed before the script runs, since scripts written for other clients log as they work.
- `rust/tests/fixtures/profile_script.js` is the compatibility regression: an extension script written for the suite that
  runs on the sing-box config in `rust/tests/fixtures/profile_config.json` and performs the transform real ones
  perform (renames and regroups the nodes in `outbounds`, rewrites the `detour`s through them, merges `dns` servers and
  rules, and rebuilds `route.rules`, `route.rule_set` and `route.final`), so it exercises `Map`/`Set`, spread,
  destructuring, optional chaining, nullish coalescing, `Object.fromEntries`, named capture groups and lookbehind in
  one pass. Keep it first-party and
  free of external URLs — vendoring somebody's published script here carries their attribution and their links.

## Rust Helper Service

`services/helper/` is the privileged helper that starts sing-box elevated when a config has a TUN inbound, on Windows
and on Linux with systemd (see Desktop above). The setup build hook builds it pinned to the bundled sing-box SHA256;
the Dart side is `HelperClient` and `HelperSingBoxElevation` in `lib/core/desktop/helper_client.dart`.

Before it starts a Core, `/start` reads the config and holds it to the rules sing-box's own desktop daemon holds an
elevated Core to with Insecure Mode off (`experimental/boxdd/insecure_mode_supported.go`, `adapter.SecurityPolicy`),
in `policy.rs`: no NTP `write_to_system`, Tor outbound, Tailscale `ssh_server` or OpenConnect `csd`/`hip`/`tncc`
`wrapper_path`, and no file sing-box opens through its file manager outside the run directory, judged as boxdd's
`checkPath` does (lexically, then again with the existing part's symlinks resolved; `$VAR` checked as written and as
expanded). The file fields are the `*_path`, `*_directory` and similar keys wherever they appear, and `path`/`output`
only where sing-box reads them as files (`log.output` other than `stderr`/`stdout`, `experimental.cache_file.path`,
`route.rule_set[].path`, `route.geoip`/`geosite.path`, a `hosts` DNS server's `path`, an `api` service's
`dashboard.path`, a hysteria2 `masquerade` file directory). A refusal is HTTP 403 with code `insecureFeature` or
`externalPath` and the feature or path as written as its message; there is no Insecure Mode switch. boxdd checks each
file access inside the Core; the Helper checks once before the start, so a symlink the owner makes in the run
directory after that is not seen. On Linux the Core then opens those files as the owner, which bounds what such a
symlink can reach; on Windows it opens them as SYSTEM.

On Linux the Core runs with root's effective UID, so the `tailscale` state directory and `cache.db` it writes in the
run directory are root's. When a Core stops, is replaced or exits on its own (`core_gone` in `core.rs`),
`run_state.rs` chowns what of those two root owns back to the Helper owner: it opens the run directory without
following a symlink and requires it to be the owner's alone, as `/start` does, walks below it by descriptor
(`openat` with `O_NOFOLLOW`), skips symlinks and files with a second hard link, and touches nothing else. An entry it
cannot open, read or chown, or a directory past the depth limit, is recorded and the walk goes on through the rest;
the Helper log gets one line with the count and every failed path. `/start` also writes the run directory and owner to
`/var/lib/mewbox/helper-last-run.json` (root's, `0600`, written beside and renamed over), and the Helper hands that
run back when it starts, so a Core lost with the Helper (SIGKILL, a power cut) leaves no root-owned state behind; the
uninstall command hands it back once more and removes the record. On Windows
the SYSTEM Core's files take the inherited ACL of the user's profile folder, which grants the user full control, so
nothing is handed back there.

The helper owns its Windows Service Control Manager lifecycle through two elevated commands:

- `MewBoxHelperService.exe install --owner-pid <pid>` reads the account of that process (the app, which Dart names with
  its own PID because the elevated installer may be another administrator), stops and removes any stale registration,
  copies itself, the Core and the Core's library (the names the setup hook gives the Helper build beside the Core
  SHA256, so no manifest on disk is read) to `%ProgramFiles%\<service name>` (the shell's Program Files folder, not
  the environment variable; the Core is hashed against the SHA256 embedded in the Helper before anything is written,
  and a copy already holding the same bytes is left alone), then creates the auto-start service for the copied
  executable with `--owner-sid <SID>` as its launch argument, starts it, and waits for the running state. The folder
  the app was unpacked to is the user's to choose and other accounts may write it, so the SYSTEM service and the Core
  it starts never run from there; `verify_install_dir` checks the copy, which Program Files passes by inheritance,
  and nothing writes a custom ACL. A service started without an owner exits instead of serving anyone.
- `MewBoxHelperService.exe uninstall` stops the service, waits for shutdown, removes its registration and the copy
  under Program Files, and is also used by the Windows package installer and uninstaller. An update therefore
  unregisters the service and deletes the copy, and the next TUN authorization installs a fresh one; a portable copy
  has no such step, so `HelperClient` also compares the installed Helper with the packaged one and treats a
  difference as not ready.

The Dart layer only launches the helper's `install` command through `ShellExecuteW`; it does not compose `sc.exe`,
`taskkill`, or `cmd.exe` command lines.

Linux takes the same shape with systemd in place of the Service Control Manager, and the same install timing: nothing
is registered at package install, and `Linux.registerService` asks for elevation only when TUN authorization needs it.
Elevation goes through `pkexec` so polkit raises the system prompt. When pkexec is missing, or exits 127 because no
polkit agent runs (common under tiling window managers), it falls back to `sudo`: cached credentials first, then a
password the app asks for and hands to `sudo -S` on stdin. A 126 means the user dismissed the polkit dialog and is final.

- `MewBoxHelperService install`, run through `LinuxElevation` (`lib/common/linux_elevation.dart`), writes
  `/etc/systemd/system/mewbox-helper.service` for the current executable path and enables and restarts it. It reads
  `PKEXEC_UID`/`SUDO_UID` to learn who asked, and refuses to install without one — there would be no account to grant
  the socket to. It also refuses a Helper whose binary or directory is not root-owned and non-writable (a unit runs it
  as root at every boot, so an unpacked bundle would be a standing escalation), and refuses to replace a unit already
  installed for a different UID rather than restart the service out from under that account.
- That ownership check is why `tool/package.dart` normalizes the packaging tree to 0755/0644 before
  `dpkg-deb`, `rpmbuild` and `appimagetool` run: they record modes verbatim, and Ubuntu's per-user default umask
  of 002 would otherwise ship `/opt/MewBox` as 0775, which the installer rejects as group-writable.
- The rpm spec sets `debug_package` and `__os_install_post` to nil for the same reason: rpmbuild's find-debuginfo and
  brp-strip rewrite the bundled `sing-box`, and a Core whose SHA256 no longer matches the Helper's embedded value is refused at
  `/start`, which silently degrades every launch to the direct Core.
- `MewBoxHelperService uninstall` disables the unit, removes it and reloads systemd.
- The unit carries `Group=` (the owner's primary GID), `RuntimeDirectory=mewbox`, the owner's UID/GID in
  `MEWBOX_HELPER_OWNER_UID`/`_GID`, a double-quoted `ExecStart=` with `%` escaped, and `Restart=on-failure` under a
  start limit so a broken unit ends up failed instead of restarting forever. The helper serves
  `/run/mewbox/helper.sock` at mode `0660`, additionally drops any connection whose `SO_PEERCRED` UID is not the
  owner's, logs and retries an `accept` failure instead of letting hyper end the server, and handles SIGTERM so
  `systemctl stop` still runs its own Core teardown.
- The Core runs as the owner (UID, GID, no supplementary groups) with `CAP_NET_ADMIN`, `CAP_NET_RAW` and
  `CAP_NET_BIND_SERVICE` raised as ambient capabilities, the way sing-box's own unit runs it
  (`release/config/sing-box.service`) less the unit's `CAP_SYS_PTRACE` and `CAP_DAC_READ_SEARCH`, which would let the
  owner read any file or process through the Core. So every file it creates in the owner's home is the owner's, and
  `process_name` rules match the owner's processes only.
- The Helper's install check and each `/start` require the Helper, the Core and every directory above them up to `/`
  to be root-owned and not writable by group or others, and the Core is executed through `/proc/self/fd/<fd>` of the
  descriptor that was hashed, so a path swapped after the hash starts nothing else.
- An AppImage has neither a stable executable path nor a writable Core, and its FUSE mount is `nosuid`, so
  `system.isAppImage` reports TUN authorization as unavailable instead of prompting for a password that cannot help.
- A Linux host without systemd (`/run/systemd/system` absent) has no Helper: `system.hasHelperService` is false there,
  readiness is the `stat` check, and the same elevation sets the setuid bit on the bundled Core as before.

A setuid Core is a root process for whoever hands it a config to run, so its mode never lets others
execute it: macOS runs `chown root:admin` and `chmod 4750` (and refuses an account outside the `admin` group, which
could not run the result), and a Linux host without systemd hands it to the primary group of the user that
`PKEXEC_UID` or `SUDO_UID` names. `CorePrivilege.isPrivilegedStatOutput` reads a Core that others can execute as unauthorized, so one that an earlier
version marked `+sx` is re-authorized on the next TUN enable.

In every Flutter build mode `/start` opens the fixed Core executable beside the Helper without write/delete sharing,
validates it against the SHA256 embedded only in the Helper, and keeps that handle open through process creation.
`/ping` only compares the requested `coreSha256` with the Helper's embedded value and checks the fixed Core path exists;
it never hashes the Core. Protocol version 8 (11 on Windows) uses 32-character lowercase-hex session ownership:

- `GET /ping?coreSha256=...` returns the current Helper executable path with `x-mewbox-helper-protocol` when the
  requested SHA matches.
- `POST /start` rejects unknown JSON fields and validates `{sessionId, config, directory}` with `is_allowed_run`, which
  leaves a running Core alone. Each independent launch attempt uses a fresh `sessionId`. Under the one manager lock it
  releases any previously managed Core, verifies the Core binary and spawns it. If the Helper cannot confine the new
  Core, that `/start` answers HTTP 500 `internalError`, even when retiring the child fails too. A
  Core whose exit cannot be confirmed stays the managed Core: a later `/start` releases it first and, while its exit
  stays unconfirmed, answers HTTP 500 `coreStopFailed` without verifying or spawning. The Core's standard input
  carries the config the policy checked and is then closed.
- `POST /stop` validates `{sessionId}` and only acts on the matching session; another one is HTTP 409
  `sessionMismatch`, and an empty slot is `notRunning`.
- `GET /logs` exposes the bounded recent Helper/Core stderr buffer with `no-store` caching.

`/start` and `/stop` take at most 4096 bytes and need a `Content-Length` (HTTP 413 and 411 otherwise); `HelperClient`
always sends one. All endpoints reject `Origin` headers and non-local `Host` values, preventing browser requests and DNS
rebinding through an owner-account browser, which would otherwise pass the Windows account check. The accepted
authorities are `127.0.0.1`, `localhost` and the Linux Unix-socket placeholder `MewBoxHelperService`. The Helper grants
no CORS access.

Endpoints bind only to `127.0.0.1` on Windows and to `/run/mewbox/helper.sock` on Linux, and do not use
request-token authentication. The Windows port is picked by the system, because Hyper-V and WinNAT reserve ranges that
can cover any fixed one, and published as the `Port` DWORD of a volatile `Runtime` key under the service's own registry
key, which only administrators can write; `HelperClient` reads it per request and falls back to 47890, where a Helper
from before listens. Who may call them is decided per connection, before any request is read: the Linux
socket drops a peer whose `SO_PEERCRED` UID is not the owner's, and the Windows listener (`service/peer.rs`) traces the
connection through the TCP table to the process holding its client end and drops it unless that process runs as the
owner SID the service was registered with, from a token at medium integrity or above that is neither an AppContainer
nor restricted, since a sandbox the owner runs (a browser renderer, a store app) carries the owner's SID too. The
Windows Core runs as SYSTEM on whatever config `/start` names, so
without that check any local account would run a SYSTEM Core. What no per-connection check closes is a process that
runs as the owner itself, on either platform. Lifecycle safety also comes from the fixed executable/hash, the fixed
`sing-box run -c stdin` argv on the bytes of a `config.json` in a `sing-box` directory, and the session-scoped stop contract. When the Helper service itself shuts down, it marks shutdown monotonically so no new `/start` can commit, clears any
`Verifying` slot, marks any `Spawning` slot cancelled (preserving ownership so a returning child is bound and retired),
and stops any running Core without dropping an unconfirmed child before unpublishing its Windows runtime port registry
entry; under systemd the unit's control group does the same.
