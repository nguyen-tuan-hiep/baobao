import Foundation
import Observation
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
    /// When this device last changed the card's schedule, for sync (newer wins). Never set on cards from before sync.
    var updatedAt: Date = Date.distantPast
    /// When this device first answered it, for the daily limit on new words. Nil for cards answered before it existed.
    var firstReview: Date? = nil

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
    // The card just before this answer (`before`), as the web's reviews keep it, so a card can be rebuilt from any review
    // on and older ones folded away (ReviewArchive). Nil on reviews from before it was kept, until Progress.fillReviewStates.
    var beforeState: Int? = nil
    var beforeStep: Int? = nil
    var beforeStability: Double? = nil
    var beforeDifficulty: Double? = nil
    var beforeLast: Date? = nil
    var beforeLapses: Int? = nil
    init(date: Date, wordId: String, rating: Int, before: Memory? = nil) {
        self.date = date; self.wordId = wordId; self.rating = rating; self.before = before
    }

    var before: Memory? {
        get {
            guard let s = beforeState.flatMap(CardState.init(rawValue:)), let st = beforeStability, let d = beforeDifficulty else { return nil }
            return Memory(state: s, step: beforeStep ?? 0, stability: st, difficulty: d, due: date, lastReview: beforeLast, lapses: beforeLapses ?? 0)
        }
        set {
            beforeState = newValue?.state.rawValue; beforeStep = newValue?.step; beforeStability = newValue?.stability
            beforeDifficulty = newValue?.difficulty; beforeLast = newValue?.lastReview; beforeLapses = newValue?.lapses
        }
    }
}

/// Seconds spent on the study pages (see studyTime) on one study day ("2026-11-21", 4 a.m. to 4 a.m.: see Date.dayKey).
@Model final class StudyDay {
    @Attribute(.unique) var key: String
    /// All devices' time, so every screen reads one number; this device's own is `seconds - remote`.
    var seconds: Int
    /// Other synced devices' time on this day (the sum of their RemoteDay rows).
    var remote: Int = 0
    init(key: String, seconds: Int = 0) { self.key = key; self.seconds = seconds }
}

/// Another device's study time on one day, as last synced.
@Model final class RemoteDay {
    @Attribute(.unique) var id: String // "2026-11-21@DEVICE"
    var key: String
    var seconds: Int
    var updatedAt: Date
    init(id: String, key: String, seconds: Int, updatedAt: Date) { self.id = id; self.key = key; self.seconds = seconds; self.updatedAt = updatedAt }
}

/// A word taken back out of the review schedule, so sync tells the other devices and doesn't bring it back.
@Model final class Forgotten {
    @Attribute(.unique) var wordId: String
    var at: Date
    init(wordId: String, at: Date) { self.wordId = wordId; self.at = at }
}

/// A word the learner saved to come back to. Unsaving keeps the row with `savedAt` nil until sync has pushed the delete.
@Model final class SavedWord {
    @Attribute(.unique) var wordId: String
    var savedAt: Date?
    var updatedAt: Date
    /// The collections it's in (WordList ids, or Default's). Nil on rows from before collections, and from the web, which has none.
    var lists: [String]? = nil
    init(wordId: String, savedAt: Date?, updatedAt: Date, lists: [String]? = nil) {
        self.wordId = wordId; self.savedAt = savedAt; self.updatedAt = updatedAt; self.lists = lists
    }
    /// The collections it shows in: none when unsaved; Default when saved with none (older rows, the web's).
    var inLists: [String] {
        guard savedAt != nil else { return [] }
        let lists = lists ?? []
        return lists.isEmpty ? [WordList.defaultID] : lists
    }
}

