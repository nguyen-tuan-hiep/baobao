import SwiftUI
import SwiftData

extension Achievement.Kind {
    var title: String {
        switch self { case .streak: "Streak"; case .words: "Words learned"; case .levels: "Levels"; case .known: "Words remembered"; case .reviews: "Reviews"; case .time: "Study time" }
    }
    var icon: Icon { switch self { case .streak: .flame; case .words: .words; case .levels: .lessons; case .known: .brain; case .reviews: .cards; case .time: .clock } }
    var hex: UInt32 {
        switch self { case .streak: Palette.tangerine; case .words: Palette.sky; case .levels: Palette.grass; case .known: Palette.rose; case .reviews: Palette.teal; case .time: Palette.grape }
    }
}

extension Achievement {
    /// "1.000 words learned", for the card and VoiceOver.
    var sentence: String {
        switch kind {
        case .streak: "\(goal)-day streak"
        case .words: "\(goal.formatted()) words learned"
        case .levels: "All of \(book?.name ?? "") learned"
        case .known: "\(goal.formatted()) words remembered"
        case .reviews: "\(goal.formatted()) reviews"
        case .time: goal == 1 ? "1 hour of study" : "\(goal) hours of study"
        }
    }
}

struct AchievementsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var size
    @Query private var rows: [Earned]
    @State private var tally: [String: (have: Int, at: Date?)] = [:]

    var body: some View {
        let earned = Dictionary(rows.map { ($0.id, $0.at) }, uniquingKeysWith: min)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                PageHeader(eyebrow: "\(Achievements.all.count { earned[$0.id] != nil }) of \(Achievements.all.count) earned", title: "Achievements", pose: .cheer)
                ForEach(Achievement.Kind.allCases, id: \.self) { section($0, earned) }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            let cards = CardStore.shared.cards
            _ = Achievements.check(context, cards: cards)
            tally = Achievements.tally(context, cards: cards, dating: []) // the page shows how far, not when
        }
    }

    private func section(_ kind: Achievement.Kind, _ earned: [String: Date]) -> some View {
        let badges = Achievements.of(kind), next = badges.first { earned[$0.id] == nil }
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                IconView(icon: kind.icon, size: 30)
                Text(kind.title).font(.display(20, .black, relativeTo: .title3)).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if next == nil { IconView(icon: .star, size: 24).accessibilityHidden(false).accessibilityLabel("All earned") }
            }
            if kind == .known { Text("Words you'd still remember after three weeks.").font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary) }
            if let next, kind != .levels {
                let have = min(tally[next.id]?.have ?? 0, next.goal)
                VStack(alignment: .leading, spacing: 6) {
                    ProgressBar(value: Double(have) / Double(next.goal), fill: AnyShapeStyle(Color(hex: kind.hex)))
                    Text("\(have.formatted()) of \(next.goal.formatted()) \(unit(kind))").font(.ui(.footnote, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                }
            }
            LazyVGrid(columns: columns(size == .regular ? 6 : 3, spacing: 8), spacing: 16) {
                ForEach(badges) { b in
                    let at = earned[b.id], words = tally[b.id]?.have ?? 0
                    VStack(spacing: 4) {
                        Medal(badge: b, earned: at != nil)
                        if let book = b.book { Text(book.name).font(.display(15, .black, relativeTo: .subheadline)) }
                        if at != nil || b.book != nil {
                            Text(at.map { $0.formatted(.dateTime.day().month(.abbreviated).year()) } ?? "\(words)/\(b.goal)")
                                .font(.ui(.caption2, .bold)).monospacedDigit().foregroundStyle(Ink.secondary).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .accessibilityElement()
                    .accessibilityLabel("\(b.sentence), \(at.map { "earned \($0.formatted(date: .long, time: .omitted))" } ?? "not earned yet")")
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func unit(_ kind: Achievement.Kind) -> String {
        switch kind { case .streak: "days in a row"; case .words, .known, .levels: "words"; case .reviews: "reviews"; case .time: "hours" }
    }
}

/// Shown when a badge is earned. Several at once share one card.
struct AchievementCard: View {
    let earned: [Achievement]
    let close: () -> Void
    /// Kept through the card's way out, when `earned` is already empty.
    @State private var shown: [Achievement]
    init(earned: [Achievement], close: @escaping () -> Void) { self.earned = earned; self.close = close; _shown = State(initialValue: earned) }

    var body: some View {
        let badges = earned.isEmpty ? shown : earned
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(badges.prefix(3)) { Medal(badge: $0, earned: true, size: badges.count == 1 ? 170 : 104) }
            }
            .overlay { Burst(reach: 150) }
            .padding(.bottom, 4)
            Text(badges.count == 1 ? "Achievement earned!" : "\(badges.count) achievements earned!").font(.display(28, .black, relativeTo: .title)).foregroundStyle(Ink.label)
                .multilineTextAlignment(.center)
            Text(badges.map(\.sentence).formatted(.list(type: .and).locale(Locale(identifier: "en"))))
                .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            Button("Nice", action: close).buttonStyle(.inkPillFull).padding(.top, 10)
        }
        .onAppear { Sfx.play(.goal); UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }
}
