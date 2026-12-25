import SwiftData
import SwiftUI

extension Progress {
    /// Learned words forgotten in review since (Again on a word past its first steps), most often first, the weakest
    /// first among equals. One leaves the list once it's expected to last three weeks.
    static func forgotten(_ cards: [Card]) -> [Card] {
        cards.filter { $0.lapses > 0 && !$0.isMature && $0.wordId.hasPrefix(Catalog.prefix) && Catalog.wordIndex[$0.wordId] != nil }
            .sorted { ($1.lapses, $0.stability, $0.wordId) < ($0.lapses, $1.stability, $1.wordId) }
    }
}

/// The words forgotten most, and a game with them. Opened from Practice.
struct ForgottenView: View {
    private var cards: [Card] { CardStore.shared.cards }
    @State private var open: Word?
    @State private var playing = false

    var body: some View {
        let all = Progress.forgotten(cards)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "\(all.count) \(all.count == 1 ? "word" : "words")", title: "Often forgotten", pose: .searching)
                if !all.isEmpty {
                    Button { playing = true } label: { Text("Practice") }.buttonStyle(.inkPillFull).padding(.bottom, GlassCard.depth)
                    LazyVStack(spacing: 0) {
                        ForEach(Array(all.enumerated()), id: \.element.wordId) { i, card in
                            if i > 0 { Divider().overlay(Ink.separator).padding(.leading, 84).padding(.trailing, 2) }
                            ForgottenRow(card: card, open: $open).padding(.horizontal, 14).padding(.vertical, 10)
                        }
                    }
                    .glassCard()
                }
                Text("How often you pressed Again on a word you had learned. It leaves the list once you are likely to remember it for three weeks. Practice doesn't change your review schedule.")
                    .font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).padding(.horizontal, 4)
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $open) { WordSheet(word: $0) }
        .fullScreenCover(isPresented: $playing) { GameView(game: .tricky, words: all.compactMap { Catalog.wordIndex[$0.wordId]?.word }) }
    }
}

private struct ForgottenRow: View {
    let card: Card
    @Binding var open: Word?

    var body: some View {
        if let word = Catalog.wordIndex[card.wordId]?.word {
            Button { open = word } label: {
                HStack(spacing: 14) {
                    Text(word.hanzi).font(.han(word.hanzi.count > 2 ? 22 : 28)).lineLimit(1).minimumScaleFactor(0.5).frame(width: 58)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.pinyin).font(.pinyin(.headline, .bold)).lineLimit(1)
                        Text(word.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Text("\(card.lapses)×").font(.display(18, .black, relativeTo: .headline)).monospacedDigit().foregroundStyle(Palette.tone(1))
                }
                .contentShape(.rect)
            }
            .buttonStyle(.press)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(word.hanzi), \(word.meaning), forgotten \(card.lapses) \(card.lapses == 1 ? "time" : "times")")
            .accessibilityAddTraits(.isButton)
        }
    }
}
