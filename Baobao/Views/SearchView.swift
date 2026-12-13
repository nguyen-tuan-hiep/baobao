import SwiftUI

/// Find any word in the current course by hanzi, pinyin or its Vietnamese meaning (tone marks and diacritics optional).
struct SearchView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var open: Word?
    @FocusState private var focused: Bool

    var body: some View {
        let prefix = Catalog.prefix
        let q = query.trimmingCharacters(in: .whitespaces)
        let hits = Self.search(q, prefix: prefix)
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
                        .font(.footnote.weight(.semibold)).foregroundStyle(Ink.tertiary)
                        .padding(.leading, 6)
                    LazyVStack(spacing: 0) {
                        ForEach(hits, id: \.word.id) { hit in
                            Button { open = hit.word } label: { HitRow(word: hit.word, level: hit.book.level, name: hit.book.name, lesson: hit.lesson.number) }
                                .buttonStyle(.plain)
                            if hit.word.id != hits.last?.word.id { Divider().padding(.leading, 86) }
                        }
                    }
                    .glassCard(radius: 26)
                }
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 16).padding(.vertical, 8)
        }
        .scrollDismissesKeyboard(.immediately)
        .safeAreaInset(edge: .top, spacing: 0) {
            SearchField(text: $query, focused: $focused) { dismiss() }
                .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 12)
                .background(Ink.paper)
        }
        .background(Ink.paper)
        .task { focused = true }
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

    private static func fold(_ s: String) -> String { plain(s).replacingOccurrences(of: " ", with: "") }

    /// Without case or diacritics, so "may tinh" finds "máy tính". Đ is a letter of its own, not a d with a mark, so
    /// folding leaves it: it is mapped by hand.
    private static func plain(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "d")
    }

    private static let index: [SearchEntry] = Catalog.wordIndex.values.map {
        SearchEntry(
            word: $0.word,
            lesson: $0.lesson,
            book: $0.book,
            foldedPinyin: fold($0.word.pinyin),
            foldedMeaning: plain($0.word.meaning),
            length: $0.word.hanzi.count
        )
    }

    static func search(_ query: String, prefix: String) -> [(word: Word, lesson: Lesson, book: Book)] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        let fq = fold(q)
        let mq = plain(q)
        let matches = index.filter { e in
            e.word.id.hasPrefix(prefix)
                && (e.word.hanzi.contains(q) || e.foldedPinyin.contains(fq) || e.foldedMeaning.contains(mq))
        }
        // Exact hits first, then shorter words, then by course order.
        return matches.sorted {
            let a = $0.word.hanzi == q || $0.foldedPinyin == fq, b = $1.word.hanzi == q || $1.foldedPinyin == fq
            if a != b { return a }
            if $0.length != $1.length { return $0.length < $1.length }
            return $0.word.id < $1.word.id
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
                .background(Palette.level(level).opacity(0.4), in: .rect(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(word.pinyin).font(.display(17, .bold, relativeTo: .headline))
                Text(word.meaning).font(.subheadline).foregroundStyle(Ink.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(name).font(.caption.weight(.semibold))
                Text("Lesson \(lesson)").font(.caption)
            }
            .monospacedDigit().foregroundStyle(Ink.tertiary)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// The search field: a soft white pill, no outline, that lifts a little while typing; with a clear button and Cancel.
private struct SearchField: View {
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    let cancel: () -> Void

    var body: some View {
        let on = focused.wrappedValue
        HStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(on ? Ink.label : Ink.tertiary)
                TextField("Search", text: $text, prompt: Text("你好, ni hao, xin chào").foregroundStyle(Ink.tertiary))
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Ink.label)
                    .focused(focused)
                    .submitLabel(.search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !text.isEmpty {
                    Button("Clear", systemImage: "xmark.circle.fill") { text = "" }
                        .labelStyle(.iconOnly)
                        .font(.system(size: 18))
                        .foregroundStyle(Ink.tertiary)
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .background(Ink.card, in: .rect(cornerRadius: 26, style: .continuous))
            .shadow(color: Ink.cardShadow, radius: on ? 16 : 10, y: 4)
            .contentShape(.rect)
            .onTapGesture { focused.wrappedValue = true }

            Button("Cancel", action: cancel)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Ink.label)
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
            BaobaoMark(mood: mood, live: true).frame(width: 96, height: 96)
            VStack(spacing: 6) {
                Text(title).font(.display(22)).multilineTextAlignment(.center)
                Text(detail).font(.callout).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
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
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Ink.fill, in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
