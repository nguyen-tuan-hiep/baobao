import Foundation
import SwiftData

/// A word's answers older than 90 days, folded into one row: how many there were, and the card as the last of them left
/// it. Schedules are replayed from here on (FSRS.replay), so they come out as if every old answer were still kept.
/// Synced as the setting "archive:flash:<wordId>", stamped with `until`: every device folds the same answers into the
/// same row, and the row that reaches furthest wins.
/// shortcut: an answer first synced after another device folded past its time isn't counted; matters only for a device
/// that studied the same words for over 90 days without syncing.
@Model final class ReviewArchive {
    @Attribute(.unique) var wordId: String
    var reps: Int
    var again: Int
    var lapses: Int
    var stateRaw: Int
    var step: Int
    var stability: Double
    var difficulty: Double
    /// When the last answer folded in was given.
    var until: Date

    init(wordId: String, reps: Int, again: Int, lapses: Int, memory m: Memory, until: Date) {
        self.wordId = wordId; self.reps = reps; self.again = again; self.lapses = lapses; self.until = until
        stateRaw = m.state.rawValue; step = m.step; stability = m.stability; difficulty = m.difficulty
    }

    /// From a row (as `row` writes it), or nil when it is malformed.
    convenience init?(_ r: [String: Any]) {
        func int(_ k: String) -> Int? { (r[k] as? NSNumber)?.intValue }
        guard let id = r["cardId"] as? String, id.hasPrefix("flash:"), let reps = int("reps"), reps > 0,
              let again = int("again"), (0...reps).contains(again), let lapses = int("lapses"), (0...again).contains(lapses),
              let state = int("state").flatMap(CardState.init(rawValue:)), state != .new, let step = int("learning_steps"), step >= 0,
              let stability = try? Backup.num(r["stability"]), stability > 0, let difficulty = try? Backup.num(r["difficulty"]),
              let until = try? Backup.date(r["last_review"]) else { return nil }
        self.init(wordId: String(id.dropFirst(6)), reps: reps, again: again, lapses: lapses,
                  memory: Memory(state: state, step: step, stability: stability, difficulty: difficulty, due: until), until: until)
    }

    var memory: Memory {
        Memory(state: CardState(rawValue: stateRaw) ?? .review, step: step, stability: stability, difficulty: difficulty, due: until, lastReview: until, lapses: lapses)
    }
    var row: [String: Any] {
        ["cardId": "flash:\(wordId)", "reps": reps, "again": again, "lapses": lapses, "state": stateRaw, "learning_steps": step,
         "stability": stability, "difficulty": difficulty, "last_review": Backup.string(until)]
    }
    /// Whether an answer given then is already counted here. Rows carry whole milliseconds, answers given here finer ones.
    func counts(_ date: Date) -> Bool { date < until.addingTimeInterval(0.002) }

    /// Answers from before this are folded. The start of a day, so the work comes once a day, not with every sync.
    static func cutoff(_ now: Date = .now) -> Date {
        Calendar.current.date(byAdding: .day, value: -90, to: Calendar.current.startOfDay(for: now))!
    }

    static func byWord(_ context: ModelContext) -> [String: ReviewArchive] {
        Dictionary(((try? context.fetch(FetchDescriptor<ReviewArchive>())) ?? []).map { ($0.wordId, $0) }, uniquingKeysWith: { $1 })
    }

    /// Every answer ever given, those folded away included.
    static func answerCount(_ context: ModelContext) -> Int {
        byWord(context).values.reduce((try? context.fetchCount(FetchDescriptor<ReviewLog>())) ?? 0) { $0 + $1.reps }
    }

