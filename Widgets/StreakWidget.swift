import SwiftUI
import WidgetKit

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
                        MascotPicture(pose: pose, size: 68)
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
struct StreakStrip: View {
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
