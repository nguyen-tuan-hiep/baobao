import Foundation
import SwiftData

/// Fits FSRS's weights to one learner's answers: the ones that best predict which were remembered, kept near the defaults
/// until there are answers enough to say otherwise (as Anki's optimizer does).
enum Optimizer {
    /// One answer to a word; a word's answers go oldest first, from its very first. `days`: study days since the one before.
    struct Answer: Sendable { let date: Date; let days: Int; let rating: Rating }

    struct Outcome: Sendable {
        /// Nil when the ones in use predict this learner as well.
        let weights: Weights?
        /// How much less wrong than those, 0...1, on words the new ones weren't fitted to.
        let gain: Double
    }

    /// Whether new weights do better than the `current` ones is judged word by word, by weights fitted to four fifths of the
    /// words and tried on the rest, five times over; only then are all of them used. (Judged on the latest answers alone,
    /// good weights were often turned down: few of those are to new words.)
    static func run(_ words: [[Answer]], against current: Weights = .standard) -> Outcome {
        let parts = 5
        func part(_ test: (Int) -> Bool) -> [[Answer]] { words.indices.filter { test($0 % parts) }.map { words[$0] } }
        let all = fit(words)
        // From `all`, as each ends close to it.
        let mine = (0..<parts).reduce(0) { sum, p in sum + loss(fit(part { $0 != p }, from: all), part { $0 == p }) }
        let usual = loss(current, words)
        guard mine < usual else { return Outcome(weights: nil, gain: 0) }
        return Outcome(weights: Weights(clamping: all.w.map { ($0 * 10_000).rounded() / 10_000 }), gain: 1 - mine / usual)
    }

    /// Log loss of the predictions, each made from the word's answers before it.
    static func loss(_ w: Weights, _ words: [[Answer]]) -> Double {
        words.reduce(0) { sum, word in recalls(w, word).reduce(sum) { $0 + cost($1.r, word[$1.at].rating) } }
    }
    private static func cost(_ r: Double, _ g: Rating) -> Double { -log(g == .again ? 1 - r : r) }

    /// The recall predicted for each answer on a later day than the one before. Same-day ones move the memory, but say
    /// little about forgetting.
    private static func recalls(_ w: Weights, _ word: [Answer]) -> [(at: Int, r: Double)] {
        guard let first = word.first else { return [] }
        var s = w.initStability(first.rating), d = w.firstDifficulty(first.rating)
        var out: [(Int, Double)] = []
        for (i, a) in word.enumerated().dropFirst() {
            let r = w.retrievability(days: Double(a.days), stability: s)
            if a.days > 0 { out.append((i, min(0.9999, max(0.0001, r)))) }
            s = w.nextStability(s, d, days: a.days, a.rating, r)
            d = w.nextDifficulty(d, a.rating)
        }
        return out
    }

    /// How far each weight usually lies from its default among learners (fsrs-rs's PARAMS_STDDEV): what holds them back.
    private static let spread = [6.43, 9.66, 17.58, 27.85, 0.57, 0.28, 0.6, 0.12, 0.39, 0.18, 0.33, 0.3, 0.09, 0.16, 0.57, 0.25, 1.03, 0.31, 0.32, 0.14, 0.27]

    /// Gauss-Newton steps, damped (Levenberg-Marquardt).
    static func fit(_ words: [[Answer]], from start: Weights = .standard) -> Weights {
        let words = words.filter { $0.count > 1 }, n = spread.count, home = Weights.standard.w
        func held(_ w: Weights) -> Double { (0..<n).reduce(0) { $0 + pow((w.w[$1] - home[$1]) / spread[$1], 2) / 2 } }
        var at = start, here = slopes(at, words), best = here.loss + held(at), damping = 0.01
        for _ in 0..<40 {
            var h = here.curve, g = here.slope
            for i in 0..<n {
                g[i] += (at.w[i] - home[i]) / pow(spread[i], 2)
                h[i][i] += 1 / pow(spread[i], 2)
                h[i][i] *= 1 + damping
            }
            let step = solve(h, g), to = Weights(clamping: (0..<n).map { at.w[$0] - step[$0] })
            let there = slopes(to, words), cost = there.loss + held(to)
            if cost < best {
                let done = best - cost < 1e-5 * best
                (at, here, best) = (to, there, cost); damping = max(1e-6, damping / 5)
                if done { break }
            } else {
                damping *= 6
                if damping > 1e6 { break }
            }
        }
        return at
    }

