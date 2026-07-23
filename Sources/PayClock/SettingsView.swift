import SwiftUI

struct SettingsView: View {
    private let s = Settings.shared

    // 本地状态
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

    @State private var currencySymbol: String = "¥"
    @State private var decimalPlaces: Int = 2

    @State private var skipWeekend: Bool = true
    @State private var skipHoliday: Bool = true
    @State private var launchAtLogin: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                group("薪资与工时") {
                    field("月薪", systemImage: "banknote") {
                        TextField("如 10000", text: $monthlySalary)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)
                    }
                    field("每周工作天数", systemImage: "calendar") {
                        Stepper(value: $workDaysPerWeek, in: 1...7) {
                            Text("\(workDaysPerWeek) 天")
                        }.frame(width: 140)
                    }
                    field("上班时间", systemImage: "sunrise") {
                        DatePicker("", selection: $startTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    field("下班时间", systemImage: "sunset") {
                        DatePicker("", selection: $endTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                    }
                    field("计薪周期起始日", systemImage: "calendar.badge.clock") {
                        Stepper(value: $payPeriodStartDay, in: 1...28) {
                            Text("每月 \(payPeriodStartDay) 号")
                        }.frame(width: 160)
                    }
                    Text("如设为 23，周期为本月 23 号 → 次月 22 号")
                        .font(.caption).foregroundColor(.secondary)
                }

                group("午休") {
                    Toggle("启用午休（该时段不计薪）", isOn: $lunchEnabled)
                    if lunchEnabled {
                        field("午休开始", systemImage: "cup.and.saucer") {
                            DatePicker("", selection: $lunchStart, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                        field("午休结束", systemImage: "cup.and.saucer.fill") {
                            DatePicker("", selection: $lunchEnd, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                        }
                    }
                }

                group("显示与增长") {
                    field("增长方式", systemImage: "waveform.path.ecg") {
                        Picker("", selection: $growthMode) {
                            Text("连续增长").tag(0)
                            Text("间隔跳动").tag(1)
                        }.labelsHidden().frame(width: 160)
                    }
                    if growthMode == 1 {
                        field("跳动间隔(秒)", systemImage: "timer") {
                            TextField("1", text: $tickInterval)
                                .textFieldStyle(.roundedBorder).frame(width: 80)
                        }
                    }
                    field("显示形态", systemImage: "menubar.rectangle") {
                        Picker("", selection: $displayMode) {
                            Text("直接显示").tag(0)
                            Text("隐藏，点击显示").tag(1)
                            Text("隐藏，hover 显示数字，点击显示气泡").tag(2)
                        }.labelsHidden().frame(width: 200)
                    }
                    field("下班后", systemImage: "moon.stars") {
                        Picker("", selection: $afterWorkMode) {
                            Text("冻结").tag(0)
                            Text("算加班").tag(1)
                        }.labelsHidden().frame(width: 160)
                    }
                    field("货币符号", systemImage: "dollarsign.circle") {
                        TextField("¥", text: $currencySymbol)
                            .textFieldStyle(.roundedBorder).frame(width: 60)
                    }
                    field("小数位数", systemImage: "number") {
                        Stepper(value: $decimalPlaces, in: 0...10) {
                            Text("\(decimalPlaces) 位")
                        }.frame(width: 120)
                    }
                }

                group("休息日与其他") {
                    Toggle("周末自动暂停", isOn: $skipWeekend)
                    Toggle("法定节假日自动暂停（内置 2026 调休表）", isOn: $skipHoliday)
                    Toggle("开机自动启动", isOn: $launchAtLogin)
                }

                HStack {
                    Spacer()
                    Button("保存") { save() }
                        .keyboardShortcut(.defaultAction)
                }
                .padding(.top, 4)
            }
            .padding(20)
        }
        .frame(width: 420, height: 560)
        .onAppear(perform: load)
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

    // MARK: - 读写
    private func time(_ h: Int, _ m: Int) -> Date {
        Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) ?? Date()
    }
    private func comps(_ d: Date) -> (Int, Int) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0, c.minute ?? 0)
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
        currencySymbol = s.currencySymbol
        decimalPlaces = s.decimalPlaces
        skipWeekend = s.skipWeekend
        skipHoliday = s.skipHoliday
        launchAtLogin = s.launchAtLogin
    }

    private func save() {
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
        s.currencySymbol = currencySymbol.isEmpty ? "¥" : currencySymbol
        s.decimalPlaces = decimalPlaces
        s.skipWeekend = skipWeekend
        s.skipHoliday = skipHoliday
        s.launchAtLogin = launchAtLogin
        s.configured = true

        NotificationCenter.default.post(name: .payClockSettingsChanged, object: nil)

        // 关闭设置窗口
        NSApp.keyWindow?.close()
    }
}
