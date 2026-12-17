import Foundation
import os

enum Rating: Int, CaseIterable, Identifiable {
    case again = 1, hard, good, easy
    var id: Int { rawValue }
    var label: String { ["Again", "Hard", "Good", "Easy"][rawValue - 1] }
}

enum CardState: Int, Codable { case new = 0, learning, review, relearning }

/// The parts of a card the scheduler reads and writes.
struct Memory: Codable, Equatable {
    var state: CardState = .new
    var step = 0
    var stability = 0.0
    var difficulty = 0.0
    var due: Date
    var lastReview: Date?
    var lapses = 0
}

/// FSRS-6's 21 weights, and the formulas they enter.
struct Weights: Equatable, Sendable {
    let w: [Double]
    private let decay: Double, factor: Double

    /// ts-fsrs's defaults, fitted to many learners.
    static let standard = Weights([0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796,
                                   1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542])!
    /// What ts-fsrs clamps each to, so the web schedules with exactly the same ones.
    static let bounds: [ClosedRange<Double>] = [0.001...100, 0.001...100, 0.001...100, 0.001...100, 1...10, 0.001...4, 0.001...4, 0.001...0.75,
                                                0...4.5, 0...0.8, 0.001...3.5, 0.001...5, 0.001...0.25, 0.001...0.9, 0...4, 0...1, 1...6, 0...2, 0...2, 0.01...0.8, 0.1...0.8]

    /// Nil unless there are 21, each within its bounds.
    init?(_ w: [Double]?) {
        guard let w, w.count == Self.bounds.count, zip(w, Self.bounds).allSatisfy({ $1.contains($0) }) else { return nil }
        self.init(clamping: w)
    }
    init(clamping w: [Double]) {
        self.w = zip(w, Self.bounds).map { min($1.upperBound, max($1.lowerBound, $0)) }
        decay = -self.w[20]; factor = pow(0.9, 1 / decay) - 1
    }

    func retrievability(days t: Double, stability s: Double) -> Double { pow(1 + factor * t / s, decay) }
    /// Days until recall falls to `retention`.
    func interval(_ s: Double, retention: Double) -> Double { s / factor * (pow(retention, 1 / decay) - 1) }

    private static func clampD(_ d: Double) -> Double { min(10, max(1, d)) }
    func initStability(_ g: Rating) -> Double { max(w[g.rawValue - 1], 0.1) }
    private func initDifficulty(_ g: Rating) -> Double { w[4] - exp(w[5] * Double(g.rawValue - 1)) + 1 }
    func firstDifficulty(_ g: Rating) -> Double { Self.clampD(initDifficulty(g)) }
    func nextDifficulty(_ d: Double, _ g: Rating) -> Double {
        let damped = d + (-w[6] * Double(g.rawValue - 3)) * (10 - d) / 9
        return Self.clampD(w[7] * initDifficulty(.easy) + (1 - w[7]) * damped)
    }
    static let sMin = 0.001
    private static func clampS(_ s: Double) -> Double { min(36500, max(sMin, s)) }
    private func recall(_ d: Double, _ s: Double, _ r: Double, _ g: Rating) -> Double {
        let bonus = g == .hard ? w[15] : g == .easy ? w[16] : 1
        return Self.clampS(s * (1 + exp(w[8]) * (11 - d) * pow(s, -w[9]) * (exp(w[10] * (1 - r)) - 1) * bonus))
    }
    /// After a lapse: the post-lapse formula, but never above the stability a same-day Again would leave.
    private func forget(_ d: Double, _ s: Double, _ r: Double) -> Double {
        let after = Self.clampS(w[11] * pow(d, -w[12]) * (pow(s + 1, w[13]) - 1) * exp(w[14] * (1 - r)))
        return min(max(s / exp(w[17] * w[18]), Self.sMin), after)
    }
    private func shortTerm(_ s: Double, _ g: Rating) -> Double {
        var inc = exp(w[17] * (Double(g.rawValue) - 3 + w[18])) * pow(s, -w[19])
        if g.rawValue >= Rating.hard.rawValue { inc = max(inc, 1) }
        return Self.clampS(s * inc)
    }
    /// ts-fsrs's next_state: a same-day answer moves stability by the short-term rule, in any state. `r`: recall when answered.
    func nextStability(_ s: Double, _ d: Double, days t: Int, _ g: Rating, _ r: Double) -> Double {
        if t == 0 { return shortTerm(s, g) }
        return g == .again ? forget(d, s, r) : recall(d, s, r, g)
    }
}

