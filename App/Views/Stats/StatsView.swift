import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Environment(\.horizontalSizeClass) private var size
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @Query private var days: [StudyDay]
    private var cards: [Card] { CardStore.shared.cards }
    @State private var range = 30

    var body: some View {
        let mine = cards.filter { $0.wordId.hasPrefix(Catalog.prefix) }
        let learned = Set(mine.map(\.wordId))
        let books = Catalog.books
        let cal = Calendar.current
        let byKey = Dictionary(days.map { ($0.key, $0.seconds) }, uniquingKeysWith: +)
        let noon = Date.now.studyNoon
        let minutesOn = { (offset: Int) in (byKey[cal.date(byAdding: .day, value: -offset, to: noon)!.dayKey] ?? 0) / 60 }
        let series = (0..<range).reversed().map { i in
            (day: cal.startOfDay(for: cal.date(byAdding: .day, value: -i, to: noon)!), now: minutesOn(i), before: minutesOn(i + range))
        }
        let total = days.reduce(0) { $0 + $1.seconds } / 60
        let lessons = books.flatMap(\.lessons)
        let lessonsDone = lessons.filter { $0.isDone(learned) }.count
        let today = Progress.minutes(days)
        let coming = Progress.scheduled(mine, prefix: Catalog.prefix)
        let forecast = (0..<7).map { i -> (Date, Int) in
            let day = cal.date(byAdding: .day, value: i, to: noon)!
            let end = day.dayEnd, start = end.addingTimeInterval(-86_400)
            return (cal.startOfDay(for: day), coming.filter { (i == 0 || $0.due >= start) && $0.due < end }.count)
        }

        ScrollView {
            // Lazy: five charts at once held the page up as it opened.
            LazyVStack(alignment: .leading, spacing: 24) {
                PageHeader(eyebrow: "Your progress", title: "Stats", pose: .stats)
                    .padding(.bottom, -8)

                StatSection("Today") {
                    ProgressBar(value: Double(today) / Double(max(1, goal)), fill: AnyShapeStyle(Palette.chart))
                    StatRow(label: today >= goal ? "Goal reached" : "\(goal - today) min to your goal", value: "\(today) / \(goal) min")
                }

                StatSection("Overview") {
                    LazyVGrid(columns: columns(size == .regular ? 4 : 2, spacing: 12), alignment: .leading, spacing: 18) {
                        figure("\(Progress.streak(days))", "Day streak")
                        figure(mine.count.formatted(), "Words learned")
                        figure("\(lessonsDone)/\(lessons.count)", "Lessons done")
                        figure(total >= 60 ? "\((Double(total) / 60).formatted(.number.precision(.fractionLength(1)))) h" : "\(total) min", "Total study time")
                    }
                }

                StatSection("Study time") {
                    Segmented(options: [(7, "7 days"), (30, "30 days"), (90, "90 days")], selection: $range)
                    StudyChart(series: series)
                }
                if !mine.isEmpty { StatSection("Words learned") { WordsChart(series: Progress.learnedByDay(mine.map(\.created), range: range)) } }

                StatSection("Levels") { LevelBars(books: books, learned: learned) }
                StatSection("Coming up") {
                    DueWeek(days: forecast)
                    StatRow(label: "To review this week", value: "\(forecast.reduce(0) { $0 + $1.1 }) cards")
                }
                ForgettingCurve(cards: mine)
                MemoryStrength(cards: mine)
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.display(26, .black, relativeTo: .title2)).monospacedDigit()
            Text(label).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// One part of Stats: a card of its own under a small grey heading. Stats keeps to blue and grey.
private struct StatSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    init(_ title: String, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).textCase(.uppercase).font(.display(15, .black, relativeTo: .subheadline)).kerning(0.6)
                .foregroundStyle(Ink.secondary).accessibilityAddTraits(.isHeader)
                .padding(.leading, 4)
            VStack(alignment: .leading, spacing: 16) { content }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What a line on the chart above is, and its figure.
struct StatRow: View {
    var dot: Color? = nil
    let label: String
    let value: String
    var body: some View {
        HStack(spacing: 12) {
            if let dot { Circle().fill(dot).frame(width: 12, height: 12) }
            Text(label).font(.ui(.body, .bold))
            Spacer(minLength: 8)
            Text(value).font(.ui(.body, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

private extension View {
    /// Grey lines across, figures on the left, and dates (weekdays over a week) below.
    func dayAxes(_ days: [Date]) -> some View {
        let week = days.count <= 7, step = days.count > 30 ? 30 : week ? 1 : 7
        return chartXScale(range: .plotDimension(padding: 8))
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1.5)).foregroundStyle(Ink.fill)
                    AxisValueLabel().font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                }
            }
            .chartXAxis {
                // A date too near the right edge would be cut short, so it gets no label.
                AxisMarks(values: stride(from: 0, to: days.count - step / 2, by: step).map { days[$0] }) { _ in
                    AxisValueLabel(format: week ? .dateTime.weekday(.narrow) : .dateTime.day().month(.abbreviated), anchor: week ? .top : .topLeading)
                        .font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                }
            }
            .frame(height: 180)
    }
}

/// Minutes a day in blue over the same stretch before in grey. Holds its own scrub selection, so dragging along it redraws only the chart.
private struct StudyChart: View {
    let series: [(day: Date, now: Int, before: Int)]
    @State private var picked: Date?

    var body: some View {
        let week = series.count <= 7
        let hit = picked.flatMap { p in series.first { Calendar.current.isDate($0.day, inSameDayAs: p) } }
        Chart {
            RuleMark(y: .value("Minutes", 10)).foregroundStyle(.clear) // keeps zero at the bottom when nothing is studied yet
            ForEach(series, id: \.day) { p in
                LineMark(x: .value("Day", p.day), y: .value("Minutes", p.before), series: .value("Part", "Before")).foregroundStyle(Ink.dayRing)
                if week { PointMark(x: .value("Day", p.day), y: .value("Minutes", p.before)).foregroundStyle(Ink.tertiary).symbolSize(60) }
            }
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            ForEach(series, id: \.day) { p in
                LineMark(x: .value("Day", p.day), y: .value("Minutes", p.now), series: .value("Part", "Now")).foregroundStyle(Palette.chart.opacity(week ? 0.55 : 1))
                if week || p.day == hit?.day { PointMark(x: .value("Day", p.day), y: .value("Minutes", p.now)).foregroundStyle(Palette.chart).symbolSize(70) }
            }
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
        .chartXSelection(value: $picked)
        .keepsSwipes()
        .drawsIn()
        .dayAxes(series.map(\.day))
        .accessibilityLabel("Minutes studied each day")
        VStack(spacing: 10) {
            StatRow(dot: Palette.chart, label: hit.map { $0.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) } ?? "Last \(series.count) days",
                    value: "\(hit?.now ?? series.reduce(0) { $0 + $1.now }) min")
            StatRow(dot: Ink.tertiary, label: hit == nil ? "The \(series.count) days before" : "\(series.count) days earlier",
                    value: "\(hit?.before ?? series.reduce(0) { $0 + $1.before }) min")
        }
    }
}

/// Words learned so far, day by day. Words taken back out of review are not counted, on any day.
private struct WordsChart: View {
    let series: [(day: Date, count: Int)]
    @State private var picked: Date?

    var body: some View {
        let week = series.count <= 7
        let first = series.first!, last = series.last!
        let hit = picked.flatMap { p in series.first { Calendar.current.isDate($0.day, inSameDayAs: p) } }
        // Room around the line, from zero when it starts low.
        let room = max(5, (last.count - first.count) / 8)
        Chart(series, id: \.day) { p in
            LineMark(x: .value("Day", p.day), y: .value("Words", p.count))
                .foregroundStyle(Palette.chart.opacity(week ? 0.55 : 1)).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            if week || p.day == (hit ?? last).day { PointMark(x: .value("Day", p.day), y: .value("Words", p.count)).foregroundStyle(Palette.chart).symbolSize(70) }
        }
        .chartXSelection(value: $picked)
        .keepsSwipes()
        .drawsIn()
        .chartYScale(domain: max(0, first.count - room)...(last.count + room))
        .dayAxes(series.map(\.day))
        .accessibilityLabel("Words learned over time")
        VStack(spacing: 10) {
            StatRow(dot: Palette.chart, label: hit.map { $0.day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) } ?? "All words", value: "\((hit ?? last).count.formatted()) words")
            StatRow(dot: .clear, label: "Added in \(series.count) days", value: "+\((last.count - first.count).formatted())")
        }
    }
}

/// Words learned in each HSK level.
private struct LevelBars: View {
    let books: [Book]
    let learned: Set<String>

    var body: some View {
        ForEach(books) { book in
            let words = book.lessons.flatMap(\.words)
            let done = words.filter { learned.contains($0.id) }.count
            VStack(spacing: 6) {
                StatRow(label: book.name, value: "\(done)/\(words.count)")
                ProgressBar(value: Double(done) / Double(max(1, words.count)), fill: AnyShapeStyle(Palette.chart))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(book.name): \(done) of \(words.count) words")
        }
    }
}

/// The week's reviews as seven columns, today first.
private struct DueWeek: View {
    let days: [(Date, Int)]
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        let top = max(1, days.map(\.1).max() ?? 1)
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(days.enumerated()), id: \.offset) { i, day in
                VStack(spacing: 5) {
                    Text(day.1 > 0 ? "\(day.1)" : " ").font(.ui(.caption, .heavy)).monospacedDigit().foregroundStyle(Ink.secondary)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(day.1 == 0 ? Ink.fill : Palette.chart)
                        .frame(height: day.1 == 0 || !(grown || reduce) ? 8 : max(14, 90 * CGFloat(day.1) / CGFloat(top)))
                        .animation(.spring(duration: 0.5, bounce: 0.35).delay(Double(i) * 0.06), value: grown)
                    Text(i == 0 ? "Today" : day.0.formatted(.dateTime.weekday(.abbreviated))).font(.ui(.caption, .bold))
                        .foregroundStyle(i == 0 ? Ink.label : Ink.secondary).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(day.0.formatted(.dateTime.weekday(.wide))): \(day.1) cards")
            }
        }
        .frame(height: 134, alignment: .bottom)
        // The columns stand up once they are on screen.
        .onScrollVisibilityChange(threshold: 0.4) { if $0 { grown = true } }
    }
}

/// Memory over time: the average recall of the reviewed words over the past 30 days, rebuilt from the review log,
/// running into the next 30 days if no more reviews happen; against the target retention. Hidden until a word has been reviewed.
private struct ForgettingCurve: View {
    let cards: [Card]
    @Environment(\.modelContext) private var context
    /// The past 30 days, rebuilt only when the reviews or the day change, and off the main thread: reading and replaying
    /// 90,000 reviews takes seconds.
    @State private var behind: [Point] = []

    private struct Point: Sendable { let day: Int; let recall: Double; let past: Bool }

    /// Average FSRS retrievability of the reviewed cards, today and each of the next 30 days.
    private static func future(_ cards: [Card], now: Date) -> [Point] {
        let studied: [(since: Double, s: Double)] = cards.compactMap { c in
            guard let last = c.lastReview, c.stability > 0 else { return nil }
            return (max(0, now.timeIntervalSince(last) / 86_400), c.stability)
        }
        guard !studied.isEmpty else { return [] }
        return (0...30).map { d in
            let sum = studied.reduce(0.0) { $0 + FSRS.retrievability(days: $1.since + Double(d), stability: $1.s) }
            return Point(day: d, recall: sum / Double(studied.count), past: false)
        }
    }

    /// The same average on each of the past 30 days, from replaying this course's reviews.
    nonisolated private static func past(_ container: ModelContainer, words: Set<String>, now: Date) async -> [Point] {
        let context = ModelContext(container)
        let logs = (try? context.fetch(FetchDescriptor<ReviewLog>())) ?? [], archives = ReviewArchive.byWord(context).values
        let reviews = logs.filter { words.contains($0.wordId) }.map { (date: $0.date, wordId: $0.wordId, rating: $0.rating) }
        let from = Dictionary(archives.filter { words.contains($0.wordId) }.map { ($0.wordId, $0.memory) }, uniquingKeysWith: { $1 })
        let days = Array(-30 ... -1)
        let recalls = FSRS.recallHistory(reviews, from: from, at: days.map { now.addingTimeInterval(Double($0) * 86_400) })
        return zip(days, recalls).compactMap { d, r in r.map { Point(day: d, recall: $0, past: true) } }
    }

    private static func pct(_ x: Double) -> String { x.formatted(.percent.precision(.fractionLength(0))) }

    var body: some View {
        let now = Date.now
        let ahead = Self.future(cards, now: now)
        if let first = ahead.first, let last = ahead.last {
            // The past line runs into today's point, so the two halves meet.
            let history = behind.isEmpty ? [] : behind + [Point(day: 0, recall: first.recall, past: true)]
            let target = FSRS.retention
            let low = min((history + ahead).map(\.recall).min() ?? target, target) - 0.05
            StatSection("Memory") {
                chart(history: history, ahead: ahead, target: target, low: low)
                    .accessibilityLabel("Memory over time")
                    .task(id: "\(cards.compactMap(\.lastReview).max() ?? now) \(cards.count) \(now.dayKey)") {
                        try? context.save() // so the answers just given are there to read
                        behind = await Self.past(context.container, words: Set(cards.map(\.wordId)), now: .now)
                    }
                    .accessibilityValue(
                        (behind.first.map { "\(Self.pct($0.recall)) \(-$0.day) days ago, " } ?? "")
                        + "\(Self.pct(first.recall)) now, \(Self.pct(last.recall)) in 30 days without review")
                VStack(spacing: 10) {
                    StatRow(dot: Palette.chart, label: "Remembered now", value: Self.pct(first.recall))
                    StatRow(dot: Palette.chart.opacity(0.4), label: "In 30 days without review", value: Self.pct(last.recall))
                    StatRow(dot: Ink.tertiary, label: "Your target", value: Self.pct(target))
                }
            }
        }
    }

    private func chart(history: [Point], ahead: [Point], target: Double, low: Double) -> some View {
        let line: Color = Palette.chart
        return Chart {
            ForEach(history, id: \.day) { (p: Point) in
                LineMark(x: .value("Day", p.day), y: .value("Recall", p.recall), series: .value("Part", "Past"))
                    .foregroundStyle(line)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                    .interpolationMethod(.monotone)
            }
            // What lies ahead is a projection, so it is drawn dashed and lighter.
            ForEach(ahead, id: \.day) { (p: Point) in
                LineMark(x: .value("Day", p.day), y: .value("Recall", p.recall), series: .value("Part", "Ahead"))
                    .foregroundStyle(line.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [2, 5]))
                    .interpolationMethod(.monotone)
            }
            RuleMark(x: .value("Now", 0)).foregroundStyle(Ink.fill).lineStyle(StrokeStyle(lineWidth: 1))
            PointMark(x: .value("Day", 0), y: .value("Recall", ahead[0].recall))
                .foregroundStyle(line).symbolSize(70)
            RuleMark(y: .value("Target", target))
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 5]))
                .foregroundStyle(Ink.tertiary)
                .accessibilityLabel("Target \(Self.pct(target))")
        }
        .chartYScale(domain: low...1)
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1.5)).foregroundStyle(Ink.fill)
                AxisValueLabel(format: FloatingPointFormatStyle<Double>.Percent().precision(.fractionLength(0))).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
            }
        }
        .chartXScale(domain: -30...30)
        .drawsIn()
        .chartXAxis {
            AxisMarks(values: [-30, -15, 0, 15, 30]) { v in
                let d = v.as(Int.self) ?? 0
                // Edge labels anchored inward, or the chart drops them for overflowing.
                AxisValueLabel(anchor: d == -30 ? .topLeading : d == 30 ? .topTrailing : .top) {
                    Text(d == 0 ? "Now" : d < 0 ? "−\(-d)d" : "+\(d)d").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                }
            }
        }
        .frame(height: 180)
    }
}

