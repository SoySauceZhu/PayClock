import Foundation

/// 增长方式
enum GrowthMode: Int {
    case continuous = 0   // 连续平滑增长
    case ticking = 1      // 固定间隔跳动
}

/// 状态栏显示形态
enum DisplayMode: Int {
    case number = 0       // 直接显示数字
    case hiddenClick = 1  // 隐藏，点击显示金额
    case hiddenHover = 2  // 隐藏，hover 就地显示数字，点击显示气泡
}

/// 下班后处理模式
enum AfterWorkMode: Int {
    case freeze = 0       // 冻结在今日应得总额
    case overtime = 1     // 继续增长算加班
}

/// 全局配置，读写 UserDefaults
final class Settings {
    static let shared = Settings()

    private let d = UserDefaults.standard

    private enum Key {
        static let monthlySalary = "monthlySalary"
        static let workDaysPerWeek = "workDaysPerWeek"
        static let startHour = "startHour"
        static let startMinute = "startMinute"
        static let endHour = "endHour"
        static let endMinute = "endMinute"
        static let payPeriodStartDay = "payPeriodStartDay"
        static let lunchEnabled = "lunchEnabled"
        static let lunchStartHour = "lunchStartHour"
        static let lunchStartMinute = "lunchStartMinute"
        static let lunchEndHour = "lunchEndHour"
        static let lunchEndMinute = "lunchEndMinute"
        static let growthMode = "growthMode"
        static let tickInterval = "tickInterval"
        static let displayMode = "displayMode"
        static let afterWorkMode = "afterWorkMode"
        static let currencySymbol = "currencySymbol"
        static let decimalPlaces = "decimalPlaces"
        static let skipWeekend = "skipWeekend"
        static let skipHoliday = "skipHoliday"
        static let launchAtLogin = "launchAtLogin"
        static let configured = "configured"
    }

    private init() {
        // 首次运行写入默认值
        d.register(defaults: [
            Key.monthlySalary: 10000.0,
            Key.workDaysPerWeek: 5,
            Key.startHour: 9,
            Key.startMinute: 0,
            Key.endHour: 18,
            Key.endMinute: 0,
            Key.payPeriodStartDay: 1,
            Key.lunchEnabled: true,
            Key.lunchStartHour: 12,
            Key.lunchStartMinute: 0,
            Key.lunchEndHour: 13,
            Key.lunchEndMinute: 30,
            Key.growthMode: GrowthMode.continuous.rawValue,
            Key.tickInterval: 1.0,
            Key.displayMode: DisplayMode.number.rawValue,
            Key.afterWorkMode: AfterWorkMode.freeze.rawValue,
            Key.currencySymbol: "¥",
            Key.decimalPlaces: 2,
            Key.skipWeekend: true,
            Key.skipHoliday: true,
            Key.launchAtLogin: false
        ])
    }

    // MARK: - 基础配置
    var monthlySalary: Double {
        get { d.double(forKey: Key.monthlySalary) }
        set { d.set(newValue, forKey: Key.monthlySalary) }
    }

    var workDaysPerWeek: Int {
        get { d.integer(forKey: Key.workDaysPerWeek) }
        set { d.set(min(max(newValue, 1), 7), forKey: Key.workDaysPerWeek) }
    }

    var startHour: Int {
        get { d.integer(forKey: Key.startHour) }
        set { d.set(newValue, forKey: Key.startHour) }
    }
    var startMinute: Int {
        get { d.integer(forKey: Key.startMinute) }
        set { d.set(newValue, forKey: Key.startMinute) }
    }
    var endHour: Int {
        get { d.integer(forKey: Key.endHour) }
        set { d.set(newValue, forKey: Key.endHour) }
    }
    var endMinute: Int {
        get { d.integer(forKey: Key.endMinute) }
        set { d.set(newValue, forKey: Key.endMinute) }
    }

    /// 计薪周期起始日（1-28）。如 23 表示本月 23 号 → 次月 22 号
    var payPeriodStartDay: Int {
        get { d.integer(forKey: Key.payPeriodStartDay) }
        set { d.set(min(max(newValue, 1), 28), forKey: Key.payPeriodStartDay) }
    }

    // MARK: - 午休
    var lunchEnabled: Bool {
        get { d.bool(forKey: Key.lunchEnabled) }
        set { d.set(newValue, forKey: Key.lunchEnabled) }
    }
    var lunchStartHour: Int {
        get { d.integer(forKey: Key.lunchStartHour) }
        set { d.set(newValue, forKey: Key.lunchStartHour) }
    }
    var lunchStartMinute: Int {
        get { d.integer(forKey: Key.lunchStartMinute) }
        set { d.set(newValue, forKey: Key.lunchStartMinute) }
    }
    var lunchEndHour: Int {
        get { d.integer(forKey: Key.lunchEndHour) }
        set { d.set(newValue, forKey: Key.lunchEndHour) }
    }
    var lunchEndMinute: Int {
        get { d.integer(forKey: Key.lunchEndMinute) }
        set { d.set(newValue, forKey: Key.lunchEndMinute) }
    }

    // MARK: - 显示与增长
    var growthMode: GrowthMode {
        get { GrowthMode(rawValue: d.integer(forKey: Key.growthMode)) ?? .continuous }
        set { d.set(newValue.rawValue, forKey: Key.growthMode) }
    }
    /// 跳动模式的间隔秒数
    var tickInterval: Double {
        get { max(d.double(forKey: Key.tickInterval), 0.1) }
        set { d.set(max(newValue, 0.1), forKey: Key.tickInterval) }
    }
    var displayMode: DisplayMode {
        get { DisplayMode(rawValue: d.integer(forKey: Key.displayMode)) ?? .number }
        set { d.set(newValue.rawValue, forKey: Key.displayMode) }
    }
    var afterWorkMode: AfterWorkMode {
        get { AfterWorkMode(rawValue: d.integer(forKey: Key.afterWorkMode)) ?? .freeze }
        set { d.set(newValue.rawValue, forKey: Key.afterWorkMode) }
    }

    // MARK: - 格式
    var currencySymbol: String {
        get { d.string(forKey: Key.currencySymbol) ?? "¥" }
        set { d.set(newValue, forKey: Key.currencySymbol) }
    }
    var decimalPlaces: Int {
        get { min(max(d.integer(forKey: Key.decimalPlaces), 0), 10) }
        set { d.set(min(max(newValue, 0), 10), forKey: Key.decimalPlaces) }
    }

    // MARK: - 休息日
    var skipWeekend: Bool {
        get { d.bool(forKey: Key.skipWeekend) }
        set { d.set(newValue, forKey: Key.skipWeekend) }
    }
    var skipHoliday: Bool {
        get { d.bool(forKey: Key.skipHoliday) }
        set { d.set(newValue, forKey: Key.skipHoliday) }
    }

    var launchAtLogin: Bool {
        get { d.bool(forKey: Key.launchAtLogin) }
        set { d.set(newValue, forKey: Key.launchAtLogin) }
    }

    var configured: Bool {
        get { d.bool(forKey: Key.configured) }
        set { d.set(newValue, forKey: Key.configured) }
    }
}
