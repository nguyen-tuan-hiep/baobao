import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The web app's backup file (`format: "learn-chinese"`, version 0), so progress moves between the two.
enum Backup {
    enum Failure: LocalizedError {
        case format
        var errorDescription: String? { "The backup file has the wrong format or contains invalid data." }
    }

    struct Contents {
        var cards: [[String: Any]]
        var reviews: [[String: Any]]
        /// Answers over 90 days old, folded per word (`archive`; older backups have none).
        var archive: [[String: Any]] = []
        var reviewCount: Int { reviews.count + archive.reduce(0) { $0 + (($1["reps"] as? NSNumber)?.intValue ?? 0) } }
        var days: [[String: Any]]
        var settings: [String: Any]
        /// Saved words and when they were saved (`saved`, added later in v5; older backups have none).
        var saved: [String: Date] = [:]
        /// The collections each saved word is in, and the collections' names (this app's addition; the web ignores both).
        var savedLists: [String: [String]] = [:]
        var collections: [(id: String, name: String, icon: String?, color: String?)] = []
        /// Badges and when each was earned (this app's addition; older backups have none).
        var achievements: [String: Date] = [:]
        /// Words the web marks learned (`lessons` rows keyed by word id with `done.vocab`, in ms), which may have no review card yet.
        var learned: [String: Date]
        var wordCount: Int { Set(cards.compactMap { $0["ref"] as? String }).union(learned.keys).count }
    }

    private static let iso: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()
    private static let isoPlain = ISO8601DateFormatter()
    static func string(_ d: Date) -> String { iso.string(from: d) }
    static func date(_ v: Any?) throws -> Date {
        guard let s = v as? String, let d = iso.date(from: s) ?? isoPlain.date(from: s) else { throw Failure.format }
        return d
    }
    static func num(_ v: Any?) throws -> Double {
        guard let n = v as? NSNumber, n.doubleValue.isFinite, n.doubleValue >= 0 else { throw Failure.format }
        return n.doubleValue
    }

    static func export(_ context: ModelContext) throws -> Data {
        let cards = try context.fetch(FetchDescriptor<Card>())
        let logs = try context.fetch(FetchDescriptor<ReviewLog>(sortBy: [SortDescriptor(\.date)]))
        let days = try context.fetch(FetchDescriptor<StudyDay>())
        let saved = try context.fetch(FetchDescriptor<SavedWord>()).compactMap { s in
            s.savedAt.map { ["wordId": s.wordId, "savedAt": Int($0.timeIntervalSince1970 * 1000), "lists": s.inLists] as [String: Any] }
        }
        let collections = try context.fetch(FetchDescriptor<WordList>(predicate: #Predicate { !$0.removed }, sortBy: [SortDescriptor(\.created)]))
            .map { ["id": $0.id, "name": $0.name, "icon": $0.icon.map { $0 as Any } ?? NSNull(), "color": $0.color.map { $0 as Any } ?? NSNull()] as [String: Any] }
        let earned = try context.fetch(FetchDescriptor<Earned>()).map { ["id": $0.id, "at": string($0.at)] }
        let byWord = Dictionary(uniqueKeysWithValues: cards.map { ($0.wordId, $0) })
        let reps = Dictionary(grouping: logs, by: \.wordId).mapValues(\.count), archives = ReviewArchive.byWord(context)
        let cardRows = cards.map { cardRow($0, reps: (reps[$0.wordId] ?? 0) + (archives[$0.wordId]?.reps ?? 0)) }
        let firsts = Self.firstAnswers(logs)
        let reviewRows: [[String: Any]] = logs.compactMap { log in byWord[log.wordId].map { reviewRow(log, card: $0, first: firsts[log.wordId] == log.date) } }
        // The answers themselves are this app's addition; the web ignores them.
        let old = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<OldAnswers>()).map { ($0.wordId, $0.packed.base64EncodedString()) })
        let archiveRows = archives.values.map { a in a.row.merging(old[a.wordId].map { ["answers": $0] } ?? [:]) { $1 } }
        let d = UserDefaults.standard
        let root: [String: Any] = [
            "format": "learn-chinese", "version": 0, "exportedAt": string(.now),
            "cards": cardRows, "reviews": reviewRows, "archive": archiveRows, "days": days.map { ["date": $0.key, "seconds": $0.seconds] },
            // The web counts a word learned by its lesson-state row, not by its card.
            "lessons": cards.map { ["lessonId": $0.wordId, "done": ["vocab": Int($0.created.timeIntervalSince1970 * 1000)]] }, "studyPlan": NSNull(), "planDays": [], "planWeeks": [], "saved": saved, "collections": collections, "achievements": earned,
            "srsSettings": ["fsrsModel": "FSRS-6", "fsrsWeights": FSRS.weights.w, "desiredRetention": FSRS.retention, "newCardsPerDay": d.object(forKey: Settings.newPerDay) as? Int ?? Settings.defaultNewPerDay,
                            "maximumInterval": Int(FSRS.maxDays), "learnAheadMinutes": d.object(forKey: Settings.learnAhead) as? Int ?? Settings.defaultLearnAhead],
        ]
        return try JSONSerialization.data(withJSONObject: root, options: .sortedKeys)
    }

