import CoreImage.CIFilterBuiltins
import SwiftUI
import SwiftData
import Charts
import UserNotifications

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
        let lessonsDone = lessons.filter { $0.words.allSatisfy { learned.contains($0.id) } }.count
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
                    StatRow(label: picked.map { "Remembered for \(Self.buckets[$0].name)" } ?? "Safe for a week or more", value: big == 1 ? "1 word" : "\(big) words")
                    if cards.count > stabilities.count { StatRow(label: "Not reviewed yet", value: "\((cards.count - stabilities.count).formatted()) words") }
                }
            }
        }
    }
}

/// The pages Settings is split into, one per topic.
enum SettingsPage: Hashable {
    case goals, repetition, appearance, sound, ai, sync, data

    var title: String {
        switch self {
        case .goals: "Goal & Reminders"
        case .repetition: "Spaced Repetition"
        case .appearance: "Appearance"
        case .sound: "Sound & Voice"
        case .ai: "AI"
        case .sync: "Sync"
        case .data: "Backup & Data"
        }
    }
    var eyebrow: String { self == .repetition ? "Settings · FSRS-6" : "Settings" }
    var icon: Icon {
        switch self {
        case .goals: .target
        case .repetition: .brain
        case .appearance: .theme
        case .sound: .sound
        case .ai: .ai
        case .sync: .cloud
        case .data: .backup
        }
    }
    var pose: Pose {
        switch self {
        case .goals: .goal
        case .repetition: .cards
        case .appearance: .paint
        case .sound: .headphones
        case .ai: .robot
        case .sync: .sync
        case .data: .backup
        }
    }
}