    /// The loss over every answer, its slope in each weight, and its curvature (Fisher's), by small steps in each weight.
    private static func slopes(_ w: Weights, _ words: [[Answer]]) -> (loss: Double, slope: [Double], curve: [[Double]]) {
        let n = w.w.count
        let near = (0..<n).map { i -> (weights: Weights, by: Double) in
            let size = 1e-4 * max(0.01, w.w[i])
            func moved(_ by: Double) -> Weights { var v = w.w; v[i] += by; return Weights(clamping: v) }
            let up = moved(size)
            return up.w[i] > w.w[i] ? (up, size) : (moved(-size), -size)
        }
        let parts = 32
        var sums = [(loss: Double, slope: [Double], curve: [[Double]])](repeating: (0, Array(repeating: 0, count: n), Array(repeating: Array(repeating: 0, count: n), count: n)), count: parts)
        sums.withUnsafeMutableBufferPointer { out in
            nonisolated(unsafe) let out = out
            DispatchQueue.concurrentPerform(iterations: parts) { p in
                var sum = out[p]
                for word in stride(from: p, to: words.count, by: parts).lazy.map({ words[$0] }) {
                    let r0 = recalls(w, word), moved = near.map { recalls($0.weights, word) }
                    for (k, a) in r0.enumerated() {
                        let g = word[a.at].rating, r = a.r
                        sum.loss += cost(r, g)
                        let pull = g == .again ? 1 / (1 - r) : -1 / r
                        let d = (0..<n).map { (moved[$0][k].r - r) / near[$0].by }
                        let sure = 1 / (r * (1 - r))
                        for i in 0..<n where d[i] != 0 {
                            sum.slope[i] += pull * d[i]
                            let by = d[i] * sure
                            sum.curve[i].withUnsafeMutableBufferPointer { row in
                                var j = 0
                                while j <= i { row[j] += by * d[j]; j += 1 }
                            }
                        }
                    }
                }
                out[p] = sum
            }
        }
        var all = sums[0]
        for s in sums.dropFirst() {
            all.loss += s.loss
            for i in 0..<n { all.slope[i] += s.slope[i]; for j in 0...i { all.curve[i][j] += s.curve[i][j] } }
        }
        return all
    }

    /// h · x = g by Cholesky; only h's lower half is read.
    private static func solve(_ h: [[Double]], _ g: [Double]) -> [Double] {
        let n = g.count
        var l = h, x = g
        for i in 0..<n {
            for j in 0...i {
                let s = (0..<j).reduce(h[i][j]) { $0 - l[i][$1] * l[j][$1] }
                l[i][j] = i == j ? max(s, 1e-12).squareRoot() : s / l[j][j]
            }
        }
        for i in 0..<n { x[i] = (0..<i).reduce(x[i]) { $0 - l[i][$1] * x[$1] } / l[i][i] }
        for i in (0..<n).reversed() { x[i] = (i + 1..<n).reduce(x[i]) { $0 - l[$1][i] * x[$1] } / l[i][i] }
        return x
    }
}

// MARK: - From the answers kept here

extension Optimizer {
    /// What the fit can use: every answer of the words whose answers are kept from the first one on.
    struct Material: Sendable {
        let words: [[Answer]]
        var reviews: Int { words.reduce(0) { $0 + $1.count } }
        /// Answers a week or more after the one before: what forgetting is learned from.
        var late: Int { words.reduce(0) { $0 + $1.count { $0.days >= 7 } } }

        /// With 100 late answers, weights fitted to made-up learners were as often worse than the defaults as better; with 400,
        /// nearly every one that passed `run` was better.
        static let needReviews = 1000, needLate = 400
        /// Later fits wait for twice the answers the last one had, as fewer hardly move the weights.
        var goal: Int { Material.last.map { max(Self.needReviews, $0 * 2) } ?? Self.needReviews }
        var ready: Bool { reviews >= goal && late >= Self.needLate }

        /// Days until `ready` at the pace of the last two weeks; nil with nothing to go by.
        func daysLeft(now: Date = .now) -> Int? {
            let since = now.addingTimeInterval(-14 * 86_400)
            let recent = words.flatMap { $0.filter { $0.date >= since } }
            let left = [(goal - reviews, recent.count), (Self.needLate - late, recent.count { $0.days >= 7 })].filter { $0.0 > 0 }
            guard !left.isEmpty, left.allSatisfy({ $0.1 > 0 }) else { return nil }
            return left.map { Int((Double($0.0) * 14 / Double($0.1)).rounded(.up)) }.max()
        }

