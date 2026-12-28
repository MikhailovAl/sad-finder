import Foundation

/// Checks when Finder is sad and when that changes. 28 December 2026 is a Monday.
@main
enum ScheduleTest {
    static var failures = 0

    static func main() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_GB")
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
        }
        func check(_ name: String, _ schedule: Schedule, _ now: Date, sad: Bool, until change: Date?) {
            let result = (schedule.isSad(at: now), schedule.nextChange(after: now))
            let passed = result == (sad, change)
            if !passed { failures += 1 }
            print(passed ? "ok  " : "FAIL", name, "|", schedule.summary(at: now), passed ? "" : "\(result)")
        }

        let search = Schedule(mode: .jobSearch, calendar: calendar)
        check("job search, Sunday night", search, at(27, 23), sad: true, until: nil)

        let weekdays = Schedule(mode: .weekdays, calendar: calendar)
        check("weekdays, Monday 00:00", weekdays, at(21, 0), sad: true, until: at(26, 0))
        check("weekdays, Friday 23:59", weekdays, at(25, 23, 59), sad: true, until: at(26, 0))
        check("weekdays, Saturday 00:00", weekdays, at(26, 0), sad: false, until: at(28, 0))
        check("weekdays, Sunday", weekdays, at(27, 12), sad: false, until: at(28, 0))

        let hours = Schedule(mode: .workingHours, calendar: calendar)
        check("hours, Monday 08:59", hours, at(21, 8, 59), sad: false, until: at(21, 9))
        check("hours, Monday 09:00", hours, at(21, 9), sad: true, until: at(21, 18))
        check("hours, Monday 18:00", hours, at(21, 18), sad: false, until: at(22, 9))
        check("hours, Friday evening", hours, at(25, 18), sad: false, until: at(28, 9))
        check("hours, Saturday noon", hours, at(26, 12), sad: false, until: at(28, 9))
        check("hours, Sunday noon", hours, at(27, 12), sad: false, until: at(28, 9))

        let night = Schedule(mode: .workingHours, workStart: 22 * 60, workEnd: 6 * 60, calendar: calendar)
        check("night, Monday 03:00", night, at(21, 3), sad: false, until: at(21, 22))
        check("night, Monday 23:00", night, at(21, 23), sad: true, until: at(22, 6))
        check("night, Saturday 03:00", night, at(26, 3), sad: true, until: at(26, 6))
        check("night, Saturday 23:00", night, at(26, 23), sad: false, until: at(28, 22))

        var gulf = calendar
        gulf.locale = Locale(identifier: "ar_EG")
        let egypt = Schedule(mode: .weekdays, calendar: gulf)
        check("weekend in Egypt, Friday", egypt, at(25, 12), sad: false, until: at(27, 0))

        if failures > 0 { print("\(failures) failed") }
        exit(failures == 0 ? 0 : 1)
    }
}
