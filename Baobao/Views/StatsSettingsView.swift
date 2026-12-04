import CoreImage.CIFilterBuiltins
import SwiftUI
import SwiftData
import Charts
import UserNotifications

struct StatsView: View {
    @AppStorage(Settings.version) private var versionRaw = HSKVersion.v3.rawValue
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @Query private var days: [StudyDay]
    @Query private var cards: [Card]
    @State private var range = 30

    var body: some View {
        let version = HSKVersion(rawValue: versionRaw) ?? .v3
        let mine = cards.filter { $0.wordId.hasPrefix(version.prefix) }
        let learned = Set(mine.map(\.wordId))
        let books = Catalog.books(version)
        let cal = Calendar.current
        let byKey = Dictionary(days.map { ($0.key, $0.seconds) }, uniquingKeysWith: +)
        let noon = Date.now.studyNoon
        let minutesOn = { (offset: Int) in (byKey[cal.date(byAdding: .day, value: -offset, to: noon)!.dayKey] ?? 0) / 60 }
        let series = (0..<range).reversed().map { i in (cal.startOfDay(for: cal.date(byAdding: .day, value: -i, to: noon)!), minutesOn(i)) }
        let total = days.reduce(0) { $0 + $1.seconds } / 60
        let thisWeek = (0..<7).reduce(0) { $0 + minutesOn($1) }, lastWeek = (7..<14).reduce(0) { $0 + minutesOn($1) }
        let lessons = books.flatMap(\.lessons)
        let lessonsDone = lessons.filter { $0.words.allSatisfy { learned.contains($0.id) } }.count
        let today = Progress.minutes(days)
        let forecast = (0..<7).map { i -> (Date, Int) in
            let day = cal.date(byAdding: .day, value: i, to: noon)!
            let end = day.dayEnd, start = end.addingTimeInterval(-86_400)
            return (cal.startOfDay(for: day), mine.filter { (i == 0 || $0.due >= start) && $0.due < end }.count)
        }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "Your progress", title: "Stats")

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    tile("Lessons", "\(lessonsDone)", "/\(lessons.count)", Double(lessonsDone) / Double(max(1, lessons.count))) { Glyph("lessons", size: 26) }
                    tile("Today", "\(today)", "/\(goal) min", Double(today) / Double(goal)) { Glyph("today", size: 26) }
                    tile("Streak", "\(Progress.streak(days))", " days", nil) { StreakFlame(lit: today > 0, size: 26) }
                    tile("Words", "\(mine.count)", " learned", nil) { Glyph("words", size: 26) }
                }

                WordCloud(count: mine.count, words: mine.compactMap { c in Catalog.wordIndex[c.wordId].map { ($0.word, c.lastReview == nil ? 0 : c.stability) } })

                VStack(alignment: .leading, spacing: 12) {
                    Text("Total study time").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Text("\(Text(total >= 60 ? (Double(total) / 60).formatted(.number.precision(.fractionLength(1))) : "\(total)").font(.display(40, .black)))\(Text(total >= 60 ? " hours" : " min").font(.display(20, .bold)))")
                    Label("\(thisWeek - lastWeek >= 0 ? "+" : "")\(thisWeek - lastWeek) min vs last week", systemImage: thisWeek >= lastWeek ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(thisWeek >= lastWeek ? Palette.good : Palette.tone(1))
                    Text("Minutes studied each day. The dashed orange line is your daily goal.")
                        .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)

                    Segmented(options: [(7, "7 days"), (30, "30 days"), (90, "90 days")], selection: $range).padding(.top, 4)
                    StudyChart(series: series, goal: goal)
                        .animation(.smooth, value: range)
                }
                .padding(20)
                .glassCard(radius: 32)

                ForgettingCurve(cards: mine)
                MemoryStrength(cards: mine)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Coming up").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Text("Cards due for review each day this week.")
                        .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)

                    Chart(forecast, id: \.0) { d, n in
                        BarMark(x: .value("Day", d, unit: .day), y: .value("Cards", n), width: .ratio(0.55))
                            .foregroundStyle(Palette.chart).clipShape(Capsule())
                            .annotation(position: .top) { if n > 0 { Text("\(n)").font(.caption2.weight(.bold)).foregroundStyle(Ink.secondary) } }
                    }
                    .chartYAxis(.hidden)
                    .chartXAxis { AxisMarks(values: .stride(by: .day)) { AxisValueLabel(format: .dateTime.weekday(.narrow)) } }
                    .frame(height: 120)
                }
                .padding(20)
                .glassCard(radius: 32)

                LevelChart(books: books, learned: learned)
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func tile(_ title: String, _ value: String, _ unit: String, _ bar: Double?, @ViewBuilder icon: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                Spacer()
                icon().frame(width: 42, height: 42).background(Ink.fill, in: .circle)
            }
            Text("\(Text(value).font(.display(28, .black)))\(Text(unit).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary))").monospacedDigit()
            if let bar { ProgressBar(value: bar, height: 5) } else { Spacer(minLength: 5) }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: 26)
        .accessibilityElement(children: .combine)
    }
}

