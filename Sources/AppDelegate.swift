import AppKit
import ServiceManagement
import SwiftUI

/// The menu bar item, and the timer that keeps Finder sad while the schedule says so.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var sadIcon: CGImage?
    private var knownProcesses: [pid_t] = []
    private var isSad: Bool?
    private var sendsLeft = 0
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isFirstLaunch = JobSearch.registerDefaults()

        sadIcon = SadIcon.render()?.cgImage
        guard sadIcon != nil else {
            showUnsupportedIconAlert()
            NSApp.terminate(nil)
            return
        }

        let menu = NSMenu()
        menu.delegate = self
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.menu = menu
        updateMenuBarItem()

        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            self?.updateFinder()
            Updates.checkIfDue()
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        updateFinder()

        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(themeChanged),
            name: Notification.Name("AppleInterfaceThemeChangedNotification"), object: nil)

        // The menu bar icon is easy to miss, so show that the app has started.
        if isFirstLaunch { showSettings() }
    }

    /// Opening the app again is the way back to the settings when the menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let finder = processID(of: "com.apple.finder") {
            DockTile.restoreImage(of: finder)
        }
    }

    // MARK: - Dock icon

    /// The Dock forgets the image when it or Finder restarts, so send it again when either process changes.
    private func updateFinder() {
        let shouldBeSad = Schedule.current.isSad()
        if isSad != shouldBeSad {
            isSad = shouldBeSad
            sendsLeft = 3
            statusItem.button?.title = shouldBeSad ? "☹︎" : "☺︎"
        }

        guard let sadIcon, let dock = processID(of: "com.apple.dock"),
            let finder = processID(of: "com.apple.finder")
        else { return }

        if knownProcesses != [dock, finder] {
            knownProcesses = [dock, finder]
            sendsLeft = 3  // A Dock that has just started may miss the first message.
        }
        guard sendsLeft > 0 else { return }
        if shouldBeSad ? DockTile.setImage(sadIcon, of: finder) : DockTile.restoreImage(of: finder) {
            sendsLeft -= 1
        }
    }

    @objc private func themeChanged() {
        // Give macOS a moment to switch to the new icon.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            self.sadIcon = SadIcon.render()?.cgImage ?? self.sadIcon
            self.sendsLeft = 1
        }
    }

    private func processID(of bundleID: String) -> pid_t? {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first?.processIdentifier
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let schedule = Schedule.current
        let isJobSearch = schedule.mode == .jobSearch
        if isJobSearch {
            menu.addItem(withTitle: JobSearch.summary(from: JobSearch.startDate), action: nil, keyEquivalent: "")
            menu.addItem(withTitle: JobSearch.encouragement(), action: nil, keyEquivalent: "")
        } else {
            menu.addItem(withTitle: schedule.summary(), action: nil, keyEquivalent: "")
        }
        menu.addItem(.separator())
        if let version = Updates.available {
            menu.addItem(withTitle: Updates.title(for: version), action: #selector(openUpdate), keyEquivalent: "")
                .target = self
        }
        menu.addItem(
            withTitle: localized("Settings…", "Настройки…"), action: #selector(showSettings), keyEquivalent: ","
        ).target = self
        if isJobSearch {
            menu.addItem(
                withTitle: localized("I found a job!", "Я нашёл работу!"), action: #selector(foundJob),
                keyEquivalent: ""
            ).target = self
        } else {
            menu.addItem(
                withTitle: localized("Quit Sad Finder", "Завершить Sad Finder"),
                action: #selector(NSApplication.terminate), keyEquivalent: "q"
            ).target = NSApp
        }
    }

    @objc private func openUpdate() {
        NSWorkspace.shared.open(Updates.pageURL)
    }

    private func updateMenuBarItem() {
        statusItem.isVisible = UserDefaults.standard.bool(forKey: JobSearch.showsMenuBarItemKey)
    }

    // MARK: - Settings

    @objc private func showSettings() {
        if settingsWindow == nil {
            let view = SettingsView(
                scheduleChanged: { [weak self] in self?.updateFinder() },
                menuBarItemChanged: { [weak self] in self?.updateMenuBarItem() },
                foundJob: { [weak self] in self?.foundJob() })
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "Sad Finder"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func foundJob() {
        let alert = NSAlert()
        alert.messageText = localized("Did you really find a job?", "Точно нашёл работу?")
        alert.informativeText = localized(
            "Finder will smile again and Sad Finder will quit.",
            "Finder снова улыбнётся, а Sad Finder закроется.")
        alert.addButton(withTitle: localized("Yes, make it smile", "Да, пусть улыбнётся"))
        alert.addButton(withTitle: localized("Not yet", "Пока нет"))
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        try? SMAppService.mainApp.unregister()
        JobSearch.forget()
        NSApp.terminate(nil)
    }

    private func showUnsupportedIconAlert() {
        let alert = NSAlert()
        alert.messageText = localized(
            "This version of the Finder icon is not supported", "Эта версия иконки Finder не поддерживается")
        alert.informativeText = localized(
            "Sad Finder could not find the smile.", "Sad Finder не нашёл улыбку.")
        NSApp.activate()
        alert.runModal()
    }
}
