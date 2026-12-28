import Foundation

/// What the app remembers, and the texts that depend on it.
enum JobSearch {
    static let startDateKey = "since"
    static let showsMenuBarItemKey = "showsMenuBarItem"

    /// Returns true on the first launch, when there is no start date yet.
    static func registerDefaults() -> Bool {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [showsMenuBarItemKey: true])
        defaults.register(defaults: Schedule.defaults)
        defaults.register(defaults: Updates.defaults)
        guard defaults.object(forKey: startDateKey) == nil else { return false }
        defaults.set(Date(), forKey: startDateKey)
        return true
    }

    static func forget() {
        for key in [startDateKey, showsMenuBarItemKey] + Schedule.keys + Updates.keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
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
        localized("You've got this.", "У тебя всё получится."),
        localized("One yes is enough.", "Хватит одного «да»."),
        localized("Rest counts too.", "Отдых тоже считается."),
        localized("You have done hard things before.", "Бывало и труднее, и ты справишься."),
        localized("Silence is not a verdict.", "Молчание — ещё не отказ."),
        localized("Small steps still count.", "Маленькие шаги тоже считаются."),
        localized("Someone needs what you can do.", "Кому-то нужно то, что ты умеешь."),
        localized("You are more than your CV.", "Ты больше, чем твоё резюме."),
        localized("Drink some water. Then apply.", "Выпей воды. Потом откликайся."),
        localized("Slow days are normal.", "Медленные дни — это нормально."),
        localized("Be kind to yourself today.", "Побереги себя сегодня."),
        localized("Your skills did not go anywhere.", "Твои навыки никуда не делись."),
        localized("Your next team is out there.", "Твоя новая команда где-то рядом."),
        localized("Every interview is practice.", "Каждое собеседование — практика."),
        localized("Take a walk. You earned it.", "Прогуляйся. Это заслуженный отдых."),
        localized("A no is not about your worth.", "Отказ не определяет твою ценность."),
        localized("You are getting better at this.", "У тебя получается всё лучше."),
        localized("Ask for help. People like to help.", "Проси о помощи. Люди любят помогать."),
        localized("This will not last forever.", "Это не навсегда."),
        localized("They would be lucky to have you.", "Им очень повезёт с тобой."),
        localized("Breathe. You are doing fine.", "Дыши. Всё идёт нормально."),
        localized("Finder believes in you.", "Finder в тебя верит."),
        localized("Good news can come any day.", "Хорошие новости могут прийти в любой день."),
        localized("Today's effort matters.", "Сегодняшние усилия не напрасны."),
        localized("One day you will delete this app.", "Однажды ты удалишь это приложение."),
    ]
}

private let isRussian = Locale.preferredLanguages.first?.hasPrefix("ru") == true

func localized(_ english: String, _ russian: String) -> String {
    isRussian ? russian : english
}