/// Minutes per day with the goal line. Holds its own scrub selection, so dragging along it redraws only the chart.
private struct StudyChart: View {
    let series: [(Date, Int)]
    let goal: Int
    @State private var picked: Date?

    var body: some View {
        let cal = Calendar.current
        Chart {
            ForEach(series, id: \.0) { d, m in
                BarMark(x: .value("Day", d, unit: .day), y: .value("Minutes", m), width: .ratio(0.5))
                    .foregroundStyle(Palette.chart.opacity(picked == nil || cal.isDate(d, inSameDayAs: picked!) ? 1 : 0.3))
                    .clipShape(Capsule())
            }
            RuleMark(y: .value("Goal", goal)).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Palette.streak)
            if let picked, let hit = series.first(where: { cal.isDate($0.0, inSameDayAs: picked) }) {
                RuleMark(x: .value("Day", hit.0, unit: .day)).foregroundStyle(.clear)
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        Text("\(hit.1) min · \(hit.0.formatted(.dateTime.month(.abbreviated).day()))").font(.caption.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 5).foregroundStyle(Ink.pillFG).background(Ink.pillBG, in: .capsule)
                    }
            }
        }
        .chartXSelection(value: $picked)
        .chartYAxis(.hidden)
        .frame(height: 170)
    }
}

/// Words learned per HSK level, as a share of the level, one bar each.
private struct LevelChart: View {
    let books: [Book]
    let learned: Set<String>

    var body: some View {
        let rows = books.map { b in
            let words = b.lessons.flatMap(\.words)
            return (level: "HSK \(b.level)", done: words.filter { learned.contains($0.id) }.count, total: max(1, words.count))
        }
        VStack(alignment: .leading, spacing: 10) {
            Text("Progress by level").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
            Text("Words learned out of each HSK level.")
                .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
            Chart(rows, id: \.level) { r in
                BarMark(xStart: .value("Start", 0), xEnd: .value("All", 1), y: .value("Level", r.level), height: .fixed(14))
                    .foregroundStyle(Ink.fill).clipShape(Capsule())
                // A sliver for a level just started, so it never looks empty once a word is in.
                BarMark(xStart: .value("Start", 0), xEnd: .value("Done", r.done == 0 ? 0 : max(0.03, Double(r.done) / Double(r.total))),
                        y: .value("Level", r.level), height: .fixed(14))
                    .foregroundStyle(Palette.chart).clipShape(Capsule())
            }
            .chartXScale(domain: 0...1)
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading) { v in
                    AxisValueLabel { Text(v.as(String.self) ?? "").font(.footnote.weight(.bold)).foregroundStyle(Ink.label) }
                }
                AxisMarks(position: .trailing, values: rows.map(\.level)) { v in
                    let r = rows.first { $0.level == v.as(String.self) }
                    AxisValueLabel { Text(r.map { "\($0.done)/\($0.total)" } ?? "").font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.secondary) }
                }
            }
            .frame(height: CGFloat(rows.count) * 36)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Progress by level")
            .accessibilityValue(rows.map { "\($0.level): \($0.done) of \($0.total) words" }.joined(separator: ", "))
        }
        .padding(20)
        .glassCard(radius: 32)
    }
}

