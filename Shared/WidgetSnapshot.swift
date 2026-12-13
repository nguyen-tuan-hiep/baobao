import Foundation

/// What the widgets show, written by the app into the shared App Group and read by the widget extension.
/// It holds raw times rather than counts, so the widget can work out "due now" and the streak for any moment later.
struct WidgetSnapshot: Codable, Equatable {
    struct DayWord: Codable, Equatable {
        let day, hanzi, pinyin, meaning: String
        /// Which entry: the same hanzi can be two words (对 "right" and 对 "towards"). Nil in snapshots saved before it.
        var id: String? = nil
    }

    /// When each card of the current course comes due (new words: today's allowance only).
    var due: [Date]
    /// Days ("2026-11-21") with at least a minute of study, recent ones only.
    var studied: [String]
    var minutesToday: Int
    var today: String
    var goal: Int
    var learned: Int
    /// The word of the day for today and the next few days.
    var words: [DayWord]
    /// A card to review on the medium Review widget, with when it counts as due.
    struct ReviewCard: Codable, Equatable {
        let id: String
        let due: Date
        let hanzi, pinyin, meaning: String
    }
    /// The next cards coming due, soonest first. Optional so a snapshot saved before they existed still loads.
    var cards: [ReviewCard]? = nil
    /// The card turned over on the widget, answer up.
    var flipped: String? = nil
    /// Learning steps pulled forward by the learn-ahead limit: they count only once nothing else is due, as in the Review tab.
    var ahead: [Date]? = nil
    /// New words a new day's allowance adds past today's (the Review tab tops them up at 4 a.m.).
    var newTomorrow: Int? = nil

    static let group = "group.app.baobao.hanyu"
    private static let key = "widgetSnapshot"
    static let kinds = ["Review", "Streak", "Today"]

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Saves and reports whether anything changed, so the app only asks the widgets to reload when needed.
    @discardableResult func save() -> Bool {
        guard self != Self.load(), let data = try? JSONEncoder().encode(self) else { return false }
        UserDefaults(suiteName: Self.group)?.set(data, forKey: Self.key)
        return true
    }

    func dueCount(at t: Date) -> Int {
        let n = due.filter { $0 <= t }.count + (t.dayKey > today ? newTomorrow ?? 0 : 0)
        return n > 0 ? n : (ahead ?? []).filter { $0 <= t }.count
    }
    func minutes(at t: Date) -> Int { t.dayKey == today ? minutesToday : 0 }
    func streak(at t: Date) -> Int { Streak.count(Set(studied), today: t) }
    func word(at t: Date) -> DayWord? { words.first { $0.day == t.dayKey } }
    func card(at t: Date) -> ReviewCard? { cards?.first { $0.due <= t } }

    /// The next time the due count goes up after `t`, with how many more by then.
    func nextDue(after t: Date) -> (at: Date, count: Int)? {
        let times = due + (dueCount(at: t) == 0 ? ahead ?? [] : [])
        guard let first = times.filter({ $0 > t }).min() else { return nil }
        return (first, times.filter { $0 > t && $0 <= first.addingTimeInterval(3600) }.count)
    }

    /// Moments the widget should redraw: every change in the due count over the next day, and the next two day ends.
    func changes(after now: Date, cal: Calendar = .current, limit: Int = 40) -> [Date] {
        let horizon = now.addingTimeInterval(86_400)
        let ends = [now.dayEnd, now.dayEnd.addingTimeInterval(3600).dayEnd]
        // The streak widget's mood turns at 6 p.m. and 9 p.m.
        let evening = [18, 21].compactMap { cal.date(bySettingHour: $0, minute: 0, second: 0, of: now.studyNoon) }.filter { $0 > now }
        let times = Set((due + (ahead ?? [])).filter { $0 > now && $0 <= horizon } + ends + evening)
        return Array(times.sorted().prefix(limit))
    }

    static let preview = WidgetSnapshot(due: Array(repeating: .distantPast, count: 12) + [Date.now.addingTimeInterval(3600)],
                                        studied: [Date.now.dayKey], minutesToday: 27, today: Date.now.dayKey, goal: 45, learned: 27,
                                        words: [DayWord(day: Date.now.dayKey, hanzi: "好吃", pinyin: "hǎochī", meaning: "delicious")],
                                        cards: [ReviewCard(id: "preview", due: .distantPast, hanzi: "好吃", pinyin: "hǎochī", meaning: "delicious")])