/// Studied words grouped by FSRS stability (days until recall drops to 90%), fragile on the left, lasting on the right.
/// Tapping a bar shows its count in the headline. Hidden until a word has been reviewed.
private struct MemoryStrength: View {
    let cards: [Card]
    @State private var picked: Int?
    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    private static let buckets: [(name: String, short: String, upTo: Double)] = [
        ("under a day", "<1d", 1), ("1–7 days", "1w", 7), ("1–3 weeks", "3w", 21), ("1–3 months", "3m", 90), ("3+ months", "3m+", .infinity),
    ]

    var body: some View {
        let stabilities = cards.filter { $0.lastReview != nil && $0.stability > 0 }.map(\.stability)
        if !stabilities.isEmpty {
            let counts = Self.buckets.indices.map { i in
                let lo = i == 0 ? 0 : Self.buckets[i - 1].upTo
                return stabilities.filter { $0 >= lo && $0 < Self.buckets[i].upTo }.count
            }
            let top = max(1, counts.max() ?? 1)
            let big = picked.map { counts[$0] } ?? stabilities.filter { $0 >= 7 }.count
            StatSection("Memory strength") {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(Self.buckets.indices, id: \.self) { i in
                        let on = picked == nil || picked == i
                        Button {
                            withAnimation(.snappy) { picked = picked == i ? nil : i }
                        } label: {
                            VStack(spacing: 6) {
                                Spacer(minLength: 0)
                                Text("\(counts[i])").font(.ui(.caption2, .heavy)).foregroundStyle(Ink.secondary)
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(counts[i] == 0 ? AnyShapeStyle(Ink.fill) : AnyShapeStyle(Palette.chart))
                                    .frame(height: counts[i] == 0 || !(grown || reduce) ? 6 : max(12, 110 * CGFloat(counts[i]) / CGFloat(top)))
                                    .animation(.spring(duration: 0.5, bounce: 0.35).delay(Double(i) * 0.06), value: grown)
                                    .opacity(on ? 1 : 0.3)
                                Text(Self.buckets[i].short).font(.ui(.caption2, picked == i ? .black : .bold))
                                    .foregroundStyle(picked == i ? Ink.label : Ink.tertiary)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.press)
                        .accessibilityLabel("\(Self.buckets[i].name): \(counts[i]) words")
                    }
                }
                .frame(height: 170)
                .onScrollVisibilityChange(threshold: 0.4) { if $0 { grown = true } }
                VStack(spacing: 10) {
                    StatRow(label: picked.map { "Remembered for \(Self.buckets[$0].name)" } ?? "Safe for a week or more", value: counted(big, "word"))
                    if cards.count > stabilities.count { StatRow(label: "Not reviewed yet", value: "\((cards.count - stabilities.count).formatted()) words") }
                }
            }
        }
    }
}