/// Settings: a list of its pages, or one of them (`page`). One view for both, as they share the sheets and alerts.
struct SettingsView: View {
    var page: SettingsPage?
    /// The window is wider than tall: the theme's pictures turn with it.
    @State private var wide = false
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @AppStorage(Settings.speechRate) private var rate = Settings.defaultRate
    @AppStorage(Settings.theme) private var theme = "system"
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    @AppStorage(Settings.event) private var event = SeasonEvent.none
    @AppStorage(Settings.retention) private var retention = Settings.defaultRetention
    @AppStorage(Settings.maxInterval) private var maxInterval = Settings.defaultMaxInterval
    @AppStorage(Settings.learnAhead) private var learnAhead = Settings.defaultLearnAhead
    @AppStorage(Settings.newPerDay) private var newPerDay = Settings.defaultNewPerDay
    @AppStorage(Settings.reminders) private var reminders = true
    @AppStorage(Settings.reminderTime) private var reminderTime = -1
    @AppStorage(Settings.soundEffects) private var soundEffects = true
    /// What in the iOS Settings app keeps reminders from showing, if anything: only the user can change it, there.
    @State private var blocked: String?
    @State private var pickingTime = false
    /// Whether it's time to optimize; empty until the reviews are counted.
    @State private var optimizing = ""
    @State private var dial: Dial?
    @Environment(\.scenePhase) private var phase
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.modelContext) private var context
    @State private var exportFile: BackupFile?
    @State private var importing = false
    @State private var message: String?
    /// Bytes the AI's answers and the stroke orders take up.
    @State private var kept = (ai: 0, strokes: 0)

    private func measure() { kept = (Gemini.keptSize, StrokeStore.size) }

    /// A row that deletes something kept on this device, with the space it takes.
    private func eraser(_ name: String, _ bytes: Int, icon: Icon, ask: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: ask) {
            HStack {
                Label { Text(name) } icon: { IconView(icon: icon) }
                Spacer()
                Text(bytes == 0 ? "None" : bytes.formatted(.byteCount(style: .file))).foregroundStyle(Ink.secondary)
            }
        }
        .foregroundStyle(bytes == 0 ? AnyShapeStyle(Ink.secondary) : AnyShapeStyle(.red))
        .disabled(bytes == 0)
    }

    private func checkNotifications() async {
        // Focus can't be read here, so it isn't named.
        let s = await UNUserNotificationCenter.current().notificationSettings()
        blocked = s.authorizationStatus == .denied ? "Notifications are off for Baobao in iOS Settings, so no reminders arrive."
            : s.authorizationStatus != .authorized ? nil
            : s.scheduledDeliverySetting == .enabled ? "iOS keeps Baobao's reminders for the Scheduled Summary, so they don't arrive on time."
            : s.alertSetting == .disabled ? "Alerts are off for Baobao in iOS Settings, so reminders arrive without a banner."
            : s.lockScreenSetting == .disabled ? "Baobao's reminders are kept off the Lock Screen in iOS Settings." : nil
    }

    /// A row of the AI choice: its name, and a filled mark on the one in use.
    private func engine(_ name: String, on: Bool, pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            HStack { Label(name, icon: .ai).foregroundStyle(Ink.label); Spacer(); PickMark(on: on) }
                .contentShape(.rect)
        }
        .accessibilityAddTraits(on ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: on)
    }

    /// The pages, in groups, each with what it is set to now.
    @ViewBuilder private var index: some View {
        Section {
            link(.goals, "\(goal) min")
            link(.repetition, Self.percent(retention))
        } header: { Text("Learning") } footer: { if reminders, let blocked { Text(blocked) } }
        Section("App") {
            link(.appearance, theme.capitalized)
            link(.sound, Self.speed(rate))
            link(.ai, Gemini.shared.onDevice ? "Apple" : "Gemini")
        }
        Section {
            link(.sync, Sync.status.error != nil ? "Error" : Sync.status.key != nil ? "On" : "Off")
            link(.data, "")
        } header: { Text("Your progress") } footer: {
            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
        }
    }

    private func link(_ page: SettingsPage, _ value: String) -> some View {
        NavigationLink(value: page) {
            LabeledContent {
                HStack(spacing: 8) { Text(value); Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary) }
            } label: { Label(page.title, icon: page.icon) }
                .contentShape(.rect)
        }
    }

    @ViewBuilder private func sections(_ page: SettingsPage) -> some View {
        let when = reminderTime < 0 ? "A notification when words are due for review."
            : "One notification at \(clock(reminderTime)) on days with words to review."
        let defaults = retention == Settings.defaultRetention && maxInterval == Settings.defaultMaxInterval && learnAhead == Settings.defaultLearnAhead
            && newPerDay == Settings.defaultNewPerDay
        switch page {
        case .goals:
            Section {
                dialRow("Daily goal", .target, "\(goal) min", .goal)
            }

            Section {
                Toggle(isOn: $reminders) { Label("Review reminders", icon: .bell) }
                    .onChange(of: reminders) { _, on in if on { Task { await Reminders.requestPermission(); await checkNotifications() } } }
                if reminders {
                    Button { pickingTime = true } label: {
                        LabeledContent { Text(reminderTime < 0 ? "When due" : clock(reminderTime)) } label: { Label("Remind at", icon: .clock) }
                            .contentShape(.rect)
                    }
                    .tint(Ink.label)
                }
                if reminders && blocked != nil {
                    Button("Open Notification Settings", icon: .gear) {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            } footer: { Group {
                Text(reminders ? blocked ?? when : when)
            }.font(.ui(.footnote)) }
        case .repetition:
            Section {
                dialRow("Desired retention", .brain, Self.percent(retention), .retention)
                dialRow("New words a day", .cards, "\(newPerDay)", .newPerDay)
                dialRow("Maximum interval", .calendar, Self.years(maxInterval), .maxInterval)
                dialRow("Learn ahead", .forward, Self.minutes(learnAhead), .learnAhead)
                NavigationLink { OptimizeView().eventSky() } label: {
                    LabeledContent { HStack(spacing: 8) { Text(optimizing); Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary) } } label: { Label("Optimize", icon: .sliders) }
                }
                .task { optimizing = await Optimizer.material(context.container).ready ? "Ready" : FSRS.weights == .standard ? "Not yet" : "Yours" }
                Button("Restore Defaults", icon: .reset) {
                    retention = Settings.defaultRetention; maxInterval = Settings.defaultMaxInterval; learnAhead = Settings.defaultLearnAhead
                    newPerDay = Settings.defaultNewPerDay
                }
                .disabled(defaults)
            } footer: { Group {
                Text(retentionNote + " Changes apply to future answers; cards already scheduled keep their dates.")
            }.font(.ui(.footnote)) }
        case .sound:
            Section {
                dialRow("Speed", .speed, Self.speed(rate), .speed)
                Button("Test Voice", icon: .speaker) { Speech.shared.say("你好，欢迎学习中文。") }
            } header: { Text("Voice") } footer: { Group {
                Text("Uses the Chinese voice on this device. Better voices can be downloaded in Settings › Accessibility › Spoken Content.")
            }.font(.ui(.footnote)) }
            Section {
                Toggle(isOn: $soundEffects) { Label("Sound effects", icon: .note) }
            } header: { Text("Effects") } footer: { Group {
                Text("Short sounds when you learn words, answer a card, finish a lesson, reach your daily goal or tap an event's scene on Home. The voice that reads words aloud stays on.")
            }.font(.ui(.footnote)) }
        case .ai:
            Section {
                // One or the other answers: a choice of two, not two switches.
                engine("Gemini", on: !Gemini.shared.onDevice) { Gemini.shared.onDevice = false }
                // Not offered where the device can never run it; greyed where it can't yet (off, downloading): the footer says why.
                if OnDevice.supported {
                    engine("Apple Intelligence", on: Gemini.shared.onDevice) { Gemini.shared.onDevice = true }
                        .disabled(!OnDevice.available && !Gemini.shared.onDevice)
                }
                // Key and model are Google's: only Gemini needs them.
                if !Gemini.shared.onDevice {
                NavigationLink { AISettingsView().eventSky() } label: {
                    LabeledContent {
                        HStack(spacing: 8) {
                            Text(Gemini.shared.key == nil ? "No key" : "\(Gemini.shared.usage(days: 1).values.reduce(0) { $0 + $1.requests }) today")
                            Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
                        }
                    } label: { Label("Gemini Key & Model", icon: .key) }
                }
                }
            } footer: { Group {
                if !OnDevice.supported { Text("Explanations and example sentences for words, with your own free Gemini key.") }
                else if let why = OnDevice.unavailableReason { Text("\(why) Gemini answers instead, with your own free key.") }
                else if !OnDevice.speaksVietnamese { Text("Apple Intelligence on this device doesn't write Vietnamese yet, so its answers may fail or read poorly. Gemini is the better choice here.") }
                else { Text("Apple Intelligence is free, offline and private, but a smaller model than Gemini, so check Hán Việt readings against the course. Gemini needs your own free key.") }
            }.font(.ui(.footnote)) }
        case .appearance:
            Section { ThemePicker(theme: $theme, wide: wide).padding(.vertical, 8) }
            Section {
                PicturePicker("Mascot", icon: .mascot, selection: Binding { mascot.rawValue } set: { mascot = Mascot(rawValue: $0) ?? .baobao },
                              options: Mascot.allCases.map { ($0.rawValue, $0.name, "\($0.about.han) · \($0.about.note)") }) {
                    MascotMark(only: Mascot(rawValue: $0)).frame(width: 84, height: 84)
                }
            } footer: { Text("Who keeps you company on every page. Widgets and the Lock Screen follow.") }
            Section {
                PicturePicker("Event", icon: .event, selection: Binding { event.rawValue } set: { event = SeasonEvent(rawValue: $0) ?? .none },
                              options: SeasonEvent.allCases.map { ($0.rawValue, $0.name, $0.note) }) { value in
                    if let event = SeasonEvent(rawValue: value), event != .none {
                        EventPicture(event: event, mascot: mascot).frame(height: 84)
                    } else {
                        MascotMark(mood: .happy, pose: MascotPose(armR: 1.9)).frame(width: 84, height: 84)
                    }
                }
            } footer: { Text("An event puts a scene to tap on Home and something falling over the whole app.") }
            Section { AppIconPicker(mascot: mascot).padding(.vertical, 12) }
        case .sync:
            SyncSection()
        case .data:
            Section {
                Button("Export Backup", icon: .upload) {
                    do { exportFile = BackupFile(data: try Backup.export(context)) } catch { message = error.localizedDescription }
                }
                Button("Restore from Backup", icon: .download) { importing = true }
                Button(role: .destructive) {
                    confirmDestructive("Erase all progress?", message: "Learned words, review history, study time and achievements are deleted. This cannot be undone. Export a backup first to keep a copy. Sync is turned off; your other devices keep their progress.", action: "Erase All Progress") {
                        do { try Backup.erase(context); message = "All progress erased." } catch { message = error.localizedDescription }
                    }
                } label: {
                    Label { Text("Erase All Progress") } icon: { IconView(icon: .trash) }
                }
                .foregroundStyle(.red)
            } footer: { Group {
                Text("A JSON file in the same format as the web app, so you can move progress between them.")
            }.font(.ui(.footnote)) }
            Section {
                eraser("Delete AI Data", kept.ai, icon: .ai) {
                    confirmDestructive("Delete all AI data?", message: "Every chat, word explanation and lesson dialogue is deleted from this device. This cannot be undone. Your learning progress and Gemini key stay.", action: "Delete AI Data") {
                        do { try Gemini.shared.eraseKept() } catch { message = error.localizedDescription }
                        measure()
                    }
                }
                eraser("Clear Stroke Cache", kept.strokes, icon: .brush) {
                    confirmDestructive("Clear the stroke cache?", message: "Stroke orders are downloaded again when you open a word, which needs the internet.", action: "Clear Cache") {
                        do { try StrokeStore.clear() } catch { message = error.localizedDescription }
                        measure()
                    }
                }
            } header: { Text("On this device") } footer: { Text("AI answers are kept only here: they are not synced and not in a backup.").font(.ui(.footnote)) }
            .onAppear(perform: measure)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageHeader(eyebrow: page?.eyebrow ?? "Make it yours", title: page?.title ?? "Settings", pose: page?.pose ?? .settings).padding(.bottom, 10)
                FormStack { if let page { sections(page) } else { index } }
                .font(.ui(.body, .bold))
            }
            .page()
        }
        .tint(Ink.label)
        .toggleStyle(SwitchToggleStyle(tint: Palette.switchOn))
        // On the page, not the reminders section: FormStack redraws sections, and a section's own task may not run.
        .task(id: phase) { await checkNotifications() }
        .contentMargins(.bottom, 90, for: .scrollContent)
        .onGeometryChange(for: Bool.self) { $0.size.width + $0.safeAreaInsets.leading > $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom } action: { wide = $0 }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let page, size != .regular {
                ToolbarItem(placement: .principal) { IconView(icon: page.icon, size: 30) }.sharedBackgroundVisibility(.hidden)
            }
        }
        .sheet(item: $dial) { dialSheet($0) }
        .sheet(isPresented: $pickingTime) { ReminderTimeSheet(time: $reminderTime).presentationDetents([.height(500)]) }
        .fileExporter(isPresented: Binding { exportFile != nil } set: { if !$0 { exportFile = nil } }, document: exportFile,
                      contentType: .json, defaultFilename: "hanyu-backup-\(Date.now.dayKey).json") { result in
            if case .failure(let e) = result { message = e.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                let b = try Backup.parse(try Data(contentsOf: url))
                confirmDestructive("Replace all progress?", message: "The backup has \(b.wordCount) words and \(b.reviewCount) reviews. Your current progress on this device will be replaced.", action: "Replace with Backup") {
                    do { try Backup.restore(b, in: context); message = "Restored \(b.wordCount) words." } catch { message = error.localizedDescription }
                }
            } catch { message = error.localizedDescription }
        }
        .alert(message ?? "", isPresented: Binding { message != nil } set: { if !$0 { message = nil } }) { Button("OK") {} }
    }

    private enum Dial: Identifiable {
        case goal, retention, newPerDay, maxInterval, learnAhead, speed
        var id: Self { self }
    }

    /// A row that shows a numeric setting and opens its ruler.
    private func dialRow(_ title: String, _ icon: Icon, _ value: String, _ d: Dial) -> some View {
        Button { dial = d } label: {
            LabeledContent { Text(value) } label: { Label(title, icon: icon) }.contentShape(.rect)
        }
    }

    @ViewBuilder private func dialSheet(_ d: Dial) -> some View {
        switch d {
        case .goal:
            ValueSheet("Daily goal", icon: .target, selection: $goal, values: [5, 10, 15, 20, 30, 45, 60], text: { "\($0) min" }) { "\($0)" }
        case .retention:
            ValueSheet("Desired retention", icon: .brain, selection: $retention, values: [0.8, 0.85, 0.9, 0.95, 0.99], text: Self.percent,
                       note: { _ in retentionNote }) { Self.percent($0) }
        case .newPerDay:
            ValueSheet("New words a day", icon: .cards, selection: $newPerDay, values: [5, 10, 15, 20, 30], text: { "\($0)" }, stepper: true) { "\($0)" }
        case .maxInterval:
            ValueSheet("Maximum interval", icon: .calendar, selection: $maxInterval, values: [365, 1095, 1825, 2920, 3650], text: Self.years) { "\($0 / 365)y" }
        case .learnAhead:
            ValueSheet("Learn ahead", icon: .forward, selection: $learnAhead, values: [0, 10, 20, 30, 60], text: Self.minutes) { $0 == 0 ? "Off" : "\($0)m" }
        case .speed:
            // AVSpeech's normal pace is a rate of 0.5, so 0.2…0.6 reads as 0.4×…1.2×; every other stop is labelled.
            ValueSheet("Speed", icon: .speed, selection: $rate, values: (4...12).map { Double($0) / 20 }, text: Self.speed) {
                Int(($0 * 20).rounded()) % 2 == 0 ? Self.speed($0) : nil
            }
        }
    }

    private static func percent(_ r: Double) -> String { "\(Int((r * 100).rounded()))%" }
    private static func years(_ days: Int) -> String { days / 365 == 1 ? "1 year" : "\(days / 365) years" }
    private static func minutes(_ m: Int) -> String { m == 0 ? "Off" : "\(m) min" }
    private static func speed(_ rate: Double) -> String { (rate / 0.5).formatted(.number.precision(.fractionLength(1))) + "×" }

    private var retentionNote: String {
        retention > 0.97 ? "Very high retention can increase the review workload sharply."
            : retention < 0.85 ? "Fewer reviews, but you are more likely to forget cards between sessions."
            : "Higher retention means shorter intervals and more reviews."
    }
}


