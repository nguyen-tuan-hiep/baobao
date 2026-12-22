import SwiftUI

/// Find any word in the current course by hanzi, pinyin or its Vietnamese meaning (tone marks and diacritics optional).
struct SearchView: View {
    @Binding var path: NavigationPath
    @State private var query = ""
    @State private var open: Word?
    @FocusState private var focused: Bool
    @State private var onScreen = false
    /// The tab is open and the keyboard on its way: the field already looks ready, with Cancel.
    @State private var opening = true

    var body: some View {
        let prefix = Catalog.prefix
        let q = query.trimmingCharacters(in: .whitespaces)
        let hits = Self.search(q, prefix: prefix)
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if q.isEmpty {
                        Prompt(mood: .thinking, title: "Find any word", detail: "Search by hanzi, pinyin or Vietnamese.\nTone marks and diacritics are optional.") {
                            HStack(spacing: 8) {
                                ForEach(["你好", "xie xie", "cam on"], id: \.self) { s in
                                    Button(s) { query = s }.buttonStyle(Chip())
                                }
                            }
                        }
                    } else if hits.isEmpty {
                        Prompt(mood: .sad, title: "No match for “\(q)”", detail: "Check the spelling, or try the Vietnamese meaning.") { EmptyView() }
                    } else {
                        Text(hits.count == 80 ? "Top 80 words" : hits.count == 1 ? "1 word" : "\(hits.count) words")
                            .font(.ui(.footnote, .bold)).foregroundStyle(Ink.tertiary)
                            .padding(.leading, 6)
                        LazyVStack(spacing: 0) {
                            ForEach(hits, id: \.word.id) { hit in
                                Button { open = hit.word } label: { HitRow(word: hit.word, level: hit.book.level, name: hit.book.name, lesson: hit.lesson.number) }
                                    .buttonStyle(.press)
                                if hit.word.id != hits.last?.word.id { Divider().padding(.leading, 86).padding(.trailing, 2) }
                            }
                        }
                        .glassCard(radius: 26)
                    }
                }
                .foregroundStyle(Ink.label)
                .readable().padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.immediately)
            .safeAreaInset(edge: .top, spacing: 0) {
                SearchField(text: $query, focused: $focused, opening: $opening, magnifier: false)
                    .readable().padding(.top, 4).padding(.bottom, 12)
                    .background(Ink.paper)
            }
            .background(Ink.paper)
            .rootChrome(.search)
            .appDestinations()
        }
        // Each time the tab opens: ready to type, unless a page is open on it.
        // After the tab's own transition: the keyboard coming up in the middle of it dropped frames.
        .onAppear {
            opening = path.isEmpty
            Task { try? await Task.sleep(for: .milliseconds(350)); if path.isEmpty && onScreen && opening { focused = true } else { opening = false } }
            onScreen = true
        }
        .onChange(of: focused) { if focused { opening = false } }
        // Out of sight, so Cancel is there from the first frame next time.
        .onDisappear { onScreen = false; opening = path.isEmpty }
        .sheet(item: $open) { WordSheet(word: $0) }
    }

    private struct SearchEntry {
        let word: Word
        let lesson: Lesson
        let book: Book
        let foldedPinyin: String
        let foldedMeaning: String
        let length: Int
    }

    /// Pinyin by its letters alone, so "nu er", "nuer" and "nv'er" all find nǚ'ér. No pinyin has a v: it is typed for ü.
    private nonisolated static func fold(_ s: String) -> String {
        plain(s).filter { $0.isLetter || $0.isNumber }.replacingOccurrences(of: "v", with: "u")
    }

    /// Without case or diacritics, so "may tinh" finds "máy tính". Đ is a letter of its own, not a d with a mark, so
    /// folding leaves it: it is mapped by hand.
    private nonisolated static func plain(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "d")
    }

    /// Builds the index ahead, off the main thread: folding every word held up the first letter typed.
    nonisolated static func warm() { _ = index.count }

    private nonisolated static let index: [SearchEntry] = Catalog.wordIndex.values.map {
        SearchEntry(
            word: $0.word,
            lesson: $0.lesson,
            book: $0.book,
            foldedPinyin: fold($0.word.pinyin),
            foldedMeaning: plain($0.word.meaning),
            length: $0.word.hanzi.count
        )
    }

    #if DEBUG
    static func selfCheck() {
        for q in ["nu er", "nuer", "nǚ'ér", "nv er", "女儿", "con gái"] {
            assert(search(q, prefix: Catalog.prefix).contains { $0.word.hanzi == "女儿" }, q)
        }
        assert(search("'", prefix: Catalog.prefix).isEmpty)
        let found = search("a", prefix: Catalog.prefix).filter { $0.word.hanzi.count == 1 && fold($0.word.pinyin) != "a" }.map(\.word.id)
        assert(found == found.sorted { $0.compare($1, options: .numeric) == .orderedAscending }, "search: course order")
    }
    #endif

    static func search(_ query: String, prefix: String) -> [(word: Word, lesson: Lesson, book: Book)] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        let fq = fold(q)
        let mq = plain(q)
        let matches = index.filter { e in
            e.word.id.hasPrefix(prefix)
                && (e.word.hanzi.contains(q) || !fq.isEmpty && e.foldedPinyin.contains(fq) || e.foldedMeaning.contains(mq))
        }
        // Exact hits first, then shorter words, then by course order.
        return matches.sorted {
            let a = $0.word.hanzi == q || $0.foldedPinyin == fq, b = $1.word.hanzi == q || $1.foldedPinyin == fq
            if a != b { return a }
            if $0.length != $1.length { return $0.length < $1.length }
            // Numbers as numbers: word 2 of a lesson before word 10.
            return $0.word.id.compare($1.word.id, options: .numeric) == .orderedAscending
        }
        .prefix(80).map { ($0.word, $0.lesson, $0.book) }
    }
}