/// Memory over time: the average recall of the reviewed words over the past 30 days, rebuilt from the review log,
/// running into the next 30 days if no more reviews happen; against the target retention. Hidden until a word has been reviewed.
private struct ForgettingCurve: View {
    let cards: [Card]
    @Query(sort: \ReviewLog.date) private var logs: [ReviewLog]

    private struct Point { let day: Int; let recall: Double; let past: Bool }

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
    /// shortcut: replays every review on each redraw; cache it if the log grows to tens of thousands.
    private static func past(_ logs: [ReviewLog], words: Set<String>, now: Date) -> [Point] {
        let reviews = logs.filter { words.contains($0.wordId) }.map { (date: $0.date, wordId: $0.wordId, rating: $0.rating) }
        let days = Array(-30 ... -1)
        let recalls = FSRS.recallHistory(reviews, at: days.map { now.addingTimeInterval(Double($0) * 86_400) })
        return zip(days, recalls).compactMap { d, r in r.map { Point(day: d, recall: $0, past: true) } }
    }

    private static func pct(_ x: Double) -> String { x.formatted(.percent.precision(.fractionLength(0))) }

    var body: some View {
        let now = Date.now
        let ahead = Self.future(cards, now: now)
        if let first = ahead.first, let last = ahead.last {
            let behind = Self.past(logs, words: Set(cards.map(\.wordId)), now: now)
            // The past line runs into today's point, so the two halves meet.
            let history = behind.isEmpty ? [] : behind + [Point(day: 0, recall: first.recall, past: true)]
            let target = FSRS.retention
            let low = min((history + ahead).map(\.recall).min() ?? target, target) - 0.05
            VStack(alignment: .leading, spacing: 10) {
                Text("Memory").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                Text(Self.pct(first.recall)).font(.display(40, .black)).monospacedDigit()
                Text("If you stopped reviewing, you'd remember \(Self.pct(last.recall)) in 30 days.")
                    .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
                chart(history: history, ahead: ahead, target: target, low: low)
                    .accessibilityLabel("Memory over time")
                    .accessibilityValue(
                        (behind.first.map { "\(Self.pct($0.recall)) \(-$0.day) days ago, " } ?? "")
                        + "\(Self.pct(first.recall)) now, \(Self.pct(last.recall)) in 30 days without review")
            }
            .padding(20)
            .glassCard(radius: 32)
        }
    }

    private func chart(history: [Point], ahead: [Point], target: Double, low: Double) -> some View {
        let line: Color = Palette.chart
        let fill = LinearGradient(colors: [line.opacity(0.25), line.opacity(0)], startPoint: .top, endPoint: .bottom)
        return Chart {
            ForEach(history, id: \.day) { (p: Point) in
                AreaMark(x: .value("Day", p.day), yStart: .value("Floor", low), yEnd: .value("Recall", p.recall))
                    .foregroundStyle(fill)
                    .interpolationMethod(.monotone)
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
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                .foregroundStyle(Palette.streak)
                .accessibilityLabel("Target \(Self.pct(target))")
        }
        .chartYScale(domain: low...1)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                // The target gets its own orange label below; skip an automatic one that would sit on top of it.
                if abs((v.as(Double.self) ?? 0) - target) > 0.04 {
                    AxisValueLabel(format: FloatingPointFormatStyle<Double>.Percent().precision(.fractionLength(0)))
                }
            }
            AxisMarks(position: .trailing, values: [target]) { _ in
                AxisValueLabel { Text(Self.pct(target)).fontWeight(.bold).foregroundStyle(Palette.streak) }
            }
        }
        .chartXScale(domain: -30...30)
        .chartXAxis {
            AxisMarks(values: [-30, -15, 0, 15, 30]) { v in
                let d = v.as(Int.self) ?? 0
                // Edge labels anchored inward, or the chart drops them for overflowing.
                AxisValueLabel(anchor: d == -30 ? .topLeading : d == 30 ? .topTrailing : .top) {
                    Text(d == 0 ? "Now" : d < 0 ? "−\(-d)d" : "+\(d)d")
                }
            }
        }
        .frame(height: 160)
    }
}

