import SwiftUI
import WidgetKit

@main
struct BaobaoWidgets: WidgetBundle {
    init() { Fonts.register() }
    var body: some Widget {
        ReviewWidget()
        StreakWidget()
        TodayWidget()
        StudyLiveActivity()
    }
}

// MARK: - Timeline

struct Entry: TimelineEntry {
    let date: Date
    /// Nil until the app has run once with widgets around.
    let snap: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, snap: .preview) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now, snap: context.isPreview ? .preview : WidgetSnapshot.load() ?? .preview))
    }

    /// One entry now and one at every moment a number changes (a card coming due, a new day at 4 a.m.); the app reloads on change.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date.now
        let snap = WidgetSnapshot.load()
        let times = [now] + (snap?.changes(after: now) ?? [])
        completion(Timeline(entries: times.map { Entry(date: $0, snap: snap) }, policy: .atEnd))
    }
}

/// When cards come due, with the day once it isn't today: "at 16:26", "tomorrow at 16:26", "Mon at 16:26".
/// A bare time read as already gone once the next cards were due the following afternoon.
func at(_ date: Date, from now: Date) -> String {
    let cal = Calendar.current, time = date.formatted(.dateTime.hour().minute())
    if cal.isDate(date, inSameDayAs: now) { return "at \(time)" }
    if cal.isDate(date, inSameDayAs: cal.date(byAdding: .day, value: 1, to: now)!) { return "tomorrow at \(time)" }
    return "\(date.formatted(.dateTime.weekday())) at \(time)"
}

/// Every home screen widget sits on plain white, or black in dark mode.
private let widgetBackground = Ink.dyn(0xffffff, 0x000000)

// MARK: - Review