    /// The rows to replace every answer older than 90 days, and those answers. Changes nothing yet: see `take`.
    static func old(_ context: ModelContext, now: Date = .now) throws -> (rows: [ReviewArchive], logs: [ReviewLog]) {
        let cutoff = cutoff(now), order = [SortDescriptor(\ReviewLog.date)]
        let logs = try context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.date < cutoff }, sortBy: order))
        guard !logs.isEmpty else { return ([], []) }
        let byWord = Dictionary(grouping: logs, by: \.wordId), words = Array(byWord.keys), have = Self.byWord(context)
        let kept = Dictionary(try context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.date >= cutoff && words.contains($0.wordId) }, sortBy: order))
            .map { ($0.wordId, $0) }, uniquingKeysWith: { first, _ in first })
        let cards = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<Card>(predicate: #Predicate { words.contains($0.wordId) })).map { ($0.wordId, $0) })
        let rows = byWord.map { word, logs in
            let last = logs.last!.date, before = have[word]
            // The card right after the last of them, as the next answer found it (or as it is now, with none since). When
            // that was some other answer's doing (two devices' answers merged later), worked out from the answers instead.
            let left = kept[word].map(\.before) ?? cards[word]?.memory
            let m = left.flatMap { m in m.state != .new && m.lastReview.map { abs($0.timeIntervalSince(last)) < 0.002 } == true ? m : nil }
                ?? FSRS.replay(logs.map { ($0.date, $0.rating, $0.before) }, id: word, created: logs[0].date, from: before?.memory)
            let again = logs.filter { $0.rating == Rating.again.rawValue }
            return ReviewArchive(wordId: word, reps: (before?.reps ?? 0) + logs.count, again: (before?.again ?? 0) + again.count,
                                 lapses: (before?.lapses ?? 0) + again.count { $0.beforeState == CardState.review.rawValue }, memory: m, until: last)
        }
        return (rows, logs)
    }

    /// Keeps these rows where they reach further than what is here, and deletes the answers they count.
    static func take(_ rows: [ReviewArchive], in context: ModelContext) throws {
        guard !rows.isEmpty else { return }
        var have = byWord(context)
        for r in rows {
            if let h = have[r.wordId] {
                guard !h.counts(r.until) else { continue }
                h.reps = r.reps; h.again = r.again; h.lapses = r.lapses; h.until = r.until
                h.stateRaw = r.stateRaw; h.step = r.step; h.stability = r.stability; h.difficulty = r.difficulty
            } else { context.insert(r); have[r.wordId] = r }
        }
        let words = rows.map(\.wordId), last = rows.map(\.until).max()!.addingTimeInterval(1)
        let logs = try context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.date < last && words.contains($0.wordId) }, sortBy: [SortDescriptor(\.date)]))
            .filter { have[$0.wordId]!.counts($0.date) }
        try OldAnswers.add(Dictionary(grouping: logs, by: \.wordId).mapValues { OldAnswers.pack($0.map { ($0.date, $0.rating) }) }, in: context)
        for log in logs { context.delete(log) }
    }

    #if DEBUG
    /// Folding changes no number and no schedule: checked on a made-up history, answered one by one.
    static func selfCheck() {
        let context = ModelContext(try! ModelContainer(for: Card.self, ReviewLog.self, ReviewArchive.self, OldAnswers.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let now = Date(timeIntervalSince1970: 1_800_000_000), start = now.addingTimeInterval(-200 * 86_400)
        var all: [(date: Date, rating: Int, before: Memory?)] = []
        let card = Card(wordId: "w", lessonId: "l", now: start)
        context.insert(card)
        for (i, g) in [3, 3, 3, 1, 3, 4, 1, 3, 3, 2].enumerated() {
            let at = start.addingTimeInterval(Double(i * 20) * 86_400 + 60), m = card.memory
            all.append((at, g, m))
            context.insert(ReviewLog(date: at, wordId: "w", rating: g, before: m))
            card.memory = FSRS.next(m, Rating(rawValue: g)!, now: at, id: "w")
        }
        let whole = card.memory, fold = try! old(context, now: now)
        try! take(fold.rows, in: context)
        let left = try! context.fetch(FetchDescriptor<ReviewLog>()), a = byWord(context)["w"]!
        assert(left.count == 4 && a.reps == 6 && a.again == 1 && answerCount(context) == 10, "old answers are counted, not kept")
        assert(left.allSatisfy { $0.date >= cutoff(now) }, "90 days of answers are kept whole")
        let again = FSRS.replay(left.map { ($0.date, $0.rating, $0.before) }, id: "w", created: start, from: a.memory)
        assert(again == whole && again == FSRS.replay(all, id: "w", created: start), "a schedule replayed from the fold is the same")
        let packed = try! context.fetch(FetchDescriptor<OldAnswers>())[0].packed
        assert(packed == OldAnswers.pack(all.prefix(6).map { ($0.date, $0.rating) }) && packed.count == a.reps * 5, "the folded answers themselves are kept")
        let back = OldAnswers.unpack(packed)
        assert(back.count == 6 && back[3].date == Date(timeIntervalSince1970: all[3].date.timeIntervalSince1970.rounded(.down)) && back[3].rating == 1, "and can be read back")
        let month = (-30 ... -1).map { now.addingTimeInterval(Double($0) * 86_400) }
        assert(FSRS.recallHistory(left.map { ($0.date, "w", $0.rating) }, from: ["w": a.memory], at: month) == FSRS.recallHistory(all.map { ($0.date, "w", $0.rating) }, at: month),
               "the memory chart is the same")
        let copy = ReviewArchive(a.row)!
        assert(copy.memory.stability == a.memory.stability && copy.counts(a.until) && copy.reps == 6, "a row survives the trip")
        try! take([copy], in: context)
        assert(answerCount(context) == 10, "the same fold from another device counts once")
    }
    #endif
}

/// The answers of a word that its ReviewArchive counts, five bytes each, oldest first: the time in whole seconds since 1970
/// (four bytes, little-endian) and the rating. For fitting FSRS's weights to this learner (Optimizer), which needs a word's answers from
/// its very first; read for nothing else. Not synced, but in backups. A word is whole when it has ReviewArchive.reps of them;
/// with fewer, the rest were folded on another device before they reached this one.
@Model final class OldAnswers {
    @Attribute(.unique) var wordId: String
    var packed: Data

    init(wordId: String, packed: Data) { self.wordId = wordId; self.packed = packed }

    static func pack(_ answers: [(date: Date, rating: Int)]) -> Data {
        answers.reduce(into: Data()) { out, a in
            withUnsafeBytes(of: UInt32(clamping: Int(a.date.timeIntervalSince1970)).littleEndian) { out.append(contentsOf: $0) }
            out.append(UInt8(clamping: a.rating))
        }
    }

    static func unpack(_ packed: Data) -> [(date: Date, rating: Int)] {
        let b = [UInt8](packed)
        return stride(from: 0, to: b.count - 4, by: 5).map { i -> (date: Date, rating: Int) in
            let seconds = b[i..<i + 4].reversed().reduce(0) { $0 << 8 | Int($1) }
            return (Date(timeIntervalSince1970: Double(seconds)), Int(b[i + 4]))
        }
    }

    /// Puts these after what each word already has.
    static func add(_ new: [String: Data], in context: ModelContext) throws {
        let words = Array(new.keys)
        let have = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<OldAnswers>(predicate: #Predicate { words.contains($0.wordId) })).map { ($0.wordId, $0) })
        for (word, packed) in new {
            if let h = have[word] { h.packed += packed } else { context.insert(OldAnswers(wordId: word, packed: packed)) }
        }
    }
}