/// Sync with the web app and other devices: one private Sync Key, no account.
private struct SyncSection: View {
    @State private var entering = false
    @State private var typed = ""
    @State private var showQR = false
    private var status: Sync.Status { Sync.status }

    @State private var copied = false

    var body: some View {
        Section {
            if let key = status.key {
                Toggle(isOn: Binding(get: { true }, set: { if !$0 { Sync.setKey(nil) } })) {
                    Label("Sync", icon: .cloud)
                }
                Button { Task { await Sync.run() } } label: {
                    LabeledContent {
                        if status.syncing { Loading(size: 30) }
                        else if let last = status.lastSync { Text(last, format: .relative(presentation: .named)) }
                    } label: {
                        Label { Text("Sync Now") } icon: {
                            IconView(icon: .sync)
                        }
                    }
                    .contentShape(.rect)
                }
                .disabled(status.syncing)
                Button { UIPasteboard.general.string = key; copied = true } label: {
                    LabeledContent {
                        // The first two groups are enough to recognise the key; the whole key is in the QR sheet.
                        Text(copied ? "Copied" : key.split(separator: "-").prefix(2).joined(separator: "-") + "…")
                            .font(copied ? .body : .body.monospaced())
                            .contentTransition(.opacity)
                    } label: {
                        Label { Text("Copy Sync Key") } icon: {
                            if copied { CheckTick(size: 20).foregroundStyle(Palette.good).frame(width: 28) } else { IconView(icon: .copy) }
                        }
                    }
                    .contentShape(.rect)
                }
                .sensoryFeedback(.success, trigger: copied) { _, now in now }
                .task(id: copied) {
                    guard copied else { return }
                    try? await Task.sleep(for: .seconds(1.5))
                    withAnimation { copied = false }
                }
                if let web = Sync.web {
                    Button("Show Key and QR Code", icon: .qr) { showQR = true }
                        .sheet(isPresented: $showQR) { PairingCode(link: "\(web.absoluteString)#sync=\(key)", key: key) }
                }
            } else {
                if let previous = status.previous {
                    Button { Sync.setKey(previous) } label: {
                        LabeledContent {
                            Text(previous.split(separator: "-").prefix(2).joined(separator: "-") + "…").font(.body.monospaced())
                        } label: {
                            Label("Reconnect", icon: .sync)
                        }
                        .contentShape(.rect)
                    }
                }
                Button("Use a Key from Another Device", icon: .key) { typed = ""; entering = true }
                Button("Create a New Key", icon: .plus) { Sync.setKey(Sync.newKey()) }
            }
        } footer: { Group {
            if let error = status.error { Text(error).foregroundStyle(.red) }
            else if status.key != nil { Text("Enter this key in the web app (Settings › Sync) or on another iPhone or iPad. Anyone with the key can see and change your progress, so keep it private.") }
            else { Text("Keep progress the same on the web and your other devices. No account: your devices share a private Sync Key. Create a new key only on your first device. If no device syncs for 15 days, the copy on the server is deleted.") }
        }.font(.ui(.footnote)) }
        .alert("Sync Key", isPresented: $entering) {
            TextField("XXXX-XXXX-…", text: $typed).keyboardType(.asciiCapable).textInputAutocapitalization(.characters).autocorrectionDisabled().font(.body.monospaced())
            Button("Cancel", role: .cancel) {}
            Button("Connect") { if let k = Sync.normalize(typed) { Sync.setKey(k) } else { Sync.status.error = "A Sync Key has 32 letters and digits." } }
        } message: { Text("The key from Settings › Sync on your other device.") }
    }
}