    private static func fsrs(_ c: Card) -> [String: Any] {
        let scheduled = c.lastReview.map { max(0, Calendar.current.dateComponents([.day], from: $0, to: c.due).day ?? 0) } ?? 0
        var o: [String: Any] = ["due": string(c.due), "stability": c.stability, "difficulty": c.difficulty, "elapsed_days": 0,
                                "scheduled_days": scheduled, "lapses": c.lapses, "learning_steps": c.step, "state": c.stateRaw]
        if let l = c.lastReview { o["last_review"] = string(l) }
        return o
    }

    /// A `cards` row; sync sends the same rows.
    static func cardRow(_ c: Card, reps: Int) -> [String: Any] {
        fsrs(c).merging(["id": "flash:\(c.wordId)", "kind": "flash", "ref": c.wordId, "lessonId": c.lessonId,
                         "createdAt": string(c.created), "reps": reps]) { $1 }
    }

    /// Each word's earliest answer.
    static func firstAnswers(_ logs: [ReviewLog]) -> [String: Date] {
        Dictionary(logs.map { ($0.wordId, $0.date) }, uniquingKeysWith: min)
    }

    /// A `reviews` row: as ts-fsrs logs, the card as it was just before the answer (`due` is then its last review).
    /// `first`: the word's first answer. Its state is then New, which the web counts toward the daily limit on new words.
    static func reviewRow(_ log: ReviewLog, card c: Card, first: Bool) -> [String: Any] {
        var o = fsrs(c)
        o.removeValue(forKey: "last_review"); o.removeValue(forKey: "lapses")
        // shortcut: a review without its prior state (none after fillReviewStates) carries the card's current memory.
        o["state"] = first ? CardState.new.rawValue : max(c.stateRaw, CardState.learning.rawValue)
        if let b = log.before {
            o.merge(["state": b.state.rawValue, "learning_steps": b.step, "stability": b.stability, "difficulty": b.difficulty,
                     "due": string(b.lastReview ?? log.date)]) { $1 }
        }
        o.merge(["cardId": "flash:\(log.wordId)", "kind": "flash", "rating": log.rating, "date": log.date.dayKey,
                 "review": string(log.date), "last_elapsed_days": 0]) { $1 }
        return o
    }

    /// The card just before a review, from a `reviews` row (as reviewRow writes it), or nil when the row doesn't say.
    static func before(_ r: [String: Any]) -> Memory? {
        guard let state = (r["state"] as? NSNumber)?.intValue, let s = CardState(rawValue: state),
              let stability = try? num(r["stability"]), let difficulty = try? num(r["difficulty"]) else { return nil }
        let last = s == .new ? nil : try? date(r["due"])
        if s != .new && last == nil { return nil }
        return Memory(state: s, step: (r["learning_steps"] as? NSNumber)?.intValue ?? 0, stability: stability, difficulty: difficulty,
                      due: last ?? .distantPast, lastReview: last)
    }

    /// A card's memory from a `cards` row, or nil when the row is malformed.
    static func memory(_ c: [String: Any]) -> Memory? {
        guard let state = (c["state"] as? NSNumber)?.intValue, (0...3).contains(state),
              let stability = try? num(c["stability"]), let difficulty = try? num(c["difficulty"]), let due = try? date(c["due"]) else { return nil }
        let last = c["last_review"].flatMap { try? date($0) }
        if state != 0 && last == nil { return nil }
        return Memory(state: CardState(rawValue: state) ?? .new, step: (c["learning_steps"] as? NSNumber)?.intValue ?? 0,
                      stability: stability, difficulty: difficulty, due: due, lastReview: last, lapses: (c["lapses"] as? NSNumber)?.intValue ?? 0)
    }

