import AppIntents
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
    /// Answers given on the widget that the app hasn't counted yet.
    var waiting = 0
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
        let waiting = WidgetSnapshot.answers.count
        let times = [now] + (snap?.changes(after: now) ?? [])
        completion(Timeline(entries: times.map { Entry(date: $0, snap: snap, waiting: waiting) }, policy: .atEnd))
    }
}

// MARK: - Pieces

/// A home screen widget is one of the app's raised cards: a white face with a thick grey outline, standing on a lower edge.
private struct CardFace: View {
    var body: some View {
        ZStack {
            Ink.cardEdge
            ContainerRelativeShape().fill(Ink.card).padding(EdgeInsets(top: 2.5, leading: 2.5, bottom: 7, trailing: 2.5))
        }
    }
}

/// A widget's name with its icon, as the app's cards have.
private struct Heading: View {
    let text: String
    let icon: Icon
    var body: some View {
        HStack(spacing: 6) {
            IconView(icon: icon, size: 22)
            Text(text).font(.display(15, .black, relativeTo: .subheadline)).foregroundStyle(Ink.label).lineLimit(1)
        }
    }
}

/// How far along today's minutes are. Not the app's ProgressBar, which fills up once on screen: a widget is a still picture.
private struct Bar: View {
    let value: Double
    var body: some View {
        Capsule().fill(Ink.fill)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(Palette.streak).frame(width: value <= 0 ? 0 : max(g.size.height, g.size.width * min(1, value))).widgetAccentable()
                }
            }
            .frame(height: 9)
    }
}

/// The face of a widget's button: the app's green key, or a rating's tinted one.
private struct KeyFace: ViewModifier {
    var rating: Int? = nil
    var pressed = false
    @Environment(\.widgetRenderingMode) private var mode
    func body(content: Content) -> some View {
        let label = content.frame(maxWidth: .infinity, minHeight: 34)
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        if mode != .fullColor {
            // Tinted or clear Home Screen: a solid face would hide the label, both being drawn in one colour.
            label.foregroundStyle(.white).background(.white.opacity(0.2), in: shape)
        } else if let rating {
            let tint = [Palette.cherry, Palette.tangerine, Palette.grass, Palette.sky][rating - 1]
            label.foregroundStyle(Palette.tone(rating)).modifier(GlassCard(radius: 13, tint: tint, pressed: pressed)).padding(.bottom, GlassCard.depth)
        } else {
            label.foregroundStyle(Ink.pillFG)
                .modifier(Raised(face: Ink.pillBG, edge: Palette.edge(Palette.grass), shape: shape, depth: GlassCard.depth, pressed: pressed))
        }
    }
}

private struct KeyStyle: ButtonStyle {
    var rating: Int? = nil
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(KeyFace(rating: rating, pressed: configuration.isPressed))
    }
}

/// A key that says what a tap on the widget does: the whole widget is the button (its widgetURL), as a small one allows no links.
private struct TapKey: View {
    let text: String
    var body: some View {
        Text(text).font(.display(14, .black, relativeTo: .footnote)).textCase(.uppercase).lineLimit(1).modifier(KeyFace())
    }
}

/// The small widgets' shared layout: what matters beside Baobao, both on one line, and a row across the whole width below.
private struct SmallLayout<Lead: View, Foot: View>: View {
    let pose: Pose
    @ViewBuilder let lead: Lead
    @ViewBuilder let foot: Foot
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: -4) { lead }.lineLimit(1).minimumScaleFactor(0.5).padding(.trailing, 4).frame(maxWidth: .infinity, alignment: .leading)
                // Its props reach past its box: let them into the margin rather than push the text.
                BaobaoPicture(pose: pose, size: 56).padding(.leading, -2).padding(.trailing, -9).accessibilityHidden(true)
            }
            .frame(maxHeight: .infinity)
            foot
        }
    }
}

/// "Show answer", on the Review widget.
struct ShowAnswerKey<I: AppIntent>: View {
    let intent: I
    var body: some View {
        Button(intent: intent) {
            Text("Show answer").font(.display(14, .black, relativeTo: .footnote)).textCase(.uppercase)
        }
        .buttonStyle(KeyStyle())
    }
}

