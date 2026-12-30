import ActivityKit
import Foundation
import SwiftData
import UIKit
import WidgetKit

/// Plans what reaches the learner outside the app: the reminders, and the streak's Live Activity (drawn by StudyLiveActivity in the widget extension).
/// Everything is local: no push server, so the activity only changes while the app runs.
@MainActor enum LiveStudy {
    /// When the streak banner appears on a day not yet studied.
    static let streakHour = 20

    private static var context: ModelContext { BaobaoApp.container.mainContext }
    private static var goal: Int { UserDefaults.standard.object(forKey: Settings.dailyGoal) as? Int ?? 15 }
    private static var days: [StudyDay] { (try? context.fetch(FetchDescriptor<StudyDay>())) ?? [] }

    private static func live(_ kind: StudyActivity.Kind) -> [Activity<StudyActivity>] {
        Activity<StudyActivity>.activities.filter { $0.attributes.kind == kind && ($0.activityState == .active || $0.activityState == .pending || $0.activityState == .stale) }
    }

    /// The Review widget's Sync button (LiveAction): its answers are counted, and the widgets, the reminders and the
    /// other devices get to know. The widget first, as the server may be slow or out of reach; what isn't sent goes later.
    static func sync() async {
        takeWidgetAnswers()
        let cards = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        WidgetSnapshot.make(cards: cards, context: context).save()
        WidgetCenter.shared.reloadAllTimelines()
        planReminders(cards)
        await Sync.refresh()
    }

    /// Plans the next reminders for the cards as they are now.
    static func planReminders(_ cards: [Card]) {
        let on = UserDefaults.standard.object(forKey: Settings.reminders) as? Bool ?? true
        let scheduled = Progress.scheduled(cards, prefix: Catalog.prefix)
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

    /// Keeps one streak banner scheduled for the next evening that could break the streak: today at `streakHour` if
    /// today has no study yet, otherwise tomorrow. iOS 26 starts a scheduled activity by itself, so no server is needed.
    /// Studying a minute that day replaces it with the next day's.
    static func planStreak(now: Date = .now) {
        let cal = Calendar.current
        let studied = Set(days.filter { $0.seconds >= 60 }.map(\.key))
        let day = studied.contains(now.dayKey) ? cal.date(byAdding: .day, value: 1, to: now)! : now
        let streak = Streak.count(studied, today: day)
        let current = live(.streak)
        // Older versions put review cards on the Lock Screen: one still there, or due to appear, goes.
        for a in live(.review) { Task { await a.end(nil, dismissalPolicy: .immediate) } }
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
        let first = Calendar.current.date(byAdding: .day, value: -60, to: now)!, since = first.dayKey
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
        let studied = Set(studyDays.filter { $0.seconds >= 60 }.map(\.key))
        // Counted here for the days left out: the widget would count a long streak again for every entry of its timeline.
        let before = studied.contains(since) ? Streak.count(studied, today: first) - 1 : 0
        return WidgetSnapshot(due: scheduled.map(\.due), studied: studied.filter { $0 >= since }.sorted(), streakBefore: before,
                              minutesToday: Progress.minutes(studyDays, on: now), today: now.dayKey,
                              goal: UserDefaults.standard.object(forKey: Settings.dailyGoal) as? Int ?? 15,
                              learned: mine.count, words: words, cards: Array(next),
                              ahead: learning.map { $0.due.addingTimeInterval(-ahead) }, newTomorrow: newTomorrow, aheadBy: ahead,
                              scheduler: [Settings.retention: FSRS.retention, Settings.maxInterval: FSRS.maxDays], weights: FSRS.weights.w,
                              mascot: UserDefaults.standard.string(forKey: Settings.mascot))
    }
}
