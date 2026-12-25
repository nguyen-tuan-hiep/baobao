import SwiftUI

/// Every Mandarin syllable in a table, initials down the side and finals along the top; both stay put as it scrolls.
/// Four dots under a syllable tell which tones it has. Tapping one opens it, to hear each tone.
struct PinyinChartView: View {
    @State private var query = ""
    @State private var open: Syllable?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 12) {
            SearchField(text: $query, prompt: "zhang, zhang3, lü", focused: $focused)
                .readable()
            if query.trimmingCharacters(in: .whitespaces).isEmpty { ChartTable { open = $0 } } else { results }
        }
        .padding(.top, 8)
        .foregroundStyle(Ink.label)
        .background(Ink.paper)
        .navigationTitle("Pinyin chart")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $open) { SyllableSheet(syllable: $0) }
    }

    private var results: some View {
        let hits = Catalog.syllables.filter { $0.matches(query) }
        return ScrollView {
            if hits.isEmpty {
                VStack(spacing: 10) {
                    LiveMascot(.searching, size: 96)
                    Text("No such syllable").font(.ui(.headline, .heavy))
                    Text("Type its letters, with a tone number if you like: zhang3.")
                        .font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 32).padding(.top, 40)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 14) {
                    ForEach(hits) { s in
                        Button { open = s } label: { SyllableCell(syllable: s).frame(maxWidth: .infinity, minHeight: 68) }
                            .buttonStyle(SoftStyle(radius: 20))
                    }
                }
                .page()
            }
        }
        .scrollDismissesKeyboard(.immediately)
    }
}

/// A syllable over its tone dots: the tone's colour where a character has it, grey where none does.
private struct SyllableCell: View {
    let syllable: Syllable
    var body: some View {
        VStack(spacing: 5) {
            Text(syllable.id).font(.pinyin(.body, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
            // One Canvas, not four Circles: the chart shows a few hundred of these at once.
            Canvas { g, _ in
                for t in 1...4 {
                    g.fill(Circle().path(in: CGRect(x: CGFloat(t - 1) * 9, y: 0, width: 6, height: 6)),
                           with: .color(syllable.tones[t - 1].isEmpty ? Ink.separator : Palette.tone(t)))
                }
            }
            .frame(width: 33, height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(syllable.id)
        .accessibilityValue("Tones " + (1...4).filter { !syllable.tones[$0 - 1].isEmpty }.map(String.init).joined(separator: ", "))
    }
}

private struct ChartTable: View {
    let open: (Syllable) -> Void
    private static let cell = CGSize(width: 66, height: 56), side: CGFloat = 46
    private static let rows = Dictionary(grouping: Catalog.syllables, by: \.initial).mapValues { Dictionary(uniqueKeysWithValues: $0.map { ($0.final, $0) }) }
    /// The finals by the vowel they start with.
    private static let groups: [(vowel: Character, finals: [String])] = "aoeiuü".map { v in (v, Catalog.finals.filter { $0.first == v }) }

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                Section {
                    ForEach(Catalog.initials, id: \.self) { initial in row(initial) }
                } header: { header }
            }
            .frame(width: Self.side + Self.cell.width * CGFloat(Catalog.finals.count))
        }
        .defaultScrollAnchor(.topLeading)
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .top)
        .scrollDismissesKeyboard(.immediately)
        .overlay(alignment: .top) { Ink.separator.frame(height: 2) }
    }

    private var header: some View {
        HStack(spacing: 0) {
            stuck("")
            ForEach(Self.groups, id: \.vowel) { group in
                HStack(spacing: 0) {
                    ForEach(group.finals, id: \.self) { f in
                        Text(f).font(.pinyin(.subheadline, .heavy)).foregroundStyle(Palette.accentInk).lineLimit(1).minimumScaleFactor(0.7)
                            .frame(width: Self.cell.width, height: 40)
                    }
                }
                .background(shade(group.vowel))
            }
        }
        .frame(height: 40)
        .background(Ink.paper)
        .overlay(alignment: .bottom) { Ink.separator.frame(height: 2) }
        .accessibilityHidden(true)
    }