struct ReviewWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Review", provider: Provider()) { ReviewView(entry: $0) }
            .configurationDisplayName("Review")
            .description("Words due for review, and when more arrive. The medium size reviews them right here.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct ReviewView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .widgetURL(DeepLink.tab(entry.snap.map { $0.learned == 0 } ?? true ? "lessons" : "review"))
            .containerBackground(for: .widget) { family == .systemSmall || family == .systemMedium ? widgetBackground : Color.clear }
    }

    @ViewBuilder private var content: some View {
        let snap = entry.snap
        let due = snap?.dueCount(at: entry.date) ?? 0
        let next = snap?.nextDue(after: entry.date)
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "rectangle.on.rectangle").font(.system(size: 11, weight: .semibold))
                    Text("\(due)").font(.system(size: 20, weight: .heavy, design: .rounded)).minimumScaleFactor(0.6).widgetAccentable()
                }
            }
            .accessibilityLabel("\(due) words due")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(due == 0 ? "All reviewed" : "\(due) \(due == 1 ? "word" : "words") to review").font(.headline).widgetAccentable()
                if let next { Text("Next \(next.count) \(at(next.at, from: entry.date))").font(.caption) }
                if let snap { Text("Streak \(snap.streak(at: entry.date)) · \(snap.minutes(at: entry.date))/\(snap.goal) min").font(.caption) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .accessoryInline:
            Label(due == 0 ? "All reviewed" : "\(due) to review", systemImage: "rectangle.on.rectangle")
        case .systemMedium:
            if let snap, snap.learned > 0 {
                if let card = snap.card(at: entry.date) {
                    // A new card replaces the last at once: WidgetKit's default morph showed the answered card's back
                    // fading out over the next one. Turning a card over keeps its id, so that still animates.
                    flashcard(card, flipped: snap.flipped == card.id, due: due).id(card.id).transition(.identity)
                }
                else if due == 0 { caughtUp(snap, next: next) }
                else { small(due: due, next: next) }
            } else { EmptyState() }
        default:
            if let snap, snap.learned > 0 { small(due: due, next: next) } else { EmptyState() }
        }
    }

    /// Nothing due on the medium widget: Baobao asleep, when the next words arrive, and today's study against the goal.
    private func caughtUp(_ snap: WidgetSnapshot, next: (at: Date, count: Int)?) -> some View {
        let minutes = snap.minutes(at: entry.date), streak = snap.streak(at: entry.date)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image("baobao-sleep").resizable().widgetAccentedRenderingMode(.desaturated).scaledToFit()
                    .frame(width: 92).padding(.vertical, -10).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("All caught up").font(.display(20, .heavy)).foregroundStyle(Ink.label).lineLimit(1).minimumScaleFactor(0.7)
                    if let next {
                        Text("\(next.count) \(next.count == 1 ? "word" : "words") \(at(next.at, from: entry.date))")
                            .font(.footnote.weight(.bold)).foregroundStyle(Palette.streak).widgetAccentable()
                    } else {
                        Text("Nothing more today").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    }
                    Text("\(minutes)/\(snap.goal) min today").font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Spacer(minLength: 6)
            HStack(spacing: 10) {
                Label("\(streak)", systemImage: "flame.fill").font(.display(17, .heavy)).foregroundStyle(Palette.streak)
                    .labelStyle(.titleAndIcon).fixedSize().accessibilityLabel("\(streak)-day streak")
                StreakStrip(snap: snap, at: entry.date)
            }
        }
    }

    /// The card on the medium widget: the word, then once turned over its answer and the four ratings, each run in the app.
    private func flashcard(_ card: WidgetSnapshot.ReviewCard, flipped: Bool, due: Int) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Review").font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
                Spacer()
                Text("\(due) due").font(.caption.weight(.bold)).monospacedDigit().foregroundStyle(Palette.streak).widgetAccentable()
            }
            HStack(spacing: 12) {
                Text(card.hanzi).font(.han(flipped ? 38 : 48)).foregroundStyle(Ink.label).minimumScaleFactor(0.4).lineLimit(1)
                if flipped {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.pinyin).font(.headline).foregroundStyle(Palette.good).lineLimit(1)
                        Text(card.meaning).font(.footnote).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if flipped {
                HStack(spacing: 6) {
                    ForEach(Array(["Again", "Hard", "Good", "Easy"].enumerated()), id: \.offset) { i, label in
                        Button(intent: LiveAction("widget:\(label.lowercased()):\(card.id)")) {
                            Text(label).font(.footnote.weight(.bold)).foregroundStyle(Palette.tone(i + 1)).frame(maxWidth: .infinity, minHeight: 30)
                        }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(Palette.tone(i + 1))
                    }
                }
            } else {
                Button(intent: WidgetFlip(card.id)) {
                    Label("Show answer", systemImage: "arrow.trianglehead.2.clockwise.rotate.90").font(.footnote.weight(.bold)).frame(maxWidth: .infinity, minHeight: 30)
                }
                .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(Palette.streak)
            }
        }
    }

    private func small(due: Int, next: (at: Date, count: Int)?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Review").font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
            Text("\(due)").font(.display(46, .black)).foregroundStyle(Ink.label).minimumScaleFactor(0.5).lineLimit(1)
                .contentTransition(.numericText(value: Double(due))).widgetAccentable()
            Text(due == 1 ? "word due" : due == 0 ? "all done" : "words due").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
            Spacer(minLength: 0)
            if let next {
                Text(due == 0 ? "Next \(at(next.at, from: entry.date))" : "+\(next.count) \(at(next.at, from: entry.date))")
                    .font(.caption.weight(.bold)).foregroundStyle(Palette.streak).widgetAccentable()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .bottomTrailing) {
            Image(due == 0 ? "baobao-sleep" : "baobao-cheer").resizable().widgetAccentedRenderingMode(.desaturated).scaledToFit()
                .frame(width: 62).offset(x: 6, y: 6).accessibilityHidden(true)
        }
    }
}

/// Before the first lesson there is nothing to count: point at Lessons instead.
private struct EmptyState: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image("baobao-cheer").resizable().widgetAccentedRenderingMode(.desaturated).scaledToFit().frame(width: 52)
            Spacer(minLength: 0)
            Text("Start your first lesson").font(.display(17, .heavy)).foregroundStyle(Ink.label)
            Text("Words you learn show up here.").font(.caption).foregroundStyle(Ink.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Streak

struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Streak", provider: Provider()) { StreakView(entry: $0) }
            .configurationDisplayName("Streak")
            .description("Your streak with a new Baobao every day of the week.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
            .contentMarginsDisabled()
    }
}

