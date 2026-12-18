# MewBox 相对 FlClash 的改动

截至 main `3590ecd3`（2026-12-18，#93 合并后）。

## 基点

- 基于上游 [chen08209/FlClash](https://github.com/chen08209/FlClash) `dc3f6201`（`chore(release): v0.9.6`，2026-12-15）。
- 不做向后兼容：不迁移旧 FlClash 或早期开发版数据，数据库 `schemaVersion` 固定为 1。

## 品牌与包名

- 应用名 MewBox，Dart 包名 `mew_box`；Android `applicationId` 为 `season.us.ci.box`，`namespace` 与 Kotlin 包为
  `com.season.box`（#72）。
- 删除免责声明页；关于页去掉 Telegram 链接和贡献者头像区；新猫图标，发布者与版权为 koko123as。

## 内核

- 默认且唯一的内核是官方 sing-box 1.14.9（#73、#77）。Concord 内核已整体删除（#78、#80）。
- Android 用 libbox（gomobile AAR，由 CI 构建）；桌面端运行官方 sing-box 二进制，需要 TUN 时经 helper 提权（#88）。
- 界面数据读 sing-box 的 Clash API（`experimental.clash_api`，127.0.0.1，随机 secret）；启停、重载和 Tailscale
  走 libbox CommandClient（#74–#76）。
- 配置就是原生 sing-box JSON。应用只注入：Android/桌面 tun inbound、`experimental.clash_api`、`cache_file`、日志级别、
  分应用列表，以及桌面端系统代理用的 mixed inbound（“允许局域网”打开时 listen 0.0.0.0，否则 127.0.0.1）。
- 覆写：配置级 JSON merge；脚本覆写 JSON 进 JSON 出，`main()` 必须返回对象，在应用注入之前执行（#83、#91）。

## 保留的功能

启停、热重载、代理组（仅 Selector 可手选）、延迟测试、TUN、分应用代理、连接、流量、日志、模式（按配置的
`clash_mode` 列出）、Tailscale 状态页（#87）、出口 IP 与服务可用性检测（#85）、按应用流量统计（#84、#92）。

## 已删除的 FlClash 功能

- Clash YAML 与分享链接导入、`clash://`、Clash 风格的规则/DNS/provider 编辑器、覆写编辑页（#79–#82、#91）。
- MITM、抓包、负载均衡、实时 DNS 查询、加密配置、旧数据迁移（#79）。
- 释放内存、URLTest 组“首选/固定节点”、Tailnet 卡“流量中”动画（#89）。
- “仅统计代理流量”开关、能力探测、代理增量更新、桌面 session/lease 模型、无处理方的 root 检测、MITM 遗留的字符集转码等
  sing-box 下不可用的代码（#94）。

## 界面

- 只沿用 FlClash 原有页面和控件，不新增页面或设置项；sing-box 下无法实现的控件直接删除。
- 移除液态玻璃设置；悬浮底栏换成平面版 `PlainNavigationDock`（无阴影、无弹性动画，只能点击切换）。
- 状态卡圆形国旗铺满整圆，下方加国家代码胶囊；预发布版不显示 PRE 角标。

## 稳定性（与 FlClash 不同）

- Android 前台服务：服务以 `startForegroundService` 拉起但还没调用 `startForeground` 时，应用不再直接 `stopService`（系统会
  让整个应用崩溃），而是发 `EXTRA_APP_STOP` 让服务先发通知再自停；通知发不出时先发占位通知再停。照 SFA 在
  `onStartCommand` 里先进前台、从服务内部停止的做法；FlClash 只绑定服务、不走 `startForegroundService`，没有这个问题。
- Android 运行接管：会话开始后才由磁贴、通知、开机或始终开启的 VPN 拉起的运行，按服务实际在跑的配置的 Clash API
  端口和 secret 连接，连不上时最多重试三次（间隔递增），照 libbox `CommandClient` 连接服务自己命令服务器的做法。
- Android 快捷操作：`${applicationId}.action.{START,STOP,TOGGLE}` 仍对外导出（Tasker 等自动化可用），但锁屏时外部调用
  要先解锁才执行，照 SFA 导出的 `ShortcutActivity`；磁贴、通知和应用自己的快捷方式改走不导出的别名
  `QuickActionInternal`，锁屏也立即执行。FlClash 的 `QuickActionActivity` 导出且不检查锁屏。

## CI 与发版

- 发版 job 只在 `koko123as/fk-box` 的 tag 推送时触发；Homebrew cask 为 `mewbox.rb`，F-Droid 推到
  `koko123as/MewBox-fdroid-repo`。
- 产物命名 `MewBox-<版本>-<平台>...`，预发布使用 `vX.Y.Z-pre.N` tag。
- `screenshots` 工作流生成 UI 截图用于自查。