/// The four ratings, in the Review tab's colours.
struct RatingKeys<I: AppIntent>: View {
    /// What each one runs, from its rating (1 for Again).
    let intent: (Int) -> I
    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(["Again", "Hard", "Good", "Easy"].enumerated()), id: \.offset) { i, label in
                Button(intent: intent(i + 1)) { Text(label).font(.display(15, .black, relativeTo: .footnote)).lineLimit(1).minimumScaleFactor(0.8) }
                    .buttonStyle(KeyStyle(rating: i + 1))
            }
        }
    }
}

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
            .containerBackground(for: .widget) { if family == .systemSmall || family == .systemMedium { CardFace() } }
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
                    Glyph("stack", size: 14)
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
            Label(due == 0 ? "All reviewed" : "\(due) to review", menuGlyph: "stack")
        case .systemMedium:
            if let snap, snap.learned > 0 {
                if let card = snap.card(at: entry.date) {
                    flashcard(card, flipped: snap.flipped == card.id, due: due)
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
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("All caught up").font(.display(21, .black)).foregroundStyle(Ink.label).lineLimit(1).fixedSize()
                    Text(next.map { "\($0.count) \($0.count == 1 ? "word" : "words") \(at($0.at, from: entry.date))" } ?? "Nothing more today")
                        .font(.ui(.footnote, .heavy)).foregroundStyle(next == nil ? Ink.secondary : Palette.accentInk).widgetAccentable()
                    Text("\(snap.minutes(at: entry.date))/\(snap.goal) min today").font(.ui(.caption, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                BaobaoPicture(pose: .asleep, size: 64).accessibilityHidden(true)
            }
            Spacer(minLength: 4)
            if entry.waiting > 0 {
                Button(intent: LiveAction()) {
                    Text("Sync \(entry.waiting) \(entry.waiting == 1 ? "answer" : "answers")")
                        .font(.display(14, .black, relativeTo: .footnote)).textCase(.uppercase)
                }
                .buttonStyle(KeyStyle()).invalidatableContent()
            } else { StreakStrip(snap: snap, at: entry.date) }
        }
    }

    /// The card on the medium widget: the word, then once turned over its answer and the four ratings (WidgetRate).
    private func flashcard(_ card: WidgetSnapshot.ReviewCard, flipped: Bool, due: Int) -> some View {
        VStack(spacing: 4) {
            HStack {
                Heading(text: "Review", icon: .cards)
                Spacer()
                // Stopping midway: the answers so far can go to the app too.
                if entry.waiting > 0 {
                    Button(intent: LiveAction()) {
                        HStack(spacing: 4) {
                            IconView(icon: .sync, size: 16)
                            Text("\(entry.waiting)").font(.ui(.caption, .heavy)).monospacedDigit().foregroundStyle(Ink.label)
                                .contentTransition(.numericText(value: Double(entry.waiting)))
                        }
                        .padding(.horizontal, 9).padding(.vertical, 3).background(Ink.fill, in: .capsule).contentShape(.rect)
                    }
                    .buttonStyle(.plain).invalidatableContent()
                    .accessibilityLabel("Sync \(entry.waiting) \(entry.waiting == 1 ? "answer" : "answers")")
                }
                Text("\(due) due").font(.ui(.caption, .heavy)).monospacedDigit().foregroundStyle(Palette.accentInk).widgetAccentable()
                    .contentTransition(.numericText(value: Double(due)))
                    .padding(.horizontal, 9).padding(.vertical, 3).background(Color(hex: Palette.accent).opacity(0.15), in: .capsule)
            }
            HStack(spacing: 14) {
                Text(card.hanzi).font(.han(flipped ? 38 : 46)).foregroundStyle(Ink.label).minimumScaleFactor(0.4).lineLimit(1)
                if flipped {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(card.pinyin).font(.pinyin(.headline)).foregroundStyle(Palette.accentInk).lineLimit(1)
                        Text(card.meaning).font(.ui(.footnote)).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The next word slides in as the answered one leaves. Turning a card over keeps its id, so it just opens up.
            .id(card.id).transition(.push(from: .trailing))
            if flipped { RatingKeys { WidgetRate(card.id, $0) } } else { ShowAnswerKey(intent: WidgetFlip(card.id)) }
        }
    }

    @ViewBuilder private func small(due: Int, next: (at: Date, count: Int)?) -> some View {
        if due > 0 {
            SmallLayout(pose: .cheer) {
                Text("\(due)").font(.display(42, .black)).foregroundStyle(Ink.label)
                    .contentTransition(.numericText(value: Double(due))).widgetAccentable()
                Text(due == 1 ? "word due" : "words due").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
            } foot: { TapKey(text: "Review") }
        } else {
            SmallLayout(pose: .asleep) {
                // Two texts, as one wrapping sets its lines too far apart.
                Group { Text("All"); Text("done") }.font(.display(23, .black)).foregroundStyle(Ink.label).widgetAccentable()
            } foot: {
                VStack(spacing: 0) {
                    if let next {
                        Text("\(next.count) \(next.count == 1 ? "word" : "words")").font(.ui(.footnote, .heavy)).foregroundStyle(Palette.accentInk).widgetAccentable()
                        Text(at(next.at, from: entry.date)).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                    } else { Text("Nothing more today").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary) }
                }
                .lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 40)
                .background(Color(hex: Palette.accent).opacity(0.12), in: .rect(cornerRadius: 13, style: .continuous))
            }
        }
    }
}

