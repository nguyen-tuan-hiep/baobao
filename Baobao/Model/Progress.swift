import Foundation
import SwiftData

/// A word the learner has started: its review schedule. A word with a card counts as learned.
@Model final class Card {
    @Attribute(.unique) var wordId: String
    var lessonId: String
    var created: Date
    var stateRaw: Int
    var step: Int
    var stability: Double
    var difficulty: Double
    var due: Date
    var lastReview: Date?
    var lapses: Int

    init(wordId: String, lessonId: String, now: Date = .now) {
        self.wordId = wordId; self.lessonId = lessonId; created = now
        stateRaw = CardState.new.rawValue; step = 0; stability = 0; difficulty = 0; due = now; lastReview = nil; lapses = 0
    }

    var state: CardState { CardState(rawValue: stateRaw) ?? .new }
    /// FSRS expects it to survive three weeks: "known", as on the web.
    var isMature: Bool { state == .review && stability >= 21 }

    var memory: Memory {
        get { Memory(state: state, step: step, stability: stability, difficulty: difficulty, due: due, lastReview: lastReview, lapses: lapses) }
        set { stateRaw = newValue.state.rawValue; step = newValue.step; stability = newValue.stability; difficulty = newValue.difficulty
              due = newValue.due; lastReview = newValue.lastReview; lapses = newValue.lapses }
    }
}

@Model final class ReviewLog {
    var date: Date
    var wordId: String
    var rating: Int
    init(date: Date, wordId: String, rating: Int) { self.date = date; self.wordId = wordId; self.rating = rating }
}

/// Seconds spent in the app on one study day ("2026-11-21", 4 a.m. to 4 a.m.: see Date.dayKey).
@Model final class StudyDay {
    @Attribute(.unique) var key: String
    var seconds: Int
    init(key: String, seconds: Int = 0) { self.key = key; self.seconds = seconds }
}

enum Progress {
    /// Consecutive study days (at least one minute) ending today, or yesterday if today has no study yet.
    static func streak(_ days: [StudyDay], today: Date = .now) -> Int {
        Streak.count(Set(days.filter { $0.seconds >= 60 }.map(\.key)), today: today)
    }

    static func minutes(_ days: [StudyDay], on date: Date = .now) -> Int {
        (days.first { $0.key == date.dayKey }?.seconds ?? 0) / 60
    }

    /// Day intervals used to fall due at 4 a.m.; move those cards back to the hour of their last answer, once.
    @MainActor static func restoreDueHours(in context: ModelContext, cal: Calendar = .current) {
        let key = "dueHoursRestored"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let cards = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        for card in cards where card.state == .review {
            guard let last = card.lastReview, card.due == FSRS.studyDay(card.due, cal: cal) else { continue }
            card.due = FSRS.dueDay(last, FSRS.dayCount(from: last, to: card.due, cal: cal), cal: cal)
        }
        try? context.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Every way of marking words learned comes through here, so the chime and knock play once per action, not per word.
    @MainActor static func learn(_ words: [Word], lessonId: String, existing: Set<String>, in context: ModelContext) {
        let new = words.filter { !existing.contains($0.id) }
        for word in new { context.insert(Card(wordId: word.id, lessonId: lessonId)) }
        if !new.isEmpty { Sfx.learned(); Haptics.learned() }
    }

    static func forget(_ wordIds: Set<String>, cards: [Card], in context: ModelContext) {
        for card in cards where wordIds.contains(card.wordId) { context.delete(card) }
    }

    /// Marks every word of a lesson learned, or takes them all back out of the review schedule.
    @MainActor static func setLesson(_ lesson: Lesson, done: Bool, cards: [Card], in context: ModelContext) {
        if done { learn(lesson.words, lessonId: lesson.id, existing: Set(cards.map(\.wordId)), in: context) }
        else { forget(Set(lesson.words.map(\.id)), cards: cards, in: context) }
    }

    /// Due now, or a same-day learning step within the learn-ahead limit (as on the web).
    static func isDue(_ card: Card, now: Date = .now) -> Bool {
        if card.due <= now { return true }
        let ahead = UserDefaults.standard.object(forKey: Settings.learnAhead) as? Int ?? Settings.defaultLearnAhead
        let learning = card.stateRaw == CardState.learning.rawValue || card.stateRaw == CardState.relearning.rawValue
        return learning && card.due <= now.addingTimeInterval(Double(ahead) * 60)
    }

    /// The review queue for a course, as the Review tab and the review Live Activity both ask it: reviews that are due
    /// first (oldest first), then learning steps.
    static func queue(_ cards: [Card], prefix: String, now: Date = .now) -> [Card] {
        let learning = { (c: Card) in c.state == .learning || c.state == .relearning }
        return cards.filter { $0.wordId.hasPrefix(prefix) && isDue($0, now: now) }
            .sorted { learning($0) == learning($1) ? $0.due < $1.due : !learning($0) }
    }

    static func grade(_ card: Card, _ rating: Rating, in context: ModelContext, now: Date = .now) {
        card.memory = FSRS.next(card.memory, rating, now: now, id: card.wordId)
        context.insert(ReviewLog(date: now, wordId: card.wordId, rating: rating.rawValue))
    }
}
