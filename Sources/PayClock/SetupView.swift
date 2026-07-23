import SwiftUI
import AppKit

/// 首次启动的设置引导向导（分步骤）。完成后写入配置并关闭窗口。
struct SetupView: View {
    private let s = Settings.shared
    let onFinish: () -> Void

    // 本地状态（初始化时从 Settings 读取，保留已有配置）
    @State private var step = 0
    @State private var copied = false

    @State private var monthlySalary: String = ""
    @State private var workDaysPerWeek: Int = 5
    @State private var startTime: Date = Date()
    @State private var endTime: Date = Date()
    @State private var payPeriodStartDay: Int = 1

    @State private var lunchEnabled: Bool = true
    @State private var lunchStart: Date = Date()
    @State private var lunchEnd: Date = Date()

    @State private var growthMode: Int = 0
    @State private var tickInterval: String = "1"
    @State private var displayMode: Int = 0
    @State private var afterWorkMode: Int = 0

    private let steps = ["欢迎", "薪资与工时", "工作时间", "偏好与完成"]

    var body: some View {
        VStack(spacing: 0) {
            // 顶部进度
            HStack(spacing: 6) {
                ForEach(0..<steps.count, id: \.self) { i in
                    Circle()
                        .fill(i <= step ? Color.accentColor : Color(NSColor.separatorColor))
                        .frame(width: 9, height: 9)
                }
                Spacer()
                Text("第 \(step + 1) / \(steps.count) 步 · \(steps[step])")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 8)

            Divider()

            // 内容
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch step {
                    case 0: welcomeStep
                    case 1: salaryStep
                    case 2: timeStep
                    case 3: preferenceStep
                    default: EmptyView()
                    }
                }
                .padding(20)
            }

            Divider()

            // 底部按钮
            HStack {
                if step > 0 {
                    Button("上一步") { withAnimation { step -= 1 } }
                }
                Spacer()
                if step < steps.count - 1 {
                    Button("下一步") { withAnimation { step += 1 } }
                        .keyboardShortcut(.defaultAction)
                } else {
                    Button("完成并启动") { finish() }
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(.borderedProminent)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 480, height: 600)
        .onAppear(perform: load)
    }

