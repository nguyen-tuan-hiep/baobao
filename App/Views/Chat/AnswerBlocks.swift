import SwiftUI

// The pieces of Baobao's answer (Gemini.ChatPart), each kind drawn its own way.
// They lie straight in his bubble, in one text with the sentences around them. Only what must stand out is tinted, in the
// four colours of the review's answers: blue for Chinese and practice, green for right, yellow for tips, red for wrong.

/// Inline markdown, its bold words in the accent.
func rich(_ s: String) -> AttributedString {
    var out = (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(s)
    for run in out.runs where run.inlinePresentationIntent?.contains(.stronglyEmphasized) == true { out[run.range].foregroundColor = Palette.accentInk }
    return out
}

extension EnvironmentValues {
    /// Off on a lesson's grammar while the learner hides pinyin.
    @Entry var showsPinyin = true
    /// The same for what the examples mean.
    @Entry var showsMeaning = true
}

/// The course words in an AI answer are links: a tap shows what the word means, in a small popup by it. Not the word's
/// sheet: that has an AI answer of its own, so sheets piled up, and in one over another a swipe drew the strokes again.
private struct WordPopup: ViewModifier {
    @State private var word: Word?
    @State private var tapped = CGPoint.zero
    func body(content: Content) -> some View {
        content
            .simultaneousGesture(SpatialTapGesture().onEnded { tapped = $0.location })
            .environment(\.openURL, OpenURLAction { url in
                guard url.scheme == "baobao-word", let w = Catalog.wordIndex[String(url.absoluteString.dropFirst("baobao-word:".count))]?.word else { return .systemAction }
                // A turn later, once the tap's place is known.
                Task { word = w }
                return .handled
            })
            // Above the word: on iOS the edge is the popup's own, where its arrow is.
            .popover(item: $word, attachmentAnchor: .rect(.rect(CGRect(x: tapped.x - 1, y: tapped.y - 16, width: 2, height: 32))), arrowEdge: .bottom) { w in
                HStack(spacing: 10) {
                    Text(w.hanzi).font(.han(26)).lineLimit(1)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(w.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk)
                        Text(w.meaning).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    SpeakButton(text: w.hanzi, size: 34, plain: true)
                }
                .foregroundStyle(Ink.label)
                .padding(.leading, 14).padding(.trailing, 6).padding(.vertical, 7)
                .frame(maxWidth: 270)
                .presentationCompactAdaptation(.popover)
            }
    }
}

private struct HidablePinyin: ViewModifier {
    @Environment(\.showsPinyin) private var shown
    // Hidden, it keeps its line, so nothing moves.
    func body(content: Content) -> some View { content.opacity(shown ? 1 : 0).accessibilityHidden(!shown) }
}
private struct HidableMeaning: ViewModifier {
    @Environment(\.showsMeaning) private var shown
    func body(content: Content) -> some View { content.opacity(shown ? 1 : 0).accessibilityHidden(!shown) }
}
extension View {
    func hidablePinyin() -> some View { modifier(HidablePinyin()) }
    func hidableMeaning() -> some View { modifier(HidableMeaning()) }
    func wordPopup() -> some View { modifier(WordPopup()) }
}

private func hasHan(_ s: String) -> Bool { s.unicodeScalars.contains { $0.properties.isIdeographic } }

/// "想 (xiǎng)": the word large, how it is read small beneath. Mixed with other words it stays one line of text.
private struct Headword: View {
    let text: String
    init(_ text: String) { self.text = text.replacing("**", with: "") }
    var body: some View {
        if let m = text.wholeMatch(of: /([\p{Han}…，]+)\s*(?:[(（](.+)[)）])?/) {
            VStack(alignment: .leading, spacing: 0) {
                Text(String(m.1)).font(.han(20))
                if let read = m.2 { Text(String(read)).font(.pinyin(.footnote, .bold)).hidablePinyin() }
            }
        } else { Text(text).font(.ui(.subheadline, .bold)) }
    }
}

private extension View {
    /// Raised on its edge, as the review's answer buttons are.
    func tinted(_ tint: UInt32?, radius: CGFloat = 12) -> some View { glassCard(radius: radius, tint: tint) }
    func panel(_ tint: UInt32) -> some View { frame(maxWidth: .infinity, alignment: .leading).tinted(tint, radius: 16) }
}

/// Words as a dictionary lists them: one alone is large. A course word is a link.
struct WordCards: View {
    let words: [Gemini.ChatWord]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(words.enumerated()), id: \.offset) { _, w in row(w, big: words.count == 1) }
        }
    }

    private func row(_ w: Gemini.ChatWord, big: Bool) -> some View {
        HStack(spacing: 12) {
            Text(Bubble.linked([w.hanzi], underline: false)).font(.han(big ? 44 : 28)).lineLimit(1).minimumScaleFactor(0.5)
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(w.pinyin).font(.pinyin(big ? .headline : .subheadline, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk)
                    if !w.hanviet.isEmpty { Text("Hán Việt: \(w.hanviet)").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary) }
                }
                Text(w.vi).font(.ui(big ? .body : .subheadline, .bold))
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            SpeakButton(text: w.hanzi, size: 36, plain: true)
        }
    }
}