    #if DEBUG
    static func selfCheck() {
        let cal = Calendar.current
        let now = cal.date(bySettingHour: 10, minute: 0, second: 0, of: .now)!
        let day = { (n: Int) in cal.date(byAdding: .day, value: n, to: now)! }
        let s = WidgetSnapshot(due: [now.addingTimeInterval(-60), now.addingTimeInterval(1800), now.addingTimeInterval(2400), day(3)],
                               studied: [day(-2).dayKey, day(-1).dayKey, now.dayKey], minutesToday: 20, today: now.dayKey, goal: 15,
                               learned: 4, words: [])
        assert(s.dueCount(at: now) == 1 && s.dueCount(at: now.addingTimeInterval(3600)) == 3, "snapshot due counts")
        assert(s.nextDue(after: now)! == (now.addingTimeInterval(1800), 2), "next due groups the hour after it")
        var l = s; l.ahead = [now.addingTimeInterval(-300)]; l.newTomorrow = 5
        assert(l.dueCount(at: now) == 1 && l.dueCount(at: day(1)) == 3 + 5, "learn-ahead waits behind due cards; a new day adds new words")
        l.due = [day(3)]
        assert(l.dueCount(at: now) == 1 && l.dueCount(at: now.addingTimeInterval(-600)) == 0, "learn-ahead counts once nothing else is due")
        assert(s.streak(at: now) == 3 && s.streak(at: day(1)) == 3 && s.streak(at: day(2)) == 0, "streak holds a day, then breaks")
        assert(s.minutes(at: now) == 20 && s.minutes(at: day(1)) == 0, "minutes reset with the day")
        let at = { (n: Int, h: Int) in cal.date(bySettingHour: h, minute: 0, second: 0, of: day(n))! }
        // 1 a.m. still belongs to the evening before; 4 a.m. starts the next day.
        assert(at(1, 1).dayKey == now.dayKey && at(1, 4).dayKey == day(1).dayKey && now.dayEnd == at(1, 4), "study day 4 a.m. to 4 a.m.")
        assert(s.streak(at: at(2, 3)) == 3 && s.minutes(at: at(1, 3)) == 20, "late night keeps the day")
        let c = s.changes(after: now)
        assert(c.first == now.addingTimeInterval(1800) && c.contains(at(1, 4)) && c.contains(at(2, 4)) && !c.contains(day(3))
               && c.contains(at(0, 18)) && c.contains(at(0, 21)), "timeline moments")
    }
    #endif
}

enum Streak {
    /// Consecutive study days ending today, or yesterday if today has no study yet.
    static func count(_ studied: Set<String>, today: Date = .now, cal: Calendar = .current) -> Int {
        var cursor = today
        if !studied.contains(cursor.dayKey) { cursor = cal.date(byAdding: .day, value: -1, to: cursor)! }
        var n = 0
        while studied.contains(cursor.dayKey) { n += 1; cursor = cal.date(byAdding: .day, value: -1, to: cursor)! }
        return n
    }
}

extension Date {
    /// A study day runs from 4 a.m. to 4 a.m. (as in Anki), so a late-night session still counts for the evening
    /// before: for the schedule, the streak, the minutes and the widgets alike.
    static let rolloverHour = 4

    /// Noon on the study day this moment falls in: 1 a.m. Tuesday gives noon Monday. Safe to step by whole days.
    var studyNoon: Date {
        let cal = Calendar.current
        return cal.date(bySettingHour: 12, minute: 0, second: 0, of: cal.date(byAdding: .hour, value: -Self.rolloverHour, to: self)!)!
    }

    /// The study day ("2026-11-21") this moment falls in.
    var dayKey: String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: studyNoon)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    /// When the study day this moment falls in ends: 4 a.m. the next morning.
    var dayEnd: Date {
        let cal = Calendar.current
        return cal.date(byAdding: .hour, value: Self.rolloverHour, to: cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: studyNoon)!))!
    }
}

/// Links the widgets open: baobao://review, baobao://home, baobao://lessons, baobao://word/<word id>.
enum DeepLink {
    static func tab(_ name: String) -> URL { URL(string: "baobao://\(name)")! }
    static func word(_ hanzi: String) -> URL {
        URL(string: "baobao://word/\(hanzi.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? hanzi)")!
    }
}