/// Studied words grouped by FSRS stability (days until recall drops to 90%), fragile on the left, lasting on the right.
/// Tapping a bar shows its count in the headline. Hidden until a word has been reviewed.
private struct MemoryStrength: View {
    let cards: [Card]
    @State private var picked: Int?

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
            let tint: Color = Palette.chart
            let big = picked.map { counts[$0] } ?? stabilities.filter { $0 >= 7 }.count
            VStack(alignment: .leading, spacing: 10) {
                Text("Memory strength").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                Text("\(Text("\(big)").font(.display(40, .black)))\(Text(big == 1 ? " word" : " words").font(.display(20, .bold)))")
                    .monospacedDigit().contentTransition(.numericText())
                Text(picked.map { "last \(Self.buckets[$0].name) before dropping below 90%." } ?? "will stay above 90% for a week or more.")
                    .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(Self.buckets.indices, id: \.self) { i in
                        let on = picked == nil || picked == i
                        Button {
                            withAnimation(.snappy) { picked = picked == i ? nil : i }
                        } label: {
                            VStack(spacing: 6) {
                                Spacer(minLength: 0)
                                Text("\(counts[i])").font(.caption2.weight(.bold)).foregroundStyle(Ink.secondary)
                                Capsule()
                                    .fill(counts[i] == 0 ? AnyShapeStyle(Ink.fill) : AnyShapeStyle(tint.opacity(0.3 + 0.175 * Double(i))))
                                    .frame(height: counts[i] == 0 ? 6 : max(12, 110 * CGFloat(counts[i]) / CGFloat(top)))
                                    .opacity(on ? 1 : 0.3)
                                Text(Self.buckets[i].short).font(.caption2.weight(picked == i ? .bold : .medium))
                                    .foregroundStyle(picked == i ? Ink.label : Ink.tertiary)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(Self.buckets[i].name): \(counts[i]) words")
                    }
                }
                .frame(height: 170)
                HStack {
                    Text("Fragile")
                    Spacer()
                    Text("Lasting")
                }
                .font(.caption2).foregroundStyle(Ink.tertiary)
                let unreviewed = cards.count - stabilities.count
                if unreviewed > 0 {
                    Text("\(unreviewed) more \(unreviewed == 1 ? "word joins" : "words join") after a first review.")
                        .font(.caption).foregroundStyle(Ink.tertiary).padding(.top, 2)
                }
            }
            .padding(20)
            .glassCard(radius: 32)
        }
    }
}

/// Native grouped settings, one section per topic, as in the system Settings app.
struct SettingsView: View {
    @AppStorage(Settings.version) private var version = HSKVersion.v3.rawValue
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @AppStorage(Settings.speechRate) private var rate = Settings.defaultRate
    @AppStorage(Settings.theme) private var theme = "system"
    @AppStorage(Settings.retention) private var retention = Settings.defaultRetention
    @AppStorage(Settings.maxInterval) private var maxInterval = Settings.defaultMaxInterval
    @AppStorage(Settings.learnAhead) private var learnAhead = Settings.defaultLearnAhead
    @AppStorage(Settings.newPerDay) private var newPerDay = Settings.defaultNewPerDay
    @AppStorage(Settings.reminders) private var reminders = true
    @AppStorage(Settings.reminderTime) private var reminderTime = -1
    @AppStorage(Settings.soundEffects) private var soundEffects = true
    /// Notifications turned off for Baobao in the iOS Settings app, where only the user can turn them back on.
    @State private var notificationsDenied = false
    @State private var pickingTime = false
    @State private var dial: Dial?
    @Environment(\.scenePhase) private var phase
    @Environment(\.modelContext) private var context
    @State private var exportFile: BackupFile?
    @State private var importing = false
    @State private var message: String?

