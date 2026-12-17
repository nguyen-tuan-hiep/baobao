import ActivityKit
import Foundation
import SwiftData
import UIKit
import WidgetKit

/// Starts, updates and ends Baobao's Live Activities (drawn by StudyLiveActivity in the widget extension).
/// Everything is local: no push server, so an activity only changes while the app runs (or a button wakes it).
@MainActor enum LiveStudy {
    /// When the streak banner appears on a day not yet studied.
    static let streakHour = 20

    private static var context: ModelContext { BaobaoApp.container.mainContext }
    private static var goal: Int { UserDefaults.standard.object(forKey: Settings.dailyGoal) as? Int ?? 15 }
    private static var days: [StudyDay] { (try? context.fetch(FetchDescriptor<StudyDay>())) ?? [] }

    private static func live(_ kind: StudyActivity.Kind) -> [Activity<StudyActivity>] {
        Activity<StudyActivity>.activities.filter { $0.attributes.kind == kind && ($0.activityState == .active || $0.activityState == .pending || $0.activityState == .stale) }
    }

    /// The buttons on the activities (LiveAction).
    static func handle(_ action: String) async {
        let ratings = ["again", "hard", "good", "easy"]
        takeWidgetAnswers()
        if action == "flip" { flip() }
        else if action == "sync" { await sync() }
        else if let i = ratings.firstIndex(of: action), let r = Rating(rawValue: i + 1) { grade(r) }
    }

    /// The Review widget's Sync button: the answers are counted by now (see handle), so the widgets, the reminders and the
    /// other devices get to know. The widget first, as the server may be slow or out of reach; what isn't sent goes later.
    private static func sync() async {
        let cards = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        WidgetSnapshot.make(cards: cards, context: context).save()
        WidgetCenter.shared.reloadAllTimelines()
        review(answered: false)
        planReminders(cards)
        await Sync.refresh()
    }

    /// Plans the next reminders, a banner and notifications, for the cards as they are now.
    static func planReminders(_ cards: [Card]) {
        let on = UserDefaults.standard.object(forKey: Settings.reminders) as? Bool ?? true
        let scheduled = Progress.scheduled(cards, prefix: prefix)
        planDue(cards, scheduled: scheduled, enabled: on)
        Reminders.schedule(scheduled.map { ($0.due, $0.state == .review) }, enabled: on)
    }