struct ItemList: View {
    let items: [Gemini.ChatItem]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if let n = item.number {
                        Text("\(n)").font(.ui(.footnote, .heavy)).monospacedDigit().foregroundStyle(.white)
                            .frame(width: 24, height: 24).background(Color(hex: Palette.sky), in: .circle)
                    } else {
                        Circle().fill(Color(hex: Palette.sky)).frame(width: 7, height: 7).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3 }
                    }
                    Text(rich(item.text)).font(.ui(.body, .medium)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .textSelection(.enabled)
    }
}

/// A card's colour deep enough to draw a speaker on the card itself.
private func deep(_ tint: UInt32) -> Color {
    switch tint { case Palette.cherry: Palette.tone(1); case Palette.grass: Palette.tone(3); default: Palette.accentInk }
}

struct AnswerTable: View {
    let rows: [[String]]
    var body: some View {
        // A short row (still being written, or a cell forgotten) is filled up.
        let width = rows.map(\.count).max() ?? 0
        Grid(alignment: .topLeading, horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                GridRow {
                    ForEach(0..<width, id: \.self) { c in
                        let cell = c < row.count ? row[c] : ""
                        Group {
                            if i == 0, hasHan(cell) { Headword(cell) } else { Text(rich(cell)).font(.ui(.footnote, i == 0 || c == 0 ? .heavy : .semibold)) }
                        }
                            .foregroundStyle(i == 0 ? Palette.accentInk : c == 0 ? Ink.secondary : Ink.label)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 9).padding(.vertical, 8)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background { if i == 0 { GlassCard.pastel(Palette.sky, 0.16, 0.2) } }
                            .overlay(alignment: .top) { if i > 0 { Ink.separator.frame(height: 1) } }
                    }
                }
            }
        }
        // As tall as its cells need: squeezed, the rows ran over and were cut at the top and bottom.
        .fixedSize(horizontal: false, vertical: true)
        .clipShape(.rect(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Ink.cardEdge, lineWidth: 2) }
        .tinted(nil, radius: 14)
    }
}

/// 因为 + lý do + 所以 + kết quả: the Chinese on solid keys, what the learner fills in on outlined ones.
struct Formula: View {
    let parts: [String]
    var body: some View {
        Flow(spacing: 6, lineSpacing: 8) {
            ForEach(Array(parts.enumerated()), id: \.offset) { i, p in
                HStack(spacing: 6) {
                    if i > 0 { Glyph("plus", size: 11).foregroundStyle(Ink.tertiary) }
                    if hasHan(p) { key(Headword(p)).tinted(Palette.sky) } else {
                        key(Text(rich(p)).font(.ui(.subheadline, .bold)))
                            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Ink.tertiary, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])) }
                            // Level with the raised keys' faces.
                            .padding(.bottom, GlassCard.depth)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(parts.joined(separator: " + "))
    }
    private func key(_ text: some View) -> some View {
        text.foregroundStyle(Ink.label).padding(.horizontal, 10).padding(.vertical, 4).frame(minHeight: 36)
    }
}

struct Checks: View {
    let checks: [Gemini.ChatCheck]
    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(checks.enumerated()), id: \.offset) { _, c in
                HStack(alignment: .top, spacing: 10) {
                    IconView(icon: c.right ? .noteRight : .noteWrong, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rich(c.text)).font(hasHan(c.text) ? .han(20) : .ui(.body, .bold))
                        if !c.note.isEmpty { Text(rich(c.note)).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    // Only the right one is worth hearing.
                    if c.right, hasHan(c.text) { SpeakButton(text: c.text, size: 30, plain: true, ink: deep(Palette.grass)) }
                }
                .padding(.horizontal, 12).padding(.vertical, 10)
                .panel(c.right ? Palette.grass : Palette.cherry)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(c.right ? "Right" : "Wrong"): \(c.text). \(c.note)")
            }
        }
    }
}

