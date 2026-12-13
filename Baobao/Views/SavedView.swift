import SwiftUI
import SwiftData

/// The saved words' collections, one under another: All (every saved word) first, then the learner's. Opened from the menu.
struct SavedView: View {
    @Query(filter: #Predicate<SavedWord> { $0.savedAt != nil }) private var saved: [SavedWord]
    @Query(filter: #Predicate<WordList> { !$0.removed }, sort: \WordList.created) private var lists: [WordList]
    @Environment(\.modelContext) private var context
    @State private var naming: Naming?
    @State private var name = ""

    /// The name alert: a new collection, or a new name for one.
    private enum Naming: Equatable { case new, rename(WordList) }

    var body: some View {
        // Only the HSK 3.0 course; words from a course the app no longer has are left out.
        let prefix = Catalog.prefix
        let shown = saved.filter { $0.wordId.hasPrefix(prefix) && Catalog.wordIndex[$0.wordId] != nil }
        // A grouped List: its page and cards are the app's own paper and white, and iOS still draws the swipe
        // and its grey highlight on the row.
        List {
            Section {
                row(.all, icon: "bookmark", subtitle: "Every word you saved", count: shown.count)
            } header: {
                PageHeader(eyebrow: "\(shown.count) \(shown.count == 1 ? "word" : "words")", title: "Saved")
                    .textCase(nil).padding(.horizontal, -16).padding(.bottom, 10)
            }
            Section {
                ForEach(lists) { list in
                    let n = shown.count { $0.inLists.contains(list.id) }
                    row(.list(list), icon: "folder", subtitle: "\(n) \(n == 1 ? "word" : "words")", count: nil)
                        .swipeActions {
                            // Icons only, as Messages does. Not role: .destructive, which would take the row away before the alert is answered.
                            Button { confirmDelete(list) } label: { Image(systemName: "trash") }.tint(.red).accessibilityLabel("Delete")
                            Button { name = list.name; naming = .rename(list) } label: { Image(systemName: "pencil") }.tint(.gray).accessibilityLabel("Rename")
                        }
                        .contextMenu {
                            Button("Rename", systemImage: "pencil") { name = list.name; naming = .rename(list) }
                            Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete(list) }
                        }
                }
                Button { name = ""; naming = .new } label: {
                    Label("New Collection", systemImage: "plus").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .foregroundStyle(Ink.secondary)
            } header: {
                SectionTitle(text: "Collections", trailing: lists.isEmpty ? nil : "\(lists.count)")
                    .textCase(nil).padding(.horizontal, -16).padding(.bottom, 4)
            } footer: {
                Text(lists.isEmpty ? "Group saved words to review them together." : "Swipe left to rename or delete.")
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(24)
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 0, for: .scrollContent)
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .alert(naming == .new ? "New Collection" : "Rename Collection", isPresented: Binding(get: { naming != nil }, set: { if !$0 { naming = nil } })) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button(naming == .new ? "Create" : "Save") {
                let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !clean.isEmpty else { return }
                switch naming {
                case .new: Progress.addList(clean, in: context)
                case .rename(let list): Progress.rename(list, to: clean)
                case nil: break
                }
            }
            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func confirmDelete(_ list: WordList) {
        // The same centred alert as Erase All Progress, not a popover pointing at the row.
        confirmDestructive("Delete “\(list.name)”?", message: "Its words stay saved in All.", action: "Delete Collection") {
            withAnimation(.smooth) { Progress.remove(list, in: context) }
        }
    }

    private func row(_ pick: Pick, icon: String, subtitle: String, count: Int?) -> some View {
        // A NavigationLink, so the List draws the system's grey, rounded highlight on the row being swiped or tapped.
        NavigationLink { SavedWordsView(pick: pick) } label: {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                    .frame(width: 40, height: 40).background(Ink.fill, in: .rect(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(pick.title).font(.headline).lineLimit(1)
                    Text(subtitle).font(.subheadline).foregroundStyle(Ink.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                if let count {
                    Text("\(count)").font(.display(20, .heavy)).monospacedDigit()
                }
            }
            .padding(.vertical, 6)
            .contentShape(.rect)
            // The separator starts under the name, past the icon.
            .alignmentGuide(.listRowSeparatorLeading) { d in d[.leading] + 54 }
        }
        .foregroundStyle(Ink.label)
        .listRowSeparatorTint(Ink.separator)
    }
}

/// All, or one of the learner's collections.
enum Pick: Hashable {
    case all, list(WordList)
    var title: String { if case .list(let l) = self { l.name } else { "All" } }
}

/// The words of All or of one collection, newest first.
struct SavedWordsView: View {
    let pick: Pick
    @Query(filter: #Predicate<SavedWord> { $0.savedAt != nil }, sort: \SavedWord.savedAt, order: .reverse) private var saved: [SavedWord]
    @Environment(\.modelContext) private var context
    @State private var open: Word?

    var body: some View {
        let prefix = Catalog.prefix
        let words = saved.filter { s in
            guard s.wordId.hasPrefix(prefix) else { return false }
            if case .list(let l) = pick { return s.inLists.contains(l.id) }
            return true
        }
        .compactMap { s in Catalog.wordIndex[s.wordId].map { (s, $0) } }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "\(words.count) \(words.count == 1 ? "word" : "words")", title: pick.title)
                if words.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bookmark").font(.title2.weight(.semibold)).foregroundStyle(Palette.tone(1))
                            .frame(width: 56, height: 56).background(Ink.fill, in: .circle)
                        Text("No words here yet").font(.headline)
                        Text("Open any word and tap the bookmark to save it.")
                            .font(.subheadline).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36).padding(.horizontal, 24)
                    .glassCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(words.enumerated()), id: \.element.1.word.id) { i, pair in
                            if i > 0 { Divider().overlay(Ink.separator).padding(.leading, 84) }
                            row(pair.1.word, lesson: pair.1.lesson, book: pair.1.book, saved: pair.0)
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

    private func row(_ word: Word, lesson: Lesson, book: Book, saved: SavedWord) -> some View {
        HStack(spacing: 12) {
            Button { open = word } label: {
                HStack(spacing: 14) {
                    Text(word.hanzi).font(.han(word.hanzi.count > 2 ? 22 : 28)).lineLimit(1).minimumScaleFactor(0.5).frame(width: 58)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(word.pinyin).font(.headline)
                        Text(word.meaning).font(.subheadline).lineLimit(1)
                        Text("\(book.name) · Lesson \(lesson.number)").font(.caption).foregroundStyle(Ink.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            SpeakButton(text: word.hanzi, size: 36)
            // From All it unsaves the word; from a collection it only leaves that one.
            Button("Remove \(word.hanzi) from \(pick.title)", systemImage: "bookmark.fill") {
                withAnimation(.smooth) {
                    if case .list(let l) = pick { Progress.setSaved(word.id, true, in: saved.inLists.filter { $0 != l.id }, context: context) }
                    else { Progress.setSaved(word.id, false, context: context) }
                }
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

/// The bookmark on a word's sheet: Saved (All) and each collection, ticked while the word is in it, and a new one.
struct SaveMenu: View {
    let wordId: String
    @Query(filter: #Predicate<SavedWord> { $0.savedAt != nil }) private var saved: [SavedWord]
    @Query(filter: #Predicate<WordList> { !$0.removed }, sort: \WordList.created) private var lists: [WordList]
    @Environment(\.modelContext) private var context
    @State private var naming = false
    @State private var name = ""

    var body: some View {
        let row = saved.first { $0.wordId == wordId }
        let isSaved = row != nil
        let mine = row?.inLists ?? []
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        Menu {
            Group {
                // Off unsaves it from every collection too.
                Toggle("Saved", systemImage: "bookmark", isOn: Binding(get: { isSaved }, set: { Progress.setSaved(wordId, $0, in: mine, context: context) }))
                if !lists.isEmpty {
                    Section("Collections") {
                        ForEach(lists) { list in
                            Toggle(list.name, isOn: Binding(get: { mine.contains(list.id) }, set: { on in
                                Progress.setSaved(wordId, true, in: on ? mine + [list.id] : mine.filter { $0 != list.id }, context: context)
                            }))
                        }
                    }
                }
            }
            // The menu stays open, so several collections tick in one go.
            .menuActionDismissBehavior(.disabled)
            Button("New Collection…", systemImage: "plus") { name = ""; naming = true }
        } label: {
            Label(isSaved ? "Saved" : "Save", systemImage: isSaved ? "bookmark.fill" : "bookmark")
        }
        .sensoryFeedback(.selection, trigger: mine.count + (isSaved ? 1 : 0))
        .alert("New Collection", isPresented: $naming) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) {}
            Button("Create") {
                guard !clean.isEmpty else { return }
                Progress.setSaved(wordId, true, in: mine + [Progress.addList(clean, in: context).id], context: context)
            }
            .disabled(clean.isEmpty)
        } message: {
            Text("The word is saved to it.")
        }
    }
}