/// FSRS-6, the scheduler the web app uses (retention and maximum interval from Settings; steps 1 and 10 minutes, relearn 10 minutes).
/// Intervals are fuzzed as on the web, so words learned together spread over a few days.
enum FSRS {
    /// The weights in use: the learner's own once Optimizer has fitted them, else the defaults. Held in memory, as charts ask for
    /// them tens of thousands of times; `adopt` changes them.
    static var weights: Weights { inUse.withLock { $0 } }
    private static let inUse = OSAllocatedUnfairLock(initialState: Weights(UserDefaults.standard.array(forKey: Settings.weights) as? [Double]) ?? .standard)
    /// Uses these from the next answer on, saved for the next launch. Cards keep their memory and due dates, as when the retention changes.
    static func adopt(_ new: Weights) {
        inUse.withLock { $0 = new }
        UserDefaults.standard.set(new.w, forKey: Settings.weights)
    }

    static func retrievability(days t: Double, stability s: Double) -> Double { weights.retrievability(days: t, stability: s) }
    static func intervalDays(_ s: Double) -> Int { Int(min(maxDays, max(1, weights.interval(s, retention: retention).rounded()))) }
    /// Read from Settings on every answer, clamped to the ranges the web app accepts.
    static var retention: Double {
        let v = UserDefaults.standard.object(forKey: Settings.retention) as? Double ?? Settings.defaultRetention
        return min(0.99, max(0.7, v))
    }
    static var maxDays: Double {
        let v = UserDefaults.standard.object(forKey: Settings.maxInterval) as? Int ?? Settings.defaultMaxInterval
        return Double(min(36500, max(1, v)))
    }
    /// ts-fsrs's fuzz: a spread that widens with the interval (15% of it up to a week, then 10%, then 5%), never
    /// sooner than the gap since the last review. The draw is fixed by the seed, so a button's preview matches the answer.
    static func fuzz(_ ivl: Int, elapsed: Int, seed: String) -> Int {
        let i = Double(ivl)
        guard i >= 2.5 else { return ivl }
        let delta = 1 + [(2.5, 7.0, 0.15), (7, 20, 0.1), (20, .infinity, 0.05)].reduce(0) { $0 + $1.2 * max(min(i, $1.1) - $1.0, 0) }
        let hi = Int(min((i + delta).rounded(), maxDays))
        var lo = max(2, Int((i - delta).rounded()))
        if ivl > elapsed { lo = max(lo, elapsed + 1) }
        lo = min(lo, hi)
        return lo + Int(unit(seed) * Double(hi - lo + 1))
    }
    /// A stable number in [0, 1) from a string (FNV-1a, then a splitmix finish so near-identical seeds land far apart).
    private static func unit(_ s: String) -> Double {
        var h: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        h ^= h >> 30; h &*= 0xbf58476d1ce4e5b9; h ^= h >> 27; h &*= 0x94d049bb133111eb; h ^= h >> 31
        return Double(h >> 11) / Double(UInt64(1) << 53)
    }

    /// As in Anki, a study day starts at 4 a.m. local time, so a late-night session still counts as that day.
    static let rolloverHour = Date.rolloverHour
    /// The start (4 a.m.) of the study day `date` falls in.
    static func studyDay(_ date: Date, cal: Calendar = .current) -> Date {
        let shifted = cal.date(byAdding: .hour, value: -rolloverHour, to: date)!
        return cal.date(byAdding: .hour, value: rolloverHour, to: cal.startOfDay(for: shifted))!
    }
    /// Study days from one time to another: 1 means "tomorrow". Also FSRS's elapsed days, so a card due at 4 a.m.
    /// counts a full day when reviewed then (ts-fsrs counts UTC dates; the web app corrects it to match).
    static func dayCount(from a: Date, to b: Date, cal: Calendar = .current) -> Int {
        cal.dateComponents([.day], from: studyDay(a, cal: cal), to: studyDay(b, cal: cal)).day ?? 0
    }
    /// A day interval falls due at the hour of the answer, `days` later, as on the web; reminders round it up to the hour.
    static func dueDay(_ now: Date, _ days: Int, cal: Calendar = .current) -> Date {
        cal.date(byAdding: .day, value: days, to: now)!
    }