    /// Counts the answers given on the medium Review widget (WidgetRate), each at the time it was given.
    static func takeWidgetAnswers() {
        let answers = WidgetSnapshot.answers
        guard !answers.isEmpty else { return }
        for a in answers.sorted(by: { $0.date < $1.date }) {
            let id = a.id
            // Skipped when the word was taken out meanwhile, or answered later on another device.
            guard let r = Rating(rawValue: a.rating), let card = (try? context.fetch(FetchDescriptor<Card>(predicate: #Predicate { $0.wordId == id })))?.first,
                  (card.lastReview ?? .distantPast) < a.date else { continue }
            Progress.grade(card, r, in: context, now: a.date)
        }
        try? context.save()
        // Only once saved: an answer read twice is skipped above, one dropped too soon would be lost. Any given meanwhile stays.
        WidgetSnapshot.answers.removeAll(where: answers.contains)
        Sync.pushAgain(from: answers.map(\.date).min()!)
    }

    // MARK: Review session (ideas 1–3)

    private static var prefix: String { Catalog.prefix }

    private static func queue(at now: Date = .now) -> [Card] {
        Progress.queue((try? context.fetch(FetchDescriptor<Card>())) ?? [], prefix: prefix, now: now)
    }

    /// The review activity on screen; one still waiting for its start (see planDue) doesn't count.
    private static func current() -> Activity<StudyActivity>? { live(.review).first { $0.activityState != .pending } }

    /// Call after every answer (`answered`) and when the app comes back. The first answer starts the session's activity;
    /// later calls move it to the next card, and an empty queue ends it with a short "All caught up".
    /// `due`: the review queue, when the caller already has it, so it isn't counted again.
    static func review(answered: Bool, due: [Card]? = nil) {
        // A scheduled one is out of date once the app is open; planDue sets a new one on leaving.
        for a in live(.review) where a.activityState == .pending { Task { await a.end(nil, dismissalPolicy: .immediate) } }
        let current = current()
        guard answered || current != nil else { return }
        // Counted only once there is an activity to move on: a widget answer without one shouldn't wait for it.
        let q = due ?? queue()
        var s = current?.content.state ?? .init()
        if answered { s.done += 1 }
        s.flipped = false
        s.left = q.count
        if let card = q.first, let entry = Catalog.wordIndex[card.wordId] {
            s.hanzi = entry.word.hanzi; s.pinyin = entry.word.pinyin; s.meaning = entry.word.meaning
        }
        s.minutes = Progress.minutes(days); s.goal = goal
        // Left mid-session, the card shown goes stale after a few hours rather than lingering all day.
        let content = ActivityContent(state: s, staleDate: .now.addingTimeInterval(4 * 3600))
        if let current {
            // "All caught up" lingers only when finished on the Lock Screen; in the app it would pop up on leaving.
            let dismissal: ActivityUIDismissalPolicy = UIApplication.shared.applicationState == .active ? .immediate : .after(.now.addingTimeInterval(30))
            Task { q.isEmpty ? await current.end(content, dismissalPolicy: dismissal) : await current.update(content) }
        } else if !q.isEmpty, !requesting {
            // Off the main thread: the request waits on the system for ~0.1 s. The flag stops a second one meanwhile.
            requesting = true
            Task.detached {
                _ = try? Activity.request(attributes: StudyActivity(kind: .review), content: content)
                await MainActor.run { requesting = false }
            }
        }
    }
    private static var requesting = false

    private static func flip() {
        guard let current = current() else { return }
        var s = current.content.state
        s.flipped = true
        Task { await current.update(ActivityContent(state: s, staleDate: current.content.staleDate)) }
    }

    /// An answer given on the Lock Screen: the same as in the Review tab, for the card the activity shows.
    private static func grade(_ r: Rating) {
        // The queue may have moved since the activity was drawn (a card came due): never grade a word not on screen.
        let shown = current()?.content.state
        guard let card = queue().first(where: {
            let word = Catalog.wordIndex[$0.wordId]?.word
            return word?.hanzi == shown?.hanzi && word?.pinyin == shown?.pinyin
        }) else { review(answered: false); return }
        Progress.grade(card, r, in: context)
        try? context.save()
        Sfx.answer(r)
        review(answered: true)
    }

    /// Today's minutes moved on (the app's clock, once a minute).
    static func minutesChanged() {
        if let current = current() {
            var s = current.content.state
            let minutes = Progress.minutes(days)
            if s.minutes != minutes || s.goal != goal {
                s.minutes = minutes; s.goal = goal
                Task { await current.update(ActivityContent(state: s, staleDate: current.content.staleDate)) }
            }
        }
        planStreak()
    }

    /// Schedules the review banner for the next reminder (the same time Reminders would notify), with the first card
    /// and how many are due by then; iOS starts it on its own. Call on leaving the app.
    /// `cards`, `scheduled`: the caller's, so leaving the app doesn't fetch every card again.
    static func planDue(_ all: [Card], scheduled cards: [Card], enabled: Bool, now: Date = .now) {
        // A pending one is replaced; a session left hours ago (stale) gives way to the new one.
        for a in live(.review) where a.activityState != .active { Task { await a.end(nil, dismissalPolicy: .immediate) } }
        // Not over a session still open, and not without the reminders or Live Activities turned on.
        guard enabled, !live(.review).contains(where: { $0.activityState == .active }), ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let time = UserDefaults.standard.object(forKey: Settings.reminderTime) as? Int ?? -1
        guard let start = Reminders.slots(cards.map { ($0.due, $0.state == .review) }, now: now, time: time >= 0 ? time : nil, limit: 1).first?.0
        else { return }
        let q = Progress.queue(all, prefix: prefix, now: start)
        guard let card = q.first, let entry = Catalog.wordIndex[card.wordId] else { return }
        var s = StudyActivity.ContentState()
        s.hanzi = entry.word.hanzi; s.pinyin = entry.word.pinyin; s.meaning = entry.word.meaning
        s.left = q.count; s.goal = goal
        if start.dayKey == now.dayKey { s.minutes = Progress.minutes(days) }
        let content = ActivityContent(state: s, staleDate: start.addingTimeInterval(4 * 3600))
        let alert = AlertConfiguration(title: "Time to review",
                                       body: q.count == 1 ? "1 word is due." : "\(q.count) words are due.", sound: .default)
        _ = try? Activity.request(attributes: StudyActivity(kind: .review), content: content, style: .standard, alertConfiguration: alert, start: start)
    }

    // MARK: Streak at risk (idea 4)

    /// Keeps one streak banner scheduled for the next evening that could break the streak: today at `streakHour` if
    /// today has no study yet, otherwise tomorrow. iOS 26 starts a scheduled activity by itself, so no server is needed.
    /// Studying a minute that day replaces it with the next day's.
    static func planStreak(now: Date = .now) {
        let cal = Calendar.current
        let studied = Set(days.filter { $0.seconds >= 60 }.map(\.key))
        let day = studied.contains(now.dayKey) ? cal.date(byAdding: .day, value: 1, to: now)! : now
        let streak = Streak.count(studied, today: day)
        let current = live(.streak)
        for a in current where a.attributes.title != day.dayKey || streak == 0 {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
        guard streak > 0, !current.contains(where: { $0.attributes.title == day.dayKey }) else { return }
        var s = StudyActivity.ContentState()
        s.streak = streak; s.goal = goal
        let content = ActivityContent(state: s, staleDate: day.dayEnd)
        let attributes = StudyActivity(kind: .streak, title: day.dayKey)
        let start = cal.date(bySettingHour: streakHour, minute: 0, second: 0, of: day.studyNoon)!
        if start <= now {
            _ = try? Activity.request(attributes: attributes, content: content)
        } else {
            let alert = AlertConfiguration(title: "Keep your \(streak)-day streak", body: "Study a minute before 4 a.m.", sound: .default)
            _ = try? Activity.request(attributes: attributes, content: content, style: .standard, alertConfiguration: alert, start: start)
        }
    }
}

extension WidgetSnapshot {
    /// What the widgets show, for the course in use.
    @MainActor static func make(cards: [Card], context: ModelContext, now: Date = .now) -> WidgetSnapshot {
        // First, so an answer still waiting isn't asked again.
        LiveStudy.takeWidgetAnswers()
        let ahead = Double(UserDefaults.standard.object(forKey: Settings.learnAhead) as? Int ?? Settings.defaultLearnAhead) * 60
        let mine = cards.filter { $0.wordId.hasPrefix(Catalog.prefix) }
        // New words past today's limit stay out, as in the Review tab; a learning step counts as due a little early.
        let scheduled = Progress.scheduled(mine, prefix: Catalog.prefix, now: now)
        let learning = scheduled.filter { $0.state == .learning || $0.state == .relearning }
        let newWords = mine.filter { $0.state == .new && Catalog.wordIndex[$0.wordId] != nil }.count
        let limit = UserDefaults.standard.object(forKey: Settings.newPerDay) as? Int ?? Settings.defaultNewPerDay
        let newTomorrow = max(0, min(newWords, limit) - scheduled.filter { $0.state == .new }.count)
        let due = scheduled.map { c in
            (card: c, at: c.state == .learning || c.state == .relearning ? c.due.addingTimeInterval(-ahead) : c.due)
        }.sorted { $0.at < $1.at }
        let since = Calendar.current.date(byAdding: .day, value: -60, to: now)!.dayKey
        let books = Catalog.books
        let words = (0..<7).compactMap { n -> WidgetSnapshot.DayWord? in
            let day = Calendar.current.date(byAdding: .day, value: n, to: now)!
            return Course.wordsOfDay(books, on: day).first.map { .init(day: day.dayKey, hanzi: $0.hanzi, pinyin: $0.pinyin, meaning: $0.meaning, id: $0.id) }
        }
        // shortcut: the widget only knows the cards due within 30 days; past them it shows the count until the app runs again.
        let month = now.addingTimeInterval(30 * 86_400)
        let next = due.prefix { $0.at <= month }.compactMap { d in
            Catalog.wordIndex[d.card.wordId].map { ReviewCard(id: d.card.wordId, due: d.at, hanzi: $0.word.hanzi, pinyin: $0.word.pinyin, meaning: $0.word.meaning, memory: d.card.memory) }
        }
        // Fetched here rather than through @Query: the clock writes today's StudyDay every 15 s, and a query on the
        // root would redraw the whole app each time.
        let studyDays = (try? context.fetch(FetchDescriptor<StudyDay>())) ?? []
        return WidgetSnapshot(due: scheduled.map(\.due), studied: studyDays.filter { $0.seconds >= 60 && $0.key >= since }.map(\.key).sorted(),
                              minutesToday: Progress.minutes(studyDays, on: now), today: now.dayKey,
                              goal: UserDefaults.standard.object(forKey: Settings.dailyGoal) as? Int ?? 15,
                              learned: mine.count, words: words, cards: Array(next),
                              ahead: learning.map { $0.due.addingTimeInterval(-ahead) }, newTomorrow: newTomorrow, aheadBy: ahead,
                              scheduler: [Settings.retention: FSRS.retention, Settings.maxInterval: FSRS.maxDays], weights: FSRS.weights.w)
    }
}
