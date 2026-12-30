import Charts
import SwiftData
import SwiftUI

/// One word's memory on its page: its recall since its first kept review (each review lifts it back up), running on as if
/// it were never reviewed again. Hidden for words not being learned.
struct WordMemory: View {
    let wordId: String
    @Query private var cards: [Card]
    @Query private var logs: [ReviewLog]
    @Query private var archives: [ReviewArchive]

    init(wordId: String) {
        self.wordId = wordId
        _cards = Query(filter: #Predicate { $0.wordId == wordId })
        _logs = Query(filter: #Predicate { $0.wordId == wordId }, sort: \.date)
        _archives = Query(filter: #Predicate { $0.wordId == wordId })
    }

    struct Point: Equatable { let date: Date; let recall: Double }

    /// Recall from the first review known to `now`, with a point just before and at each review, so the line jumps there.
    /// `from`: what the reviews before the ones in `logs` left.
    static func past(_ reviews: [(date: Date, rating: Int)], from: Memory?, now: Date) -> [Point] {
        guard let start = from?.lastReview ?? reviews.first?.date, start < now else { return [] }
        let even = (0...60).map { start.addingTimeInterval(now.timeIntervalSince(start) * Double($0) / 60) }
        let times = (even + reviews.flatMap { [$0.date.addingTimeInterval(-1), $0.date] }).filter { $0 >= start && $0 <= now }.sorted()
        let recalls = FSRS.recallHistory(reviews.map { ($0.date, "", $0.rating) }, from: from.map { ["": $0] } ?? [:], at: times)
        return zip(times, recalls).compactMap { t, r in r.map { Point(date: t, recall: $0) } }
    }

    /// Recall from `now` on without another review: as far ahead as the line goes back, and well past the due date, since up
    /// to it recall hardly falls.
    static func ahead(_ m: Memory, since start: Date, now: Date) -> [Point] {
        guard let last = m.lastReview, m.stability > 0 else { return [] }
        let day = 86_400.0
        let span = max(14 * day, 2 * m.due.timeIntervalSince(now), now.timeIntervalSince(start))
        return (0...60).map {
            let t = now.addingTimeInterval(span * Double($0) / 60)
            return Point(date: t, recall: FSRS.retrievability(days: max(0, t.timeIntervalSince(last)) / day, stability: m.stability))
        }
    }

    private static func pct(_ x: Double) -> String { x.formatted(.percent.precision(.fractionLength(0))) }
    private static func day(_ d: Date) -> String { d.formatted(.dateTime.day().month(.abbreviated)) }

    private static func next(_ due: Date, now: Date) -> String {
        guard due > now else { return "Now" }
        switch FSRS.dayCount(from: now, to: due) {
        case 0: return due.formatted(date: .omitted, time: .shortened)
        case 1: return "Tomorrow"
        case let n: return "In \(n) days"
        }
    }

    var body: some View {
        if let card = cards.first {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) { IconView(icon: .brain, size: 24); Text("Memory").font(.ui(.headline, .heavy)) }
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 16) {
                    switch card.state {
                    case .new: note("Not reviewed yet. Its memory curve starts with the first review.")
                    case .learning: note("Still learning. Its memory curve shows once the first short steps are done.")
                    case .review, .relearning: curve(card)
                    }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).glassCard()
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func curve(_ card: Card) -> some View {
        let now = Date.now
        // With no folded reviews, the oldest one kept says how it found the card.
        let before = archives.first?.memory ?? logs.first?.before.flatMap { $0.lastReview == nil ? nil : $0 }
        let past = Self.past(logs.map { ($0.date, $0.rating) }, from: before, now: now)
        let ahead = Self.ahead(card.memory, since: past.first?.date ?? now, now: now)
        if let first = ahead.first, let last = ahead.last {
            chart(past: past, ahead: ahead, now: now)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Memory of this word over time")
                .accessibilityValue("\(Self.pct(first.recall)) now, \(Self.pct(last.recall)) by \(Self.day(last.date)) without review")
            VStack(spacing: 10) {
                StatRow(dot: Palette.chart, label: "Remembered now", value: Self.pct(first.recall))
                StatRow(dot: Palette.chart.opacity(0.4), label: "By \(Self.day(last.date)) without review", value: Self.pct(last.recall))
                StatRow(dot: Ink.tertiary, label: "Next review", value: Self.next(card.due, now: now))
            }
        }
    }

    private func chart(past: [Point], ahead: [Point], now: Date) -> some View {
        let start = past.first?.date ?? now, end = ahead.last!.date
        let low = (past + ahead).map(\.recall).min()! - 0.03
        let due = cards.first.map(\.due).flatMap { $0 > now ? $0 : nil }
        // A start date right beside "Now" would run into it.
        let roomy = now.timeIntervalSince(start) > 0.25 * end.timeIntervalSince(start)
        return Chart {
            if let due {
                RuleMark(x: .value("Next review", due)).foregroundStyle(Ink.tertiary).lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 5]))
            }
            RuleMark(x: .value("Now", now)).foregroundStyle(Ink.fill).lineStyle(StrokeStyle(lineWidth: 1.5))
            ForEach(Array(past.enumerated()), id: \.offset) { _, p in
                LineMark(x: .value("Day", p.date), y: .value("Recall", p.recall), series: .value("Part", "Past"))
                    .foregroundStyle(Palette.chart)
            }
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            ForEach(Array(ahead.enumerated()), id: \.offset) { _, p in
                LineMark(x: .value("Day", p.date), y: .value("Recall", p.recall), series: .value("Part", "Ahead"))
                    .foregroundStyle(Palette.chart.opacity(0.6))
            }
            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 5]))
            // A dot for each review, at the top it lifts recall back to.
            ForEach(logs) { log in
                PointMark(x: .value("Day", log.date), y: .value("Recall", 1)).foregroundStyle(Palette.chart).symbolSize(36)
            }
            PointMark(x: .value("Day", now), y: .value("Recall", ahead[0].recall)).foregroundStyle(Palette.chart).symbolSize(70)
        }
        .drawsIn()
        .chartXScale(domain: start...end, range: .plotDimension(padding: 6))
        .chartYScale(domain: low...1, range: .plotDimension(padding: 6))
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1.5)).foregroundStyle(Ink.fill)
                AxisValueLabel(format: FloatingPointFormatStyle<Double>.Percent().precision(.fractionLength(0))).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
            }
        }
        .chartXAxis {
            AxisMarks(values: roomy ? [start, now, end] : [now, end]) { v in
                let d = v.as(Date.self) ?? now
                // Edge labels anchored inward, or the chart drops them for overflowing.
                AxisValueLabel(anchor: d == end ? .topTrailing : d == start || !roomy ? .topLeading : .top) {
                    Text(d == now ? "Now" : Self.day(d)).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                }
            }
        }
        .frame(height: 180)
    }

    #if DEBUG
    static func selfCheck() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000), day = 86_400.0
        let reviews = [(t0, 3), (t0.addingTimeInterval(600), 3), (t0.addingTimeInterval(5 * day), 3)].map { (date: $0.0, rating: $0.1) }
        let now = t0.addingTimeInterval(8 * day)
        var m = Memory(due: t0)
        for r in reviews { m = FSRS.next(m, Rating(rawValue: r.rating)!, now: r.date) }
        let past = past(reviews, from: nil, now: now), ahead = ahead(m, since: t0, now: now)
        let i = past.firstIndex { $0.date == reviews[2].date }!
        assert(past[i - 1].recall < 0.97 && past[i].recall == 1, "word memory: a review lifts recall back to 100%")
        assert(abs(past.last!.recall - ahead[0].recall) < 1e-6, "word memory: the two lines meet now")
        assert(ahead.last!.date > m.due && ahead.last!.recall < ahead[0].recall, "word memory: the line ahead runs past the due date")
        // With its oldest reviews folded away, the rest of the line is the same.
        let left = FSRS.replay(reviews.prefix(2).map { ($0.date, $0.rating, nil) }, id: "", created: t0)
        assert(self.past([reviews[2]], from: left, now: now).last == past.last, "word memory: folded reviews still count")
    }
    #endif
}