/// The pairing link as a QR code: scanned with the camera, it opens the web app already connected.
private struct PairingCode: View {
    let link: String
    let key: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let image = Self.qr(link) {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit().frame(maxWidth: 260)
                        .padding(16).background(.white, in: .rect(cornerRadius: 20, style: .continuous))
                }
                Text(key).font(.callout.monospaced().weight(.medium)).textSelection(.enabled).multilineTextAlignment(.center)
                Text("Scan with the camera on the device that has the web app open, or type the key there.")
                    .font(.ui(.footnote, .semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(24)
            .toolbar { ToolbarItem(placement: .topBarLeading) { CloseButton() } }
        }
        .presentationDetents([.medium])
    }

    private static func qr(_ text: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8); f.correctionLevel = "M"
        guard let out = f.outputImage, let cg = CIContext().createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// A setting chosen by its picture, each with its name and a line on what it is.
private struct PicturePicker<Picture: View>: View {
    let title: String
    let icon: Icon
    @Binding var selection: String
    let options: [(value: String, name: String, note: String)]
    @ViewBuilder let picture: (String) -> Picture
    @Environment(\.horizontalSizeClass) private var size

    init(_ title: String, icon: Icon, selection: Binding<String>, options: [(String, String, String)], @ViewBuilder picture: @escaping (String) -> Picture) {
        self.title = title; self.icon = icon; _selection = selection; self.options = options; self.picture = picture
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, icon: icon)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: min(options.count, size == .regular ? 3 : 2)), spacing: 16) {
                ForEach(options, id: \.value) { option in
                    let on = selection == option.value, tile = RoundedRectangle(cornerRadius: 18, style: .continuous)
                    Button { selection = option.value } label: {
                        VStack(spacing: 6) {
                            picture(option.value).frame(maxWidth: .infinity).padding(.vertical, 10)
                                .scaleEffect(on ? 1 : 0.88).animation(.bouncy(duration: 0.4, extraBounce: 0.15), value: on)
                                .background { tile.fill(Ink.paper) }
                                .clipShape(tile)
                                .overlay { tile.strokeBorder(on ? Color(hex: Palette.accent) : Ink.separator, lineWidth: on ? 2.5 : 1) }
                            Text(option.name).font(.ui(.subheadline, on ? .heavy : .bold)).foregroundStyle(on ? Ink.label : Ink.secondary)
                            Text(option.note).font(.ui(.caption, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.press)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(title): \(option.name). \(option.note)")
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
        .padding(.vertical, 12)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// The themes as small pictures of Home, each in its own colours; System is half and half.
/// The picture is the device in hand: a phone, or an iPad held upright or sideways (`wide`).
private struct ThemePicker: View {
    @Binding var theme: String
    let wide: Bool
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        let frame: MiniHome.Frame = size != .regular ? .phone : wide ? .padWide : .padTall
        VStack(alignment: .leading, spacing: 12) {
            Label("Theme", icon: .theme)
            HStack(spacing: 0) {
                ForEach(["system", "light", "dark"], id: \.self) { t in
                    let on = theme == t, screen = RoundedRectangle(cornerRadius: 16, style: .continuous)
                    Button { theme = t } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                if t != "dark" { MiniHome(frame: frame).environment(\.colorScheme, .light) }
                                if t != "light" {
                                    MiniHome(frame: frame).environment(\.colorScheme, .dark)
                                        .mask(alignment: .trailing) { Rectangle().frame(width: t == "system" ? frame.shown.width / 2 : nil) }
                                }
                            }
                            .clipShape(screen)
                            .overlay { screen.strokeBorder(Ink.separator, lineWidth: 1) }
                            .padding(5)
                            .overlay { RoundedRectangle(cornerRadius: 21, style: .continuous).strokeBorder(Color(hex: Palette.accent), lineWidth: 2.5).opacity(on ? 1 : 0) }
                            Circle().strokeBorder(on ? Color(hex: Palette.accent) : Ink.tertiary, lineWidth: on ? 6 : 2).frame(width: 20, height: 20)
                            Text(t.capitalized).font(.ui(.subheadline, on ? .heavy : .bold)).foregroundStyle(on ? Ink.label : Ink.secondary)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.press)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(t.capitalized) theme")
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
        .padding(.vertical, 4)
        .sensoryFeedback(.selection, trigger: theme)
    }
}

/// Home in miniature, from the app's own colours, Baobao and icons, so a change to those shows here too.
private struct MiniHome: View {
    enum Frame {
        case phone, padTall, padWide
        /// The size it is laid out at, then shrunk by `scale`: an iPad has more on it.
        var size: CGSize {
            switch self {
            case .phone: CGSize(width: 90, height: 180)
            case .padTall: CGSize(width: 152, height: 218)
            case .padWide: CGSize(width: 250, height: 174)
            }
        }
        var scale: CGFloat { self == .phone ? 1 : self == .padTall ? 0.69 : 0.8 }
        var shown: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }
    }
    let frame: Frame

    var body: some View {
        Group {
            if frame == .phone {
                VStack(spacing: 6) {
                    home
                    Spacer(minLength: 0)
                    HStack(spacing: 0) {
                        ForEach(AppTab.allCases, id: \.self) { IconView(icon: $0.drawing, size: 11).frame(maxWidth: .infinity) }
                    }
                    .padding(.vertical, 4)
                    .background { Capsule().fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 1) }
                }
                .padding(.horizontal, 7).padding(.top, 12).padding(.bottom, 7)
            } else {
                HStack(spacing: 0) {
                    sidebar
                    VStack(spacing: 6) {
                        home
                        if frame == .padTall {
                            ForEach([Palette.grass, Palette.sky, Palette.tangerine], id: \.self) { color in
                                card {
                                    HStack(spacing: 5) {
                                        RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Color(hex: color)).frame(width: 12, height: 12)
                                        line(26, Ink.label)
                                        Spacer(minLength: 0)
                                    }
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                        .padding(.horizontal, frame == .padWide ? 14 : 6).padding(.top, 10)
                }
            }
        }
        .frame(width: frame.size.width, height: frame.size.height, alignment: .top)
        .background(Ink.paper)
        // A picture: it doesn't grow with the text size.
        .dynamicTypeSize(.large)
        .scaleEffect(frame.scale)
        .frame(width: frame.shown.width, height: frame.shown.height)
    }

    private var sidebar: some View {
        let panel = RoundedRectangle(cornerRadius: 9, style: .continuous)
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 3) { MascotMark().frame(width: 12, height: 12); line(22, Ink.label) }
            card { Capsule().fill(Ink.fill).overlay(alignment: .leading) { Capsule().fill(Palette.streak).frame(width: 18) }.frame(height: 4) }
                .padding(.vertical, 4)
            ForEach(AppTab.allCases, id: \.self) { row($0.drawing, on: $0 == .home) }
            Color.clear.frame(height: 4)
            ForEach([Icon.practice, .radicals, .bookmark, .chart, .trophy, .gear], id: \.self) { row($0) }
            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(width: 54)
        .background { panel.fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 1) }
        .padding(4)
    }

    private func row(_ icon: Icon, on: Bool = false) -> some View {
        HStack(spacing: 4) { IconView(icon: icon, size: 8); line(20, Ink.secondary, 2.5) }
            .padding(.horizontal, 2).frame(maxWidth: .infinity, minHeight: 10, alignment: .leading)
            .background { if on { Capsule().fill(Ink.fill) } }
    }

    @ViewBuilder private var home: some View {
        HStack(spacing: 4) {
            MascotMark().frame(width: 24, height: 24)
            card { VStack(alignment: .leading, spacing: 3) { line(20, Ink.tertiary); line(34, Ink.label, 4) }.frame(maxWidth: .infinity, alignment: .leading) }
        }
        card {
            HStack(spacing: 5) {
                Text("学").font(.han(15)).foregroundStyle(Ink.label)
                VStack(alignment: .leading, spacing: 3) { line(14, Palette.accentInk); line(22, Ink.tertiary) }
                Spacer(minLength: 0)
                RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color(hex: Palette.accent)).frame(width: 12, height: 12)
            }
        }
        card {
            VStack(alignment: .leading, spacing: 5) {
                line(44, Ink.label, 4)
                line(30, Ink.tertiary)
                HStack(spacing: 6) {
                    Capsule().fill(Ink.fill).overlay(alignment: .leading) { Capsule().fill(Color(hex: Palette.grass)).frame(width: 16) }.frame(height: 4)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Ink.pillBG).frame(width: 28, height: 11)
                }
            }
        }
    }

    private func line(_ width: CGFloat, _ color: Color, _ height: CGFloat = 3) -> some View {
        Capsule().fill(color).frame(width: width, height: height)
    }

    /// The raised card, scaled down.
    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        return content().padding(6)
            .background { shape.fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 1) }
            .background { shape.fill(Ink.cardEdge).offset(y: 1.5) }
    }
}

