import SwiftUI

/// 图标模式下点击弹出的金额气泡
struct EarningsPopoverView: View {
    weak var delegate: AppDelegate?
    var tick: Date = Date()

    private var calc: EarningsCalculator { EarningsCalculator() }
    private var pp: PayPeriod { PayPeriod() }

    var body: some View {
        let now = Date()
        let status = calc.status(at: now)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "yensign.circle.fill")
                    .foregroundColor(.orange)
                Text("今日已赚")
                    .font(.headline)
            }
            Text(status == .restDay ? "休息中 🌴" : calc.format(calc.earnedToday(at: now)))
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.primary)

            Divider()

            row("今日应得", calc.format(calc.dailySalary))
            row("今日进度", String(format: "%.1f%%", calc.progress(at: now) * 100))
            row("本周期累计", calc.format(pp.earnedThisPeriod(now: now, calculator: calc)))
            row("距发薪日", "\(pp.daysUntilPayday(now: now)) 天")

            Divider()
            HStack {
                Button("设置…") { delegate?.openSettings() }
                Spacer()
                Button("退出") { NSApp.terminate(nil) }
            }
            .font(.caption)
        }
        .padding(16)
        .frame(width: 240)
        // 依赖 tick 触发刷新
        .id(tick)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundColor(.secondary)
            Spacer()
            Text(value).fontWeight(.medium)
        }
        .font(.subheadline)
    }
}