/// A collection of saved words the learner named. Default has no row: it can't be renamed or deleted.
/// All is every word in some collection, not one itself.
/// Deleting keeps the row with `removed` set until sync has pushed the delete (see Sync), then it goes.
@Model final class WordList {
    @Attribute(.unique) var id: String
    var name: String
    var created: Date
    var updatedAt: Date
    var removed = false
    /// An SF Symbol the learner picked; nil shows a folder.
    var icon: String? = nil
    /// A colour key from CollectionTint; nil is plain ink.
    var color: String? = nil
    static let defaultID = "default"
    /// The icon to show: a folder when none was picked, or one this build doesn't know came by sync.
    var symbol: String { icon.flatMap { WordList.icons.contains($0) ? $0 : nil } ?? "folder" }
    /// The icons a collection can take.
    static let icons = ["folder", "star", "heart", "bookmark", "flag", "bolt", "flame", "sparkles", "lightbulb", "brain.head.profile",
                        "book", "books.vertical", "character.book.closed", "graduationcap", "pencil", "text.bubble",
                        "person", "person.2", "face.smiling", "hand.thumbsup", "house", "building.2", "briefcase", "clock",
                        "calendar", "phone", "envelope", "map", "globe.asia.australia", "airplane", "car", "tram",
                        "bicycle", "figure.run", "dumbbell", "sportscourt", "fork.knife", "cup.and.saucer", "birthday.cake",
                        "carrot", "fish", "leaf", "tree", "mountain.2", "sun.max", "moon", "cloud.sun", "snowflake", "drop",
                        "pawprint", "cart", "bag", "gift", "creditcard", "dollarsign.circle", "tshirt", "stethoscope", "pills",
                        "music.note", "headphones", "film", "tv", "camera", "paintpalette", "gamecontroller", "puzzlepiece"]
    init(id: String = UUID().uuidString, name: String, created: Date = .now, updatedAt: Date = .now) {
        self.id = id; self.name = name; self.created = created; self.updatedAt = updatedAt
    }
}

enum Progress {
    /// Consecutive study days (at least one minute) ending today, or yesterday if today has no study yet.
    static func streak(_ days: [StudyDay], today: Date = .now) -> Int {
        Streak.count(Set(days.filter { $0.seconds >= 60 }.map(\.key)), today: today)
    }

