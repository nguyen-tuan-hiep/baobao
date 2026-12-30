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
    /// How many study days in a row come right before `studied`, when its first day carries a longer streak on.
    var streakBefore: Int? = nil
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
        /// What the scheduler knows of it, so an answer here sets the same next time as the app will. Its `due` is the entry
        /// in the list above: later than `due` here for a learning step, which counts a little early.
        var memory: Memory? = nil
    }
    /// An answer given on the widget, kept until the app runs and counts it (LiveStudy.takeWidgetAnswers).
    struct Answer: Codable, Equatable { let id: String; let rating: Int; let date: Date }

    /// The next cards coming due, soonest first. Optional so a snapshot saved before they existed still loads.
    var cards: [ReviewCard]? = nil
    /// The card turned over on the widget, answer up.
    var flipped: String? = nil
    /// When each learning step in `due` starts to count: earlier by the learn-ahead limit (`aheadBy`), as in the Review tab.
    var ahead: [Date]? = nil
    /// New words a new day's allowance adds past today's (the Review tab tops them up at 4 a.m.).
    var newTomorrow: Int? = nil

    /// Moves on from an answered card: it leaves the counts, then comes back when that rating says.
    mutating func answer(_ card: ReviewCard, _ rating: Int, at now: Date) {
        cards?.removeAll { $0.id == card.id }
        flipped = nil
        let real = card.memory?.due ?? card.due
        if let i = due.firstIndex(of: real) { due.remove(at: i) }
        if let i = ahead?.firstIndex(of: card.due) { ahead?.remove(at: i) }
        guard let memory = card.memory, let rating = Rating(rawValue: rating) else { return }
        let next = FSRS.next(memory, rating, now: now, id: card.id)
        due.append(next.due)
        var back = next.due
        // A learning step, minutes away.
        if next.state != .review { back.addTimeInterval(-(aheadBy ?? 0)); ahead = (ahead ?? []) + [back] }
        cards?.append(.init(id: card.id, due: back, hanzi: card.hanzi, pinyin: card.pinyin, meaning: card.meaning, memory: next))
    }

    /// The learn-ahead limit, in seconds.
    var aheadBy: TimeInterval? = nil
    /// The app's scheduler settings (see FSRS.retention, maxDays and weights), which the widget extension can't read.
    var scheduler: [String: Double]? = nil
    var weights: [Double]? = nil
    /// The picked mascot (Settings.mascot), likewise.
    var mascot: String? = nil

    private static let answersKey = "widgetAnswers"
    static var answers: [Answer] {
        get { UserDefaults(suiteName: group)?.data(forKey: answersKey).flatMap { try? JSONDecoder().decode([Answer].self, from: $0) } ?? [] }
        set { UserDefaults(suiteName: group)?.set(newValue.isEmpty ? nil : try? JSONEncoder().encode(newValue), forKey: answersKey) }
    }

    static let group = "group.app.baobao.hanyu"
    private static let key = "widgetSnapshot"
    static let kinds = ["Review", "Streak", "Today"]

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Has the widget extension draw the picked mascot: the drawings look it up in the extension's own defaults.
    static func adoptMascot() { UserDefaults.standard.register(defaults: [Settings.mascot: load()?.mascot ?? "baobao"]) }

    /// Saves and reports whether anything changed, so the app only asks the widgets to reload when needed.
    @discardableResult func save() -> Bool {
        guard self != Self.load(), let data = try? JSONEncoder().encode(self) else { return false }
        UserDefaults(suiteName: Self.group)?.set(data, forKey: Self.key)
        return true
    }

    /// When each card starts to count: a learning step early, every other card when it's due.
    private var arrivals: [Date] {
        var early = ahead ?? []
        return due.map { d in
            // Not ==: taking the limit off and adding it back can move a time by a hair.
            guard let by = aheadBy, let i = early.firstIndex(where: { abs($0.timeIntervalSince(d) + by) < 0.001 }) else { return d }
            return early.remove(at: i)
        }
    }
    func dueCount(at t: Date) -> Int { arrivals.filter { $0 <= t }.count + (t.dayKey > today ? newTomorrow ?? 0 : 0) }
    func minutes(at t: Date) -> Int { t.dayKey == today ? minutesToday : 0 }
    func streak(at t: Date) -> Int {
        let n = Streak.count(Set(studied), today: t)
        return n == studied.count ? n + (streakBefore ?? 0) : n
    }
    func word(at t: Date) -> DayWord? { words.first { $0.day == t.dayKey } }
    func card(at t: Date) -> ReviewCard? { cards?.first { $0.due <= t } }

    /// The next time the due count goes up after `t`, with how many more by then.
    func nextDue(after t: Date) -> (at: Date, count: Int)? {
        let times = arrivals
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
        // The card due in 30 minutes is a learning step, with 35 minutes of learn ahead.
        var l = s; l.aheadBy = 2100; l.ahead = [now.addingTimeInterval(-300)]; l.newTomorrow = 5
        assert(l.dueCount(at: now) == 2 && l.dueCount(at: day(1)) == 3 + 5, "a learning step counts early, and once; a new day adds new words")
        assert(l.nextDue(after: now)! == (now.addingTimeInterval(2400), 1), "a step already counted isn't announced again")
        assert(s.streak(at: now) == 3 && s.streak(at: day(1)) == 3 && s.streak(at: day(2)) == 0, "streak holds a day, then breaks")
        var long = s; long.streakBefore = 240
        assert(long.streak(at: now) == 243 && long.streak(at: day(2)) == 0, "a streak longer than the days kept")
        assert(s.minutes(at: now) == 20 && s.minutes(at: day(1)) == 0, "minutes reset with the day")
        var w = WidgetSnapshot(due: [now, now.addingTimeInterval(-5)], studied: [], minutesToday: 0, today: now.dayKey, goal: 15, learned: 2, words: [],
                               cards: ["a", "b"].map { ReviewCard(id: $0, due: now, hanzi: $0, pinyin: "", meaning: "", memory: Memory(due: now)) }, aheadBy: 1200)
        w.answer(w.cards![0], 1, at: now)
        assert(w.dueCount(at: now) == 2 && w.card(at: now)?.id == "b", "a widget answer moves on to the next card; Again keeps the count")
        w.due.removeAll { $0 < now }; w.cards!.removeFirst()
        assert(w.dueCount(at: now) == 1 && w.card(at: now)?.id == "a", "Again brings the card back once nothing else is due")
        w.answer(w.cards![0], 1, at: now)
        assert(w.dueCount(at: now) == 1 && w.card(at: now)?.id == "a", "and again after a second Again")
        w.answer(w.cards![0], 4, at: now)
        assert(w.dueCount(at: now) == 0 && w.card(at: now) == nil && w.card(at: day(60))?.id == "a", "Easy puts it off to another day")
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

/// When cards come due, with the day once it isn't today: "at 16:26", "tomorrow at 16:26", "Mon at 16:26", "3 Jan at 16:26".
/// A bare time read as already gone once the next cards were due the following afternoon.
func at(_ date: Date, from now: Date) -> String {
    let cal = Calendar.current, time = date.formatted(.dateTime.hour().minute())
    if cal.isDate(date, inSameDayAs: now) { return "at \(time)" }
    if cal.isDate(date, inSameDayAs: cal.date(byAdding: .day, value: 1, to: now)!) { return "tomorrow at \(time)" }
    // A week on, a weekday alone would name the wrong day.
    let far = date >= cal.date(byAdding: .day, value: 7, to: cal.startOfDay(for: now))!
    return "\(date.formatted(far ? .dateTime.day().month() : .dateTime.weekday())) at \(time)"
}