/// The streak in the day's colours: a new Baobao pose and gradient every weekday (see DayTheme), with this
/// week's study days ticked on the medium size. Laid out on a 170-point-tall canvas scaled to the real widget.
struct StreakView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snap = entry.snap ?? .init(due: [], studied: [], minutesToday: 0, today: "", goal: 15, learned: 0, words: [])
        let streak = snap.streak(at: entry.date), day = DayTheme.of(entry.date)
        Group {
            switch family {
            case .accessoryCircular:
                let progress = min(1, Double(snap.minutes(at: entry.date)) / Double(max(snap.goal, 1)))
                Gauge(value: progress) { Image(systemName: "flame.fill") } currentValueLabel: { Text("\(streak)").widgetAccentable() }
                    .gaugeStyle(.accessoryCircular)
            case .systemMedium:
                GeometryReader { geo in
                    let k = geo.size.height / 170, right = geo.size.width
                    ZStack(alignment: .topLeading) {
                        glow(250 * k).offset(x: right - 204 * k, y: -20 * k)
                        DayBaobao(day: day, size: 184 * k).offset(x: right - 186 * k - 27.6 * k, y: (2 - 18.4) * k)
                        VStack(alignment: .leading, spacing: 0) {
                            count(streak, days: true, size: 30 * k, day: day)
                            Text(day.line).font(.display(14 * k, .heavy)).foregroundStyle(.white.opacity(0.95)).lineLimit(1)
                                .shadow(color: .black.opacity(0.16), radius: 2, y: 2).padding(.bottom, 10 * k)
                            WeekRow(snap: snap, at: entry.date, k: k)
                        }
                        .offset(x: 18 * k, y: 14 * k)
                    }
                }
            default:
                GeometryReader { geo in
                    let k = geo.size.height / 170, left = (geo.size.width - 170 * k) / 2
                    ZStack(alignment: .topLeading) {
                        glow(190 * k).offset(x: left - 10 * k, y: 40 * k)
                        DayBaobao(day: day, size: 158 * k).offset(x: left + (6 - 23.7) * k, y: (40 - 15.8) * k)
                        count(streak, days: false, size: 34 * k, day: day)
                            .frame(width: geo.size.width).offset(y: 10 * k)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(streak)-day streak. \(day.line)")
        .widgetURL(DeepLink.tab(snap.studied.contains(entry.date.dayKey) ? "home" : "review"))
        .containerBackground(for: .widget) {
            if family == .accessoryCircular { Color.clear } else { DayBackdrop(day: day) }
        }
    }

    private func glow(_ s: CGFloat) -> some View {
        Circle().fill(RadialGradient(colors: [.white.opacity(0.38), .white.opacity(0)], center: .center, startRadius: 0, endRadius: s / 2))
            .frame(width: s, height: s)
    }

    private func count(_ n: Int, days: Bool, size: CGFloat, day: DayTheme) -> some View {
        HStack(spacing: size * 0.12) {
            StreakFlame(light: day.lightFlame).frame(height: size * 0.9)
            Text(days ? "\(n) \(n == 1 ? "day" : "days")" : "\(n)").font(.display(size, .black)).foregroundStyle(.white).monospacedDigit()
        }
        .shadow(color: .black.opacity(0.16), radius: 2, y: 2)
    }
}

/// The day's gradient, with a faint ring in the corner, or stars on Sunday night.
private struct DayBackdrop: View {
    let day: DayTheme
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: day.colors, startPoint: UnitPoint(x: 0.25, y: 0), endPoint: UnitPoint(x: 0.75, y: 1))
                if day.night {
                    ForEach(Array([(0.1, 0.2), (0.28, 0.66), (0.48, 0.12), (0.66, 0.3), (0.9, 0.14), (0.82, 0.6), (0.4, 0.86)].enumerated()), id: \.offset) { _, p in
                        Circle().fill(.white.opacity(0.85)).frame(width: 3, height: 3).offset(x: p.0 * w, y: p.1 * h)
                    }
                } else {
                    Circle().strokeBorder(.white.opacity(0.07), lineWidth: 18).frame(width: w * 0.9, height: w * 0.9).offset(x: w * 0.45, y: -w * 0.45)
                }
            }
        }
    }
}

