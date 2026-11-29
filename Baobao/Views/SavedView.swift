import SwiftUI
import SwiftData

/// Words the learner saved from a word's sheet, newest first. Opened from the menu.
struct SavedView: View {
    @Query(filter: #Predicate<SavedWord> { $0.savedAt != nil }, sort: \SavedWord.savedAt, order: .reverse) private var saved: [SavedWord]
    @Environment(\.modelContext) private var context
    @AppStorage(Settings.version) private var versionRaw = HSKVersion.v3.rawValue
    @State private var open: Word?

    var body: some View {
        // Only the course in use (HSK 2.0 or 3.0); words from a course the app no longer has are left out.
        let prefix = (HSKVersion(rawValue: versionRaw) ?? .v3).prefix
        let words = saved.filter { $0.wordId.hasPrefix(prefix) }.compactMap { Catalog.wordIndex[$0.wordId] }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "\(words.count) \(words.count == 1 ? "word" : "words")", title: "Saved")
                if words.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bookmark").font(.title2.weight(.semibold)).foregroundStyle(Palette.tone(1))
                            .frame(width: 56, height: 56).background(Ink.fill, in: .circle)
                        Text("No saved words yet").font(.headline)
                        Text("Open any word and tap the bookmark to keep it here.")
                            .font(.subheadline).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36).padding(.horizontal, 24)
                    .glassCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(words.enumerated()), id: \.element.word.id) { i, entry in
                            if i > 0 { Divider().overlay(Ink.separator).padding(.leading, 84) }
                            row(entry.word, lesson: entry.lesson, book: entry.book)
                        }
                    }
                    .glassCard()
                }
            }
            .page()
        }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $open) { WordSheet(word: $0) }
    }

    private func row(_ word: Word, lesson: Lesson, book: Book) -> some View {
        HStack(spacing: 12) {
            Button { open = word } label: {
                HStack(spacing: 14) {
                    Text(word.hanzi).font(.han(word.hanzi.count > 2 ? 22 : 28)).lineLimit(1).minimumScaleFactor(0.5).frame(width: 58)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.pinyin).font(.headline)
                        Text(word.meaning).font(.subheadline).lineLimit(1)
                        Text("HSK \(book.level) · Lesson \(lesson.number)").font(.caption).foregroundStyle(Ink.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            SpeakButton(text: word.hanzi, size: 36)
            Button("Remove \(word.hanzi) from Saved", systemImage: "bookmark.fill") {
                withAnimation(.smooth) { Progress.setSaved(word.id, false, in: context) }
            }
            .labelStyle(.iconOnly)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Palette.tone(1))
            .frame(width: 36, height: 36)
            .background(Ink.fill, in: .circle)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .foregroundStyle(Ink.label)
    }
}
