import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let model = CalendarModel()
    private var timer: Timer?

    /// Режим отображения в меню-баре: текст даты/времени или просто иконка календаря.
    /// Переключается правым кликом по айтему, сохраняется в UserDefaults.
    private var iconMode: Bool {
        get { UserDefaults.standard.bool(forKey: "menuBarIconMode") }
        set {
            UserDefaults.standard.set(newValue, forKey: "menuBarIconMode")
            applyDisplayStyle()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // Запоминаем позицию, которую пользователь задал ⌘-драгом, между перезапусками
        statusItem.autosaveName = "local.eva.menubarcalendar"
        if let button = statusItem.button {
            button.action = #selector(handleClick)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        }

        popover.contentSize = NSSize(width: 300, height: 520)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: CalendarView(model: model))

        model.requestAccessAndLoad()
        applyDisplayStyle()

        // Обновляем часы каждые 10 секунд — точность до минуты нам достаточна
        timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            self?.applyDisplayStyle()
        }
    }

    // MARK: - Клики: левый — поповер, правый — меню

    @objc private func handleClick() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            model.loadEvents() // свежие события при каждом открытии
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        let styleItem = NSMenuItem(title: "Show as icon", action: #selector(toggleIconMode), keyEquivalent: "")
        styleItem.target = self
        styleItem.state = iconMode ? .on : .off
        menu.addItem(styleItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit MenuBarCalendar", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        // Показываем меню привязанным к кнопке, не трогая action
        guard let button = statusItem.button else { return }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    @objc private func toggleIconMode() {
        iconMode.toggle()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    // MARK: - Отображение

    private func applyDisplayStyle() {
        guard let button = statusItem.button else { return }
        if iconMode {
            button.title = ""
            button.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "Calendar")
            button.image?.isTemplate = true // корректная отрисовка в светлой и тёмной темах
        } else {
            button.image = nil
            let formatter = DateFormatter()
            formatter.locale = .autoupdatingCurrent
            formatter.dateFormat = "EEE d MMM  HH:mm"
            button.title = formatter.string(from: Date())
        }
    }
}
