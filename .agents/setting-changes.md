# Setting Changes

A changed setting takes one of three paths. The path depends on who reads the setting and when it reads it, not on
which page edits it. Choose the path when you add a setting or move one.

| Path    | Who reads the setting                       | Watched provider                       | Acts                          | Effect                                     |
|---------|---------------------------------------------|----------------------------------------|-------------------------------|--------------------------------------------|
| Update  | Core, and it can change it in place          | `updateParamsProvider`                 | `CoreManager`, automatically  | Patches the running config, no reload      |
| Apply   | Core, only when it parses a config          | `setupPatchProvider`                   | `CoreManager`, automatically  | Rebuilds the profile and reloads the Core  |
| Restart | Android service, when it starts             | `vpnOptionsProvider`                   | `VpnManager` asks the user    | One `restart` command to the service       |

Update and apply run on their own, debounced. A restart never does: rebuilding the tunnel cuts every connection
through it, so `VpnManager` only shows a notifier and the user taps its restart action. A setting that only Flutter
reads takes no path.

`AppSettingProps.trafficStatistics` is read by Flutter, which samples and stores usage, and also by
`buildSingBoxConfig`, which sets `route.find_process` when the switch is on and the profile leaves that key unset, so
sing-box names each connection's app. `SingBoxInjection.findProcess` reads the switch at each build, and `CoreManager`
calls `CoreApi.reinject` when it flips: `SingBoxBackend.reinject` builds the applied profile again and runs it only if
the config changed, so a profile that sets `find_process` itself is not reloaded.

`NetworkProps.tunDnsHijack` takes the same way: `SingBoxInjection.hijackDns` reads it at each build, which adds the
TUN's DNS hijack rules, and `CoreManager` calls `CoreApi.reinject` when it flips, on Android as on desktop. A run
without a TUN, or a profile with a `hijack-dns` rule of its own, builds the same config either way and is not reloaded.

## Update

`CoreManager` hands each change of `updateParamsProvider` to `SetupAction.updateConfigDebounce`. `updateConfig` then sends
`configPatchOf(PatchClashConfig, ...)` (`lib/core/api/mapping.dart`) as a `ConfigPatch` to the Core, which
`SingBoxCoreApi.patchConfig` maps onto sing-box's Clash API. A key sing-box cannot change live is left to a restart.

The update path carries `mixedPort`, `allowLan`, `mode`, `logLevel`, the TUN switch (`Tun.enable`, sent with the app's
device name and `autoRoute` on), the host credential (`HostSettings`), and `coreOptionsProvider`'s `CoreOptions` (`testUrl`, `skipCertVerify` from `AppSettingProps.checkCertificate`,
`delayTestTimeout`). `SetupParams.options` carries the same `CoreOptions`, so a Core holds them from its first config.

On desktop, enabling TUN may need authorization first; `updateConfig` asks `requestAdmin` before it patches, and
sends the TUN on once the run holds a grant. `SingBoxCoreApi.patchConfig` keeps the TUN switch, the mixed port and `allowLan` as
`localInbounds`; when any of them changes it has `SingBoxBackend.reinject` rebuild the applied profile with the TUN and
mixed inbounds desktop adds, which restarts sing-box elevated or as the user as the TUN requires. On Android the Core skips TUN, so the switch reaches the VPN only through a
restart.

To move a setting onto this path:

1. Add it to `ConfigPatch` (`lib/core/api/core_api.dart`) and `configPatchOf`, and map it in `lib/core/singbox/`.
2. Reset it in `PatchClashConfig.setupOnly`, or every change also reloads the profile. The `setupOnly` test in
   `test/models/config_test.dart` fails until its fixture changes the field and `setupOnly` resets it.

Prefer update whenever the Core can change the setting in place, because an apply reloads the whole config.

## Apply

`CoreManager` answers each change of `setupPatchProvider` with `applyProfileDebounce(silence: true)`. That call
rebuilds the sing-box config (`buildSingBoxConfig`) and hands it to the Core through `setupConfig`.

`ConfigInputs` is everything the build takes from the settings: `PatchClashConfig` and `TailscaleSettings`.
`inputsApplied` compares it, and `setupPatchProvider` is it with `PatchClashConfig.setupOnly` and the Tailscale exit
node cleared, so only what update does not carry is left: `global-ua` and the Tailscale node. The exit node is set on the
running node live (`TailnetExit`), so writing it back must not reload the profile; a start still compares it and
applies again when it differs. A value the build takes from another settings object is added to `ConfigInputs`.

`applyProfileDebounce` waits for the changes to stop for at least 2 s, and no less than the last push to the Core
took, up to 10 s. The floor takes in a few switches flipped in a row and keeps a change made just before leaving a page
from reloading during the transition; the push time keeps a run of changes on a large profile from queuing one reload
right behind another. The push is timed from building the profile to the groups refreshed after it: a subscription
refresh or an authorization prompt before it waits on the network or the user, and an apply that sends nothing leaves
the time as it was. The ceiling covers a push held up by a rule-set download or a Core timeout, which every caller,
subscription updates and the start's catch-up apply included, would otherwise wait out. A setting therefore reaches the
Core a little after it is changed, not at once; until then the Core keeps running what it had.

A page waits for its own close to apply only behind a save or an apply-now button. The list editors
(`EditViewState`, such as bypass domains) hand their entries back
through their save button alone, and leaving with unsaved entries asks first.

