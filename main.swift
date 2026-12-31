import AppKit
import SwiftUI
import ServiceManagement

struct MonthView: View {
    let calendar = Calendar(identifier: .gregorian)
    @ObservedObject private var yearData = YearData.shared
    let today: Date
    private let availableYears: ClosedRange<Int>
    @State private var selected: Date
    @State private var hoveredDate: Date?
    @State private var choosingMonth = false
    @State private var pickerYear: Int
    @AppStorage("showLunar") private var showLunar = false

    init(today: Date) {
        self.today = today
        _selected = State(initialValue: today)
        let year = calendar.component(.year, from: today)
        availableYears = 1901...(year + 20)
        _pickerYear = State(initialValue: year)
    }

    private static let lunarDays = ["初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
                     "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
                     "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"]

    private static let lunarYearMonth: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .chinese)
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = "U年MMMM"
        return formatter
    }()

    private func dayCaption(for date: Date, term: String?) -> String {
        let solar = calendar.dateComponents([.month, .day, .weekday, .weekdayOrdinal], from: date)
        switch (solar.month, solar.day) {
        case (1, 1): return "元旦"
        case (2, 14): return "情人节"
        case (3, 8): return "妇女节"
        case (3, 12): return "植树节"
        case (4, 1): return "愚人节"
        case (5, 1): return "劳动节"
        case (5, 4): return "青年节"
        case (6, 1): return "儿童节"
        case (7, 1): return "建党节"
        case (8, 1): return "建军节"
        case (9, 10): return "教师节"
        case (10, 1): return "国庆节"
        case (12, 24): return "平安夜"
        case (12, 25): return "圣诞节"
        default: break
        }
        if solar.weekday == 1 {
            if solar.month == 5 && solar.weekdayOrdinal == 2 { return "母亲节" }
            if solar.month == 6 && solar.weekdayOrdinal == 3 { return "父亲节" }
        }

        let lunar = Calendar(identifier: .chinese)
        let parts = lunar.dateComponents([.month, .day], from: date)
        // 传统节日按非闰月计算，否则闰月会让同一个节日再出现一次。
        if parts.isLeapMonth != true {
            switch (parts.month, parts.day) {
            case (1, 1): return "春节"
            case (1, 15): return "元宵节"
            case (2, 2): return "龙抬头"
            case (5, 5): return "端午节"
            case (7, 7): return "七夕节"
            case (7, 15): return "中元节"
            case (8, 15): return "中秋节"
            case (9, 9): return "重阳节"
            case (12, 8): return "腊八节"
            case (12, 23): return "北方小年"
            case (12, 24): return "南方小年"
            default: break
            }
        }
        if parts.month == 12 && parts.day! >= 29 {
            let tomorrow = calendar.date(byAdding: .day, value: 1, to: date)!
            if lunar.component(.month, from: tomorrow) == 1 { return "除夕" }
        }
        // 清明既是节气也是节日，关闭农历时仍显示节名。
        if !showLunar { return term == "清明" ? "清明" : "" }
        if let term { return term }
        if parts.day == 1 {
            return date.formatted(Date.FormatStyle(locale: Locale(identifier: "zh_CN"), calendar: lunar).month(.wide))
        }
        return Self.lunarDays[parts.day! - 1]
    }

    private func scrollColumn(_ values: ClosedRange<Int>, unit: String, selection: Int,
                              onSelect: @escaping (Int) -> Void) -> some View {
        ScrollViewReader { reader in
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(values, id: \.self) { value in
                        Button {
                            onSelect(value)
                        } label: {
                            Text(verbatim: "\(value)\(unit)")
                                .monospacedDigit()
                                .frame(maxWidth: .infinity).frame(height: 32)
                                .background {
                                    if value == selection {
                                        RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.16))
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                    }
                }
            }
            .onAppear { reader.scrollTo(selection, anchor: .center) }
        }
    }

    private func monthArrow(_ offset: Int) -> some View {
        let target = calendar.date(byAdding: .month, value: offset, to: selected)!
        return Button {
            selected = target
        } label: {
            Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                .frame(width: 36, height: 44)
                .contentShape(Rectangle())
        }
        .disabled(choosingMonth || !availableYears.contains(calendar.component(.year, from: target)))
        .keyboardShortcut(offset < 0 ? .leftArrow : .rightArrow, modifiers: .command)
        .help(offset < 0 ? "上个月（⌘←）" : "下个月（⌘→）")
    }

    var body: some View {
        let month = calendar.dateInterval(of: .month, for: selected)!.start
        let awayFromToday = !calendar.isDate(selected, inSameDayAs: today)
        let currentMonth = calendar.component(.month, from: selected)
        let start = calendar.component(.weekday, from: month) - 1
        let count = calendar.range(of: .day, in: .month, for: month)!.count
        let cellCount = (start + count + 6) / 7 * 7
        let firstDay = calendar.date(byAdding: .day, value: -start, to: month)!
        let lastDay = calendar.date(byAdding: .day, value: cellCount - 1, to: firstDay)!
        let years = calendar.component(.year, from: firstDay)...calendar.component(.year, from: lastDay)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button {
                    pickerYear = calendar.component(.year, from: selected)
                    choosingMonth.toggle()
                } label: {
                    HStack(spacing: 5) {
                        Text(verbatim: "\(calendar.component(.year, from: selected))年\(currentMonth)月")
                            .font(.system(size: 17, weight: .medium))
                        Image(systemName: choosingMonth ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.trailing, 6)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                }
                .help("跳转年月")
                .overlay(alignment: .bottomLeading) {
                    if showLunar && !choosingMonth, let date = hoveredDate {
                        let day = Self.lunarYearMonth.calendar.component(.day, from: date)
                        Text(Self.lunarYearMonth.string(from: date) + Self.lunarDays[day - 1])
                            .font(.system(size: 10)).foregroundStyle(.secondary)
                            .fixedSize()
                            .offset(y: 3)
                            .allowsHitTesting(false)
                    }
                }
                .padding(.leading, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                monthArrow(-1)
                Button {
                    selected = today
                    choosingMonth = false
                } label: {
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 4, height: 4)
                        .frame(width: 12, height: 12)
                        .overlay { Circle().strokeBorder(Color.secondary, lineWidth: 1.25) }
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .disabled(!awayFromToday && !choosingMonth)
                .keyboardShortcut("t", modifiers: .command)
                .help("回到今天（⌘T）")
                monthArrow(1)
            }
            .frame(height: 44)
            if choosingMonth {
                HStack(spacing: 8) {
                    scrollColumn(availableYears, unit: "年", selection: pickerYear) { year in
                        pickerYear = year
                    }
                    Divider()
                    scrollColumn(1...12, unit: "月", selection: currentMonth) { targetMonth in
                        let offset = (pickerYear - calendar.component(.year, from: selected)) * 12
                            + targetMonth - currentMonth
                        selected = calendar.date(byAdding: .month, value: offset, to: selected)!
                        choosingMonth = false
                    }
                }
                .frame(height: 224)
                .onExitCommand { choosingMonth = false }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                    ForEach(Array("日一二三四五六"), id: \.self) { weekday in
                        Text(String(weekday)).font(.system(size: 12)).foregroundStyle(.secondary)
                            .frame(height: 32)
                    }
                    ForEach(0..<cellCount, id: \.self) { index in
                        let date = calendar.date(byAdding: .day, value: index - start, to: month)!
                        let parts = calendar.dateComponents([.year, .month, .day], from: date)
                        let year = String(parts.year!)
                        let key = String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
                        let adjacent = parts.month != currentMonth
                        let isToday = calendar.isDate(date, inSameDayAs: today)
                        let isSelected = calendar.isDate(date, inSameDayAs: selected)
                        Button {
                            selected = date
                        } label: {
                            VStack(spacing: 1) {
                                Text(String(parts.day!)).font(.system(size: 15))
                                    .foregroundStyle(isToday && isSelected ? Color.white : (isSelected ? Color.red : Color.primary))
                                    .frame(width: 26, height: 26)
                                    .background {
                                        if isToday {
                                            Circle().fill(isSelected ? Color.red : Color.secondary.opacity(0.22))
                                        } else if isSelected {
                                            Circle().strokeBorder(Color.red, lineWidth: 1.5)
                                                .padding(-1)
                                        }
                                    }
                                    .overlay(alignment: .topTrailing) {
                                        if let label = yearData.labels["holidays-\(year)"]?[key] {
                                            Text(label).font(.system(size: 8, weight: .medium))
                                                .foregroundStyle(label == "休" ? Color.red : Color.secondary)
                                                .offset(x: 6, y: -5)
                                        }
                                    }
                                Text(dayCaption(for: date, term: yearData.labels["terms-\(year)"]?[key]))
                                    .font(.system(size: 10)).foregroundStyle(.secondary)
                                    .lineLimit(1, reservesSpace: true).minimumScaleFactor(0.85)
                                    .padding(.horizontal, 2)
                            }
                            .frame(maxWidth: .infinity).frame(height: 47)
                            .opacity(adjacent && !isToday ? 0.45 : 1)
                            .contentShape(Rectangle())
                        }
                        .disabled(!availableYears.contains(parts.year!))
                        .onHover { inside in
                            if inside && availableYears.contains(parts.year!) {
                                hoveredDate = date
                            } else if hoveredDate == date {
                                // 快速跨格时，旧格的离开事件可能晚于新格的进入事件。
                                hoveredDate = nil
                            }
                        }
                    }
                }
                .onDisappear { hoveredDate = nil }
                .onChange(of: month) { _ in hoveredDate = nil }
            }
        }
        .task(id: years) {
            for year in years where availableYears.contains(year) { yearData.refresh(year) }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 15).frame(width: 300)
        .fixedSize(horizontal: false, vertical: true)
    }
}