    /// `id` (the word) seeds the fuzz; without one the interval is exact.
    static func next(_ m: Memory, _ g: Rating, now: Date = .now, id: String = "") -> Memory {
        var n = m
        n.lastReview = now
        let minutes = { (x: Double) in now.addingTimeInterval(x * 60) }
        let w = weights
        let elapsed = m.state == .new ? 0 : max(0, m.lastReview.map { dayCount(from: $0, to: now) } ?? 0)
        let r = w.retrievability(days: Double(elapsed), stability: max(m.stability, Weights.sMin))
        // Seeded by the word and its previous review, like the web's card id + review count.
        let seed = id.isEmpty ? "" : "\(id)|\(m.lastReview?.timeIntervalSince1970 ?? 0)"
        let interval = { (s: Double) -> Int in
            let i = intervalDays(s)
            return seed.isEmpty ? i : fuzz(i, elapsed: elapsed, seed: seed)
        }
        let graduate = { (n: inout Memory) in
            n.state = .review; n.step = 0
            n.due = dueDay(now, interval(n.stability))
        }
        switch m.state {
        case .new:
            n.stability = w.initStability(g)
            n.difficulty = w.firstDifficulty(g)
            switch g {
            case .again: n.state = .learning; n.step = 0; n.due = minutes(1)
            case .hard: n.state = .learning; n.step = 0; n.due = minutes(6)
            case .good: n.state = .learning; n.step = 1; n.due = minutes(10)
            case .easy: graduate(&n)
            }
        case .learning, .relearning:
            // Steps 1m, 10m; relearn 10m. Hard waits the mean of the first two steps (6m), or 1.5× a single one (15m).
            n.stability = w.nextStability(m.stability, m.difficulty, days: elapsed, g, r)
            n.difficulty = w.nextDifficulty(m.difficulty, g)
            let relearn = m.state == .relearning
            switch g {
            case .again: n.step = 0; n.due = minutes(relearn ? 10 : 1)
            case .hard: n.due = minutes(relearn ? 15 : 6)
            case .good where !relearn && m.step == 0: n.step = 1; n.due = minutes(10)
            case .good, .easy: graduate(&n)
            }
        case .review:
            n.difficulty = w.nextDifficulty(m.difficulty, g)
            n.stability = w.nextStability(m.stability, m.difficulty, days: elapsed, g, r)
            if g == .again {
                n.lapses += 1; n.state = .relearning; n.step = 0; n.due = minutes(10)
            } else {
                n.state = .review; n.step = 0
                // As ts-fsrs: Hard ≤ Good < Easy by at least a day each, so small intervals don't all round to 1d.
                let ivl = [Rating.hard, .good, .easy].map { interval(w.nextStability(m.stability, m.difficulty, days: elapsed, $0, r)) }
                let hard = min(ivl[0], ivl[1]), good = max(ivl[1], hard + 1), easy = max(ivl[2], good + 1)
                n.due = dueDay(now, g == .hard ? hard : g == .good ? good : easy)
            }
        }
        return n
    }

    /// A word's memory rebuilt from its reviews, oldest first, starting `from` what its older, folded ones left (see
    /// ReviewArchive), else from the card as the oldest review found it (a new card if it doesn't say). Sync uses it to merge answers given on different
    /// devices, so neither device's answers are lost when both reviewed the same word.
    static func replay(_ reviews: [(date: Date, rating: Int, before: Memory?)], id: String, created: Date, from: Memory? = nil) -> Memory {
        let ordered = reviews.sorted { $0.date < $1.date }
        return ordered.reduce(from ?? ordered.first?.before ?? Memory(due: created)) { m, r in
            Rating(rawValue: r.rating).map { next(m, $0, now: r.date, id: id) } ?? m
        }
    }

    /// Average recall at each moment in `times`, rebuilt by replaying each word's reviews through the scheduler.
    /// Only words already reviewed by a moment count toward it; nil where none had been. `from`: what each word's older,
    /// folded reviews left.
    static func recallHistory(_ reviews: [(date: Date, wordId: String, rating: Int)], from: [String: Memory] = [:], at times: [Date]) -> [Double?] {
        // Each word's memory after every review, oldest first.
        var after = from.compactMapValues { m in m.lastReview.map { [(date: $0, stability: m.stability)] } }
        var memory = from
        for r in reviews.sorted(by: { $0.date < $1.date }) {
            guard let g = Rating(rawValue: r.rating) else { continue }
            let m = next(memory[r.wordId] ?? Memory(due: r.date), g, now: r.date, id: r.wordId)
            memory[r.wordId] = m
            after[r.wordId, default: []].append((r.date, m.stability))
        }
        return times.map { t in
            let recalls = after.values.compactMap { states -> Double? in
                guard let last = states.last(where: { $0.date <= t }) else { return nil }
                return retrievability(days: t.timeIntervalSince(last.date) / 86_400, stability: max(last.stability, Weights.sMin))
            }
            return recalls.isEmpty ? nil : recalls.reduce(0, +) / Double(recalls.count)
        }
    }