/// Before the first lesson there is nothing to count: point at Lessons instead.
private struct EmptyState: View {
    @Environment(\.widgetFamily) private var family
    var body: some View {
        if family == .systemMedium {
            VStack(spacing: 6) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Start your first lesson").font(.display(19, .black)).foregroundStyle(Ink.label)
                        Text("Words you learn show up here.").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                    }
                    .lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, alignment: .leading)
                    BaobaoPicture(pose: .reading, size: 64).accessibilityHidden(true)
                }
                .frame(maxHeight: .infinity)
                TapKey(text: "Start")
            }
        } else {
            SmallLayout(pose: .reading) {
                Group { Text("First"); Text("words") }.font(.display(21, .black)).foregroundStyle(Ink.label)
            } foot: { TapKey(text: "Start") }
        }
    }
}

// MARK: - Streak

struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Streak", provider: Provider()) { StreakView(entry: $0) }
            .configurationDisplayName("Streak")
            .description("Your streak and your mascot, who gets sleepy if you haven't studied by evening.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
    }
}

/// The streak with your mascot in the weekday's pose, and its line (see DayTheme), and this week's study days on the medium size. As on
/// Home, the flame burns once today counts; until then it is grey and the line says what is left to do; from 6 p.m. the mascot nods off waiting.
struct StreakView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snap = entry.snap ?? .init(due: [], studied: [], minutesToday: 0, today: "", goal: 15, learned: 0, words: [])
        let streak = snap.streak(at: entry.date), day = DayTheme.of(entry.date)
        let lit = snap.studied.contains(entry.date.dayKey)
        let hour = Calendar.current.component(.hour, from: entry.date), waiting = !lit && (hour >= 18 || hour < Date.rolloverHour)
        let pose = waiting ? .asleep : day.pose
        let line = lit ? day.line : streak > 0 ? "Study a minute to keep it" : "Study a minute to start one"
        Group {
            switch family {
            case .accessoryCircular:
                let progress = min(1, Double(snap.minutes(at: entry.date)) / Double(max(snap.goal, 1)))
                Gauge(value: progress) { Glyph("flame", size: 12) } currentValueLabel: { Text("\(streak)").widgetAccentable() }
                    .gaugeStyle(.accessoryCircular)
            case .systemMedium:
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        IconView(icon: lit ? .flame : .flameOff, size: 46)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(streak)-day streak").font(.display(23, .black)).foregroundStyle(Ink.label).widgetAccentable()
                            Text(line).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                        }
                        .lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                        BaobaoPicture(pose: pose, size: 68)
                    }
                    Spacer(minLength: 4)
                    StreakStrip(snap: snap, at: entry.date)
                }
            default:
                SmallLayout(pose: pose) {
                    Text("\(streak)").font(.display(42, .black)).foregroundStyle(Ink.label).widgetAccentable()
                    HStack(spacing: 2) {
                        IconView(icon: lit ? .flame : .flameOff, size: 20).padding(.leading, -3)
                        Text(streak == 1 ? "day" : "days").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                    }
                } foot: { StreakStrip(snap: snap, at: entry.date, dot: 16) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(streak)-day streak. \(line)")
        .widgetURL(DeepLink.tab(lit ? "home" : "review"))
        .containerBackground(for: .widget) { if family != .accessoryCircular { CardFace() } }
    }
}