/// A tip, a warning, a bit of culture: its emoji picks the colour and the icon drawn in its place.
struct Callout: View {
    let icon: String
    let text: String
    var body: some View {
        let (tint, mark): (UInt32, Icon) = switch icon.unicodeScalars.first {
        case "⚠", "🚫", "❗": (Palette.cherry, .noteAlert)
        case "💡": (Palette.tangerine, .noteTip)
        case "🧠": (Palette.tangerine, .noteBrain)
        case "🏮": (Palette.sky, .noteLantern)
        case "🎭": (Palette.sky, .noteMask)
        default: (Palette.sky, .noteSparkle)
        }
        HStack(alignment: .top, spacing: 10) {
            if !icon.isEmpty { IconView(icon: mark, size: 30) }
            Text(rich(text)).font(.ui(.callout, .semibold)).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
        }
        .padding(.horizontal, 12).padding(.vertical, 11)
        .panel(tint)
    }
}

struct Quiz: View {
    let question: String
    let answer: String
    @State private var shown = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                IconView(icon: .noteQuiz, size: 30)
                Text(rich(question)).font(.ui(.body, .bold)).fixedSize(horizontal: false, vertical: true)
            }
            if shown {
                Text(rich(answer)).font(.ui(.callout, .semibold)).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12).padding(.vertical, 9).panel(Palette.grass)
                    .transition(.scale(scale: 0.9, anchor: .top).combined(with: .opacity))
            } else {
                Button { withAnimation(.spring(duration: 0.35, bounce: 0.3)) { shown = true } } label: {
                    HStack(spacing: 6) { Glyph("eye", size: 16); Text("Xem đáp án").font(.ui(.subheadline, .heavy)) }
                        .foregroundStyle(.white).padding(.horizontal, 14).frame(minHeight: 34)
                }
                .buttonStyle(.chunky(Palette.sky, radius: 12, depth: 3))
            }
        }
        .padding(12)
        .panel(Palette.sky)
        .sensoryFeedback(.selection, trigger: shown)
    }
}

// MARK: - @ blocks

/// The blocks written as "@kind: a | b | c" (Gemini.ChatBlock).
struct AnswerBlock: View {
    let kind: Gemini.ChatBlock
    let cells: [String]
    var body: some View {
        let pairs = cells.map(Gemini.pair)
        switch kind {
        case .key: KeyPoint(text: cells.joined(separator: " "))
        case .parts:
            let all = pairs.filter { hasHan($0.zh) && !$0.vi.isEmpty }
            // Two only: the model gave a word's characters and left the word out, so there is no sum to show (年 = 过).
            CharacterParts(whole: all.count > 2 ? all[0] : nil, pieces: all.count > 2 ? Array(all.dropFirst()) : all,
                                    note: cells.count > 2 && pairs.last!.vi.isEmpty ? cells.last! : "")
        case .gloss: Gloss(words: pairs)
        case .family: Family(root: pairs[0], members: Array(pairs.dropFirst()))
        case .same: Related(title: "Đồng nghĩa", words: pairs, tint: Palette.grass)
        case .opposite: Related(title: "Trái nghĩa", words: pairs, tint: Palette.cherry)
        case .scale: Scale(steps: pairs)
        case .time: Timeline(steps: pairs)
        case .sound: Sounds(words: pairs)
        case .cards: FlipCards(cards: pairs)
        case .pick: Choice(cells: cells)
        case .order: PutInOrder(meaning: cells[0], words: Array(cells.dropFirst()))
        }
    }
}

/// The one thing to take away.
private struct KeyPoint: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            IconView(icon: .noteKey, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text("Điểm cần nhớ").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                Text(text.replacing("**", with: "")).font(.ui(.body, .heavy)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 12)
        .panel(Palette.grass)
        .accessibilityElement(children: .combine)
    }
}

