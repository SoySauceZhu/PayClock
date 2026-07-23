import Foundation

/// 计薪核心逻辑
struct EarningsCalculator {
    let settings: Settings

    init(settings: Settings = .shared) {
        self.settings = settings
    }

    /// 月计薪天数 = 每周工作天数 × 52 / 12
    var payDaysPerMonth: Double {
        Double(settings.workDaysPerWeek) * 52.0 / 12.0
    }

    /// 日薪
    var dailySalary: Double {
        guard payDaysPerMonth > 0 else { return 0 }
        return settings.monthlySalary / payDaysPerMonth
    }

    /// 午休时长（秒）
    private var lunchSeconds: Double {
        guard settings.lunchEnabled else { return 0 }
        let start = settings.lunchStartHour * 3600 + settings.lunchStartMinute * 60
        let end = settings.lunchEndHour * 3600 + settings.lunchEndMinute * 60
        return Double(max(end - start, 0))
    }

    /// 每日有效工作秒数（扣除午休）
    var effectiveWorkSeconds: Double {
        let start = settings.startHour * 3600 + settings.startMinute * 60
        let end = settings.endHour * 3600 + settings.endMinute * 60
        let gross = Double(max(end - start, 0))
        return max(gross - lunchSeconds, 0)
    }

    /// 每秒工资
    var perSecond: Double {
        guard effectiveWorkSeconds > 0 else { return 0 }
        return dailySalary / effectiveWorkSeconds
    }

    /// 今日工作状态
    enum WorkStatus {
        case beforeWork          // 还没上班
        case working             // 上班中
        case lunchBreak          // 午休中
        case afterWork           // 已下班
        case restDay             // 休息日（周末/节假日）
    }

    /// 某时刻在当天的秒数
    private func secondsOfDay(_ date: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        return (c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0)
    }

    /// 当前状态
    func status(at now: Date = Date()) -> WorkStatus {
        if !HolidayCalendar.isWorkday(now,
                                      skipWeekend: settings.skipWeekend,
                                      skipHoliday: settings.skipHoliday) {
            return .restDay
        }
        let sec = secondsOfDay(now)
        let start = settings.startHour * 3600 + settings.startMinute * 60
        let end = settings.endHour * 3600 + settings.endMinute * 60
        let lunchStart = settings.lunchStartHour * 3600 + settings.lunchStartMinute * 60
        let lunchEnd = settings.lunchEndHour * 3600 + settings.lunchEndMinute * 60

        if sec < start { return .beforeWork }
        if sec >= end { return .afterWork }
        if settings.lunchEnabled && sec >= lunchStart && sec < lunchEnd {
            return .lunchBreak
        }
        return .working
    }

    /// 今日已赚金额（基于分数秒，保证连续增长平滑）
    func earnedToday(at now: Date = Date()) -> Double {
        // 休息日不计薪
        if !HolidayCalendar.isWorkday(now,
                                      skipWeekend: settings.skipWeekend,
                                      skipHoliday: settings.skipHoliday) {
            return 0
        }

        let start = dateAt(hour: settings.startHour, minute: settings.startMinute)
        let end = dateAt(hour: settings.endHour, minute: settings.endMinute)
        if now <= start { return 0 }

        if now < end {
            // 上班中或午休中：分数秒有效工时 × 每秒工资
            return effectiveWorked(from: start, to: now) * perSecond
        } else {
            // 已下班
            switch settings.afterWorkMode {
            case .freeze:
                return dailySalary
            case .overtime:
                // 正常工时全额 + 超出下班点的分数秒加班 × perSecond
                return dailySalary + now.timeIntervalSince(end) * perSecond
            }
        }
    }

    /// 计算 [from, to] 区间内的有效工作秒数（扣除午休，分数秒）
    private func effectiveWorked(from start: Date, to end: Date) -> Double {
        let raw = end.timeIntervalSince(start)
        guard raw > 0 else { return 0 }
        guard settings.lunchEnabled else { return raw }
        let lunchStart = dateAt(hour: settings.lunchStartHour, minute: settings.lunchStartMinute)
        let lunchEnd = dateAt(hour: settings.lunchEndHour, minute: settings.lunchEndMinute)
        let overlapStart = max(start, lunchStart)
        let overlapEnd = min(end, lunchEnd)
        let overlap = max(overlapEnd.timeIntervalSince(overlapStart), 0)
        return max(raw - overlap, 0)
    }

    /// 今天某时刻的 Date（用于分数秒计算）
    private func dateAt(hour: Int, minute: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        comps.nanosecond = 0
        return Calendar.current.date(from: comps) ?? Date()
    }

    /// 距下班剩余秒数（>=0）
    func secondsUntilOffWork(at now: Date = Date()) -> Int {
        let sec = secondsOfDay(now)
        let end = settings.endHour * 3600 + settings.endMinute * 60
        return max(end - sec, 0)
    }

    /// 今日进度（0~1），已下班为 1
    func progress(at now: Date = Date()) -> Double {
        guard dailySalary > 0 else { return 0 }
        let earned = min(earnedToday(at: now), dailySalary)
        return min(max(earned / dailySalary, 0), 1)
    }

    /// 格式化金额
    func format(_ amount: Double) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .decimal
        nf.minimumFractionDigits = settings.decimalPlaces
        nf.maximumFractionDigits = settings.decimalPlaces
        nf.groupingSeparator = ","
        nf.usesGroupingSeparator = true
        let num = nf.string(from: NSNumber(value: amount)) ?? String(format: "%.2f", amount)
        return settings.currencySymbol + num
    }
}
