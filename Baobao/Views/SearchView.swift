import SwiftUI

/// Find any word in the current course by hanzi, pinyin (tone marks optional) or English.
struct SearchView: View {
    @AppStorage(Settings.version) private var versionRaw = HSKVersion.v3.rawValue
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var open: Word?
    @FocusState private var focused: Bool

    var body: some View {
        let prefix = (HSKVersion(rawValue: versionRaw) ?? .v3).prefix
        let hits = Self.search(query, prefix: prefix)
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(hits, id: \.word.id) { hit in
                        Button { open = hit.word } label: { HitRow(word: hit.word, level: hit.book.level) }
                            .buttonStyle(.plain)
                        if hit.word.id != hits.last?.word.id { Divider().padding(.leading, 18) }
                    }
                }
                .glassCard(radius: 26)
                .opacity(hits.isEmpty ? 0 : 1)
                .overlay {
                    if hits.isEmpty {
                        VStack(spacing: 10) {
                            BaobaoMark(mood: .idle, live: true).frame(width: 84, height: 84)
                            Text(query.isEmpty ? "Type hanzi, pinyin or English." : "No word matches “\(query)”.")
                                .font(.callout).foregroundStyle(Ink.secondary)
                        }
                        .padding(.top, 60)
                    }
                }
                .foregroundStyle(Ink.label)
                .padding(16)
            }
            .background(Ink.paper)
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "你好, ni hao, hello")
            .searchFocused($focused)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .task { focused = true }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done", systemImage: "xmark") { dismiss() } } }
            .sheet(item: $open) { WordSheet(word: $0) }
        }
    }

    private struct SearchEntry {
        let word: Word
        let lesson: Lesson
        let book: Book
        let foldedPinyin: String
        let lowerMeaning: String
        let length: Int
    }

    private static func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).replacingOccurrences(of: " ", with: "")
    }

    private static let index: [SearchEntry] = Catalog.wordIndex.values.map {
        SearchEntry(
            word: $0.word,
            lesson: $0.lesson,
            book: $0.book,
            foldedPinyin: fold($0.word.pinyin),
            lowerMeaning: $0.word.meaning.lowercased(),
            length: $0.word.hanzi.count
        )
    }

    static func search(_ query: String, prefix: String) -> [(word: Word, lesson: Lesson, book: Book)] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        let fq = fold(q)
        let lq = q.lowercased()
        let matches = index.filter { e in
            e.word.id.hasPrefix(prefix)
                && (e.word.hanzi.contains(q) || e.foldedPinyin.contains(fq) || e.lowerMeaning.contains(lq))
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
    var body: some View {
        HStack(spacing: 14) {
            Text(word.hanzi).font(.han(26)).frame(minWidth: 56, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(word.pinyin).font(.subheadline.weight(.semibold))
                Text(word.meaning).font(.footnote).foregroundStyle(Ink.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            Text("HSK \(level)").font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