    /// How many of the words learned on `dates` were already in by the end of each of the last `range` study days, today last.
    static func learnedByDay(_ dates: [Date], range: Int, today: Date = .now) -> [(day: Date, count: Int)] {
        let cal = Calendar.current, noon = today.studyNoon
        return (0..<range).reversed().map { i in
            let day = cal.date(byAdding: .day, value: -i, to: noon)!, end = day.dayEnd
            return (cal.startOfDay(for: day), dates.count { $0 < end })
        }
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

    /// The HSK 2.0 course is gone: its words' cards, answers, saves and take-backs ("hsk2-…") are deleted, here only
    /// (sync has no deletions; pulls skip words the app doesn't have). Each launch, so a pull from an old device can't bring them back.
    @MainActor static func dropOldCourse(in context: ModelContext) {
        try? context.delete(model: Card.self, where: #Predicate { $0.wordId.starts(with: "hsk2-") })
        try? context.delete(model: ReviewLog.self, where: #Predicate { $0.wordId.starts(with: "hsk2-") })
        try? context.delete(model: Forgotten.self, where: #Predicate { $0.wordId.starts(with: "hsk2-") })
        try? context.delete(model: SavedWord.self, where: #Predicate { $0.wordId.starts(with: "hsk2-") })
        try? context.save()
    }

    /// Reviews from before each kept its card's prior state get it, once, by replaying each word's reviews in order.
    @MainActor static func fillReviewStates(in context: ModelContext) {
        let key = "reviewStatesFilled"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        var memory: [String: Memory] = [:]
        for log in (try? context.fetch(FetchDescriptor<ReviewLog>(sortBy: [SortDescriptor(\.date)]))) ?? [] {
            let m = log.before ?? memory[log.wordId] ?? Memory(due: log.date)
            if log.before == nil { log.before = m }
            if let r = Rating(rawValue: log.rating) { memory[log.wordId] = FSRS.next(m, r, now: log.date, id: log.wordId) }
        }
        try? context.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Every way of marking words learned comes through here, so the chime and knock play once per action, not per word.
    @MainActor static func learn(_ words: [Word], lessonId: String, existing: Set<String>, in context: ModelContext) {
        let new = words.filter { !existing.contains($0.id) }
        let now = Date.now, ids = new.map(\.id)
        // One fetch for the lesson, not one per word.
        for f in (try? context.fetch(FetchDescriptor<Forgotten>(predicate: #Predicate { ids.contains($0.wordId) }))) ?? [] { context.delete(f) }
        for word in new {
            let card = Card(wordId: word.id, lessonId: lessonId, now: now)
            card.updatedAt = now
            context.insert(card)
        }
        if !new.isEmpty { Sfx.learned(); Haptics.learned(); Sync.soon(); try? context.save() } // saved: CardStore reloads on a save
    }

    @MainActor static func forget(_ wordIds: Set<String>, cards: [Card], in context: ModelContext) {
        let now = Date.now, ids = Array(wordIds)
        let had = Dictionary(((try? context.fetch(FetchDescriptor<Forgotten>(predicate: #Predicate { ids.contains($0.wordId) }))) ?? []).map { ($0.wordId, $0) }, uniquingKeysWith: { a, _ in a })
        for card in cards where wordIds.contains(card.wordId) {
            let id = card.wordId
            if let f = had[id] { f.at = now } else { context.insert(Forgotten(wordId: id, at: now)) }
            context.delete(card)
        }
        Sync.soon()
        try? context.save() // gone from CardStore at once
    }

    /// Puts a word in exactly these collections; none unsaves it. It keeps its first save time while it stays saved.
    @MainActor static func save(_ wordId: String, in lists: [String], context: ModelContext) {
        let now = Date.now
        let row = (try? context.fetch(FetchDescriptor<SavedWord>(predicate: #Predicate { $0.wordId == wordId })))?.first
        let savedAt = lists.isEmpty ? nil : row?.savedAt ?? now
        // Unsaved, the row goes: at once with sync off, else once Sync has pushed its delete.
        if let row, savedAt == nil, !Sync.on { context.delete(row) }
        else if let row { row.savedAt = savedAt; row.lists = lists; row.updatedAt = now }
        else if savedAt != nil { context.insert(SavedWord(wordId: wordId, savedAt: savedAt, updatedAt: now, lists: lists)) }
        // Now, not at the next autosave: an app killed before it would lose the word.
        try? context.save()
        Sync.soon()
    }

    @MainActor @discardableResult static func addList(_ name: String, icon: String? = nil, color: String? = nil, in context: ModelContext) -> WordList {
        let list = WordList(name: name)
        list.icon = icon; list.color = color
        context.insert(list)
        try? context.save()
        Sync.soon()
        return list
    }

    @MainActor static func edit(_ list: WordList, name: String, icon: String?, color: String?) {
        list.name = name; list.icon = icon; list.color = color; list.updatedAt = .now
        try? list.modelContext?.save() // now, as `save` does
        Sync.soon()
    }

    /// Deletes a collection. Its words stay saved in their other collections; those in no other are unsaved.
    @MainActor static func remove(_ list: WordList, in context: ModelContext) {
        let id = list.id, now = Date.now
        for s in (try? context.fetch(FetchDescriptor<SavedWord>(predicate: #Predicate { $0.savedAt != nil }))) ?? [] where s.inLists.contains(id) {
            s.lists = s.inLists.filter { $0 != id }; s.updatedAt = now
            if s.lists?.isEmpty == true { s.savedAt = nil; if !Sync.on { context.delete(s) } }
        }
        // As with words: gone at once with sync off, else once its delete is pushed.
        if Sync.on { list.removed = true; list.updatedAt = now } else { context.delete(list) }
        try? context.save()
        Sync.soon()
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

    /// The review queue for a course, as the Review tab asks it: reviews that are due
    /// first (oldest first), then learning steps, then words never answered, up to the day's limit, then learning steps due
    /// within the learn-ahead limit (as on the web).
    static func queue(_ cards: [Card], prefix: String, now: Date = .now) -> [Card] {
        // Each card's fields are read once: reading a SwiftData property is slow enough that sorting on them showed.
        // Words no longer in the course wait, rather than stalling the deck.
        let mine = cards.compactMap { c -> (card: Card, state: CardState, due: Date)? in
            let id = c.wordId
            return id.hasPrefix(prefix) && Catalog.wordIndex[id] != nil ? (c, c.state, c.due) : nil
        }
        let learning = { (s: CardState) in s == .learning || s == .relearning }
        typealias Row = (card: Card, state: CardState, due: Date)
        let order = { (a: Row, b: Row) in learning(a.state) == learning(b.state) ? a.due < b.due : !learning(a.state) }
        let seen = mine.filter { $0.state != .new && $0.due <= now }.sorted(by: order)
        // Compared as times, not day keys: this runs on every redraw of the root and Review, over every card.
        let day = FSRS.studyDay(now)..<now.dayEnd
        let started = mine.filter { $0.card.firstReview.map(day.contains) ?? false }.count
        let limit = UserDefaults.standard.object(forKey: Settings.newPerDay) as? Int ?? Settings.defaultNewPerDay
        let fresh = mine.filter { $0.state == .new }.map { ($0.card, $0.card.created) }.sorted { $0.1 < $1.1 }.prefix(max(0, limit - started))
        // Learning steps within the learn-ahead limit go last (as the web's buildQueue), so a card just answered doesn't come
        // straight back while other words wait. In the queue from the start: added once the rest was done, they made the
        // count jump up as the last card was answered.
        // `isDue` on the fields already read: it read the setting and the card's due again for every card.
        let ahead = UserDefaults.standard.object(forKey: Settings.learnAhead) as? Int ?? Settings.defaultLearnAhead
        let cutoff = now.addingTimeInterval(Double(ahead) * 60)
        let waiting = mine.filter { learning($0.state) && $0.due > now && $0.due <= cutoff }.sorted(by: order)
        return seen.map(\.card) + fresh.map { $0.0 } + waiting.map(\.card)
    }

    /// The span around `now` in which `queue` answers the same with the cards as they are: from the last moment at or before
    /// `now` that a card came due or into the learn-ahead window (or the study day began), up to the next one.
    /// Every card counts, any course: a narrower span only means counting again.
    static func queueChanges(_ cards: [Card], now: Date, ahead: TimeInterval) -> Range<Date> {
        var last = FSRS.studyDay(now), next = now.dayEnd
        for c in cards where c.stateRaw != CardState.new.rawValue {
            for t in [c.due, c.due.addingTimeInterval(-ahead)] {
                if t > now { if t < next { next = t } } else if t > last { last = t }
            }
        }
        return last..<next
    }

    /// When the next card joins `queue`: one coming due, or a learning step coming within the learn-ahead limit.
    static func nextArrival(_ cards: [Card], prefix: String, now: Date, ahead: TimeInterval) -> Date? {
        var next: Date?
        for c in cards {
            let state = c.state
            guard state != .new else { continue }
            let t = state == .review ? c.due : c.due.addingTimeInterval(-ahead)
            if t > now, t < next ?? .distantFuture, c.wordId.hasPrefix(prefix), Catalog.wordIndex[c.wordId] != nil { next = t }
        }
        return next
    }

    /// The cards that count as coming due, as the Review tab shows them: every scheduled card of the course, but only
    /// today's allowance of new words. Reminders, the widgets and the forecast counted every new word learned as due.
    static func scheduled(_ cards: [Card], prefix: String, now: Date = .now) -> [Card] {
        let allowed = Set(queue(cards, prefix: prefix, now: now).filter { $0.state == .new }.map(\.wordId))
        return cards.filter { $0.wordId.hasPrefix(prefix) && Catalog.wordIndex[$0.wordId] != nil && ($0.state != .new || allowed.contains($0.wordId)) }
    }

    /// What one answer changed, so it can be taken back.
    struct Graded {
        let wordId: String
        let memory: Memory
        let firstReview: Date?
        let log: ReviewLog
    }

    @MainActor @discardableResult static func grade(_ card: Card, _ rating: Rating, in context: ModelContext, now: Date = .now) -> Graded {
        let memory = card.memory, firstReview = card.firstReview
        if card.state == .new { card.firstReview = now }
        card.memory = FSRS.next(card.memory, rating, now: now, id: card.wordId)
        card.updatedAt = now
        let log = ReviewLog(date: now, wordId: card.wordId, rating: rating.rawValue, before: memory)
        context.insert(log)
        Sync.soon()
        return Graded(wordId: card.wordId, memory: memory, firstReview: firstReview, log: log)
    }

    /// Takes an answer back: the card's schedule as it was before, and its review deleted.
    /// Stamped now, so sync spreads the restored schedule; a review already pushed is marked undone on the server.
    /// False, and nothing changes, when it is no longer the card's last answer: the word was answered on another device,
    /// taken out and learned again, or a backup was restored since. (The log first: a deleted one can't be read.)
    @MainActor static func ungrade(_ g: Graded, card: Card, in context: ModelContext, now: Date = .now) -> Bool {
        guard g.log.modelContext != nil, let last = card.lastReview, abs(last.timeIntervalSince(g.log.date)) < 0.001 else { return false }
        card.memory = g.memory
        card.firstReview = g.firstReview
        card.updatedAt = now
        // Another device's answer from in between came in by sync: the memory before doesn't know it.
        let word = g.wordId, at = g.log.date
        let rest = ((try? context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.wordId == word }))) ?? []).filter { $0.date != at }
        if rest.contains(where: { $0.date > g.memory.lastReview ?? .distantPast }) {
            card.memory = FSRS.replay(rest.map { ($0.date, $0.rating, $0.before) }, id: word, created: card.created, from: ReviewArchive.byWord(context)[word]?.memory)
            card.firstReview = [g.firstReview, rest.map(\.date).min()].compactMap { $0 }.min()
        }
        Sync.undone(wordId: g.wordId, review: g.log.date, at: now)
        context.delete(g.log)
        Sync.soon()
        return true
    }
}

/// Every card, fetched again only when a save adds or removes one. Under a @Query the root fetched all of them again after
/// every answer (about 35 ms for 1,500 cards), as an answer also saves a review; a card's own changes reach the views
/// through the card itself.
@MainActor @Observable final class CardStore {
    static let shared = CardStore(BaobaoApp.container.mainContext)
    private(set) var cards: [Card]
    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private var watch: NSObjectProtocol?

    init(_ context: ModelContext) {
        self.context = context
        cards = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        // Posted on the thread that saved: the main one, as every card is written through the main context.
        watch = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: context, queue: nil) { [weak self] n in
            let keys = [ModelContext.NotificationKey.insertedIdentifiers, .deletedIdentifiers].map(\.rawValue)
            let ids = keys.flatMap { n.userInfo?[$0] as? [PersistentIdentifier] ?? [] }
            guard ids.contains(where: { $0.entityName == "Card" }) else { return }
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    func reload() { cards = (try? context.fetch(FetchDescriptor<Card>())) ?? [] }

    #if DEBUG
    static func selfCheck() {
        let context = ModelContext(try! ModelContainer(for: Card.self, ReviewLog.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let store = CardStore(context)
        let card = Card(wordId: "check-1", lessonId: "check", now: .now)
        context.insert(card); try! context.save()
        assert(store.cards.count == 1, "a new card is listed")
        let before = store.cards
        Progress.grade(card, .good, in: context); try! context.save()
        assert(zip(before, store.cards).allSatisfy { $0 === $1 } && store.cards.count == 1, "an answer doesn't fetch again")
        let one = Progress.grade(card, .good, in: context), two = Progress.grade(card, .again, in: context, now: .now.addingTimeInterval(1))
        assert(!Progress.ungrade(one, card: card, in: context) && Progress.ungrade(two, card: card, in: context)
               && Progress.ungrade(one, card: card, in: context), "only a card's last answer is taken back")
        context.delete(card); try! context.save()
        assert(store.cards.isEmpty, "a deleted card goes")
    }
    #endif
}

/// `Progress.queue`, kept between redraws. It reads every card (about 10 ms for 1,400 of them), and one answer redraws
/// Review and the root several times over, each with the same cards. Observation marks it stale as soon as a card it read
/// changes, and it holds only until `validUntil`, when time alone could change it; so it is never older than the cards
/// or the clock. `version` redraws whoever asked once it goes stale.
@MainActor @Observable final class QueueMemo {
    private var version = 0
    /// When the clock alone could change the queue: a card coming due, or the next study day.
    @ObservationIgnored private(set) var validUntil = Date.distantPast
    /// When the next card joins the queue last asked for.
    @ObservationIgnored private(set) var nextArrival: Date?
    /// The last such moment before: the root and Review share one memo, each with its own clock a little apart.
    @ObservationIgnored private var validFrom = Date.distantFuture
    @ObservationIgnored private var stale = true
    @ObservationIgnored private var key: (cards: [Card], prefix: String, limit: Int, ahead: Int)?
    @ObservationIgnored private var value: [Card] = []

    func queue(_ cards: [Card], prefix: String, now: Date) -> [Card] {
        _ = version
        let limit = UserDefaults.standard.object(forKey: Settings.newPerDay) as? Int ?? Settings.defaultNewPerDay
        let ahead = UserDefaults.standard.object(forKey: Settings.learnAhead) as? Int ?? Settings.defaultLearnAhead
        if !stale, let key, key.prefix == prefix, key.limit == limit, key.ahead == ahead, now >= validFrom, now < validUntil,
           key.cards.count == cards.count, zip(key.cards, cards).allSatisfy({ $0 === $1 }) { return value }
        stale = false
        key = (cards, prefix, limit, ahead)
        let span: Range<Date>
        (value, span, nextArrival) = withObservationTracking {
            (Progress.queue(cards, prefix: prefix, now: now), Progress.queueChanges(cards, now: now, ahead: Double(ahead) * 60),
             Progress.nextArrival(cards, prefix: prefix, now: now, ahead: Double(ahead) * 60))
        } onChange: { [weak self] in
            // Cards live in the main context, so this runs on the main thread; hop there should that ever change.
            let mark = { @MainActor in self?.stale = true; self?.version += 1 }
            if Thread.isMainThread { MainActor.assumeIsolated(mark) } else { Task { @MainActor in mark() } }
        }
        (validFrom, validUntil) = (span.lowerBound, span.upperBound)
        return value
    }

    #if DEBUG
    /// An answer must reach a remembered queue: same as counting afresh, before and after.
    static func selfCheck() {
        let noon = Date.now.studyNoon, hour = 3600.0
        // 2 a.m. still belongs to the study day before.
        let byDay = Progress.learnedByDay([noon - 72 * hour, noon - 10 * hour, noon], range: 3, today: noon).map(\.count)
        assert(byDay == [1, 2, 3], "words learned by day: \(byDay)")
        let context = ModelContext(try! ModelContainer(for: Card.self, ReviewLog.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let prefix = Catalog.prefix, now = Date.now
        let words = Catalog.books.first!.lessons.first!.words.prefix(3)
        let cards = words.map { Card(wordId: $0.id, lessonId: "check", now: now.addingTimeInterval(-60)) }
        cards.forEach(context.insert)
        let memo = QueueMemo()
        assert(memo.queue(cards, prefix: prefix, now: now) == Progress.queue(cards, prefix: prefix, now: now), "memo: first count")
        Progress.grade(memo.queue(cards, prefix: prefix, now: now)[0], .easy, in: context, now: now)
        assert(memo.queue(cards, prefix: prefix, now: now) == Progress.queue(cards, prefix: prefix, now: now), "memo: stale after an answer")
        // A review coming due in a minute joins the queue then, with no card changing in between.
        cards[1].stateRaw = CardState.review.rawValue; cards[1].stability = 5; cards[1].due = now.addingTimeInterval(60)
        let before = memo.queue(cards, prefix: prefix, now: now), later = now.addingTimeInterval(61)
        assert(!before.contains { $0 === cards[1] } && memo.validUntil <= now.addingTimeInterval(60), "memo: holds until the card comes due")
        assert(memo.queue(cards, prefix: prefix, now: later) == Progress.queue(cards, prefix: prefix, now: later)
               && memo.queue(cards, prefix: prefix, now: later).contains { $0 === cards[1] }, "memo: counts again once it has")
        // Asked again with a clock from before it came due (Review's, behind the root's), it must not answer for later.
        assert(!memo.queue(cards, prefix: prefix, now: now).contains { $0 === cards[1] }, "memo: an earlier clock counts again")
        // A learning step a few minutes off is counted from the start, behind the card that is due.
        let ahead = Double(UserDefaults.standard.object(forKey: Settings.learnAhead) as? Int ?? Settings.defaultLearnAhead) * 60
        cards[1].stateRaw = CardState.learning.rawValue; cards[1].due = now.addingTimeInterval(ahead / 2)
        cards[2].stateRaw = CardState.review.rawValue; cards[2].stability = 5; cards[2].due = now.addingTimeInterval(-60)
        assert(Progress.queue(cards, prefix: prefix, now: now).map(\.wordId) == [cards[2].wordId, cards[1].wordId], "queue: waiting steps count, last")
        // The next to arrive is neither of those already in it; a learning step arrives its learn-ahead early.
        cards[0].stateRaw = CardState.review.rawValue; cards[0].due = now.addingTimeInterval(7200)
        assert(Progress.nextArrival(cards, prefix: prefix, now: now, ahead: ahead) == cards[0].due, "next card: the first not yet in the queue")
        cards[1].due = now.addingTimeInterval(ahead + 600)
        assert(Progress.nextArrival(cards, prefix: prefix, now: now, ahead: ahead).map { abs($0.timeIntervalSince(now) - 600) < 0.001 } == true, "next card: a learning step, learn-ahead early")
        // Forgotten most first; never forgotten, or sure to last, isn't listed.
        for (c, lapses) in zip(cards, [1, 3, 2]) { c.stateRaw = CardState.review.rawValue; c.lapses = lapses; c.stability = 5 }
        assert(Progress.forgotten(cards) == [cards[1], cards[2], cards[0]], "forgotten: most often first")
        cards[1].stability = 30; cards[0].lapses = 0
        assert(Progress.forgotten(cards) == [cards[2]], "forgotten: not words that last, nor ones never forgotten")
    }
    #endif
}