    private func checkNotifications() async {
        notificationsDenied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    var body: some View {
        let defaults = retention == Settings.defaultRetention && maxInterval == Settings.defaultMaxInterval && learnAhead == Settings.defaultLearnAhead
            && newPerDay == Settings.defaultNewPerDay
        Form {
            Section {
                dialRow("Daily goal", "target", "\(goal) min", .goal)
                Picker(selection: $version) {
                    ForEach(HSKVersion.allCases) { Text("\($0.label) · \($0.levels)").tag($0.rawValue) }
                } label: { Label("Course", systemImage: "books.vertical") }
            } footer: { Text("Progress is saved per version.") }

            Section {
                Toggle(isOn: $reminders) { Label("Review reminders", systemImage: "bell.badge") }
                    .onChange(of: reminders) { _, on in if on { Task { await Reminders.requestPermission(); await checkNotifications() } } }
                if reminders {
                    Button { pickingTime = true } label: {
                        LabeledContent { Text(reminderTime < 0 ? "When due" : clock(reminderTime)) } label: { Label("Remind at", systemImage: "clock") }
                            .contentShape(.rect)
                    }
                    .tint(Ink.label)
                }
                if reminders && notificationsDenied {
                    Button("Allow Notifications in Settings", systemImage: "gear") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            } footer: {
                Text(reminders && notificationsDenied ? "Notifications are off for Baobao in iOS Settings, so no reminders arrive."
                     : reminderTime < 0 ? "A notification when words are due for review."
                     : "One notification at \(clock(reminderTime)) on days with words to review.")
            }
            .task(id: phase) { await checkNotifications() }

            Section {
                dialRow("Desired retention", "brain.head.profile", Self.percent(retention), .retention)
                dialRow("New words a day", "square.stack.3d.up", "\(newPerDay)", .newPerDay)
                dialRow("Maximum interval", "calendar", Self.years(maxInterval), .maxInterval)
                dialRow("Learn ahead", "forward", Self.minutes(learnAhead), .learnAhead)
                Button("Restore Defaults", systemImage: "arrow.counterclockwise") {
                    retention = Settings.defaultRetention; maxInterval = Settings.defaultMaxInterval; learnAhead = Settings.defaultLearnAhead
                    newPerDay = Settings.defaultNewPerDay
                }
                .disabled(defaults)
            } header: { Text("Spaced repetition · FSRS-6") } footer: {
                Text(retentionNote + " Changes apply to future answers; cards already scheduled keep their dates.")
            }

            Section {
                dialRow("Speed", "speedometer", Self.speed(rate), .speed)
                Button("Test Voice", systemImage: "speaker.wave.2.fill") { Speech.shared.say("你好，欢迎学习中文。") }
            } header: { Text("Speech") } footer: {
                Text("Uses the Chinese voice on this iPhone. Better voices can be downloaded in Settings › Accessibility › Spoken Content.")
            }

            Section {
                Toggle(isOn: $soundEffects) { Label("Sound effects", systemImage: "speaker.wave.2") }
            } footer: {
                Text("Short sounds when you learn words, answer a card, finish a lesson or reach your daily goal. The voice that reads words aloud stays on.")
            }

            Section("Appearance") {
                Picker(selection: $theme) {
                    Text("System").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark")
                } label: { Label("Theme", systemImage: "circle.lefthalf.filled") }
                AppIconPicker()
            }

            SyncSection()

            Section {
                Button("Export Backup", systemImage: "square.and.arrow.up") {
                    do { exportFile = BackupFile(data: try Backup.export(context)) } catch { message = error.localizedDescription }
                }
                Button("Restore from Backup", systemImage: "square.and.arrow.down") { importing = true }
                Button(role: .destructive) {
                    confirmDestructive("Erase all progress?", message: "Learned words, review history and study time are deleted. This cannot be undone. Export a backup first to keep a copy. Sync is turned off; your other devices keep their progress.", action: "Erase All Progress") {
                        do { try Backup.erase(context); message = "All progress erased." } catch { message = error.localizedDescription }
                    }
                } label: {
                    Label { Text("Erase All Progress") } icon: { Image(systemName: "trash").foregroundStyle(.red) }
                }
                .foregroundStyle(.red)
            } header: { Text("Data") } footer: {
                Text("A JSON file in the same format as the web app, so you can move progress between them. Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0").")
            }

        }
        .tint(Ink.label)
        .toggleStyle(SwitchToggleStyle(tint: Palette.switchOn))
        .contentMargins(.bottom, 90, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Ink.paper)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $dial) { dialSheet($0) }
        .sheet(isPresented: $pickingTime) { ReminderTimeSheet(time: $reminderTime).presentationDetents([.height(420)]) }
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
                confirmDestructive("Replace all progress?", message: "The backup has \(b.wordCount) words and \(b.reviews.count) reviews. Your current progress on this iPhone will be replaced.", action: "Replace with Backup") {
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
    private func dialRow(_ title: String, _ icon: String, _ value: String, _ d: Dial) -> some View {
        Button { dial = d } label: {
            LabeledContent { Text(value) } label: { Label(title, systemImage: icon) }.contentShape(.rect)
        }
    }

    @ViewBuilder private func dialSheet(_ d: Dial) -> some View {
        switch d {
        case .goal:
            ValueSheet("Daily goal", selection: $goal, values: [5, 10, 15, 20, 30, 45, 60], text: { "\($0) min" }) { "\($0)" }
        case .retention:
            ValueSheet("Desired retention", selection: $retention, values: [0.8, 0.85, 0.9, 0.95, 0.99], text: Self.percent,
                       note: { _ in retentionNote }) { Self.percent($0) }
        case .newPerDay:
            ValueSheet("New words a day", selection: $newPerDay, values: [5, 10, 15, 20, 30], text: { "\($0)" }, stepper: true) { "\($0)" }
        case .maxInterval:
            ValueSheet("Maximum interval", selection: $maxInterval, values: [365, 1095, 1825, 2920, 3650], text: Self.years) { "\($0 / 365)y" }
        case .learnAhead:
            ValueSheet("Learn ahead", selection: $learnAhead, values: [0, 10, 20, 30, 60], text: Self.minutes) { $0 == 0 ? "Off" : "\($0)m" }
        case .speed:
            // AVSpeech's normal pace is a rate of 0.5, so 0.2…0.6 reads as 0.4×…1.2×; every other stop is labelled.
            ValueSheet("Speed", selection: $rate, values: (4...12).map { Double($0) / 20 }, text: Self.speed) {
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
                    Label("Sync", systemImage: "icloud")
                }
                Button { Task { await Sync.run() } } label: {
                    LabeledContent {
                        if status.syncing { ProgressView() }
                        else if let last = status.lastSync { Text(last, format: .relative(presentation: .named)) }
                    } label: {
                        Label { Text("Sync Now") } icon: {
                            Image(systemName: "arrow.triangle.2.circlepath").symbolEffect(.rotate, isActive: status.syncing)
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
                            Image(systemName: copied ? "checkmark" : "doc.on.doc").contentTransition(.symbolEffect(.replace))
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
                    Button("Show Key and QR Code", systemImage: "qrcode") { showQR = true }
                        .sheet(isPresented: $showQR) { PairingCode(link: "\(web.absoluteString)#sync=\(key)", key: key) }
                }
            } else {
                if let previous = status.previous {
                    Button { Sync.setKey(previous) } label: {
                        LabeledContent {
                            Text(previous.split(separator: "-").prefix(2).joined(separator: "-") + "…").font(.body.monospaced())
                        } label: {
                            Label("Reconnect", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .contentShape(.rect)
                    }
                }
                Button("Use a Key from Another Device", systemImage: "key") { typed = ""; entering = true }
                Button("Create a New Key", systemImage: "plus") { Sync.setKey(Sync.newKey()) }
            }
        } header: { Text("Sync") } footer: {
            if let error = status.error { Text(error).foregroundStyle(.red) }
            else if status.key != nil { Text("Enter this key in the web app (Settings › Sync) or on another iPhone or iPad. Anyone with the key can see and change your progress, so keep it private.") }
            else { Text("Keep progress the same on the web and your other devices. No account: your devices share a private Sync Key. Create a new key only on your first device. If no device syncs for 15 days, the copy on the server is deleted.") }
        }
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
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let image = Self.qr(link) {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit().frame(maxWidth: 260)
                        .padding(16).background(.white, in: .rect(cornerRadius: 20, style: .continuous))
                }
                Text(key).font(.callout.monospaced().weight(.medium)).textSelection(.enabled).multilineTextAlignment(.center)
                Text("Scan with the camera on the device that has the web app open, or type the key there.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(24)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Close", systemImage: "xmark") { dismiss() } } }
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

/// The home screen icon: Classic Baobao, or one of nine others.
private struct AppIconPicker: View {
    /// `name` is the alternate icon's asset (nil for the main one); `art` a small copy the picker can show.
    private static let icons: [(name: String?, art: String, label: String)] = [
        (nil, "icon-classic", "Classic"), ("AppIcon-Cool", "icon-cool", "Cool"), ("AppIcon-Steamer", "icon-steamer", "Steamer"),
        ("AppIcon-Steamer2", "icon-steamer2", "Dim Sum"), ("AppIcon-Brush", "icon-brush", "Brush"), ("AppIcon-Book", "icon-book", "Book"),
        ("AppIcon-Lantern", "icon-lantern", "Lantern"), ("AppIcon-Tea", "icon-tea", "Tea"), ("AppIcon-Fan", "icon-fan", "Fan"),
        ("AppIcon-Hello", "icon-hello", "Hello"),
    ]
    @State private var current = UIApplication.shared.alternateIconName

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("App icon", systemImage: "app.badge")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(Self.icons, id: \.art) { icon in
                        let on = current == icon.name
                        Button { choose(icon.name) } label: {
                            VStack(spacing: 6) {
                                Image(icon.art).resizable().frame(width: 60, height: 60)
                                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                                    .padding(4)
                                    .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Ink.label, lineWidth: 2.5).opacity(on ? 1 : 0) }
                                    .scaleEffect(on ? 1 : 0.92)
                                Text(icon.label).font(.caption.weight(on ? .bold : .regular)).foregroundStyle(on ? Ink.label : Ink.secondary)
                            }
                        }
                        .buttonStyle(.press)
                        .accessibilityLabel("\(icon.label) icon")
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()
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
    @Environment(\.dismiss) private var dismiss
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
            Picker("Reminder", selection: Binding(get: { fixed }, set: { time = $0 ? index * 15 : -1 })) {
                Text("When due").tag(false)
                Text("Set time").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            .padding(.top, 28)
            Spacer()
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
    @Binding var selection: V
    let values: [V]
    let text: (V) -> String
    let label: (V) -> String?
    let note: (V) -> String?
    /// − and + either side of the value, for stepping one stop at a time as well as sliding.
    let stepper: Bool
    @State private var index: Int

    init(_ title: String, selection: Binding<V>, values: [V], text: @escaping (V) -> String,
         note: @escaping (V) -> String? = { _ in nil }, stepper: Bool = false, label: @escaping (V) -> String?) {
        self.title = title; _selection = selection; self.values = values; self.text = text; self.label = label; self.note = note
        self.stepper = stepper
        // The nearest stop, since the speed used to be a continuous slider.
        let v = selection.wrappedValue
        _index = State(initialValue: values.indices.min { abs(values[$0].distance(to: v)) < abs(values[$1].distance(to: v)) } ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            if stepper {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Ink.secondary)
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
            Spacer()
            Stops(index: $index, labels: values.map(label), name: title, value: text(values[index]))
                .padding(.horizontal, 24)
            DoneButton()
        }
        .padding(.top, 20)
        .foregroundStyle(Ink.label)
        .presentationBackground(Ink.card)
        .presentationDetents([.height(380)])
        .onChange(of: index) { _, i in selection = values[i] }
    }
}

private struct BigValue: View {
    let title: String
    let value: String
    let note: String?
    var body: some View {
        Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Ink.secondary)
        Text(value)
            .font(.display(60, .heavy, relativeTo: .largeTitle)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.5)
            .contentTransition(.numericText())
            .animation(.snappy(duration: 0.2), value: value)
            .padding(.horizontal, 24)
        if let note {
            Text(note).font(.footnote).foregroundStyle(Ink.tertiary).multilineTextAlignment(.center).padding(.horizontal, 32)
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

/// A discrete slider: a dot per stop, the track filled up to a ringed knob, a label under each stop. Tap or drag.
private struct Stops: View {
    @Binding var index: Int
    let labels: [String?]
    let name: String
    let value: String

    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = 20, w = geo.size.width - 2 * inset, last = max(labels.count - 1, 1)
            let x = { (i: Int) in inset + w * CGFloat(i) / CGFloat(last) }
            ZStack {
                // A thick track with the stops as small dots inside it, the knob sitting over the selected stop.
                Capsule().fill(Ink.fill).frame(width: w + 24, height: 24).position(x: inset + w / 2, y: 22)
                Capsule().fill(Ink.label).frame(width: x(index) - inset + 24, height: 24).position(x: (inset + x(index)) / 2, y: 22)
                ForEach(labels.indices, id: \.self) { i in
                    Circle().fill(i <= index ? Ink.card.opacity(0.6) : Ink.tertiary.opacity(0.5)).frame(width: 7, height: 7).position(x: x(i), y: 22)
                    if let l = labels[i] {
                        Text(l).font(.caption.weight(i == index ? .bold : .medium))
                            .foregroundStyle(i == index ? Ink.label : Ink.tertiary).fixedSize()
                            .position(x: x(i), y: 62)
                    }
                }
                Circle().strokeBorder(Ink.label, lineWidth: 5).background(Circle().fill(Ink.card))
                    .frame(width: 40, height: 40).shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                    .position(x: x(index), y: 22)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                index = min(max(Int(((g.location.x - inset) / w * CGFloat(last)).rounded()), 0), labels.count - 1)
            })
            .animation(.snappy(duration: 0.2), value: index)
        }
        .frame(height: 76)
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
                            Text(t.label ?? "").font(.caption2.weight(.semibold)).foregroundStyle(Ink.tertiary).fixedSize()
                            Capsule().fill(t.label != nil ? Ink.secondary : Ink.tertiary.opacity(0.6))
                                .frame(width: 2, height: t.height)
                        }
                        .frame(width: Self.spacing, height: 60, alignment: .bottom)
                    }
                    Color.clear.frame(width: pad)
                }
            }
            .scrollPosition($position)
            .scrollTargetBehavior(Snap(step: Self.spacing))
            .onScrollGeometryChange(for: Int.self, of: { Int(($0.contentOffset.x / Self.spacing).rounded()) }) { _, k in
                index = min(max(k, 0), count - 1)
            }
            .overlay(alignment: .bottom) { Capsule().fill(Palette.streak).frame(width: 4, height: 40) }
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.25),
                                         .init(color: .black, location: 0.75), .init(color: .clear, location: 1)],
                                 startPoint: .leading, endPoint: .trailing))
        }
        .frame(height: 60)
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

/// A round − or + beside a value; the whole circle takes the tap, not just the thin glyph.
private struct StepButton: View {
    let name: String
    let icon: String
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.weight(.bold))
                .foregroundStyle(Ink.label)
                .frame(width: 56, height: 56)
                .background(Ink.fill, in: .circle)
                .contentShape(.circle)
        }
        .accessibilityLabel(name)
        .buttonStyle(.press)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }
}