/// 女 + 子 = 好, and the story that ties them.
private struct CharacterParts: View {
    let whole: Gemini.ChatPair?
    let pieces: [Gemini.ChatPair]
    let note: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Flow(spacing: 8, lineSpacing: 8) {
                ForEach(Array(pieces.enumerated()), id: \.offset) { i, p in
                    HStack(spacing: 8) {
                        if i > 0 { Glyph("plus", size: 12).foregroundStyle(Ink.tertiary) }
                        tile(p, tint: nil)
                    }
                }
                if let whole {
                    HStack(spacing: 8) {
                        Text("=").font(.ui(.title3, .heavy)).foregroundStyle(Ink.tertiary)
                        tile(whole, tint: Palette.sky)
                    }
                }
            }
            if !note.isEmpty { Text(rich(note)).font(.ui(.callout, .semibold)).fixedSize(horizontal: false, vertical: true) }
        }
        .accessibilityElement(children: .combine)
    }
    private func tile(_ p: Gemini.ChatPair, tint: UInt32?) -> some View {
        VStack(spacing: 1) {
            Text(p.zh).font(.han(30))
            if !p.pinyin.isEmpty { Text(p.pinyin).font(.pinyin(.caption, .bold)).hidablePinyin().opacity(0.85) }
            if !p.vi.isEmpty { Text(p.vi).font(.ui(.caption, .bold)).multilineTextAlignment(.center).lineLimit(2).frame(maxWidth: 96) }
        }
        .padding(.horizontal, 10).padding(.vertical, 6).frame(minWidth: 52)
        .tinted(tint)
    }
}

/// A sentence word by word: how each is read above it, what it means below.
private struct Gloss: View {
    let words: [Gemini.ChatPair]
    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Flow(spacing: 12, lineSpacing: 12) {
                ForEach(Array(words.enumerated()), id: \.offset) { _, w in
                    VStack(spacing: 1) {
                        if !w.pinyin.isEmpty { Text(w.pinyin).font(.pinyin(.caption, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk) }
                        Text(Bubble.linked([w.zh], underline: false)).font(.han(24))
                        Text(w.vi).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center).lineLimit(2).frame(maxWidth: 110)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Spacer(minLength: 0)
            SpeakButton(text: words.map(\.zh).joined(), size: 32, plain: true)
        }
    }
}

/// A word and those made with it, on branches from it. A tap reads one aloud.
private struct Family: View {
    let root: Gemini.ChatPair
    let members: [Gemini.ChatPair]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Text(root.zh).font(.han(26)).padding(.horizontal, 12).padding(.vertical, 4)
                    .tinted(Palette.sky)
                VStack(alignment: .leading, spacing: 0) {
                    if !root.pinyin.isEmpty { Text(root.pinyin).font(.pinyin(.footnote, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk) }
                    if !root.vi.isEmpty { Text(root.vi).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary) }
                }
            }
            ForEach(Array(members.enumerated()), id: \.offset) { i, m in
                Button { Speech.shared.say(m.zh) } label: {
                    HStack(spacing: 10) {
                        // The trunk, ending at the last branch.
                        ZStack(alignment: .topLeading) {
                            GlassCard.pastel(Palette.sky, 0.5, 0.5).frame(width: 3).frame(maxHeight: .infinity).padding(.bottom, i == members.count - 1 ? 26 : 0)
                            GlassCard.pastel(Palette.sky, 0.5, 0.5).frame(width: 18, height: 3).frame(maxHeight: .infinity)
                        }
                        .frame(width: 18)
                        Text(m.zh).font(.han(21)).foregroundStyle(Ink.label)
                        VStack(alignment: .leading, spacing: 0) {
                            if !m.pinyin.isEmpty { Text(m.pinyin).font(.pinyin(.caption, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk) }
                            Text(m.vi).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 52).fixedSize(horizontal: false, vertical: true)
                    .contentShape(.rect)
                }
                .buttonStyle(.press)
                .padding(.leading, 18)
                .accessibilityHint("Reads it aloud")
            }
        }
    }
}

