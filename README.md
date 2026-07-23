# PayClock —— macOS 状态栏「今日已赚」

一个常驻 macOS 菜单栏的小工具，实时显示你「今天上班到现在挣了多少钱」。

![menubar](https://img.shields.io/badge/macOS-13%2B-blue) ![swift](https://img.shields.io/badge/Swift-AppKit-orange) ![license](https://img.shields.io/badge/license-MIT-green)

## 许可证

本项目基于 **MIT License** 开源。你可以自由查看、修改、分发、商用，只需保留原始版权声明与许可证文件。软件按「原样」提供，作者不对任何使用后果承担责任。详见仓库根目录的 [`LICENSE`](./LICENSE) 文件。

## 功能

- **实时计薪**：配置月薪 + 上下班时间 + 每周工作天数后，按秒实时显示今日已赚金额。
- **两种增长方式**：
  - 连续平滑增长（每 0.2s 刷新）
  - 固定间隔跳动（间隔秒数可配置）
- **两种显示形态**：
  - 常驻状态栏显示数字
  - 只显示图标，点击后弹出金额气泡
- **下班后模式可切换**：
  - 冻结在今日应得总额
  - 继续增长算加班
- **计薪周期可配置**：如每月 23 号 → 次月 22 号（或自然月），用于统计「本周期累计」与「距发薪日」。
- **休息日自动暂停**：
  - 周末自动暂停
  - 法定节假日自动暂停（内置 2026 年调休/补班表，可编辑）
- **午休不计薪**：可配置午休区间。
- **更多**：今日应得、今日进度%、距下班倒计时、本周期累计、货币符号与小数位可配、开机自启。

## 计算逻辑

```
月计薪天数 M = 每周工作天数 × 52 ÷ 12   (如每周 5 天 ≈ 21.75 天/月)
日薪 D = 月薪 ÷ M
每日有效工作秒数 = (下班 - 上班) - 午休
每秒工资 r = D ÷ 每日有效工作秒数
今日已赚 = 已工作有效秒数 × r
  · 冻结模式：下班后封顶为当日 D
  · 加班模式：下班后继续按 r 累加
```

## 构建

需要 macOS 13+ 与 Swift（Command Line Tools 即可，无需完整 Xcode）。

```bash
cd PayClock
./build_app.sh
```

产物为 `PayClock.app`，双击即可运行。

## 使用

1. 双击 `PayClock.app`，菜单栏出现 ¥ 图标。
2. 首次运行会弹出**设置引导向导**（4 步：欢迎 → 薪资工时 → 工作时间 → 偏好），按提示填完即可开始；之后可随时在右键菜单「设置」里修改。
3. **左键**点击：图标模式下弹出金额气泡；数字模式下弹出菜单。
4. **右键**点击：始终弹出菜单（今日已赚 / 应得 / 进度 / 倒计时 / 本周期累计 / 设置 / 退出）。

## 首次打开提示

App 未做 Apple 公证签名（个人开发者 $99/年），所以首次打开会被 Gatekeeper 拦截，提示「无法打开，因为无法验证开发者」。这是正常现象，**不影响安全**，两种解法：

- **方法一（推荐）**：打开 **系统设置 → 隐私与安全性**，滚动到底部，在 PayClock 下方点「仍要打开」，再确认一次即可。
- **方法二（终端）**：在终端执行（若放在「应用程序」里）：
  ```bash
  xattr -dr com.apple.quarantine /Applications/PayClock.app
  ```
  回车后隔离属性即被移除，再次双击即可打开。

> 小贴士：App 首次启动的**设置引导向导欢迎页**也内置了这段说明，并带一个「复制命令」按钮，可一键复制你本机的完整路径命令。

## 自定义节假日

节假日/调休无法用公式推算，内置了 2026 年数据。跨年或需调整时，编辑
`Sources/PayClock/HolidayCalendar.swift` 中的 `holidays`（放假日）与
`makeupWorkdays`（补班日），然后重新运行 `./build_app.sh`。

## 目录结构

```
PayClock/
├── Package.swift
├── build_app.sh                  # 编译 + 组装 .app
├── AppIcon.icns
├── Sources/PayClock/
│   ├── main.swift                # 入口（accessory 模式）
│   ├── AppDelegate.swift         # 状态栏、定时器、菜单、气泡
│   ├── EarningsCalculator.swift  # 计薪核心
│   ├── PayPeriod.swift           # 计薪周期
│   ├── Settings.swift            # 配置 + UserDefaults
│   ├── SettingsView.swift        # SwiftUI 设置窗口
│   ├── SetupView.swift          # 首次启动设置引导向导（4 步）
│   ├── PopoverView.swift         # 金额气泡
│   └── HolidayCalendar.swift     # 周末 + 节假日/调休表
└── PayClock.app                  # 构建产物
```