/// The home screen icon: the picked mascot's, its classic close-up first and then one for each season and festival.
private struct AppIconPicker: View {
    let mascot: Mascot
    @State private var current = UIApplication.shared.alternateIconName

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("App icon", icon: .appIcon)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8, alignment: .top)], spacing: 14) {
                ForEach(SeasonEvent.allCases, id: \.self) { event in
                    // The app's own icon is Baobao's classic; the others are alternates (`Mascot.appIcon`). "icon-…" is a small copy the picker can show.
                    let icon = mascot.appIcon(event.rawValue)
                    let on = current == icon, label = event == .none ? "Classic" : event.name
                    Button { choose(icon) } label: {
                        VStack(spacing: 6) {
                            Image("icon-\(mascot.rawValue)-\(event.rawValue)").resizable().frame(width: 60, height: 60)
                                .clipShape(.rect(cornerRadius: 14, style: .continuous))
                                .padding(4)
                                .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Ink.label, lineWidth: 2.5).opacity(on ? 1 : 0) }
                                .scaleEffect(on ? 1 : 0.92)
                            Text(label).font(.caption.weight(on ? .bold : .regular)).foregroundStyle(on ? Ink.label : Ink.secondary).multilineTextAlignment(.center)
                        }
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel("\(mascot.name) \(label) icon")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: current)
    }

    private func choose(_ name: String?) {
        guard name != current else { return }
        let before = current
        withAnimation(.bouncy(duration: 0.35)) { current = name }
        Task {
            // iOS shows its own "You have changed the icon" alert; on failure the ring goes back.
            do { try await UIApplication.shared.setAlternateIconName(name) }
            catch { withAnimation(.bouncy(duration: 0.35)) { current = before } }
        }
    }
}

