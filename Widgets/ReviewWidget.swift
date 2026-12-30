import SwiftUI
import WidgetKit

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
                MascotPicture(pose: .asleep, size: 64).accessibilityHidden(true)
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
struct EmptyState: View {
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
                    MascotPicture(pose: .reading, size: 64).accessibilityHidden(true)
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