    /// Asserts the basic promises of the scheduler; runs once at launch in debug builds.
    static func selfCheck() {
        let t0 = Date(timeIntervalSince1970: 0)
        let fresh = Memory(due: t0)
        assert(next(fresh, .again, now: t0).due == t0.addingTimeInterval(60), "Again on a new card waits a minute")
        assert(next(fresh, .easy, now: t0).state == .review, "Easy skips the learning steps")
        let learned = next(next(fresh, .good, now: t0), .good, now: t0.addingTimeInterval(600))
        assert(learned.state == .review && dayCount(from: t0, to: learned.due) >= 1, "Good twice graduates to days")
        let later = learned.due
        let good = next(learned, .good, now: later), easy = next(learned, .easy, now: later), hard = next(learned, .hard, now: later)
        assert(hard.due < good.due && good.due < easy.due, "Harder answers come back sooner, a day apart at least")
        var weak = learned; weak.stability = 0.3; weak.lastReview = later
        let gaps = [Rating.hard, .good, .easy].map { dayCount(from: later, to: next(weak, $0, now: later).due) }
        assert(gaps == [1, 2, 3], "Same-day review of a weak card still steps a day apart")
        let step1 = next(fresh, .good, now: t0)
        assert(next(step1, .hard, now: t0.addingTimeInterval(600)).due == t0.addingTimeInterval(600 + 360), "Hard on the second step waits 6m, as ts-fsrs")
        assert(next(step1, .hard, now: t0.addingTimeInterval(600)).stability >= step1.stability, "Same-day Hard never lowers stability")
        var vn = Calendar(identifier: .gregorian); vn.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        let nine = vn.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 9))!, late = vn.date(from: DateComponents(year: 2026, month: 3, day: 11, hour: 2))!
        assert(dueDay(nine, 1, cal: vn) == vn.date(from: DateComponents(year: 2026, month: 3, day: 11, hour: 9)), "1d at 9 a.m. is due 9 a.m. tomorrow")
        assert(dayCount(from: nine, to: late, cal: vn) == 0, "2 a.m. still counts as the evening before")
        let lapse = next(learned, .again, now: later)
        assert(lapse.state == .relearning && lapse.lapses == 1 && lapse.stability <= learned.stability, "Again forgets")
        let spread = Set((0..<40).map { fuzz(30, elapsed: 10, seed: "w\($0)") })
        assert(spread.count > 3 && spread.allSatisfy { (27...33).contains($0) }, "Fuzz spreads a 30-day interval over 27...33 days")
        assert(fuzz(30, elapsed: 10, seed: "a") == fuzz(30, elapsed: 10, seed: "a") && fuzz(2, elapsed: 0, seed: "a") == 2, "Fuzz is stable and skips short intervals")
        let day = 86_400.0
        let past = recallHistory([(t0, "w", 3), (t0.addingTimeInterval(600), "w", 3)],
                                 at: [t0.addingTimeInterval(-day), t0.addingTimeInterval(601), t0.addingTimeInterval(10 * day)])
        assert(past[0] == nil, "No recall before the first review")
        assert(past[1]! > 0.99 && past[2]! < past[1]!, "Recall starts near 100% after a review and fades")
        // Two devices answered the same word: replaying the merged log, in any order, counts every answer.
        let one = next(fresh, .good, now: t0, id: "w"), two = next(one, .good, now: t0.addingTimeInterval(600), id: "w")
        let a = (date: t0, rating: 3, before: Memory?.none), b = (date: t0.addingTimeInterval(600), rating: 3, before: Optional(one)),
            c = (date: later, rating: 1, before: Optional(two))
        let stepwise = next(two, .again, now: c.date, id: "w")
        assert(replay([c, a, b], id: "w", created: t0) == stepwise, "Replay equals answering one by one, whatever the log's order")
        assert(replay([c, b], id: "w", created: t0) == stepwise, "With older reviews dropped, replay starts from the state the oldest kept")
        assert(replay([], id: "w", created: t0).state == .new, "No reviews leave a new card")
    }
}
