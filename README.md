<div align="center">

<img src="assets/images/icon.png" alt="MewBox" width="88">

# MewBox

A native sing-box client for Android, Windows, macOS and Linux. Simple to use, open source and ad-free.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/koko123as/fk-box?style=flat-square&label=release)](https://github.com/koko123as/fk-box/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/koko123as/fk-box/total?style=flat-square&logo=github)](https://github.com/koko123as/fk-box/releases)
[![License](https://img.shields.io/github/license/koko123as/fk-box?style=flat-square)](LICENSE)

[Releases](https://github.com/koko123as/fk-box/releases/latest) · [Download](#download) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="MewBox dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Features

- **The official sing-box core, 1.14.9**: libbox inside the VPN service on Android, the official sing-box binary on
  the desktop. Desktop builds come for x64 and ARM64.
- **sing-box JSON profiles**: add one from a link, a file or a QR code, or write your own; remote profiles update on
  a schedule. Profiles are native sing-box configs: there is no Clash YAML or share-link conversion.
- **Extend a profile** with extra outbounds, rules and DNS, a JSON override and a JavaScript script that rewrites the
  config. **Global advanced settings** add DNS servers, rules, custom proxies and rule sets to every profile.
- **Groups and modes through sing-box's Clash API**: switch selectors, run delay tests, search large groups, and
  change `clash_mode` when the profile defines more than one.
- **TUN and system proxy on the desktop**: TUN runs sing-box elevated, through a privileged Helper service on Windows
  and Linux and an administrator-authorized sing-box on macOS.
- **Tailscale**: join a tailnet and see its status and devices.
- **Live views** of connections and logs, a dashboard with the exit IP and its quality, traffic, memory and today's
  usage, and traffic statistics that rank apps, domains and nodes by day, week or month.
- **Material You design with Apple-style interaction**: dynamic color, light and dark themes, continuous corners,
  sheets that snap between heights, and layouts that adapt from phones to desktops, built on the
  [prism_ui](https://github.com/chen08209/prism_ui) component library.
- **Backup and restore** through WebDAV or a local file, rule-set files included.
- **Platform touches**: a Quick Settings tile, launcher shortcuts, per-app proxy, sing-box for Android's service
  options and Android TV support on Android; a tray menu, global hotkeys and launch at login on the desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Download

Get the latest build from [GitHub Releases](https://github.com/koko123as/fk-box/releases/latest).

| Platform | Packages | Notes |
| --- | --- | --- |
| Android 7.0 and later | APK for `arm64` (arm64-v8a), `armv7` (armeabi-v7a) and `amd64` (x86_64) | Most phones use `arm64`. |
| Windows 10 and later | Installer (`.exe`) or portable `.zip`, for x64 and ARM64 | Pick ARM64 on Snapdragon and other ARM laptops. |
| macOS 12 and later | DMG for Apple Silicon and Intel | See the first launch note below. |
| Linux | `.deb`, `.rpm` and AppImage, for x64 and ARM64 | See the tray note below. |

<p>
  <a href="https://github.com/koko123as/fk-box/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**macOS first launch**

The app is not notarized, so macOS refuses to open it the first time. After dragging it to Applications, run
`xattr -dr com.apple.quarantine /Applications/MewBox*.app`, or choose Open Anyway under System Settings > Privacy &
Security. Later updates install from inside the app.

**Linux tray icon**

The tray icon is a StatusNotifierItem. KDE Plasma, XFCE and most panels show it as is; GNOME needs the
AppIndicator and KStatusNotifierItem Support extension.

## Usage

**Import a profile from a link.** MewBox opens both of these forms and imports the sing-box JSON profile at the URL.
The second is the link sing-box for Android uses; its optional `#name` names the profile.

```text
mewbox://install-config?url=<URL-encoded profile link>
sing-box://import-remote-profile?url=<URL-encoded profile link>#<name>
```

On Android, opening a `.json` profile file with MewBox imports it too.

**Automate on Android.** Tasker, MacroDroid and similar apps can start, stop or toggle the proxy by starting an
activity with one of these actions:

```text
season.us.ci.box.action.START
season.us.ci.box.action.STOP
season.us.ci.box.action.TOGGLE
```

On a locked device the action asks for the unlock first and runs only once the device is unlocked, as sing-box for
Android's toggle shortcut does.

From a computer, the same works over adb:

```bash
adb shell am start -a season.us.ci.box.action.TOGGLE
```

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (CI uses 3.50.2) and
[Rust](https://rustup.rs/) through rustup, which installs the toolchain `plugins/rust_api` pins. The desktop builds
bundle the official sing-box 1.14.9 release, which `tool/singbox/fetch.sh` downloads and checks against its
checksum. Each desktop platform builds on its own host; Android builds anywhere.

```bash
git clone https://github.com/koko123as/fk-box.git
cd fk-box
# the prism_ui submodule has an SSH URL; this fetches it over HTTPS
git -c url."https://github.com/".insteadOf=git@github.com: submodule update --init --recursive
flutter pub get
bash tool/singbox/fetch.sh macos arm64   # desktop only: <linux|windows|macos> <x64|arm64>
dart tool/package.dart                   # this host; or: dart tool/package.dart android
```

Packages land in `dist/`. The Rust libraries are compiled as part of the Flutter build. On macOS and Linux, `make`
wraps the same steps: `make help` lists them and `make doctor` names a missing tool.

| Platform | Also needed |
| --- | --- |
| Android | Android SDK with NDK r28 and JDK 17, plus a `libbox.aar` in `android/singbox/libs/maven`, built with gomobile from the sing-box 1.14.9 tag (Go 1.26.11, sagernet/gomobile 0.1.13) as [`build-libbox`](.github/actions/build-libbox/action.yml) does in CI. Without it the app builds with no proxy core. Add `--arch arm64` to build a single ABI. |
| Windows | LLVM (libclang) and, on x64, NASM for the Rust libraries; [Inno Setup](https://jrsoftware.org/isinfo.php) 6 for the installer. |
| macOS | Xcode and Node.js. The script installs `appdmg` through npm. |
| Linux | Debian or Ubuntu. The script installs the build packages with apt and downloads `appimagetool`. |

Run `dart tool/package.dart --help` for the remaining options, such as `--targets` to build only some package formats
or `--dry-run` to list the files a run would write.

## Acknowledgements

MewBox stands on these projects:

- [FlClash](https://github.com/chen08209/FlClash): the app MewBox was forked from.
- [sing-box](https://github.com/SagerNet/sing-box): the proxy core, run as its official desktop binary and, on Android,
  as libbox, built from the same tag with [SagerNet/gomobile](https://github.com/SagerNet/gomobile).
- [sing-box for Android](https://github.com/SagerNet/sing-box-for-android) (SFA): the reference for how the Android
  VPN service starts and runs sing-box, its service options, its quick actions and its import links.
- [Tailscale](https://github.com/tailscale/tailscale): the tailnet client inside sing-box's Tailscale endpoint.
- [prism_ui](https://github.com/chen08209/prism_ui): the component library behind the interface.
- [code_forge](https://github.com/heckmon/code_forge): the code editor the profile, script and config editors are
  derived from.
- [dynamic_color](https://github.com/material-foundation/flutter-packages): the system accent color and wallpaper
  palette.
- [Flutter](https://github.com/flutter/flutter), [Riverpod](https://github.com/rrousselGit/riverpod),
  [drift](https://github.com/simolus3/drift) and [mobile_scanner](https://github.com/juliansteenbakker/mobile_scanner)
  on the Dart side; [flutter_rust_bridge](https://github.com/fzyzcjy/flutter_rust_bridge),
  [rquickjs](https://github.com/DelSkayn/rquickjs) (the script engine), [ksni](https://github.com/iovxw/ksni) (the
  Linux tray) and [global-hotkey](https://github.com/tauri-apps/global-hotkey) on the Rust side.

## Support

Starring the repository is the easiest way to support the project. Questions, bugs and feature requests go to
[GitHub Issues](https://github.com/koko123as/fk-box/issues).

<a href="https://star-history.com/#koko123as/fk-box&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=koko123as/fk-box&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=koko123as/fk-box&type=Date" width="640">
  </picture>
</a>

## License

MewBox is released under the [GPL-3.0 license](LICENSE).