    // MARK: - 步骤内容
    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "yensign.circle.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(.yellow, .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text("欢迎使用 PayClock").font(.title2.bold())
                    Text("常驻菜单栏，实时显示你今天挣了多少钱").font(.subheadline).foregroundStyle(.secondary)
                }
            }

            Text("接下来用 3 步完成配置，即可开始。整个过程不到 1 分钟。")
                .font(.callout)

            // macOS 安全提示卡片
            VStack(alignment: .leading, spacing: 8) {
                Label("首次打开提示「无法验证开发者 / 不安全」？", systemImage: "exclamationmark.shield")
                    .font(.headline)
                Text("这是正常现象——本 App 是个人开发、未购买苹果开发者签名（$99/年）和公证，所以 macOS 会拦截。两种解法：")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 4) {
                    Text("方法一（推荐）：打开「系统设置 → 隐私与安全性」，滚动到底部，在 PayClock 下方点「仍要打开」，再点一次确认即可。")
                        .font(.callout)
                    Text("方法二（终端）：打开「终端」粘贴下面命令回车，解除隔离后再双击打开。")
                        .font(.callout)
                }

                HStack(spacing: 8) {
                    Text("xattr -dr com.apple.quarantine \"\(appPath)\"")
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .padding(6)
                        .background(Color(NSColor.textBackgroundColor))
                        .cornerRadius(6)
                    Button(copied ? "已复制" : "复制命令") {
                        copyQuarantineCommand()
                    }
                    .disabled(copied)
                }
            }
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.4)))
        }
    }

    private var salaryStep: some View {
        group("薪资与工时") {
            field("月薪", systemImage: "banknote") {
                TextField("如 10000", text: $monthlySalary)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 130)
            }
            field("每周工作天数", systemImage: "calendar") {
                Stepper(value: $workDaysPerWeek, in: 1...7) {
                    Text("\(workDaysPerWeek) 天")
                }.frame(width: 140)
            }
            Text("日薪将自动按「月薪 ÷ (每周天数 × 52 ÷ 12)」计算。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var timeStep: some View {
        group("工作时间") {
            field("上班时间", systemImage: "sunrise") {
                DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute).labelsHidden()
            }
            field("下班时间", systemImage: "sunset") {
                DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute).labelsHidden()
            }
            Toggle("午休不计薪", isOn: $lunchEnabled)
            if lunchEnabled {
                field("午休区间", systemImage: "cup.and.saucer") {
                    HStack(spacing: 4) {
                        DatePicker("", selection: $lunchStart, displayedComponents: .hourAndMinute).labelsHidden()
                        Text("—")
                        DatePicker("", selection: $lunchEnd, displayedComponents: .hourAndMinute).labelsHidden()
                    }
                }
            }
        }
    }

    private var preferenceStep: some View {
        group("计薪周期与显示") {
            field("计薪周期起始日", systemImage: "calendar.badge.clock") {
                Stepper(value: $payPeriodStartDay, in: 1...28) {
                    Text("每月 \(payPeriodStartDay) 号")
                }.frame(width: 170)
            }
            Text("如填 23 → 周期为本月 23 号至次月 22 号。填 1 即自然月。")
                .font(.caption).foregroundStyle(.secondary)

            field("显示形态", systemImage: "menubar.dock.rectangle") {
                Picker("", selection: $displayMode) {
                    Text("直接显示数字").tag(0)
                    Text("隐藏，点击显示").tag(1)
                    Text("隐藏，hover 显示数字 / 点击显示气泡").tag(2)
                }.labelsHidden().frame(width: 200)
            }
            field("增长方式", systemImage: "chart.line.uptrend.xyaxis") {
                Picker("", selection: $growthMode) {
                    Text("连续平滑增长").tag(0)
                    Text("固定间隔跳动").tag(1)
                }.labelsHidden().frame(width: 200)
            }
            if growthMode == 1 {
                field("跳动间隔", systemImage: "timer") {
                    HStack {
                        TextField("1", text: $tickInterval).textFieldStyle(.roundedBorder).frame(width: 60)
                        Text("秒")
                    }
                }
            }
            field("下班后", systemImage: "moon.zzz") {
                Picker("", selection: $afterWorkMode) {
                    Text("冻结在应得总额").tag(0)
                    Text("继续算加班").tag(1)
                }.labelsHidden().frame(width: 200)
            }
        }
    }

    // MARK: - 读写
    private var appPath: String {
        Bundle.main.bundleURL.path
    }

    private func copyQuarantineCommand() {
        let cmd = "xattr -dr com.apple.quarantine \"\(appPath)\""
        let pb = NSPasteboard.general
        pb.declareTypes([.string], owner: nil)
        pb.setString(cmd, forType: .string)
        copied = true
    }

    private func load() {
        monthlySalary = String(format: "%g", s.monthlySalary)
        workDaysPerWeek = s.workDaysPerWeek
        startTime = time(s.startHour, s.startMinute)
        endTime = time(s.endHour, s.endMinute)
        payPeriodStartDay = s.payPeriodStartDay
        lunchEnabled = s.lunchEnabled
        lunchStart = time(s.lunchStartHour, s.lunchStartMinute)
        lunchEnd = time(s.lunchEndHour, s.lunchEndMinute)
        growthMode = s.growthMode.rawValue
        tickInterval = String(format: "%g", s.tickInterval)
        displayMode = s.displayMode.rawValue
        afterWorkMode = s.afterWorkMode.rawValue
    }

    private func finish() {
        s.monthlySalary = Double(monthlySalary) ?? s.monthlySalary
        s.workDaysPerWeek = workDaysPerWeek
        let (sh, sm) = comps(startTime); s.startHour = sh; s.startMinute = sm
        let (eh, em) = comps(endTime); s.endHour = eh; s.endMinute = em
        s.payPeriodStartDay = payPeriodStartDay
        s.lunchEnabled = lunchEnabled
        let (lsh, lsm) = comps(lunchStart); s.lunchStartHour = lsh; s.lunchStartMinute = lsm
        let (leh, lem) = comps(lunchEnd); s.lunchEndHour = leh; s.lunchEndMinute = lem
        s.growthMode = GrowthMode(rawValue: growthMode) ?? .continuous
        s.tickInterval = Double(tickInterval) ?? 1.0
        s.displayMode = DisplayMode(rawValue: displayMode) ?? .number
        s.afterWorkMode = AfterWorkMode(rawValue: afterWorkMode) ?? .freeze
        s.configured = true
        NotificationCenter.default.post(name: .payClockSettingsChanged, object: nil)
        onFinish()
    }

    // MARK: - 布局辅助
    private func group<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            content()
        }
        .padding(12)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }

    private func field<Content: View>(_ label: String, systemImage: String, @ViewBuilder _ content: () -> Content) -> some View {
        HStack {
            Label(label, systemImage: systemImage)
                .frame(width: 130, alignment: .leading)
            Spacer()
            content()
        }
    }

    private func time(_ h: Int, _ m: Int) -> Date {
        Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }
    private func comps(_ d: Date) -> (Int, Int) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0, c.minute ?? 0)
    }
}