@MainActor
final class CalendarApp: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private let popoverBackground: NSBox = {
        let box = NSBox()
        box.boxType = .custom
        box.borderWidth = 0
        box.autoresizingMask = [.width, .height]
        box.fillColor = NSColor(name: nil) { appearance in
            if appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua {
                return NSColor(white: 0.12, alpha: 1)
            }
            return .white
        }
        return box
    }()
    // 动画中 AppKit 仍可能报告旧状态；每次点击先翻转目标，动画结束后再对齐面板。
    private var wantsPopover = false
    private var transitioning = false
    private let menu = NSMenu()
    private let login = NSMenuItem(title: "登录时启动", action: #selector(toggleLogin), keyEquivalent: "")
    private let lunar = NSMenuItem(title: "显示农历", action: #selector(toggleLunar), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let button = item.button!
        button.target = self
        button.action = #selector(click)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        popover.behavior = .transient
        popover.delegate = self
        lunar.target = self
        menu.addItem(lunar)
        login.target = self
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出月历", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        refresh()
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemTimeZoneDidChange, .NSSystemClockDidChange] {
            NotificationCenter.default.addObserver(self, selector: #selector(refreshFromNotification), name: name, object: nil)
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(refreshFromNotification), name: NSWorkspace.didWakeNotification, object: nil)
    }

    @objc nonisolated private func refreshFromNotification() {
        // 换日等通知可从后台线程送达，直接刷新菜单栏图标会触发主线程检查并退出。
        DispatchQueue.main.async { [self] in
            refresh()
        }
    }

    private func refresh() {
        let date = Date()
        let calendar = Calendar(identifier: .gregorian)
        YearData.shared.refresh(calendar.component(.year, from: date))
        let day = String(calendar.component(.day, from: date))
        let icon = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let frame = NSBezierPath(roundedRect: NSRect(x: 1, y: 1, width: 16, height: 16), xRadius: 2, yRadius: 2)
            frame.lineWidth = 1.4
            frame.stroke()
            NSBezierPath(rect: NSRect(x: 1.4, y: 13.3, width: 15.2, height: 3)).fill()
            let text = NSAttributedString(string: day, attributes: [.font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium), .foregroundColor: NSColor.black])
            text.draw(at: NSPoint(x: (18 - text.size().width) / 2, y: (14 - text.size().height) / 2))
            return true
        }
        icon.isTemplate = true
        item.button!.image = icon
        if popover.isShown, let window = popover.contentViewController?.view.window {
            // 换日会重建日历；原来没有选中控件时，避免刷新又给年月加上焦点框。
            let hadNoFocusedControl = window.firstResponder === window
            popover.contentViewController = NSHostingController(rootView: MonthView(today: Date()))
            updatePopoverBackground()
            if hadNoFocusedControl {
                popover.contentViewController?.view.window?.makeFirstResponder(nil)
            }
        }
    }

    @objc private func click() {
        let button = item.button!
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            wantsPopover = false
            updatePopover()
            lunar.state = UserDefaults.standard.bool(forKey: "showLunar") ? .on : .off
            login.state = SMAppService.mainApp.status == .enabled ? .on : .off
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.minY), in: button)
        } else {
            wantsPopover.toggle()
            updatePopover()
        }
    }

    private func updatePopover() {
        guard !transitioning, wantsPopover != popover.isShown else { return }
        transitioning = true
        if !wantsPopover {
            popover.performClose(nil)
            return
        }
        popover.contentViewController = NSHostingController(rootView: MonthView(today: Date()))
        NSApp.activate(ignoringOtherApps: true)
        // 图标按钮比菜单栏矮，锚定菜单栏底边才能让尖角避开图标区域。
        let bar = item.button!.window!.contentView!
        popover.show(relativeTo: bar.bounds, of: bar, preferredEdge: bar.isFlipped ? .maxY : .minY)
        guard let window = popover.contentViewController?.view.window else { return }
        updatePopoverBackground()
        for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(keepBelowMenuBar), name: name, object: window)
        }
        keepBelowMenuBar()
        window.makeKey()
        // 弹出时系统会自动聚焦年月；清除初始焦点后，按 Tab 仍可选中它。
        window.makeFirstResponder(nil)
    }

    private func updatePopoverBackground() {
        guard let content = popover.contentViewController?.view, let frame = content.superview else { return }
        // 尖角位于日历内容之外，在弹窗外框内铺底才能同色，同时保留 AppKit 的定位和裁切。
        popoverBackground.frame = frame.bounds
        frame.addSubview(popoverBackground, positioned: .below, relativeTo: content)
    }

    func applicationDidResignActive(_ notification: Notification) {
        wantsPopover = false
        updatePopover()
    }

    func popoverDidShow(_ notification: Notification) {
        finishTransition()
    }

    func popoverDidClose(_ notification: Notification) {
        finishTransition()
    }

    private func finishTransition() {
        DispatchQueue.main.async { [self] in
            transitioning = false
            updatePopover()
        }
    }

    func popoverWillClose(_ notification: Notification) {
        if !transitioning { wantsPopover = false }
        transitioning = true
        let window = popover.contentViewController?.view.window
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResizeNotification, object: window)
        NotificationCenter.default.removeObserver(self, name: NSWindow.didMoveNotification, object: window)
    }

    @objc private func keepBelowMenuBar() {
        // 等 AppKit 完成此次缩放和定位，再用最终窗口边缘校正；同步移动会被同一轮布局覆盖。
        DispatchQueue.main.async { [self] in
            guard let window = popover.contentViewController?.view.window,
                  let bar = item.button?.window else { return }
            let top = bar.frame.minY - 4
            if window.frame.maxY > top {
                window.setFrameTopLeftPoint(NSPoint(x: window.frame.minX, y: top))
            }
        }
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled:
                try service.unregister()
            case .requiresApproval:
                SMAppService.openSystemSettingsLoginItems()
            default:
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    @objc private func toggleLunar() {
        UserDefaults.standard.set(lunar.state != .on, forKey: "showLunar")
    }
}

let app = NSApplication.shared
let delegate = CalendarApp()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