/// Minutes after midnight as the user's clock shows them ("8:30 PM" or "20:30").
private func clock(_ minutes: Int) -> String {
    Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now)!.formatted(date: .omitted, time: .shortened)
}

/// The reminder time: "when due", or a time of day dialled on a ruler under a big clock face.
private struct ReminderTimeSheet: View {
    @Binding var time: Int
    /// The ruler's centred quarter hour; kept while "When due" is on so switching back restores it.
    @State private var index: Int

    init(time: Binding<Int>) {
        _time = time
        // Set before the first layout, so the ruler opens centred on it rather than scrolling there.
        _index = State(initialValue: time.wrappedValue >= 0 ? time.wrappedValue / 15 : 20 * 4)
    }

    var body: some View {
        let fixed = time >= 0
        VStack(spacing: 0) {
            Segmented(options: [(false, "When due"), (true, "Set time")], selection: Binding(get: { fixed }, set: { time = $0 ? index * 15 : -1 }),
                      glyphs: [false: "stack", true: "clock"])
            .frame(width: 260)
            .padding(.top, 28)
            Spacer(minLength: 0)
            MovingIcon(.clock, size: 64).padding(.bottom, 8)
            BigValue(title: "Remind me", value: fixed ? clock(time) : "When due",
                     note: fixed ? "Once, on days with words to review." : "Whenever words fall due.")
            Spacer()
            Ruler(index: $index, count: 24 * 4, name: "Reminder time", value: clock(index * 15)) { k in
                let m = k * 15
                return m % 60 == 0 ? .major(clock(m).replacingOccurrences(of: ":00", with: "")) : m % 30 == 0 ? .mid : .minor
            }
            .opacity(fixed ? 1 : 0.25)
            .allowsHitTesting(fixed)
            .animation(.easeOut(duration: 0.2), value: fixed)
            DoneButton()
        }
        .foregroundStyle(Ink.label)
        .presentationBackground(Ink.card)
        .onChange(of: index) { _, i in if time >= 0 { time = i * 15 } }
    }
}

