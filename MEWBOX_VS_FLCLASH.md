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
- TUN 的 DNS 劫持：FlClash TUN 默认 `dns-hijack: [any:53]`。MewBox 在网络页加「TUN 自动劫持 DNS」（默认开，Android 在
  VPN 段，桌面在 TUN 之后）：运行有 TUN 且配置的 `route.rules` 没有任何 `hijack-dns` 时，在最前面加两条只限 TUN 入站的
  规则：53 端口只做 DNS 嗅探的 `sniff`，再 `protocol: dns` 的 `hijack-dns`。sing-box 的 `protocol` 只认嗅探结果，
  不限定的 sniff 会改变整份配置的域名匹配，所以不照官方示例放全局 sniff。FlClash Android 的 VPN「DNS 劫持」
  （系统层面，默认关）没有对应项。
- 桌面经 Helper 提权运行的 sing-box 自己退出时，应用每 2 秒按 pid 检查（沿用 FlClash 的 `isProcessAlive`），发现退出即按崩溃
  处理并通知 Helper 释放会话；FlClash 靠内核回连的 socket 断开得知，sing-box 没有这条连接。
- 提权运行的 sing-box 照官方桌面守护进程（`experimental/boxdd`，不安全模式关）的规则先查配置：拒绝 NTP `write_to_system`、
  Tor 出站、Tailscale `ssh_server`、OpenConnect wrapper，以及工作目录之外的文件路径（按 boxdd `checkPath`，含符号链接解析）。
  Windows/Linux 由 Helper 在启动前检查并返回 403，macOS 与无 Helper 的 Linux setuid 由应用在启动前按同一规则检查；拒绝时
  界面给出被拒的功能或路径。没有「不安全模式」开关，FlClash 没有对应检查。
- 桌面停止旧 sing-box 失败（Helper 拒绝、进程杀不掉）时保留它的会话，启动直接报「sing-box 未能停止」，不再在旧内核旁再起一个；
  Helper 停不掉但 pid 已不在的按已停止处理（同 FlClash 启动器）。
- Helper 只读一次 `config.json`（拒绝符号链接），检查的就是交给内核的字节：以 `sing-box run -c stdin` 从标准输入传入
  （官方 `cmd_run.go` 支持），检查后再换文件不会被内核读到。Linux 上内核以 Helper 所有者身份、只带
  `CAP_NET_ADMIN`/`CAP_NET_RAW`/`CAP_NET_BIND_SERVICE` 运行，同官方 `sing-box.service`（去掉其 `CAP_SYS_PTRACE`、
  `CAP_DAC_READ_SEARCH`），并经哈希过的文件描述符执行。Windows Helper 拒绝低完整性、AppContainer 与受限令牌的连接。
- 桌面记下自己启动的 sing-box（`sing-box/run.json`），应用崩溃或被杀后下次启动先停掉遗留的那个：提权的经 Helper 按会话停，
  直接运行的确认 pid 仍是这个 sing-box 后再发信号。
- JSON 覆写、配置扩展、`global_advanced.json`、订阅更新的配置文件、导入的规则集和桌面 `config.json` 都先写临时文件再 rename，
  照 sing-box 官方桌面守护进程（`experimental/boxdd`）的 `atomicfile.WriteFile`；中途被杀或断电留下的是旧文件而不是截断的文件。
- 桌面 `config.json` 与校验用的 `check-N.json` 含 Clash API secret、代理账号等，Linux/macOS 上以 0600 写入，同官方
  `boxdd` 写配置的权限；Windows 沿用目录 ACL。
- 配置扩展与全局进阶「附加规则」加的路由规则排在配置开头连续的 `sniff`/`resolve`/`hijack-dns` 规则之后、其余规则之前：
  sing-box 遇到 `sniff`/`resolve` 会继续匹配、遇到 `hijack-dns` 即停止（`route/route.go`），排在前面会让域名规则拿不到嗅探结果、
  或把 53 端口抢走。DNS 规则仍放在最前。
- 覆写：配置级 JSON merge；脚本覆写 JSON 进 JSON 出，`main()` 必须返回对象，在应用注入之前执行（#83、#91）。
- 启动时比较的「已应用输入」包含 JSON 覆写、配置扩展、`global_advanced.json` 和所用脚本的内容：停止时改了它们再立刻启动，
  启动后随即按新内容强制重新应用（与 Tailscale 设置同一机制），不会一直跑改之前的配置。
- 桌面本地规则集：规则集表单的「通过文件导入」把文件复制到 `<数据目录>/sing-box/rule-sets/`，配置里写相对 sing-box
  工作目录（`-D`）的路径，提权 TUN（尤其 macOS 隐私保护）也能读；已填的绝对路径不改写，在数据目录之外时列表和表单
  给出提示。Android 不变，仍手填路径。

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

## CI 与发版

- 发版 job 只在 `koko123as/fk-box` 的 tag 推送时触发；Homebrew cask 为 `mewbox.rb`，F-Droid 推到
  `koko123as/MewBox-fdroid-repo`。
- 产物命名 `MewBox-<版本>-<平台>...`，预发布使用 `vX.Y.Z-pre.N` tag。
- `screenshots` 工作流生成 UI 截图用于自查。