    /// Checks the whole file before anything is changed.
    static func parse(_ data: Data) throws -> Contents {
        guard data.count <= 200 * 1024 * 1024,
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["format"] as? String == "learn-chinese", (root["version"] as? NSNumber)?.intValue == 0,
              let cards = root["cards"] as? [[String: Any]], let reviews = root["reviews"] as? [[String: Any]],
              let days = root["days"] as? [[String: Any]] else { throw Failure.format }
        var ids = Set<String>()
        for c in cards {
            guard c["kind"] as? String == "flash", let ref = c["ref"] as? String, !ref.isEmpty, c["id"] as? String == "flash:\(ref)",
                  c["lessonId"] is String, let state = (c["state"] as? NSNumber)?.intValue, (0...3).contains(state),
                  ids.insert(ref).inserted else { throw Failure.format }
            _ = try date(c["due"]); _ = try date(c["createdAt"]); _ = try num(c["stability"]); _ = try num(c["difficulty"])
            if state != 0 { _ = try date(c["last_review"]) }
        }
        for r in reviews {
            guard let id = r["cardId"] as? String, ids.contains(String(id.dropFirst(6))), id.hasPrefix("flash:"),
                  let rating = (r["rating"] as? NSNumber)?.intValue, (1...4).contains(rating) else { throw Failure.format }
            _ = try date(r["review"])
        }
        let archive = root["archive"] as? [[String: Any]] ?? []
        guard archive.allSatisfy({ ReviewArchive($0) != nil }) else { throw Failure.format }
        for d in days { guard let k = d["date"] as? String, k.count == 10 else { throw Failure.format }; _ = try num(d["seconds"]) }
        var learned: [String: Date] = [:]
        for l in root["lessons"] as? [[String: Any]] ?? [] {
            guard let id = l["lessonId"] as? String, Catalog.wordIndex[id] != nil,
                  let ms = ((l["done"] as? [String: Any])?["vocab"] as? NSNumber)?.doubleValue else { continue }
            learned[id] = Date(timeIntervalSince1970: ms / 1000)
        }
        var saved: [String: Date] = [:], savedLists: [String: [String]] = [:]
        for s in root["saved"] as? [[String: Any]] ?? [] {
            guard let id = s["wordId"] as? String, Catalog.wordIndex[id] != nil, let ms = (s["savedAt"] as? NSNumber)?.doubleValue else { continue }
            saved[id] = Date(timeIntervalSince1970: ms / 1000)
            if let lists = s["lists"] as? [String] { savedLists[id] = lists }
        }
        let collections = (root["collections"] as? [[String: Any]] ?? []).compactMap { c -> (id: String, name: String, icon: String?, color: String?)? in
            guard let id = c["id"] as? String, !id.isEmpty, id != WordList.defaultID, let name = c["name"] as? String, !name.isEmpty else { return nil }
            return (id, name, c["icon"] as? String, c["color"] as? String)
        }
        var achievements: [String: Date] = [:]
        for a in root["achievements"] as? [[String: Any]] ?? [] {
            if let id = a["id"] as? String, !id.isEmpty, let at = try? date(a["at"]) { achievements[id] = at }
        }
        return Contents(cards: cards, reviews: reviews, archive: archive, days: days, settings: root["srsSettings"] as? [String: Any] ?? [:], saved: saved,
                        savedLists: savedLists, collections: collections, achievements: achievements, learned: learned)
    }