/// Monday to Sunday of this study week: ticks on the days studied (each run on one bar), today ringed while still
/// open, missed days dark and days to come faint.
/// This week's study days on a light background, as Home shows them: done days filled, today ringed.
private struct StreakStrip: View {
    let snap: WidgetSnapshot
    let at: Date

    var body: some View {
        let cal = Calendar.current, noon = at.studyNoon
        let today = (cal.component(.weekday, from: noon) + 5) % 7
        let lit = (0..<7).map { snap.studied.contains(cal.date(byAdding: .day, value: $0 - today, to: noon)!.dayKey) }
        HStack(spacing: 0) {
            ForEach(Array("MTWTFSS".enumerated()), id: \.offset) { i, c in
                VStack(spacing: 2) {
                    ZStack {
                        if lit[i] {
                            Circle().fill(Palette.streak)
                            Image(systemName: i == today ? "flame.fill" : "checkmark").font(.system(size: 10, weight: .black)).foregroundStyle(.white)
                        } else if i == today {
                            Circle().strokeBorder(Palette.streak, lineWidth: 2)
                        } else {
                            Circle().fill(i < today ? Ink.fill : Color.clear).overlay(Circle().strokeBorder(Ink.separator, lineWidth: i < today ? 0 : 1.5))
                        }
                    }
                    .frame(width: 22, height: 22)
                    Text(String(c)).font(.system(size: 9, weight: i == today ? .heavy : .semibold)).foregroundStyle(i == today ? Ink.label : Ink.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .widgetAccentable()
        .accessibilityHidden(true)
    }
}

private struct WeekRow: View {
    let snap: WidgetSnapshot
    let at: Date
    let k: CGFloat

    var body: some View {
        let cal = Calendar.current, noon = at.studyNoon
        let today = (cal.component(.weekday, from: noon) + 5) % 7
        let lit = (0..<7).map { snap.studied.contains(cal.date(byAdding: .day, value: $0 - today, to: noon)!.dayKey) }
        let cell = 22 * k, gap = 4 * k
        VStack(alignment: .leading, spacing: 2 * k) {
            HStack(spacing: gap) {
                ForEach(Array("MTWTFSS".enumerated()), id: \.offset) { _, c in
                    Text(String(c)).font(.display(10 * k, .black)).foregroundStyle(.white.opacity(0.85)).frame(width: cell)
                }
            }
            HStack(spacing: gap) {
                ForEach(0..<7, id: \.self) { i in
                    ZStack {
                        if lit[i] {
                            Image(systemName: "checkmark").font(.system(size: 10 * k, weight: .black)).foregroundStyle(.white)
                        } else if i == today {
                            Circle().fill(.black.opacity(0.22)).overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: 2 * k))
                        } else {
                            Circle().fill(i > today ? Color.white.opacity(0.18) : Color.black.opacity(0.15))
                        }
                    }
                    .frame(width: cell, height: cell)
                }
            }
            .background(alignment: .leading) {
                ZStack(alignment: .leading) {
                    ForEach(Self.runs(lit), id: \.lowerBound) { r in
                        Capsule().fill(.white.opacity(0.32))
                            .frame(width: CGFloat(r.count) * (cell + gap) - gap, height: cell)
                            .offset(x: CGFloat(r.lowerBound) * (cell + gap))
                    }
                }
            }
        }
    }

    /// The runs of consecutive studied days, as index ranges.
    static func runs(_ lit: [Bool]) -> [Range<Int>] {
        var out: [Range<Int>] = [], start: Int?
        for i in 0...lit.count {
            if i < lit.count, lit[i] { start = start ?? i } else if let s = start { out.append(s..<i); start = nil }
        }
        return out
    }
}

// MARK: - Today

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Today", provider: Provider()) { TodayView(entry: $0) }
            .configurationDisplayName("Word of the day")
            .description("A new word every day, with what's due and your streak.")
            .supportedFamilies([.systemMedium, .accessoryRectangular])
    }
}

