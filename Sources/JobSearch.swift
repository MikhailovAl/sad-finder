import Foundation

/// What the app remembers, and the texts that depend on it.
enum JobSearch {
    static let startDateKey = "since"
    static let showsMenuBarItemKey = "showsMenuBarItem"

    static func registerDefaults() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [showsMenuBarItemKey: true])
        if defaults.object(forKey: startDateKey) == nil {
            defaults.set(Date(), forKey: startDateKey)
        }
    }

    static func forget() {
        UserDefaults.standard.removeObject(forKey: startDateKey)
        UserDefaults.standard.removeObject(forKey: showsMenuBarItemKey)
    }

    static var startDate: Date {
        get { UserDefaults.standard.object(forKey: startDateKey) as? Date ?? Date() }
        set { UserDefaults.standard.set(newValue, forKey: startDateKey) }
    }

    /// "Job search, day 5", then "Job search: 3 weeks", then "Job search: 4 months".
    static func summary(from start: Date, to now: Date = Date()) -> String {
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: isRussian ? "ru" : "en")
        let first = calendar.startOfDay(for: start)
        let today = calendar.startOfDay(for: now)
        let days = max(0, calendar.dateComponents([.day], from: first, to: today).day ?? 0)
        if days < 14 {
            return localized("Job search, day \(days + 1)", "Поиск работы, день \(days + 1)")
        }

        let months = calendar.dateComponents([.month], from: first, to: today).month ?? 0
        let formatter = DateComponentsFormatter()
        formatter.calendar = calendar
        formatter.unitsStyle = .full
        let length =
            months < 2
            ? formatter.string(from: DateComponents(weekOfMonth: days / 7))
            : formatter.string(from: DateComponents(month: months))
        return localized("Job search: ", "Поиск работы: ") + (length ?? "")
    }

    /// Changes at midnight and at noon. Every message comes up once before any repeats.
    static func encouragement(at now: Date = Date()) -> String {
        let calendar = Calendar.current
        let reference = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let day = calendar.dateComponents([.day], from: reference, to: calendar.startOfDay(for: now)).day ?? 0
        let index = max(0, day) * 2 + (calendar.component(.hour, from: now) < 12 ? 0 : 1)
        return encouragements[index % encouragements.count]
    }

    static let encouragements = [
        "You've got this.",
        "One yes is enough.",
        "Rest counts too.",
        "You have done hard things before.",
        "Silence is not a verdict.",
        "Small steps still count.",
        "Someone needs what you can do.",
        "You are more than your CV.",
        "Drink some water. Then apply.",
        "Slow days are normal.",
        "Be kind to yourself today.",
        "Your skills did not go anywhere.",
        "Your next team is out there.",
        "Every interview is practice.",
        "Take a walk. You earned it.",
        "A no is not about your worth.",
        "You are getting better at this.",
        "Ask for help. People like to help.",
        "This will not last forever.",
        "They would be lucky to have you.",
        "Breathe. You are doing fine.",
        "Finder believes in you.",
        "Good news can come any day.",
        "Today's effort matters.",
        "One day you will delete this app.",
    ]
}

private let isRussian = Locale.preferredLanguages.first?.hasPrefix("ru") == true

func localized(_ english: String, _ russian: String) -> String {
    isRussian ? russian : english
}