    /// Replaces all progress with the backup's.
    @MainActor static func restore(_ b: Contents, in context: ModelContext) throws {
        try erase(context, save: false)
        // The file has no field for it: a word's first answer is the one given while it was new. Without it, the words
        // started today no longer counted toward the day's limit.
        let firsts = Dictionary(b.reviews.filter { ($0["state"] as? NSNumber)?.intValue == CardState.new.rawValue }
            .compactMap { r in (try? date(r["review"])).map { (String((r["cardId"] as! String).dropFirst(6)), $0) } }, uniquingKeysWith: min)
        for c in b.cards {
            let card = Card(wordId: c["ref"] as! String, lessonId: c["lessonId"] as! String, now: try date(c["createdAt"]))
            guard let m = memory(c) else { throw Failure.format }
            card.memory = m
            card.firstReview = firsts[card.wordId]
            // Restored progress wins over what other synced devices have.
            card.updatedAt = .now
            context.insert(card)
        }
        for (id, when) in b.saved { context.insert(SavedWord(wordId: id, savedAt: when, updatedAt: .now, lists: b.savedLists[id])) }
        for (i, c) in b.collections.enumerated() {
            let list = WordList(id: c.id, name: c.name, created: .now.addingTimeInterval(Double(i))); list.icon = c.icon; list.color = c.color
            context.insert(list)
        }
        for (id, at) in b.achievements { context.insert(Earned(id: id, at: at)) }
        let carded = Set(b.cards.compactMap { $0["ref"] as? String })
        for (id, when) in b.learned where !carded.contains(id) {
            if let e = Catalog.wordIndex[id] { let c = Card(wordId: id, lessonId: e.lesson.id, now: when); c.updatedAt = .now; context.insert(c) }
        }
        for r in b.reviews {
            context.insert(ReviewLog(date: try date(r["review"]), wordId: String((r["cardId"] as! String).dropFirst(6)), rating: (r["rating"] as! NSNumber).intValue,
                                     before: before(r)))
        }
        try ReviewArchive.take(b.archive.compactMap { ReviewArchive($0) }, in: context)
        let answers = b.archive.compactMap { r in (r["answers"] as? String).flatMap { Data(base64Encoded: $0) }.map { (String((r["cardId"] as! String).dropFirst(6)), $0) } }
        try OldAnswers.add(Dictionary(answers.filter { $0.1.count % 5 == 0 }, uniquingKeysWith: { $1 }), in: context)
        for d in b.days { context.insert(StudyDay(key: d["date"] as! String, seconds: Int(try num(d["seconds"])))) }
        let ud = UserDefaults.standard
        if let v = (b.settings["desiredRetention"] as? NSNumber)?.doubleValue, (0.7...0.99).contains(v) { ud.set(v, forKey: Settings.retention) }
        if let w = Weights(b.settings["fsrsWeights"] as? [Double]), w != FSRS.weights { FSRS.adopt(w) }
        if let v = (b.settings["maximumInterval"] as? NSNumber)?.intValue, (1...36500).contains(v) { ud.set(v, forKey: Settings.maxInterval) }
        if let v = (b.settings["learnAheadMinutes"] as? NSNumber)?.intValue, (0...1440).contains(v) { ud.set(v, forKey: Settings.learnAhead) }
        if let v = (b.settings["newCardsPerDay"] as? NSNumber)?.intValue, (0...999).contains(v) { ud.set(v, forKey: Settings.newPerDay) }
        try context.save()
        Sync.pushEverything()
    }

    @MainActor static func erase(_ context: ModelContext, save: Bool = true) throws {
        // One by one, not a batch delete: batch deletes skip the context, so open views kept showing the old rows.
        for c in try context.fetch(FetchDescriptor<Card>()) { context.delete(c) }
        for l in try context.fetch(FetchDescriptor<ReviewLog>()) { context.delete(l) }
        for a in try context.fetch(FetchDescriptor<ReviewArchive>()) { context.delete(a) }
        for a in try context.fetch(FetchDescriptor<OldAnswers>()) { context.delete(a) }
        for d in try context.fetch(FetchDescriptor<StudyDay>()) { context.delete(d) }
        // Kept through a restore with sync on: they aren't pulled again, and tell which of the restored time is this device's.
        if save || !Sync.on { for d in try context.fetch(FetchDescriptor<RemoteDay>()) { context.delete(d) } }
        for f in try context.fetch(FetchDescriptor<Forgotten>()) { context.delete(f) }
        for s in try context.fetch(FetchDescriptor<SavedWord>()) { context.delete(s) }
        for l in try context.fetch(FetchDescriptor<WordList>()) { context.delete(l) }
        for e in try context.fetch(FetchDescriptor<Earned>()) { context.delete(e) }
        Achievements.startOver()
        Optimizer.startOver()
        if save {
            try context.save()
            // Erasing writes no records, so sync would leave this device empty and out of step: turn it off instead.
            Sync.setKey(nil)
            Sync.renewDevice()
            Sync.daysRestored = nil
        }
    }
}

/// The exported file, for `fileExporter`.
struct BackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