An apply without `force` sends nothing when the md5 of the generated sing-box JSON has not changed. A value that only
`SetupParams` carries never changes the JSON, so this path does not deliver it; `CoreOptions` reach a running Core
through the update path instead.

Profile content does not go through `setupPatchProvider`. `setupStateProvider` reads the profile's ID, type, last
update and JSON overrides once instead of watching them. Content is applied explicitly by whatever changes it:

- The profile's edit form calls `autoApplyProfile` when it closes.
- Subscription updates, saving a profile's JSON override, picking a script on the profile detail sheet
  (`ScriptsAction.useScript`), and editing, re-downloading or deleting the script a profile uses call
  `applyProfileDebounce` when that profile is the current one; the build reads the script afresh, so its text alone
  changing the config's MD5 is enough for the apply to go through.
- A profile switch runs `fullSetup`.
- A start applies again with `force` unless the last apply saw the same inputs (`inputsApplied`), the `CoreOptions`
  in `SetupParams` included. The inputs hold the text of the profile's JSON override, its extension,
  `global_advanced.json` and the script it runs as the build read them (`ProfileSources`, read before the build), so a
  start after one of them was saved while stopped, or after a stop cancelled the apply a script edit had scheduled,
  applies again instead of keeping the config built before the save.
- Importing a local rule set on desktop only copies the file and fills the form's path; like any rule-set edit it reaches
  the run once the form is saved, which the Rule sets page writes through `saveSingBoxAdvanced`.

## Restart

`VpnService.handleStart` builds the tunnel once from `VpnOptions` and never reads them again.
`ServiceController.start` uses `enable` to choose between `VpnService` and `ProxyService`.

`vpnOptionsProvider` derives the options the service would start with now. The last service observation in
`androidServiceViewProvider` pairs the held run's ID with its actual options.
A start awaits the options before sync. The shared state keeps the previous options during computation.
Only a service observation changes the displayed running options and run clock.

`VpnManager` compares effective options on a settled, connected run. The banner rechecks the difference and run
on tap. The tap fixes the effective options, run and Core session. Direct delivery and preload check the same
target against both the synced and current options. A stale tap leaves preload to finish its own request.
The host checks the controller and RunId before replacing the native request. A new run gets its own start time.
A current successful restart receipt resets traffic unless a terminal report already did so.

| `VpnOptions` field     | Taken from                                                    | The service reads it                   |
|------------------------|---------------------------------------------------------------|----------------------------------------|
| `enable`               | `VpnProps.enable`, off in safe mode                           | always                                 |
| `accessControlProps`   | `VpnProps.accessControlProps`                                 | `enable`, `mode` and that mode's list  |
| `port`                 | `PatchClashConfig.mixedPort`                                  | without the VPN (the mixed inbound)    |
| `allowLan`             | `PatchClashConfig.allowLan`                                   | without the VPN (the mixed inbound)    |

Everything else about the tunnel (addresses, routes, MTU, DNS, IPv6) comes from the profile's sing-box `tun`
inbound, or the default one `SingBoxRunConfig` adds; the app sets no switches for it. `NetworkProps.systemProxy` and
`bypassDomain` are desktop settings and never reach Android.

The service never reads the access list's sort and filter fields. `effective` resets them, along with every field
the table does not mark as read, so changing them does not ask for a restart.

To add a VPN option:

1. Add it to Dart and Kotlin `VpnOptions` and to `vpnOptionsProvider`.
2. If the service reads it only under a condition, put that condition in `VpnOptions.effective`, which mirrors
   `ServiceController.start` and `VpnService.handleStart`.

The notice stays off while nothing runs, during on-demand suspension, in safe mode, and on desktop, where
`VpnManager` is not mounted. An unknown observation retains the last run for display but disables restart until
the service reports its state again.

## One Setting, Several Paths

Each path watches its own provider, so a single setting can take more than one of them:

- `mixedPort`: update moves the Core's listener; under the VPN system proxy, the restart notice follows.
- `allowLan` (the switch on the dashboard's intranet IP card): update has desktop listen on `0.0.0.0` instead of
  `127.0.0.1` in the mixed inbound it adds; on Android a proxy-only run reads it at start, so the restart notice follows.
- TUN switch: update rebuilds the desktop TUN. On Android the update reaches no TUN; the VPN switch is a restart.
- Tailscale settings: apply rebuilds the profile with the node; the settings page asks first when the change would
  reconnect a running node. The exit node takes no path of its own: the status page sets it on the node live.

## Choosing The Path

For a new or moved setting, answer each question. More than one answer can be yes.

1. Does the Android service read it when it starts? Then it belongs in `VpnOptions` and takes the restart path.
2. Does the Core read it, and can it change it in place? Then it belongs in `ConfigPatch` and takes the update path.
3. Does the Core read it only when it parses a config? Then write it into the generated config, and it takes the
   apply path.
4. Does only Flutter read it? Then it takes no path.

Tests that hold these rules:

- `test/models/config_test.dart` (`PatchClashConfig.setupOnly`).
- `test/models/core_test.dart` (`VpnOptions.effective`).
- `test/providers/state_derived_test.dart` (the setup patch).
- `test/manager/core_manager_test.dart` (update against apply).
- `test/manager/vpn_manager_test.dart` (the restart notice).
- `test/providers/setup_action_test.dart` (running options, suspension, `restartVpn`, the apply debounce).
