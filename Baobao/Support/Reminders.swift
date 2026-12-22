import Foundation
import UserNotifications

/// Local "words are due" notifications, rebuilt each time the app leaves the screen, so no server is needed.
enum Reminders {
    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// Replaces the pending reminders with one per upcoming slot, each saying how many words will be due by then.
    /// `daily` marks cards scheduled in days (state review); learning steps only add to the counts.
    /// The first one is sent even though the review Live Activity (LiveStudy.planDue) starts with it: that alone showed
    /// for a few seconds, with no badge and nothing in Notification Center.
    static func schedule(_ cards: [(due: Date, daily: Bool)], enabled: Bool, now: Date = .now) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard enabled else { return }
        let time = UserDefaults.standard.object(forKey: Settings.reminderTime) as? Int ?? -1
        for (at, count) in slots(cards, now: now, time: time >= 0 ? time : nil) {
            let content = UNMutableNotificationContent()
            content.title = "Time to review"
            content.body = count == 1 ? "1 word is due. A minute keeps it fresh." : "\(count) words are due. A few minutes keeps them fresh."
            content.sound = .default
            content.badge = NSNumber(value: count)
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at)
            center.add(UNNotificationRequest(identifier: "due-\(Int(at.timeIntervalSince1970))", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }

    /// Future due times of day-scheduled cards, rounded up to the hour, each with the running
    /// total due by then. Learning steps (minutes away) count too, but don't trigger a reminder of their own: a 10-minute
    /// step left behind on closing the app shouldn't ping. Words left already due ask again once, at the hour the last of
    /// them came due. At most `limit` slots.
    /// With `time` (minutes after midnight) set, every card waits for that time instead, steps and words already due
    /// too, so there is at most one reminder a day.
    static func slots(_ cards: [(due: Date, daily: Bool)], now: Date, time: Int? = nil, limit: Int = 8, cal: Calendar = .current) -> [(Date, Int)] {
        let slot = { (d: Date) in time.map { daily(d, $0, cal) } ?? self.slot(d, cal) }
        let overdue = cards.filter { $0.due <= now }.count
        var times = Set(cards.filter { ($0.daily || time != nil) && $0.due > now }.map { slot($0.due) })
        if time != nil {
            if overdue > 0 { times.insert(slot(now)) }
        } else if let last = cards.filter({ $0.daily && $0.due <= now }).map(\.due).max(),
                  let again = cal.nextDate(after: now, matching: cal.dateComponents([.hour, .minute], from: last), matchingPolicy: .nextTime) {
            times.insert(slot(again))
        }
        // Each card's slot worked out once, not again for every reminder: it is calendar maths over thousands of cards.
        let pending = cards.filter { $0.due > now }.map { slot($0.due) }
        return times.sorted().prefix(limit).map { t in (t, overdue + pending.filter { $0 <= t }.count) }
    }

    /// The first `time` (minutes after midnight) at or after `d`.
    private static func daily(_ d: Date, _ time: Int, _ cal: Calendar) -> Date {
        let t = cal.date(bySettingHour: time / 60, minute: time % 60, second: 0, of: d)!
        return t >= d ? t : cal.date(byAdding: .day, value: 1, to: t)!
    }

    private static func slot(_ d: Date, _ cal: Calendar) -> Date {
        let t = cal.dateInterval(of: .hour, for: d)!.start
        return t < d ? cal.date(byAdding: .hour, value: 1, to: t)! : t
    }

    #if DEBUG
    static func selfCheck() {
        let cal = Calendar.current
        let now = cal.date(bySettingHour: 10, minute: 0, second: 0, of: .now)!
        let at = { (h: Int, m: Int) in cal.date(bySettingHour: h, minute: m, second: 0, of: now)! }
        let tomorrow = { (h: Int) in cal.date(byAdding: .day, value: 1, to: at(h, 0))! }
        let s = slots([(at(9, 0), true), (at(10, 6), true), (at(10, 40), true), (at(13, 0), true), (at(23, 30), true)], now: now)
        assert(s.map(\.0) == [at(11, 0), at(13, 0), tomorrow(0), tomorrow(9)], "reminder slots")
        assert(s.map(\.1) == [3, 4, 5, 5], "reminder counts include overdue words")
        assert(slots([(at(8, 30), true), (at(9, 0), true)], now: now).map(\.0) == [tomorrow(9)], "only overdue: one reminder, a day on")
        assert(slots([(at(9, 0), false)], now: now).isEmpty, "a learning step left behind: no reminder")
        let step = slots([(at(10, 10), false), (at(13, 0), true)], now: now)
        assert(step.map(\.0) == [at(13, 0)] && step.map(\.1) == [2], "a learning step adds to the count but sends nothing itself")
        let fixed = slots([(at(9, 0), true), (at(10, 6), true), (at(19, 30), true), (at(20, 30), true), (tomorrow(10), true)], now: now, time: 20 * 60 + 30)
        let half = { (d: Date) in d.addingTimeInterval(1800) }
        assert(fixed.map(\.0) == [half(at(20, 0)), half(tomorrow(20))] && fixed.map(\.1) == [4, 5], "a set time gathers each day's words into one reminder")
        assert(slots([(at(9, 0), true)], now: now, time: 20 * 60).map(\.0) == [at(20, 0)], "a set time reminds of words already due")
    }
    #endif
}
