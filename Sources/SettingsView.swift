import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let menuBarItemChanged: () -> Void
    let foundJob: () -> Void

    private static let coffeeURL = URL(string: "https://ko-fi.com/mikhailov_al")!

    @Environment(\.openURL) private var openURL
    @AppStorage(JobSearch.showsMenuBarItemKey) private var showsMenuBarItem = true
    @State private var startDate = JobSearch.startDate
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                DatePicker(
                    localized("Looking for a job since", "Ищу работу с"),
                    selection: $startDate, in: ...Date(), displayedComponents: .date
                )
                .onChange(of: startDate) { JobSearch.startDate = startDate }
            } footer: {
                Text(JobSearch.summary(from: startDate))
            }

            Section {
                Toggle(localized("Open at login", "Запускать при входе"), isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { updateLoginItem() }
                Toggle(localized("Show in menu bar", "Показывать в строке меню"), isOn: $showsMenuBarItem)
                    .onChange(of: showsMenuBarItem) { menuBarItemChanged() }
            } footer: {
                Text(
                    loginError
                        ?? localized(
                            "To get back to these settings, open Sad Finder again.",
                            "Чтобы вернуться к настройкам, откройте Sad Finder ещё раз."))
            }

            Section {
                HStack {
                    Button(localized("I found a job!", "Я нашёл работу!"), action: foundJob)
                    Button(localized("Buy me a coffee ↗", "Угостить кофе ↗")) { openURL(Self.coffeeURL) }
                }
                .frame(maxWidth: .infinity)
            } footer: {
                Text(JobSearch.encouragement())
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .fixedSize()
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
