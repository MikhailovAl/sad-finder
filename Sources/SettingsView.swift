import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let scheduleChanged: () -> Void
    let menuBarItemChanged: () -> Void
    let foundJob: () -> Void

    private static let coffeeURL = URL(string: "https://ko-fi.com/mikhailov_al")!

    @Environment(\.openURL) private var openURL
    @AppStorage(JobSearch.showsMenuBarItemKey) private var showsMenuBarItem = true
    @AppStorage(Schedule.modeKey) private var mode = Schedule.Mode.jobSearch
    @AppStorage(Schedule.workStartKey) private var workStart = 9 * 60
    @AppStorage(Schedule.workEndKey) private var workEnd = 18 * 60
    @AppStorage(Updates.isEnabledKey) private var checksForUpdates = true
    @AppStorage(Updates.latestVersionKey) private var latestVersion = ""
    @State private var startDate = JobSearch.startDate
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                Picker(localized("Finder is sad", "Finder грустит"), selection: $mode) {
                    ForEach(Schedule.Mode.allCases, id: \.self) { Text($0.title) }
                }
                if mode == .jobSearch {
                    DatePicker(
                        localized("Looking for a job since", "Ищу работу с"),
                        selection: $startDate, in: ...Date(), displayedComponents: .date
                    )
                    .onChange(of: startDate) { JobSearch.startDate = startDate }
                }
                if mode == .workingHours {
                    DatePicker(
                        localized("Work starts at", "Начало работы"),
                        selection: time($workStart), displayedComponents: .hourAndMinute)
                    DatePicker(
                        localized("Work ends at", "Конец работы"),
                        selection: time($workEnd), displayedComponents: .hourAndMinute)
                }
            } footer: {
                Text(
                    mode == .jobSearch
                        ? JobSearch.summary(from: startDate)
                        : Schedule(mode: mode, workStart: workStart, workEnd: workEnd).summary())
            }
            .onChange(of: [mode.rawValue, "\(workStart)", "\(workEnd)"]) { scheduleChanged() }

            Section {
                Toggle(localized("Open at login", "Запускать при входе"), isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { updateLoginItem() }
                Toggle(localized("Show in menu bar", "Показывать в строке меню"), isOn: $showsMenuBarItem)
                    .onChange(of: showsMenuBarItem) { menuBarItemChanged() }
                Toggle(localized("Check for updates", "Проверять обновления"), isOn: $checksForUpdates)
                // `latestVersion` is read here so that the button appears as soon as a check finds a new version.
                if !latestVersion.isEmpty, let version = Updates.available {
                    Button(Updates.title(for: version)) { openURL(Updates.pageURL) }
                }
            } footer: {
                Text(
                    loginError
                        ?? localized(
                            "To get back to these settings, open Sad Finder again.",
                            "Чтобы вернуться к настройкам, откройте Sad Finder ещё раз."))
            }

            Section {
                HStack {
                    if mode == .jobSearch {
                        Button(localized("I found a job!", "Я нашёл работу!"), action: foundJob)
                    } else {
                        Button(localized("Quit Sad Finder", "Завершить Sad Finder")) { NSApp.terminate(nil) }
                    }
                    Button(localized("Buy me a coffee ↗", "Угостить кофе ↗")) { openURL(Self.coffeeURL) }
                }
                .frame(maxWidth: .infinity)
            } footer: {
                if mode == .jobSearch { Text(JobSearch.encouragement()) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize()
    }

    /// Shows minutes after midnight as a time.
    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        let calendar = Calendar.current
        return Binding {
            calendar.date(
                bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60, second: 0, of: Date())
                ?? Date()
        } set: { date in
            let time = calendar.dateComponents([.hour, .minute], from: date)
            minutes.wrappedValue = (time.hour ?? 0) * 60 + (time.minute ?? 0)
        }
    }

    private func updateLoginItem() {
        let service = SMAppService.mainApp
        guard opensAtLogin != (service.status == .enabled) else { return }
        do {
            if opensAtLogin {
                try service.register()
            } else {
                try service.unregister()
            }
            loginError = nil
        } catch {
            loginError = error.localizedDescription
            opensAtLogin = service.status == .enabled
        }
    }
}