/// A numeric setting picked from a few fixed stops on a slider under its big current value; changes apply as it moves.
private struct ValueSheet<V: Strideable>: View {
    let title: String
    let icon: Icon
    @Binding var selection: V
    let values: [V]
    let text: (V) -> String
    let label: (V) -> String?
    let note: (V) -> String?
    /// − and + either side of the value, for stepping one stop at a time as well as sliding.
    let stepper: Bool
    @State private var index: Int

    init(_ title: String, icon: Icon, selection: Binding<V>, values: [V], text: @escaping (V) -> String,
         note: @escaping (V) -> String? = { _ in nil }, stepper: Bool = false, label: @escaping (V) -> String?) {
        self.title = title; self.icon = icon; _selection = selection; self.values = values; self.text = text; self.label = label; self.note = note
        self.stepper = stepper
        // The nearest stop, since the speed used to be a continuous slider.
        let v = selection.wrappedValue
        _index = State(initialValue: values.indices.min { abs(values[$0].distance(to: v)) < abs(values[$1].distance(to: v)) } ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            MovingIcon(icon, size: 64).padding(.bottom, 8)
            if stepper {
                Text(title).font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                HStack(spacing: 20) {
                    StepButton(name: "Fewer", icon: "minus", enabled: index > 0) { withAnimation(.snappy) { index -= 1 } }
                    Text(text(selection))
                        .font(.display(60, .heavy, relativeTo: .largeTitle)).monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.2), value: index)
                        .frame(minWidth: 96)
                    StepButton(name: "More", icon: "plus", enabled: index < values.count - 1) { withAnimation(.snappy) { index += 1 } }
                }
            } else {
                BigValue(title: title, value: text(selection), note: note(selection))
            }
            Spacer(minLength: 0)
            Stops(index: $index, labels: values.map(label), name: title, value: text(values[index]))
                .padding(.horizontal, 24)
            DoneButton()
        }
        .padding(.top, 20)
        .foregroundStyle(Ink.label)
        .presentationBackground(Ink.card)
        .presentationDetents([.height(450)])
        .onChange(of: index) { _, i in selection = values[i] }
    }
}

private struct BigValue: View {
    let title: String
    let value: String
    let note: String?
    var body: some View {
        Text(title).font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
        Text(value)
            .font(.display(60, .heavy, relativeTo: .largeTitle)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.5)
            .contentTransition(.numericText())
            .animation(.snappy(duration: 0.2), value: value)
            .padding(.horizontal, 24)
        if let note {
            Text(note).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.tertiary).multilineTextAlignment(.center).padding(.horizontal, 32)
        }
    }
}

private struct DoneButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button("Done") { dismiss() }
            .buttonStyle(InkPillStyle(full: true))
            .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 8)
    }
}