private struct HitRow: View {
    let word: Word
    let level: Int
    let name: String
    let lesson: Int
    var body: some View {
        HStack(spacing: 14) {
            // The tile carries the level's pastel, so the list reads by level at a glance.
            Text(word.hanzi).font(.han(word.hanzi.count > 2 ? 20 : 26)).lineLimit(1).minimumScaleFactor(0.6)
                .padding(4)
                .frame(width: 56, height: 56)
                .background(Ink.fill, in: .rect(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(word.pinyin).font(.pinyin(.headline, .heavy))
                Text(word.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(name).font(.ui(.caption, .bold))
                Text("Lesson \(lesson)").font(.ui(.caption, .semibold))
            }
            .monospacedDigit().foregroundStyle(Ink.tertiary)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// The search field: a soft white pill, no outline, that lifts a little while typing; with a clear button and Cancel.
struct SearchField: View {
    @Binding var text: String
    var prompt = "你好, ni hao, xin chào"
    var focused: FocusState<Bool>.Binding
    /// Shows the field as being typed in before the keyboard is up.
    var opening: Binding<Bool> = .constant(false)
    /// Off on the Search tab, whose bar already shows the magnifier.
    var magnifier = true

    var body: some View {
        let on = focused.wrappedValue || opening.wrappedValue
        HStack(spacing: 14) {
            HStack(spacing: 10) {
                if magnifier { IconView(icon: .search, size: 24) }
                TextField("Search", text: $text, prompt: Text(prompt).foregroundStyle(Ink.tertiary))
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Ink.label)
                    .focused(focused)
                    .submitLabel(.search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !text.isEmpty {
                    Button { text = "" } label: { Glyph("clear", size: 22) }.buttonStyle(.press)
                        .accessibilityLabel("Clear")
                        .foregroundStyle(Ink.tertiary)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background {
                let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
                shape.fill(Ink.card).overlay { shape.strokeBorder(on ? Color(hex: Palette.accent) : Ink.cardEdge, lineWidth: 2.5) }
            }
            .contentShape(.rect)
            .onTapGesture { focused.wrappedValue = true }

            // Puts the keyboard away, which covers the tab bar.
            if on {
                Button("Cancel") { text = ""; opening.wrappedValue = false; focused.wrappedValue = false }
                    .font(.ui(.headline)).foregroundStyle(Palette.accentInk)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.22), value: text.isEmpty)
        .animation(.snappy(duration: 0.22), value: on)
    }
}

/// The centred mascot, heading and hint shown before typing and when nothing matches.
private struct Prompt<Extra: View>: View {
    let mood: Mood
    let title: String
    let detail: String
    @ViewBuilder let extra: Extra
    var body: some View {
        VStack(spacing: 16) {
            LiveBaobao(mood: mood, size: 104)
            VStack(spacing: 6) {
                Text(title).font(.display(22)).multilineTextAlignment(.center)
                Text(detail).font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            }
            extra.padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 56)
    }
}

private struct Chip: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ui(.headline)).foregroundStyle(Palette.accentInk)
            .padding(.horizontal, 16).padding(.vertical, 10)
            .modifier(GlassCard(radius: 16, pressed: configuration.isPressed))
    }
}
