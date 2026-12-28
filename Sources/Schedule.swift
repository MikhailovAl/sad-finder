import Foundation

/// When Finder is sad: every day until you find a job, on weekdays, or during working hours.
struct Schedule {
    enum Mode: String, CaseIterable {
        case jobSearch, weekdays, workingHours

        var title: String {
            switch self {
            case .jobSearch: localized("Until I find a job", "Пока не найду работу")
            case .weekdays: localized("On weekdays", "По будням")
            case .workingHours: localized("During working hours", "В рабочие часы")
            }
        }
    }

    static let modeKey = "mode"
    static let workStartKey = "workStart"
    static let workEndKey = "workEnd"
    static let keys = [modeKey, workStartKey, workEndKey]
    static let defaults: [String: Any] = [
        modeKey: Mode.jobSearch.rawValue, workStartKey: 9 * 60, workEndKey: 18 * 60,
    ]

    var mode: Mode
    /// Minutes after midnight. A shift that ends before it starts goes on into the next day.
    var workStart = 9 * 60
    var workEnd = 18 * 60
    var calendar = Calendar.current

    static var current: Schedule {
        let defaults = UserDefaults.standard
        return Schedule(
            mode: defaults.string(forKey: modeKey).flatMap(Mode.init) ?? .jobSearch,
            workStart: defaults.integer(forKey: workStartKey), workEnd: defaults.integer(forKey: workEndKey))
    }

    func isSad(at now: Date = Date()) -> Bool {
        switch mode {
        case .jobSearch:
            return true
        case .weekdays:
            return isWorkday(now, daysBefore: 0)
        case .workingHours:
            let time = calendar.dateComponents([.hour, .minute], from: now)
            let minutes = (time.hour ?? 0) * 60 + (time.minute ?? 0)
            if workStart < workEnd {
                return isWorkday(now, daysBefore: 0) && (workStart..<workEnd).contains(minutes)
            }
            return minutes >= workStart && isWorkday(now, daysBefore: 0)
                || minutes < workEnd && isWorkday(now, daysBefore: 1)
        }
    }

    /// The next time Finder changes its mood, or nil if it never does.
    func nextChange(after now: Date = Date()) -> Date? {
        guard mode != .jobSearch else { return nil }
        let isSadNow = isSad(at: now)
        let today = calendar.startOfDay(for: now)
        let times = mode == .weekdays ? [0] : [workStart, workEnd].sorted()
        for offset in 0...8 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            for minutes in times {
                if let date = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                    date > now, isSad(at: date) != isSadNow
                {
                    return date
                }
            }
        }
        return nil
    }

    /// "Finder is sad until 18:00", then "Finder is happy until Monday".
    func summary(at now: Date = Date()) -> String {
        let isSadNow = isSad(at: now)
        let mood =
            isSadNow
            ? localized("Finder is sad", "Finder грустит") : localized("Finder is happy", "Finder улыбается")
        guard let change = nextChange(after: now) else { return mood }
        return mood + localized(" until ", " до ") + name(of: change, isSadNow: isSadNow, now: now)
    }

    private func name(of change: Date, isSadNow: Bool, now: Date) -> String {
        if mode == .weekdays, isSadNow { return localized("the weekend", "выходных") }

        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: change)
        ).day ?? 0
        if mode == .workingHours, days < 2 {
            var style = Date.FormatStyle(date: .omitted, time: .shortened)
            style.timeZone = calendar.timeZone
            return change.formatted(style)
        }
        let weekday = calendar.component(.weekday, from: change) - 1
        return localized(
            ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][weekday],
            ["воскресенья", "понедельника", "вторника", "среды", "четверга", "пятницы", "субботы"][weekday])
    }

    /// The weekend depends on the region set on the Mac.
    private func isWorkday(_ date: Date, daysBefore: Int) -> Bool {
        guard let day = calendar.date(byAdding: .day, value: -daysBefore, to: date) else { return false }
        return !calendar.isDateInWeekend(calendar.startOfDay(for: day))
    }
}