    private func row(_ initial: String) -> some View {
        HStack(spacing: 0) {
            stuck(initial.isEmpty ? "–" : initial)
            ForEach(Self.groups, id: \.vowel) { group in
                HStack(spacing: 0) {
                    ForEach(group.finals, id: \.self) { f in
                        if let s = Self.rows[initial]?[f] {
                            Button { open(s) } label: {
                                SyllableCell(syllable: s).frame(width: Self.cell.width, height: Self.cell.height).contentShape(.rect)
                            }
                            .buttonStyle(.press)
                        } else { Color.clear.frame(width: Self.cell.width, height: Self.cell.height) }
                    }
                }
                .background(shade(group.vowel))
            }
        }
        .overlay(alignment: .bottom) { Ink.separator.frame(height: 1) }
    }

    /// Every other vowel's columns on a faint grey, to keep a place in the table.
    private func shade(_ vowel: Character) -> Color { "oiü".contains(vowel) ? Ink.group : .clear }

    /// The first column, held at the left edge while the rest slides under it.
    private func stuck(_ text: String) -> some View {
        Text(text).font(.pinyin(.headline, .heavy)).foregroundStyle(Palette.accentInk)
            .frame(width: Self.side).frame(maxHeight: .infinity)
            .background(Ink.paper)
            .overlay(alignment: .trailing) { Ink.separator.frame(width: 2) }
            .visualEffect { view, g in view.offset(x: max(0, -g.frame(in: .scrollView(axis: .horizontal)).minX)) }
            .zIndex(1)
            .accessibilityHidden(true)
    }
}

/// A syllable in each of its tones, with the characters read that way.
private struct SyllableSheet: View {
    let syllable: Syllable
    /// The tone being read.
    @State private var heard: Int?

    var body: some View {
        let s = syllable
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.id).font(.display(48, .black))
                        Text(s.initial.isEmpty ? "Final \(s.final), no initial" : "Initial \(s.initial) · Final \(s.final)")
                            .font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                    }
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    CloseButton().frame(width: 44, height: 44).background(Ink.fill, in: .circle).buttonStyle(.press)
                }
                Grid(horizontalSpacing: 12, verticalSpacing: 16) {
                    GridRow { card(s, 1); card(s, 2) }
                    GridRow { card(s, 3); card(s, 4) }
                    if !s.tones[4].isEmpty { GridRow { card(s, 5).gridCellColumns(2) } }
                }
                Button { readAll() } label: { HStack(spacing: 8) { SpeakerMark(plays: 0, size: 20); Text("Listen to all") } }.buttonStyle(.inkPillFull)
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 24)
            .foregroundStyle(Ink.label)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(470), .large])
        .presentationBackground(Ink.paper)
        .onDisappear { Speech.shared.stop() }
    }

    private func card(_ s: Syllable, _ tone: Int) -> some View {
        let chars = s.tones[tone - 1]
        let on = heard == tone
        return Button { read([tone]) } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tone == 5 ? "Neutral" : "Tone \(tone)").font(.ui(.footnote, .heavy)).foregroundStyle(Ink.secondary)
                    Text(s.marked(tone)).font(.pinyin(.title2, .heavy)).foregroundStyle(chars.isEmpty ? Ink.tertiary : Palette.tone(tone))
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                if let first = chars.first {
                    VStack(spacing: 2) {
                        Text(String(first)).font(.han(32))
                        if chars.count > 1 { Text(chars.dropFirst()).font(.han(15)).foregroundStyle(Ink.secondary) }
                    }
                } else { Text("No word").font(.ui(.footnote, .bold)).foregroundStyle(Ink.tertiary) }
            }
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: tone == 5 ? 64 : 88)
        }
        // Being read: the card takes its tone's colour.
        .buttonStyle(SoftStyle(tint: on ? [Palette.cherry, Palette.tangerine, Palette.grass, Palette.sky, 0x8e9aa0][tone - 1] : nil))
        .disabled(chars.isEmpty)
        .accessibilityLabel(chars.isEmpty ? "Tone \(tone), no word" : "\(tone == 5 ? "Neutral tone" : "Tone \(tone)"), \(chars.prefix(1))")
        .accessibilityHint(chars.isEmpty ? "" : "Reads it aloud")
    }

    private func readAll() { read((1...5).filter { !syllable.tones[$0 - 1].isEmpty }) }

    /// A tone is read through its first character, which the voice knows how to say.
    private func read(_ tones: [Int]) {
        heard = nil
        Speech.shared.say(tones.map { String(syllable.tones[$0 - 1].prefix(1)) }) { i in heard = i.map { tones[$0] } }
    }
}
