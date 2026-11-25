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

/// Every home screen widget sits on plain white, or black in dark mode.
private let widgetBackground = Ink.dyn(0xffffff, 0x000000)

// MARK: - Review

struct ReviewWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Review", provider: Provider()) { ReviewView(entry: $0) }
            .configurationDisplayName("Review")
            .description("Words due for review, and when more arrive.")
            .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct ReviewView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
            .widgetURL(DeepLink.tab(entry.snap.map { $0.learned == 0 } ?? true ? "lessons" : "review"))
            .containerBackground(for: .widget) { family == .systemSmall ? widgetBackground : Color.clear }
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
                if let next { Text("Next \(next.count) at \(next.at, format: .dateTime.hour().minute())").font(.caption) }
                if let snap { Text("Streak \(snap.streak(at: entry.date)) · \(snap.minutes(at: entry.date))/\(snap.goal) min").font(.caption) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .accessoryInline:
            Label(due == 0 ? "All reviewed" : "\(due) to review", systemImage: "rectangle.on.rectangle")
        default:
            if let snap, snap.learned > 0 { small(due: due, next: next) } else { EmptyState() }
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
                Text(due == 0 ? "Next at \(next.at, format: .dateTime.hour().minute())" : "+\(next.count) by \(next.at, format: .dateTime.hour().minute())")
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
            .description("Your study streak and today's minutes against your goal.")
            .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct StreakView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snap = entry.snap ?? .init(due: [], studied: [], minutesToday: 0, today: "", goal: 15, learned: 0, words: [])
        let streak = snap.streak(at: entry.date), minutes = snap.minutes(at: entry.date)
        let progress = min(1, Double(minutes) / Double(max(snap.goal, 1)))
        Group {
            if family == .accessoryCircular {
                Gauge(value: progress) { Image(systemName: "flame.fill") } currentValueLabel: { Text("\(streak)").widgetAccentable() }
                    .gaugeStyle(.accessoryCircular)
                    .accessibilityLabel("\(streak)-day streak, \(minutes) of \(snap.goal) minutes today")
            } else {
                VStack(spacing: 6) {
                    HStack {
                        Text("Streak").font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
                        Spacer()
                        Image(systemName: "flame.fill").foregroundStyle(Palette.streakGradient).widgetAccentable()
                    }
                    ZStack {
                        Circle().stroke(Ink.fill, lineWidth: 9)
                        Circle().trim(from: 0, to: progress).stroke(Palette.streakGradient, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                            .rotationEffect(.degrees(-90)).widgetAccentable()
                        VStack(spacing: -4) {
                            Text("\(streak)").font(.display(30, .black)).foregroundStyle(Ink.label)
                            Text(streak == 1 ? "day" : "days").font(.caption2.weight(.semibold)).foregroundStyle(Ink.secondary)
                        }
                    }
                    .padding(.horizontal, 8)
                    Text("\(minutes) / \(snap.goal) min today").font(.caption2.weight(.semibold)).foregroundStyle(Ink.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .widgetURL(DeepLink.tab("home"))
        .containerBackground(for: .widget) { family == .systemSmall ? widgetBackground : Color.clear }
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
        .widgetURL(word.map { DeepLink.word($0.hanzi) } ?? DeepLink.tab("home"))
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
                        Text(next.map { "+\($0.count) by \($0.at.formatted(.dateTime.hour().minute()))" } ?? "All caught up")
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