/// A discrete slider: a dot per stop, the track filled up to a raised knob, a label under each stop. Tap or drag.
private struct Stops: View {
    @Binding var index: Int
    let labels: [String?]
    let name: String
    let value: String
    @GestureState private var held = false

    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = 22, w = geo.size.width - 2 * inset, last = max(labels.count - 1, 1)
            let x = { (i: Int) in inset + w * CGFloat(i) / CGFloat(last) }
            let color = Color(hex: Palette.accent), filled = x(index) - inset + 24
            ZStack {
                Capsule().fill(Ink.fill).frame(width: w + 24, height: 24).position(x: inset + w / 2, y: 24)
                // The glossy streak of the app's progress bars.
                Capsule().fill(color)
                    .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.35)).frame(height: 5).padding(.horizontal, 12).padding(.top, 4) }
                    .frame(width: filled, height: 24).position(x: (inset + x(index)) / 2, y: 24)
                ForEach(labels.indices, id: \.self) { i in
                    Circle().fill(i <= index ? .white.opacity(0.9) : Ink.tertiary.opacity(0.6)).frame(width: 8, height: 8).position(x: x(i), y: 24)
                    if let l = labels[i] {
                        Text(l).font(.ui(.footnote, i == index ? .black : .bold))
                            .foregroundStyle(i == index ? Ink.label : Ink.tertiary).fixedSize()
                            .position(x: x(i), y: 68)
                    }
                }
                // A round key like the app's buttons: a face over its darker edge, sinking onto it while held.
                Circle().fill(Palette.edge(Palette.accent))
                    .overlay {
                        Circle().fill(color).overlay { Circle().fill(.white).frame(width: 18, height: 18) }
                            .offset(y: held ? -1 : -4)
                    }
                    .frame(width: 44, height: 44)
                    // Moved as one piece: letting go restarts the face's own move without the bounce, baring the edge beneath it.
                    .geometryGroup()
                    .position(x: x(index), y: 26)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).updating($held) { _, h, _ in h = true }.onChanged { g in
                index = min(max(Int(((g.location.x - inset) / w * CGFloat(last)).rounded()), 0), labels.count - 1)
            })
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: index)
            .animation(.snappy(duration: 0.12), value: held)
        }
        .frame(height: 82)
        .sensoryFeedback(.selection, trigger: index)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { dir in
            index = min(max(index + (dir == .increment ? 1 : -1), 0), labels.count - 1)
        }
    }
}

/// How tall a ruler tick is; major ticks carry a label.
private enum Tick {
    case minor, mid, major(String)
    var label: String? { switch self { case .major(let s): s; default: nil } }
    var height: CGFloat { switch self { case .minor: 12; case .mid: 20; case .major: 30 } }
}

/// Evenly spaced ticks scrolled under a fixed needle.
/// The scroll offset is the value: tick k sits under the needle when the offset is k × spacing, whatever the width.
private struct Ruler: View {
    @Binding var index: Int
    let count: Int
    let name: String
    let value: String
    let tick: (Int) -> Tick
    @State private var position: ScrollPosition
    private static let spacing: CGFloat = 16

    init(index: Binding<Int>, count: Int, name: String, value: String, tick: @escaping (Int) -> Tick) {
        _index = index; self.count = count; self.name = name; self.value = value; self.tick = tick
        _position = State(initialValue: ScrollPosition(x: CGFloat(index.wrappedValue) * Self.spacing))
    }

    var body: some View {
        GeometryReader { geo in
            let pad = (geo.size.width - Self.spacing) / 2
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    Color.clear.frame(width: pad)
                    ForEach(0..<count, id: \.self) { k in
                        let t = tick(k)
                        VStack(spacing: 8) {
                            Text(t.label ?? "").font(.ui(.footnote, .heavy)).foregroundStyle(Ink.secondary).fixedSize()
                            Capsule().fill(t.label != nil ? Color(hex: Palette.accent) : Ink.cardEdge)
                                .frame(width: 5, height: t.height)
                        }
                        .frame(width: Self.spacing, height: 68, alignment: .bottom)
                    }
                    Color.clear.frame(width: pad)
                }
            }
            .scrollPosition($position)
            .scrollTargetBehavior(Snap(step: Self.spacing))
            .onScrollGeometryChange(for: Int.self, of: { Int(($0.contentOffset.x / Self.spacing).rounded()) }) { _, k in
                index = min(max(k, 0), count - 1)
            }
            .overlay(alignment: .bottom) { Capsule().fill(Palette.streak).overlay { Capsule().strokeBorder(Ink.card, lineWidth: 2) }.frame(width: 12, height: 36) }
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.25),
                                         .init(color: .black, location: 0.75), .init(color: .clear, location: 1)],
                                 startPoint: .leading, endPoint: .trailing))
        }
        .frame(height: 68)
        .sensoryFeedback(.selection, trigger: index)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { dir in
            let k = min(max(index + (dir == .increment ? 1 : -1), 0), count - 1)
            position.scrollTo(x: CGFloat(k) * Self.spacing)
        }
    }

    /// Lands every fling on a tick.
    private struct Snap: ScrollTargetBehavior {
        let step: CGFloat
        func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
            target.rect.origin.x = (target.rect.origin.x / step).rounded() * step
        }
    }
}

/// A raised − or + beside a value; the whole key takes the tap, not just the thin glyph.
private struct StepButton: View {
    let name: String
    let icon: String
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Glyph(icon, size: 24)
                .foregroundStyle(Palette.accentInk)
                .frame(width: 56, height: 56)
                .contentShape(.rect)
        }
        .accessibilityLabel(name)
        .buttonStyle(SoftStyle(radius: 18))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }
}
