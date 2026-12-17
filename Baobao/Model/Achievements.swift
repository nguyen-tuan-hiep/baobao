import Foundation
import SwiftData

/// A badge the learner has earned. Kept once earned, even if a word is later taken back; synced and backed up.
@Model final class Earned {
    @Attribute(.unique) var id: String
    var at: Date
    /// When this device wrote it down, for sync: a badge found late carries the older day it was earned on.
    var updatedAt: Date
    init(id: String, at: Date, updatedAt: Date = .now) { self.id = id; self.at = at; self.updatedAt = updatedAt }
}

struct Achievement: Identifiable, Hashable {
    enum Kind: String, CaseIterable { case streak, words, levels, known, reviews, time }
    let kind: Kind
    /// Days, words, reviews or hours; for a level, its words.
    let goal: Int
    var book: Book? = nil
    /// Stored and synced: never change it.
    var id: String { book.map { "level-\($0.level)\($0.volume)" } ?? "\(kind.rawValue)-\(goal)" }
}

@MainActor enum Achievements {
    static let all: [Achievement] = Achievement.Kind.allCases.flatMap(of)

    static func of(_ kind: Achievement.Kind) -> [Achievement] {
        let goals = switch kind {
        case .streak: [3, 7, 14, 30, 100, 365]
        case .words: [10, 50, 200, 500, 1000, 1500]
        case .known: [10, 50, 100, 300, 700, 1500]
        case .reviews: [50, 250, 1000, 3000, 7000, 15000]
        case .time: [1, 5, 10, 30, 60, 100]
        case .levels: [Int]()
        }
        return kind == .levels ? Catalog.books.map { Achievement(kind: kind, goal: $0.lessons.reduce(0) { $0 + $1.words.count }, book: $0) }
            : goals.map { Achievement(kind: kind, goal: $0) }
    }

    /// How far each badge is, and the day it was reached, worked out from the progress itself.
    /// `cards`: every card, when the caller has them already. `dating`: the badges whose day reached is wanted, nil for all;
    /// finding it for a review badge sorts every review kept.
    static func tally(_ context: ModelContext, cards given: [Card]? = nil, dating: Set<String>? = nil) -> [String: (have: Int, at: Date?)] {
        let cards = (given ?? (try? context.fetch(FetchDescriptor<Card>())) ?? []).filter { Catalog.wordIndex[$0.wordId] != nil }
        let days = (try? context.fetch(FetchDescriptor<StudyDay>(sortBy: [SortDescriptor(\.key)]))) ?? []
        let kept = (try? context.fetchCount(FetchDescriptor<ReviewLog>())) ?? 0, reviews = ReviewArchive.answerCount(context)
        let made = cards.map { ($0.wordId, $0.created) }.sorted { $0.1 < $1.1 }
        let learned = Dictionary(made, uniquingKeysWith: { $1 })
        let known = cards.count(where: \.isMature)
        let runs = streaks(days.filter { $0.seconds >= 60 }.map(\.key))
        var sum = 0
        let hours = days.map { d in sum += d.seconds; return (key: d.key, hours: sum / 3600) }

        return Dictionary(uniqueKeysWithValues: all.map { a in
            switch a.kind {
            case .streak: return (a.id, (runs.map(\.length).max() ?? 0, runs.first { $0.length >= a.goal }.flatMap { noon($0.key) }))
            case .words: return (a.id, (made.count, made.count >= a.goal ? made[a.goal - 1].1 : nil))
            case .levels:
                let dates = a.book!.lessons.flatMap(\.words).compactMap { learned[$0.id] }
                return (a.id, (dates.count, dates.count == a.goal ? dates.max() : nil))
            case .known: return (a.id, (known, known >= a.goal ? .now : nil))
            case .reviews:
                guard reviews >= a.goal, dating?.contains(a.id) ?? true else { return (a.id, (reviews, nil)) }
                // The answer that reached it gives the day, unless it is so old that it was folded away.
                var nth = FetchDescriptor<ReviewLog>(sortBy: [SortDescriptor(\.date)])
                let index = a.goal - 1 - (reviews - kept)
                nth.fetchOffset = max(0, index); nth.fetchLimit = 1
                return (a.id, (reviews, index < 0 ? .now : (try? context.fetch(nth))?.first?.date))
            case .time: return (a.id, (sum / 3600, hours.first { $0.hours >= a.goal }.flatMap { noon($0.key) }))
            }
        })
    }

    private static let begun = "achievementsBegun"

    /// Writes down the badges reached since last time and returns them. The first time, progress from before badges existed
    /// earns its own quietly: nothing is returned.
    static func check(_ context: ModelContext, cards: [Card]? = nil) -> [Achievement] {
        let had = Set(((try? context.fetch(FetchDescriptor<Earned>())) ?? []).map(\.id))
        let missing = all.filter { !had.contains($0.id) }
        guard !missing.isEmpty else { return [] }
        let tally = tally(context, cards: cards, dating: Set(missing.map(\.id)))
        let new = missing.filter { a in
            guard let at = tally[a.id]?.at else { return false }
            context.insert(Earned(id: a.id, at: at))
            return true
        }
        if !new.isEmpty { try? context.save(); Sync.soon() }
        let first = !UserDefaults.standard.bool(forKey: begun)
        UserDefaults.standard.set(true, forKey: begun)
        return first ? [] : new
    }

    /// After erasing or restoring: what the new progress already has is earned quietly again.
    static func startOver() { UserDefaults.standard.removeObject(forKey: begun) }

    /// Noon on a study day, from its key.
    private static func noon(_ key: String) -> Date? {
        let n = key.split(separator: "-").compactMap { Int($0) }
        return n.count == 3 ? Calendar.current.date(from: DateComponents(year: n[0], month: n[1], day: n[2], hour: 12)) : nil
    }

    /// How long the streak was on each study day; `keys` in order.
    private static func streaks(_ keys: [String]) -> [(key: String, length: Int)] {
        var out: [(key: String, length: Int)] = []
        for key in keys {
            let next = out.last.flatMap { noon($0.key) }.flatMap { Calendar.current.date(byAdding: .day, value: 1, to: $0) }?.dayKey
            out.append((key, next == key ? out.last!.length + 1 : 1))
        }
        return out
    }

    #if DEBUG
    static func selfCheck() {
        assert(streaks(["2026-02-27", "2026-02-28", "2026-03-01", "2026-03-03"]).map(\.length) == [1, 2, 3, 1], "streak lengths")
        assert(Set(all.map(\.id)).count == all.count, "badge ids")
        let context = ModelContext(try! ModelContainer(for: Card.self, ReviewLog.self, ReviewArchive.self, StudyDay.self, SavedWord.self, WordList.self, Earned.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        for (i, w) in Catalog.books[0].lessons.flatMap(\.words).prefix(12).enumerated() {
            context.insert(Card(wordId: w.id, lessonId: "check", now: Date(timeIntervalSince1970: Double(i))))
        }
        for d in 1...3 { context.insert(StudyDay(key: "2026-03-0\(d)", seconds: 1300)) }
        let t = tally(context)
        assert(t["words-10"]?.at == Date(timeIntervalSince1970: 9) && t["words-50"]?.at == nil && t["words-50"]?.have == 12, "words badges")
        assert(t["streak-3"]?.at?.dayKey == "2026-03-03" && t["streak-7"]?.at == nil && t["time-1"]?.at?.dayKey == "2026-03-03", "day badges")
        let at = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(Earned(id: "words-10", at: at))
        assert((try? Backup.parse(Backup.export(context)))?.achievements == ["words-10": at], "badges survive a backup")
    }
    #endif
}
