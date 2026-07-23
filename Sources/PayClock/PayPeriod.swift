import Foundation

/// 计薪周期计算：起止日期、跨月边界、周期累计、距发薪日
struct PayPeriod {
    let settings: Settings
    private let cal = Calendar(identifier: .gregorian)

    init(settings: Settings = .shared) {
        self.settings = settings
    }

    /// 返回包含 date 的计薪周期 [start, end]（均为当天 0 点；end 为周期最后一天）
    func period(containing date: Date) -> (start: Date, end: Date) {
        let startDay = settings.payPeriodStartDay
        let day = cal.component(.day, from: date)
        let base = cal.startOfDay(for: date)

        // 周期起始月：若当前日 >= startDay，则本月为起始；否则上月为起始
        var startComponents = cal.dateComponents([.year, .month], from: base)
        if day < startDay {
            // 回退到上一个月
            if let prev = cal.date(byAdding: .month, value: -1, to: base) {
                startComponents = cal.dateComponents([.year, .month], from: prev)
            }
        }
        startComponents.day = startDay
        let start = cal.date(from: startComponents) ?? base

        // 结束 = 下个月同起始日 - 1 天
        let nextStart = cal.date(byAdding: .month, value: 1, to: start) ?? start
        let end = cal.date(byAdding: .day, value: -1, to: nextStart) ?? start

        return (cal.startOfDay(for: start), cal.startOfDay(for: end))
    }

    /// 本周期内的计薪工作日日期列表
    func workdays(in date: Date = Date()) -> [Date] {
        let (start, end) = period(containing: date)
        var result: [Date] = []
        var cursor = start
        while cursor <= end {
            if HolidayCalendar.isWorkday(cursor,
                                         skipWeekend: settings.skipWeekend,
                                         skipHoliday: settings.skipHoliday) {
                result.append(cursor)
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return result
    }

    /// 本周期累计已赚：已过完整工作日按整日日薪 + 今日实时已赚
    func earnedThisPeriod(now: Date = Date(), calculator: EarningsCalculator) -> Double {
        let today = cal.startOfDay(for: now)
        let days = workdays(in: now)
        var total = 0.0
        for d in days {
            if d < today {
                total += calculator.dailySalary
            } else if d == today {
                total += calculator.earnedToday(at: now)
            }
            // d > today 尚未到来，不计
        }
        return total
    }

    /// 本周期应发总额（全部工作日 × 日薪）
    func expectedThisPeriod(now: Date = Date(), calculator: EarningsCalculator) -> Double {
        Double(workdays(in: now).count) * calculator.dailySalary
    }

    /// 距发薪日天数（周期结束日的次日为发薪日），返回自然日天数
    func daysUntilPayday(now: Date = Date()) -> Int {
        let (_, end) = period(containing: now)
        let payday = cal.date(byAdding: .day, value: 1, to: end) ?? end
        let today = cal.startOfDay(for: now)
        let comps = cal.dateComponents([.day], from: today, to: payday)
        return max(comps.day ?? 0, 0)
    }

    /// 周期区间的可读描述，如 "07-23 ~ 08-22"
    func periodDescription(now: Date = Date()) -> String {
        let (start, end) = period(containing: now)
        let f = DateFormatter()
        f.dateFormat = "MM-dd"
        return "\(f.string(from: start)) ~ \(f.string(from: end))"
    }
}
