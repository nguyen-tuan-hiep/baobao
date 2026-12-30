import SwiftUI
import WidgetKit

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
