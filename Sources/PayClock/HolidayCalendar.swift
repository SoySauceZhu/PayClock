import Foundation

/// 工作日判断：周末 + 内置节假日/调休表。
/// 调休（补班）无法用公式推算，故用可编辑的数据表。
/// 用户可自行增删下方的 holidays / makeupWorkdays。
enum HolidayCalendar {

    /// 法定节假日（放假，不计薪），格式 "yyyy-MM-dd"
    static let holidays: Set<String> = [
        // 2026 元旦
        "2026-01-01",
        // 2026 春节（2/16 除夕 - 2/22）
        "2026-02-16", "2026-02-17", "2026-02-18", "2026-02-19",
        "2026-02-20", "2026-02-21", "2026-02-22",
        // 2026 清明（4/4 - 4/6）
        "2026-04-04", "2026-04-05", "2026-04-06",
        // 2026 劳动节（5/1 - 5/5）
        "2026-05-01", "2026-05-02", "2026-05-03", "2026-05-04", "2026-05-05",
        // 2026 端午（6/19 - 6/21）
        "2026-06-19", "2026-06-20", "2026-06-21",
        // 2026 中秋（9/25 - 9/27）
        "2026-09-25", "2026-09-26", "2026-09-27",
        // 2026 国庆（10/1 - 10/7）
        "2026-10-01", "2026-10-02", "2026-10-03", "2026-10-04",
        "2026-10-05", "2026-10-06", "2026-10-07"
    ]

    /// 调休补班日（虽是周末但需上班，计薪），格式 "yyyy-MM-dd"
    static let makeupWorkdays: Set<String> = [
        // 2026 春节补班
        "2026-02-14", "2026-02-28",
        // 2026 劳动节补班
        "2026-05-09",
        // 2026 国庆补班
        "2026-10-10"
    ]

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(for date: Date) -> String {
        fmt.string(from: date)
    }

    /// 是否为周末（周六/周日）
    static func isWeekend(_ date: Date) -> Bool {
        let wd = Calendar.current.component(.weekday, from: date)
        return wd == 1 || wd == 7 // 1=周日 7=周六
    }

    /// 综合判断该日期是否为「计薪工作日」
    /// - skipWeekend: 是否跳过周末
    /// - skipHoliday: 是否跳过法定节假日
    static func isWorkday(_ date: Date, skipWeekend: Bool, skipHoliday: Bool) -> Bool {
        let k = key(for: date)
        // 调休补班：即使是周末也算工作日
        if makeupWorkdays.contains(k) {
            return true
        }
        if skipHoliday && holidays.contains(k) {
            return false
        }
        if skipWeekend && isWeekend(date) {
            return false
        }
        return true
    }
}