/// This week's study days, Monday to Sunday, as Home shows them: done days filled, today ringed, missed days grey.
private struct StreakStrip: View {
    let snap: WidgetSnapshot
    let at: Date
    var dot: CGFloat = 25
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        let cal = Calendar.current, noon = at.studyNoon
        let today = (cal.component(.weekday, from: noon) + 5) % 7
        let lit = (0..<7).map { snap.studied.contains(cal.date(byAdding: .day, value: $0 - today, to: noon)!.dayKey) }
        HStack(spacing: 0) {
            ForEach(Array("MTWTFSS".enumerated()), id: \.offset) { i, c in
                VStack(spacing: 1) {
                    ZStack {
                        if i == today {
                            Circle().fill(Palette.streak.opacity(0.15)); Circle().strokeBorder(Palette.streak, lineWidth: dot / 10)
                            IconView(icon: lit[i] ? .flame : .flameOff, size: dot * 0.6)
                        } else if lit[i] {
                            // Tinted, the tick and its disc are one colour: the disc goes faint so the tick still shows.
                            Circle().fill(Palette.streak.opacity(mode == .fullColor ? 1 : 0.3))
                            Glyph("tick", size: dot * 0.56).foregroundStyle(.white)
                        } else if i > today {
                            Circle().strokeBorder(Ink.dayRing, lineWidth: 1.5)
                        } else {
                            Circle().fill(Ink.dayOff)
                        }
                    }
                    .frame(width: dot, height: dot)
                    Text(String(c)).font(.display(10, i == today ? .black : .bold, relativeTo: .caption2)).foregroundStyle(i == today ? Ink.label : Ink.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .widgetAccentable()
        .accessibilityHidden(true)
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
        .containerBackground(for: .widget) { if family == .systemMedium { CardFace() } }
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
                Heading(text: "Word of the day", icon: .book)
                Spacer()
                Link(destination: DeepLink.tab("home")) {
                    HStack(spacing: 2) {
                        IconView(icon: snap?.studied.contains(entry.date.dayKey) == true ? .flame : .flameOff, size: 20)
                        Text("\(streak)").font(.display(16, .black)).foregroundStyle(Ink.label)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(streak)-day streak")
                }
            }
            Spacer(minLength: 2)
            if let word {
                HStack(alignment: .center, spacing: 14) {
                    Text(word.hanzi).font(.han(40)).foregroundStyle(Ink.label).lineLimit(1).fixedSize().widgetAccentable()
                    VStack(alignment: .leading, spacing: 1) {
                        Text(word.pinyin).font(.pinyin(.headline)).foregroundStyle(Palette.accentInk).lineLimit(1)
                        Text(word.meaning).font(.ui(.footnote)).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    .minimumScaleFactor(0.8)
                }
            } else {
                Text("Open Baobao to get today's word.").font(.ui(.subheadline)).foregroundStyle(Ink.secondary)
            }
            Spacer(minLength: 2)
            HStack(spacing: 14) {
                Link(destination: DeepLink.tab("review")) {
                    stat(.cards, value: "\(due)", unit: "to review") {
                        Text(next.map { "+\($0.count) \(at($0.at, from: entry.date))" } ?? "All caught up").foregroundStyle(Palette.accentInk)
                    }
                }
                Link(destination: DeepLink.tab("home")) {
                    stat(.target, value: "\(minutes)", unit: "/ \(goal) min") {
                        Bar(value: Double(minutes) / Double(goal)).accessibilityLabel("\(minutes) of \(goal) minutes today")
                    }
                }
            }
        }
    }

    private func stat(_ icon: Icon, value: String, unit: String, @ViewBuilder detail: () -> some View) -> some View {
        HStack(spacing: 8) {
            IconView(icon: icon, size: 30)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value).font(.display(18, .black)).foregroundStyle(Ink.label).widgetAccentable()
                    Text(unit).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                }
                detail().font(.ui(.caption2, .heavy)).lineLimit(1).minimumScaleFactor(0.8).frame(height: 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview(as: .systemSmall) { ReviewWidget() } timeline: { Entry(date: .now, snap: .preview) }
#Preview(as: .systemMedium) { TodayWidget() } timeline: { Entry(date: .now, snap: .preview) }
#Preview(as: .systemMedium) { StreakWidget() } timeline: {
    for d in 0..<7 { Entry(date: Calendar.current.date(byAdding: .day, value: d, to: .now)!, snap: .preview) }
}

/// Baobao as a picture: on a tinted Home Screen a live drawing turns into one flat blob, a desaturated picture keeps his face.
private struct BaobaoPicture: View {
    let pose: Pose
    let size: CGFloat
    var body: some View {
        let _ = WidgetSnapshot.adoptMascot()
        let r = ImageRenderer(content: PosedBaobao(pose: pose, size: size).overlay { if pose == .asleep, PixelMascot.on { PosedBaobao.snore(size) } })
        r.scale = 3
        return Image(uiImage: r.uiImage ?? UIImage()).widgetAccentedRenderingMode(.desaturated)
    }
}