        /// How many answers the last fit had; nil before the first.
        static var last: Int? {
            get { UserDefaults.standard.object(forKey: "optimizedReviews") as? Int }
            set { UserDefaults.standard.set(newValue, forKey: "optimizedReviews") }
        }
    }

    static func material(_ container: ModelContainer) async -> Material {
        let context = ModelContext(container)
        let logs = Dictionary(grouping: (try? context.fetch(FetchDescriptor<ReviewLog>(sortBy: [SortDescriptor(\.date)]))) ?? [], by: \.wordId)
        let folded = ReviewArchive.byWord(context)
        let old = Dictionary(uniqueKeysWithValues: ((try? context.fetch(FetchDescriptor<OldAnswers>())) ?? []).map { ($0.wordId, OldAnswers.unpack($0.packed)) })
        return Material(words: Set(logs.keys).union(folded.keys).compactMap { word in
            let kept = logs[word] ?? [], before = old[word] ?? []
            guard folded[word].map({ before.count == $0.reps }) ?? (kept.first?.beforeState == CardState.new.rawValue) else { return nil }
            var last: Date?
            return (before + kept.map { ($0.date, $0.rating) }).compactMap { date, rating in
                guard let g = Rating(rawValue: rating) else { return nil }
                defer { last = date }
                return Answer(date: date, days: last.map { max(0, FSRS.dayCount(from: $0, to: date)) } ?? 0, rating: g)
            }
        })
    }

    /// Whether the Review tab offers the Optimize page: there are answers enough. Holds the last look's finding.
    static let offerKey = "optimizeReady"
    /// Looks at most once a day, as it reads every answer.
    @MainActor static func look(_ context: ModelContext) async {
        let d = UserDefaults.standard, today = Date.now.dayKey
        guard d.string(forKey: "optimizeLooked") != today, ReviewArchive.answerCount(context) >= Material(words: []).goal else { return }
        let ready = await material(context.container).ready
        d.set(today, forKey: "optimizeLooked")
        d.set(ready, forKey: offerKey)
    }

    /// Back to a learner nothing is known about.
    static func startOver() {
        Material.last = nil
        for key in ["optimizeLooked", offerKey] { UserDefaults.standard.removeObject(forKey: key) }
        if FSRS.weights != .standard { FSRS.adopt(.standard) }
    }

    #if DEBUG
    /// A made-up learner who forgets four times as fast as the defaults expect: the fit has to see it, on answers it wasn't given.
    static func selfCheck() {
        var truth = Weights.standard.w
        for i in 0..<4 { truth[i] /= 4 }
        let real = Weights(clamping: truth), start = Date(timeIntervalSince1970: 1_790_000_000)
        func learner(_ count: Int, seed: UInt64) -> [[Answer]] {
            var x = seed
            func chance() -> Double { x ^= x << 13; x ^= x >> 7; x ^= x << 17; return Double(x >> 11) / Double(UInt64(1) << 53) }
            return (0..<count).map { _ in
                var day = Int(chance() * 60), s = real.initStability(.good), d = real.firstDifficulty(.good)
                var word = [Answer(date: start.addingTimeInterval(Double(day) * 86_400), days: 0, rating: .good)]
                while true {
                    let gap = 1 + Int(chance() * 2 * s)
                    day += gap
                    if day > 120 { return word }
                    let r = real.retrievability(days: Double(gap), stability: s), g: Rating = chance() < r ? .good : .again
                    word.append(Answer(date: start.addingTimeInterval(Double(day) * 86_400), days: gap, rating: g))
                    (s, d) = (real.nextStability(s, d, days: gap, g, r), real.nextDifficulty(d, g))
                }
            }
        }
        let out = run(learner(300, seed: 88172645463325252)), fresh = learner(300, seed: 1234567)
        assert(out.weights != nil && out.gain > 0, "a fast forgetter gets weights of their own")
        assert(loss(out.weights!, fresh) < loss(.standard, fresh), "and they foretell other answers of theirs better")
        assert(Weights(out.weights!.w) == out.weights && Weights([1, 2]) == nil && run([]).weights == nil, "weights within their bounds")
    }
    #endif
}
