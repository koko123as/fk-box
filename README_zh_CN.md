<div align="center">

<img src="assets/images/icon.png" alt="MewBox" width="88">

# MewBox

原生的 sing-box 客户端，支持 Android、Windows、macOS 和 Linux。简单易用，开源无广告。

[English](README.md) · **简体中文**

[![Release](https://img.shields.io/github/v/release/koko123as/fk-box?style=flat-square&label=release)](https://github.com/koko123as/fk-box/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/koko123as/fk-box/total?style=flat-square&logo=github)](https://github.com/koko123as/fk-box/releases)
[![License](https://img.shields.io/github/license/koko123as/fk-box?style=flat-square)](LICENSE)

[Releases](https://github.com/koko123as/fk-box/releases/latest) · [下载](#下载) · [更新日志](CHANGELOG.md) · [从源码构建](#从源码构建)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="MewBox 在 MacBook 与手机上的仪表盘" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## 功能

- **官方 sing-box 内核 1.14.9**：Android 上由 VPN 服务内的 libbox 运行，桌面端直接运行官方 sing-box 程序。桌面端提供 x64 与
  ARM64 版本。
- **sing-box JSON 配置**：可通过链接、文件或二维码添加，也可以自己手写；远程配置会按设定的间隔自动更新。配置就是原生的
  sing-box 配置，不支持 Clash YAML，也不转换分享链接。
- **扩展配置**：在配置之上追加出站、规则和 DNS，叠加 JSON 覆写，或用 JavaScript 脚本改写整份配置。**全局高级设置**可以为每个配置统一加上
  DNS 服务器、规则、自定义代理和规则集。
- **通过 sing-box 的 Clash API 管理代理组与模式**：切换选择器、测试延迟、在大型代理组里搜索；配置定义了多个 `clash_mode` 时可以直接切换。
- **桌面端 TUN 与系统代理**：TUN 模式下 sing-box 以提权方式运行，Windows 和 Linux 经由特权 Helper 服务，macOS 则使用经管理员授权的
  sing-box。
- **Tailscale**：加入 tailnet，查看连接状态和设备。
- **实时查看**连接与日志；仪表盘显示出口 IP 及其质量、流量、内存和今日用量；流量统计按日、周、月为应用、域名和节点排名。
- **Material You 设计，融合 Apple 式交互**：支持动态取色、浅色与深色主题，连续曲率圆角，弹出面板可在几档高度间吸附，布局随屏幕从手机到桌面自适应；界面组件来自 [prism_ui](https://github.com/chen08209/prism_ui)。
- **备份与恢复**：通过 WebDAV 或本地文件，规则集文件也一并备份。
- **平台细节**：Android 上有快捷设置磁贴、桌面快捷方式、分应用代理、sing-box for Android 的服务选项和 Android TV 支持；桌面端有托盘菜单、全局快捷键和开机自启。
- **开源无广告**，以 GPL-3.0 协议发布。

## 下载

从 [GitHub Releases](https://github.com/koko123as/fk-box/releases/latest) 获取最新版本。

| 平台 | 安装包 | 说明 |
| --- | --- | --- |
| Android 7.0 及以上 | `arm64`（arm64-v8a）、`armv7`（armeabi-v7a）、`amd64`（x86_64）三种 APK | 绝大多数手机选 `arm64`。 |
| Windows 10 及以上 | 安装版（`.exe`）或便携版（`.zip`），分 x64 与 ARM64 | 骁龙等 ARM 架构笔记本选 ARM64。 |
| macOS 12 及以上 | Apple Silicon 与 Intel 两种 DMG | 首次打开见下方说明。 |
| Linux | `.deb`、`.rpm` 和 AppImage，分 x64 与 ARM64 | 托盘依赖见下方说明。 |

<p>
  <a href="https://github.com/koko123as/fk-box/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**macOS 首次打开**

应用未经 Apple 公证，macOS 第一次会拒绝打开。拖进“应用程序”后运行
`xattr -dr com.apple.quarantine /Applications/MewBox*.app`，或在“系统设置 > 隐私与安全性”里点“仍要打开”。之后的更新在应用内直接安装。

**Linux 托盘图标**

托盘图标是 StatusNotifierItem。KDE Plasma、XFCE 和多数面板直接显示；GNOME 需要安装 AppIndicator and KStatusNotifierItem Support 扩展。

## 使用

**通过链接导入配置。** MewBox 能打开下面两种链接，并导入链接里那份 sing-box JSON 配置。第二种是 sing-box for Android
使用的格式，末尾可选的 `#名称` 会作为配置名。

```text
mewbox://install-config?url=<经过 URL 编码的配置链接>
sing-box://import-remote-profile?url=<经过 URL 编码的配置链接>#<名称>
```

在 Android 上用 MewBox 打开 `.json` 配置文件，同样可以导入。

**Android 自动化。** Tasker、MacroDroid 等应用可以用下面的 Action 启动 Activity，从而启动、停止或切换代理：

```text
season.us.ci.box.action.START
season.us.ci.box.action.STOP
season.us.ci.box.action.TOGGLE
```

设备锁屏时会先请求解锁，解锁后才执行，与 sing-box for Android 的切换快捷方式相同。

在电脑上也可以通过 adb 触发：

```bash
adb shell am start -a season.us.ci.box.action.TOGGLE
```

## 从源码构建

需要 [Flutter](https://docs.flutter.dev/get-started/install) 3.50（CI 使用 3.50.2），以及通过 rustup 安装的
[Rust](https://rustup.rs/)，rustup 会自动装好 `plugins/rust_api` 固定的工具链版本。桌面端打包的是官方 sing-box 1.14.9
发布版，由 `tool/singbox/fetch.sh` 下载并校验。桌面端需要在对应系统上构建，Android 在任意系统上都能构建。

```bash
git clone https://github.com/koko123as/fk-box.git
cd fk-box
# prism_ui 子模块登记的是 SSH 地址，这里改走 HTTPS 拉取
git -c url."https://github.com/".insteadOf=git@github.com: submodule update --init --recursive
flutter pub get
bash tool/singbox/fetch.sh macos arm64   # 仅桌面端：<linux|windows|macos> <x64|arm64>
dart tool/package.dart                   # 构建本机平台；Android 用 dart tool/package.dart android
```

安装包输出到 `dist/`。Rust 库会在 Flutter 构建过程中一并编译。在 macOS 和 Linux 上也可以用 `make` 完成同样的步骤：`make help`
列出所有目标，`make doctor` 会指出缺少的工具。

| 平台 | 额外依赖 |
| --- | --- |
| Android | 带 NDK r28 的 Android SDK、JDK 17，以及放在 `android/singbox/libs/maven` 的 `libbox.aar`。它用 gomobile 从 sing-box 1.14.9 标签构建（Go 1.26.11、sagernet/gomobile 0.1.13），做法与 CI 中的 [`build-libbox`](.github/actions/build-libbox/action.yml) 相同；缺少它时构建出的应用不带代理内核。加上 `--arch arm64` 可以只构建单个 ABI。 |
| Windows | 编译 Rust 库所需的 LLVM（libclang），x64 还需要 NASM；打包安装程序用的 [Inno Setup](https://jrsoftware.org/isinfo.php) 6。 |
| macOS | Xcode 与 Node.js。脚本会通过 npm 安装 `appdmg`。 |
| Linux | Debian 或 Ubuntu。脚本会用 apt 安装构建所需的软件包，并下载 `appimagetool`。 |

其余选项可以运行 `dart tool/package.dart --help` 查看，例如用 `--targets` 只构建部分安装包格式，用 `--dry-run` 列出这次会生成的文件。

## 致谢

MewBox 建立在这些项目之上：

- [FlClash](https://github.com/chen08209/FlClash)：MewBox 由它分叉而来。
- [sing-box](https://github.com/SagerNet/sing-box)：代理内核。桌面端运行官方程序；Android 端运行同一标签的 libbox，由
  [SagerNet/gomobile](https://github.com/SagerNet/gomobile) 构建。
- [sing-box for Android](https://github.com/SagerNet/sing-box-for-android)（SFA）：Android 上 VPN 服务如何启动和运行
  sing-box、服务选项、快捷操作和导入链接，都以它为参照。
- [Tailscale](https://github.com/tailscale/tailscale)：sing-box 的 Tailscale 端点所用的 tailnet 客户端。
- [prism_ui](https://github.com/chen08209/prism_ui)：界面所用的组件库。
- [code_forge](https://github.com/heckmon/code_forge)：配置、脚本等编辑器所基于的代码编辑器。
- [dynamic_color](https://github.com/material-foundation/flutter-packages)：读取系统强调色和壁纸配色。
- Dart 端的 [Flutter](https://github.com/flutter/flutter)、[Riverpod](https://github.com/rrousselGit/riverpod)、
  [drift](https://github.com/simolus3/drift) 和 [mobile_scanner](https://github.com/juliansteenbakker/mobile_scanner)；
  Rust 端的 [flutter_rust_bridge](https://github.com/fzyzcjy/flutter_rust_bridge)、
  [rquickjs](https://github.com/DelSkayn/rquickjs)（脚本引擎）、[ksni](https://github.com/iovxw/ksni)（Linux 托盘）和
  [global-hotkey](https://github.com/tauri-apps/global-hotkey)。

## 支持

给仓库点一个 Star 是支持项目最简单的方式。问题讨论、Bug 与功能建议请提交到
[GitHub Issues](https://github.com/koko123as/fk-box/issues)。

<a href="https://star-history.com/#koko123as/fk-box&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=koko123as/fk-box&type=Date&theme=dark">
    <img alt="Star history" src="https://api.star-history.com/svg?repos=koko123as/fk-box&type=Date" width="640">
  </picture>
</a>

## 许可证

MewBox 以 [GPL-3.0 协议](LICENSE)发布。