struct TodayView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snap = entry.snap
        let word = snap?.word(at: entry.date)
        Group {
            if family == .accessoryRectangular {
                if let word {
                    HStack(spacing: 8) {
                        Text(word.hanzi).font(.han(30)).widgetAccentable()
                        VStack(alignment: .leading, spacing: 0) {
                            Text(word.pinyin).font(.headline)
                            Text(word.meaning).font(.caption).lineLimit(2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else { Text("Open Baobao for today's word").font(.caption) }
            } else {
                medium(snap, word)
            }
        }
        .widgetURL(word.map { DeepLink.word($0.id ?? $0.hanzi) } ?? DeepLink.tab("home"))
        .containerBackground(for: .widget) { family == .systemMedium ? widgetBackground : Color.clear }
    }

    /// Three rows on one left edge: a header with the streak, the word itself across the full width, and a footer
    /// split evenly between what's due and today's minutes.
    @ViewBuilder private func medium(_ snap: WidgetSnapshot?, _ word: WidgetSnapshot.DayWord?) -> some View {
        let due = snap?.dueCount(at: entry.date) ?? 0
        let next = snap?.nextDue(after: entry.date)
        let streak = snap?.streak(at: entry.date) ?? 0
        let minutes = snap?.minutes(at: entry.date) ?? 0, goal = max(snap?.goal ?? 15, 1)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Today's word").font(.caption.weight(.bold)).foregroundStyle(Ink.tertiary)
                Spacer()
                Link(destination: DeepLink.tab("home")) {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill").foregroundStyle(Palette.streakGradient).widgetAccentable()
                        Text("\(streak)").font(.display(13, .black)).foregroundStyle(Ink.label)
                    }
                    .font(.caption)
                    .accessibilityLabel("\(streak)-day streak")
                }
            }
            Spacer(minLength: 6)
            if let word {
                HStack(alignment: .center, spacing: 14) {
                    Text(word.hanzi).font(.han(40)).foregroundStyle(Ink.label).lineLimit(1).fixedSize().widgetAccentable()
                    VStack(alignment: .leading, spacing: 1) {
                        Text(word.pinyin).font(.display(18, .heavy)).foregroundStyle(Palette.good).lineLimit(1)
                        Text(word.meaning).font(.subheadline).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    .minimumScaleFactor(0.8)
                }
            } else {
                Text("Open Baobao to get today's word.").font(.subheadline).foregroundStyle(Ink.secondary)
            }
            Spacer(minLength: 6)
            Rectangle().fill(Ink.separator).frame(height: 1).padding(.bottom, 8)
            HStack(alignment: .top, spacing: 12) {
                Link(destination: DeepLink.tab("review")) {
                    stat(value: "\(due)", unit: "to review") {
                        Text(next.map { "+\($0.count) \(at($0.at, from: entry.date))" } ?? "All caught up")
                            .foregroundStyle(Palette.streak)
                    }
                }
                Link(destination: DeepLink.tab("home")) {
                    stat(value: "\(minutes)", unit: "/ \(goal) min") {
                        ProgressView(value: min(1, Double(minutes) / Double(goal))).tint(Palette.streak)
                            .accessibilityLabel("\(minutes) of \(goal) minutes today")
                    }
                }
            }
        }
    }

    private func stat(value: String, unit: String, @ViewBuilder detail: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.display(20, .black)).foregroundStyle(Ink.label).widgetAccentable()
                Text(unit).font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
            }
            detail().font(.caption2.weight(.bold)).lineLimit(1).frame(height: 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(as: .systemSmall) { ReviewWidget() } timeline: { Entry(date: .now, snap: .preview) }
#Preview(as: .systemMedium) { TodayWidget() } timeline: { Entry(date: .now, snap: .preview) }
#Preview(as: .systemMedium) { StreakWidget() } timeline: {
    for d in 0..<7 { Entry(date: Calendar.current.date(byAdding: .day, value: d, to: .now)!, snap: .preview) }
}
