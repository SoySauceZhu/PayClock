import AppKit
import SwiftUI
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private var settingsWindow: NSWindow?
    private var setupWindow: NSWindow?
    private let popover = NSPopover()

    private let settings = Settings.shared
    private var calculator: EarningsCalculator { EarningsCalculator(settings: settings) }
    private var payPeriod: PayPeriod { PayPeriod(settings: settings) }

    // 状态
    private var hoveringButton = false // 鼠标是否悬停在状态栏按钮上（hiddenHover 模式用于就地显示数字）
    private var popoverPinned = false  // 点击固定气泡
    private var hoverMonitor: Any?     // 全局鼠标移动监听
    private var hoverCloseTask: DispatchWorkItem? // 优雅关闭延时任务

    // 菜单动态项引用
    private var earnedItem: NSMenuItem!
    private var dailyItem: NSMenuItem!
    private var progressItem: NSMenuItem!
    private var countdownItem: NSMenuItem!
    private var periodItem: NSMenuItem!
    private var paydayItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "yensign.circle", accessibilityDescription: "PayClock")
            button.imagePosition = .imageLeading
            button.action = #selector(statusItemClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        setupHoverMonitor()
        buildMenu()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: EarningsPopoverView(delegate: self))

        refresh()
        restartTimer()

        // 首次运行打开设置引导向导
        if !settings.configured {
            openSetup()
        }

        // 监听设置变更（跨进程/窗口）
        NotificationCenter.default.addObserver(self,
            selector: #selector(settingsChanged),
            name: .payClockSettingsChanged, object: nil)
    }

    // MARK: - 定时器
    private func restartTimer() {
        timer?.invalidate()
        let interval: TimeInterval
        switch settings.growthMode {
        case .continuous:
            interval = 0.2   // 每秒 5 次，平滑连续增长（用户要求）
        case .ticking:
            interval = settings.tickInterval
        }
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        if let timer = timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    @objc private func settingsChanged() {
        applyLaunchAtLogin()
        restartTimer()
        hoveringButton = false
        refresh()
        // 切到直接显示模式时，关闭可能打开的隐藏气泡
        if settings.displayMode == .number && popover.isShown {
            cancelHoverClose()
            popover.performClose(nil)
            popoverPinned = false
        }
    }

    // MARK: - 刷新显示
    private var tickCount = 0
    func refresh() {
        tickCount += 1
        let now = Date()
        let calc = calculator
        let status = calc.status(at: now)
        let earned = calc.earnedToday(at: now)
        let text = calc.format(earned)

        guard let button = statusItem.button else { return }

        // 状态栏标题：仅在内容变化时才赋值，避免无谓的菜单栏重布局
        let desiredTitle: String
        switch settings.displayMode {
        case .number:
            button.image = NSImage(systemSymbolName: "yensign.circle", accessibilityDescription: "PayClock")
            desiredTitle = status == .restDay ? " 休息中" : " " + text
        case .hiddenClick:
            button.image = NSImage(systemSymbolName: "yensign.circle", accessibilityDescription: "PayClock")
            desiredTitle = " ****"
        case .hiddenHover:
            button.image = NSImage(systemSymbolName: "yensign.circle", accessibilityDescription: "PayClock")
            let reveal = hoveringButton && !popoverPinned
            desiredTitle = reveal ? " " + text : " ****"
        }
        if button.title != desiredTitle {
            button.title = desiredTitle
        }

        // 菜单项：隐藏时无需高频重算，降到 1Hz（5Hz 刷新下每 5 次更新 1 次）
        if tickCount % 5 == 0 {
            earnedItem?.title = "今日已赚：\(text)"
            dailyItem?.title = "今日应得：\(calc.format(calc.dailySalary))"
            progressItem?.title = String(format: "今日进度：%.1f%%", calc.progress(at: now) * 100)

            let remain = calc.secondsUntilOffWork(at: now)
            if status == .restDay {
                countdownItem?.title = "今天休息，好好放松 🌴"
            } else if status == .afterWork {
                countdownItem?.title = settings.afterWorkMode == .overtime ? "加班中… 💪" : "已下班，收工！🎉"
            } else if status == .beforeWork {
                countdownItem?.title = "还没上班哦 ☕️"
            } else {
                let h = remain / 3600, m = (remain % 3600) / 60, s = remain % 60
                countdownItem?.title = String(format: "距下班：%02d:%02d:%02d", h, m, s)
            }

            let pp = payPeriod
            periodItem?.title = "本周期累计：\(calc.format(pp.earnedThisPeriod(now: now, calculator: calc)))"
            paydayItem?.title = "周期 \(pp.periodDescription(now: now))，距发薪 \(pp.daysUntilPayday(now: now)) 天"
        }

        // 更新气泡视图（仅当气泡可见时，避免空转重算浪费 CPU）
        if popover.isShown,
           let host = popover.contentViewController as? NSHostingController<EarningsPopoverView> {
            host.rootView.tick = Date()
        }
    }

    // MARK: - 菜单
    private func buildMenu() {
        let menu = NSMenu()
        earnedItem = NSMenuItem(title: "今日已赚：--", action: nil, keyEquivalent: "")
        dailyItem = NSMenuItem(title: "今日应得：--", action: nil, keyEquivalent: "")
        progressItem = NSMenuItem(title: "今日进度：--", action: nil, keyEquivalent: "")
        countdownItem = NSMenuItem(title: "距下班：--", action: nil, keyEquivalent: "")
        periodItem = NSMenuItem(title: "本周期累计：--", action: nil, keyEquivalent: "")
        paydayItem = NSMenuItem(title: "距发薪：--", action: nil, keyEquivalent: "")

        menu.addItem(earnedItem)
        menu.addItem(dailyItem)
        menu.addItem(progressItem)
        menu.addItem(countdownItem)
        menu.addItem(.separator())
        menu.addItem(periodItem)
        menu.addItem(paydayItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "设置…", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "退出 PayClock", action: #selector(quit), keyEquivalent: "q"))

        for item in menu.items where item.action != nil {
            item.target = self
        }
        // 不直接把 menu 挂给 statusItem，改由点击事件区分左右键
        self.contextMenu = menu
    }

    private var contextMenu: NSMenu?

    @objc private func statusItemClicked() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            // 左键：图标模式点击固定/取消气泡；数字模式弹菜单
            switch settings.displayMode {
            case .hiddenClick, .hiddenHover:
                popoverPinned.toggle()
                if popoverPinned {
                    showPopover()
                } else {
                    closePopover()
                }
            case .number:
                showMenu()
            }
        }
    }

    // MARK: - Hover：hiddenHover 模式就地显示数字
    private func setupHoverMonitor() {
        guard hoverMonitor == nil else { return }
        hoverMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.handleMouseMoved(NSEvent.mouseLocation)
            return event
        }
    }

    private func handleMouseMoved(_ loc: NSPoint) {
        // 仅 hiddenHover 模式：悬停按钮时把 **** 就地变成数字，移开恢复 ****
        guard settings.displayMode == .hiddenHover else { return }
        let onButton = pointInside(loc, buttonFrameOnScreen())
        if onButton, !hoveringButton {
            hoveringButton = true
            refresh()
        } else if !onButton, hoveringButton {
            hoveringButton = false
            refresh()
        }
    }

    private func buttonFrameOnScreen() -> NSRect? {
        guard let btn = statusItem.button, let win = btn.window else { return nil }
        let rectInWindow = btn.convert(btn.bounds, to: nil)
        return win.convertToScreen(rectInWindow)
    }

    private func pointInside(_ p: NSPoint, _ r: NSRect?) -> Bool {
        guard let r = r else { return false }
        return r.contains(p)
    }

    private func cancelHoverClose() {
        hoverCloseTask?.cancel()
        hoverCloseTask = nil
    }

    private func showMenu() {
        guard let menu = contextMenu else { return }
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil // 用完清空，避免影响下次点击判断
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        refresh()
        if !popover.isShown {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            // 等布局完成再贴齐，避免拿到未定稿的窗口 frame
            DispatchQueue.main.async { self.repositionPopover() }
        }
        // 仅点击固定时才抢焦点，hover 不干扰其他窗口
        if popoverPinned {
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    /// 弹出后手动贴齐：气泡落在按钮正下方（顶边距按钮底边 2px），水平居中对齐按钮
    private func repositionPopover() {
        guard let win = popover.contentViewController?.view.window,
              let button = statusItem.button,
              let btnWin = button.window else { return }
        var frame = win.frame
        let btnInWin = button.convert(button.bounds, to: nil) // 窗口坐标
        let btnScreen = btnWin.convertToScreen(btnInWin)      // 屏幕坐标（原点左下）
        // 状态栏在屏幕最上方：气泡应向下延伸，顶边贴按钮底边（留 2px 缝隙），而非向上顶出屏幕
        frame.origin.y = btnScreen.minY - frame.height - 2
        frame.origin.x = btnScreen.midX - frame.width / 2
        // 安全夹取，避免超出屏幕
        if let screen = win.screen {
            let visible = screen.visibleFrame
            frame.origin.y = max(frame.origin.y, visible.minY)
            frame.origin.x = min(max(frame.origin.x, visible.minX),
                                 visible.maxX - frame.width)
        }
        win.setFrame(frame, display: true)
    }

    private func closePopover() {
        cancelHoverClose()
        if popover.isShown {
            popover.performClose(nil)
        }
    }

    // MARK: - 设置窗口
    @objc func openSettings() {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: SettingsView())
            let window = NSWindow(contentViewController: hosting)
            window.title = "PayClock 设置"
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 420, height: 560))
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: - 首次设置引导向导
    private func openSetup() {
        if setupWindow == nil {
            let hosting = NSHostingController(rootView: SetupView(onFinish: { [weak self] in
                self?.setupWindow?.close()
                self?.setupWindow = nil
            }))
            let window = NSWindow(contentViewController: hosting)
            window.title = "PayClock 设置引导"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            setupWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        setupWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: - 开机自启
    private func applyLaunchAtLogin() {
        guard #available(macOS 13.0, *) else { return }
        do {
            if settings.launchAtLogin {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            NSLog("PayClock launchAtLogin error: \(error)")
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

extension Notification.Name {
    static let payClockSettingsChanged = Notification.Name("payClockSettingsChanged")
}
