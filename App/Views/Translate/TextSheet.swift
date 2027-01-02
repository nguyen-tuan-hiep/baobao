import SwiftUI
import CoreText

/// One text from the picture: what it says, what it means, and the course's words in it.
struct TextSheet: View {
    let block: TextBlock
    let translator: Translator
    /// Asked for here if the picture was tapped before it came.
    @State private var translation: String?
    @State private var open: Word?

    var body: some View {
        let words = Self.words(in: block.text)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 12) {
                    // Selected to copy a part of it.
                    Text(block.text).font(.reading(block.text, block.text.count > 40 ? 22 : 28)).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                    SpeakButton(text: block.text)
                    CopyButton(text: block.text)
                }
                if let translation {
                    RowLine()
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(translator.target.name).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                            Text(translation).font(.ui(.title3, .bold)).textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                        }
                        CopyButton(text: translation)
                    }
                }
                if block.confidence < 0.5 {
                    Text("This was hard to read, so a character may be wrong.").font(.ui(.footnote)).foregroundStyle(Ink.secondary)
                }
                if !words.isEmpty {
                    SectionTitle(text: "Words in the course", trailing: "\(words.count)")
                    LazyVStack(spacing: 0) {
                        ForEach(words) { w in
                            if let at = Catalog.wordIndex[w.id] {
                                Button { open = w } label: { HitRow(word: w, level: at.book.level, name: at.book.name, lesson: at.lesson.number) }.buttonStyle(.press)
                                if w.id != words.last?.id { RowLine().padding(.leading, 86).padding(.trailing, 2) }
                            }
                        }
                    }
                    .glassCard(radius: 26)
                }
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 24)
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Ink.paper)
        .presentationDragIndicator(.visible)
        .sheet(item: $open) { WordSheet(word: $0) }
        .task {
            translation = block.translated == block.text ? block.translation : nil
            if translation == nil, translator.state == .ready { translation = try? await translator.translate([block.text])[block.text] }
        }
        .onDisappear { Speech.shared.stop() }
    }

    /// The course's words in a text, each once, in the order they come. The course is in simplified characters, so
    /// traditional ones are looked up as those.
    static func words(in text: String) -> [Word] {
        let simple = text.applyingTransform(StringTransform("Hant-Hans"), reverse: false) ?? text
        var seen = Set<String>()
        return Bubble.words(simple).compactMap { Dialogue.byHanzi[$0] }.filter { seen.insert($0.id).inserted }
    }

    #if DEBUG
    static func selfCheck() {
        assert(words(in: "我明天想去图书馆学习。").map(\.hanzi) == words(in: "我明天想去圖書館學習。").map(\.hanzi), "Traditional words")
        assert(words(in: "我明天想去图书馆学习。").contains { $0.hanzi == "明天" } && words(in: "Wi-Fi 龘").isEmpty, "Course words in a text")
    }
    #endif
}

/// Everything read in a picture, in order, to copy.
struct AllText: View {
    let blocks: [TextBlock]
    let translator: Translator
    @State private var opened: TextBlock?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("All the text").font(.display(22)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    CopyButton(text: blocks.map { [$0.text, $0.translation].compactMap { $0 }.joined(separator: "\n") }.joined(separator: "\n\n"))
                }
                LazyVStack(spacing: 0) {
                    ForEach(blocks) { b in
                        Button { opened = b } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(b.text).font(.reading(b.text, 20)).multilineTextAlignment(.leading)
                                    if let t = b.translation { Text(t).font(.ui(.subheadline)).foregroundStyle(Ink.secondary).multilineTextAlignment(.leading) }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12).contentShape(.rect)
                            .accessibilityElement(children: .combine)
                        }
                        .buttonStyle(.press)
                        if b.id != blocks.last?.id { RowLine().padding(.leading, 16).padding(.trailing, 2) }
                    }
                }
                .glassCard(radius: 26)
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 24)
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Ink.paper)
        .presentationDragIndicator(.visible)
        .sheet(item: $opened) { TextSheet(block: $0, translator: translator) }
    }
}

extension Font {
    /// Chinese from outside the course: the app's own face only if it has every character (it is cut down to the course's),
    /// else the system's, rather than two faces in one sentence.
    static func reading(_ text: String, _ size: CGFloat) -> Font {
        let font = CTFontCreateWithName("LXGW WenKai GB" as CFString, size, nil)
        let han = Array(String(String.UnicodeScalarView(text.unicodeScalars.filter { $0.properties.isIdeographic })).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: han.count)
        return han.isEmpty || CTFontGetGlyphsForCharacters(font, han, &glyphs, han.count) ? .han(size) : .system(size: UIFontMetrics(forTextStyle: .title1).scaledValue(for: size))
    }
}