/// Words from weakest to strongest, on rising steps.
private struct Scale: View {
    let steps: [Gemini.ChatPair]
    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                let share = Double(i + 1) / Double(steps.count)
                // From calm blue up to red.
                let tint = [Palette.sky, Palette.grass, Palette.tangerine, Palette.cherry][Int((Double(i) * 3 / Double(max(1, steps.count - 1))).rounded())]
                VStack(spacing: 3) {
                    Color.clear.tinted(tint, radius: 9)
                        .frame(height: 14 + 46 * share).frame(height: 60, alignment: .bottom)
                    Text(s.zh).font(hasHan(s.zh) ? .han(20) : .ui(.footnote, .heavy)).lineLimit(1).minimumScaleFactor(0.5)
                    if !s.pinyin.isEmpty { Text(s.pinyin).font(.pinyin(.caption2, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk).lineLimit(1).minimumScaleFactor(0.6) }
                    Text(s.vi).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct Timeline: View {
    let steps: [Gemini.ChatPair]
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .top, spacing: 12) {
                    Circle().fill(Color(hex: Palette.sky)).frame(width: 13, height: 13).padding(.top, 4)
                        .frame(maxHeight: .infinity, alignment: .top)
                        .background(alignment: .top) { if i < steps.count - 1 { GlassCard.pastel(Palette.sky, 0.5, 0.5).frame(width: 3).padding(.top, 10).padding(.bottom, -8) } }
                    VStack(alignment: .leading, spacing: 1) {
                        // Its Chinese may stand either side of the "=".
                        Text(rich(s.pinyin.isEmpty ? s.zh : "\(s.zh) (\(s.pinyin))")).font(.ui(.subheadline, .heavy)).foregroundStyle(Palette.accentInk)
                        if !s.vi.isEmpty { Text(rich(s.vi)).font(.ui(.callout, .semibold)) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, i < steps.count - 1 ? 12 : 0)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Words that sound alike, each character in its tone's colour, to be heard one after the other.
private struct Sounds: View {
    let words: [Gemini.ChatPair]
    var body: some View {
        Flow(spacing: 8, lineSpacing: 8) {
            ForEach(Array(words.enumerated()), id: \.offset) { _, w in
                let tones = Tones.of(w.pinyin, count: w.zh.count)
                Button { Speech.shared.say(w.zh) } label: {
                    HStack(spacing: 8) {
                        VStack(spacing: 0) {
                            HStack(spacing: 0) { ForEach(Array(w.zh.enumerated()), id: \.offset) { i, c in Text(String(c)).font(.han(28)).foregroundStyle(Palette.tone(i < tones.count ? tones[i] : 5)) } }
                            Text(w.pinyin).font(.pinyin(.footnote, .bold)).hidablePinyin().foregroundStyle(Ink.label)
                            Text(w.vi).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        }
                        SpeakerMark(plays: 0, size: 18).foregroundStyle(Palette.accentInk)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                }
                .buttonStyle(SoftStyle(radius: 14))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Words of the same meaning, or the opposite one, and how each differs. A tap says the word.
private struct Related: View {
    let title: String
    let words: [Gemini.ChatPair]
    let tint: UInt32
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
            ForEach(Array(words.enumerated()), id: \.offset) { _, w in
                Button { Speech.shared.say(w.zh) } label: {
                    HStack(spacing: 12) {
                        Text(w.zh).font(.han(26)).foregroundStyle(Ink.label).lineLimit(1).fixedSize()
                        VStack(alignment: .leading, spacing: 1) {
                            Text(w.pinyin).font(.pinyin(.footnote, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk)
                            Text(w.vi.replacing("**", with: "")).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.label).multilineTextAlignment(.leading)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        SpeakerMark(plays: 0, size: 18).foregroundStyle(deep(tint))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                }
                .buttonStyle(SoftStyle(radius: 16, tint: tint))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Small flashcards: the character, turned over to how it's read and what it means.
private struct FlipCards: View {
    let cards: [Gemini.ChatPair]
    @State private var turned: Set<Int> = []
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Chạm để lật thẻ").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
            // Four as two and two, not three and one.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cards.count % 3 == 0 ? 3 : 2), spacing: 8) {
                ForEach(Array(cards.enumerated()), id: \.offset) { i, c in
                    let back = turned.contains(i)
                    Button { withAnimation(.spring(duration: 0.45, bounce: 0.2)) { _ = back ? turned.remove(i) : turned.insert(i).memberAfterInsert } } label: {
                        ZStack {
                            Text(c.zh).font(.han(28)).lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(Ink.label).opacity(back ? 0 : 1)
                            VStack(spacing: 1) {
                                Text(c.pinyin).font(.pinyin(.footnote, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk)
                                Text(c.vi).font(.ui(.caption, .bold)).foregroundStyle(Ink.label)
                            }
                            .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                            .scaleEffect(x: -1).opacity(back ? 1 : 0)
                        }
                        .padding(6).frame(maxWidth: .infinity).frame(height: 78)
                        .tinted(back ? nil : [Palette.cherry, Palette.tangerine, Palette.grass, Palette.sky][i % 4], radius: 14)
                        .rotation3DEffect(.degrees(back ? 180 : 0), axis: (0, 1, 0), perspective: 0.4)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(back ? "\(c.zh), \(c.pinyin), \(c.vi)" : c.zh)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: turned)
    }
}

/// A question with answers to choose from; the right one is starred. What was picked shows right or wrong, then why.
private struct Choice: View {
    let cells: [String]
    @State private var picked: Int?
    var body: some View {
        let options = Array(cells.dropFirst().dropLast())
        VStack(alignment: .leading, spacing: 8) {
            Text(rich(cells[0])).font(.ui(.body, .bold)).fixedSize(horizontal: false, vertical: true).padding(.bottom, 2)
            ForEach(Array(options.enumerated()), id: \.offset) { i, o in
                let right = o.contains("*"), text = o.replacing("*", with: "").trimmingCharacters(in: .whitespaces)
                let tint: UInt32? = picked == nil ? nil : right ? Palette.grass : picked == i ? Palette.cherry : nil
                Button { withAnimation(.smooth(duration: 0.25)) { picked = i } } label: {
                    HStack(spacing: 10) {
                        Text(text).font(hasHan(text) ? .han(20) : .ui(.callout, .bold)).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if let tint { Glyph(right ? "tick" : "cross", size: 16).foregroundStyle(Color(hex: tint)) }
                    }
                    .foregroundStyle(Ink.label)
                    .padding(.horizontal, 14).padding(.vertical, 8).frame(minHeight: 44)
                }
                .buttonStyle(SoftStyle(radius: 14, tint: tint))
                .disabled(picked != nil)
            }
            if picked != nil {
                Text(rich(cells.last!)).font(.ui(.callout, .semibold)).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
                    .transition(.opacity)
            }
        }
        .padding(12).panel(Palette.sky)
        .sensoryFeedback(trigger: picked) { _, p in p.map { options[$0].contains("*") ? .success : .error } }
    }
}

/// A sentence to put together from its words, shuffled.
/// shortcut: one order counts (昨天我… for 我昨天… doesn't), so another is called different, not wrong; take several from the model if that bothers.
private struct PutInOrder: View {
    let meaning: String
    let words: [String]
    @State private var shuffled: [Int]
    @State private var placed: [Int] = []
    init(meaning: String, words: [String]) {
        self.meaning = meaning; self.words = words
        // Never handed over already in order.
        var s = Array(words.indices).shuffled()
        if s.map({ words[$0] }) == words { s.reverse() }
        _shuffled = State(initialValue: s)
    }
    var body: some View {
        let full = placed.count == words.count, right = placed.map { words[$0] } == words
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Xếp thành câu").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                Text(rich(meaning)).font(.ui(.body, .bold)).fixedSize(horizontal: false, vertical: true)
            }
            Flow(spacing: 6, lineSpacing: 6) {
                if placed.isEmpty { Text("…").font(.han(20)).foregroundStyle(Ink.tertiary).padding(.vertical, 7) }
                ForEach(placed, id: \.self) { i in key(i, tint: full ? (right ? Palette.grass : Palette.cherry) : Palette.sky) { placed.removeAll { $0 == i } } }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .overlay(alignment: .bottom) { Ink.separator.frame(height: 2).offset(y: 5) }
            .disabled(right)
            if !full {
                Flow(spacing: 6, lineSpacing: 6) { ForEach(shuffled.filter { !placed.contains($0) }, id: \.self) { i in key(i, tint: nil) { placed.append(i) } } }
                    .padding(.top, 4)
            } else if right {
                HStack { Text("Chính xác!").font(.ui(.callout, .heavy)).foregroundStyle(Palette.good); Spacer(minLength: 0); SpeakButton(text: words.joined(), size: 32, plain: true) }
            } else { Text("Chưa giống câu mẫu. Chạm vào một từ để lấy ra.").font(.ui(.callout, .bold)).foregroundStyle(Ink.secondary).padding(.top, 4) }
        }
        .padding(12).panel(Palette.sky)
        .sensoryFeedback(trigger: placed) { _, p in p.count < words.count ? .selection : p.map { words[$0] } == words ? .success : .error }
    }
    private func key(_ i: Int, tint: UInt32?, tap: @escaping () -> Void) -> some View {
        Button { withAnimation(.spring(duration: 0.3, bounce: 0.2), tap) } label: {
            Text(words[i]).font(.han(20)).foregroundStyle(Ink.label).padding(.horizontal, 12).frame(minHeight: 38)
        }
        .buttonStyle(SoftStyle(radius: 12, tint: tint))
    }
}
