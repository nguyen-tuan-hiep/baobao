import SwiftUI
import SwiftData

/// The saved words' collections, one under another: All (every saved word) first, then Default and the learner's. Opened from the menu.
struct SavedView: View {
    @Query(filter: #Predicate<SavedWord> { $0.savedAt != nil }) private var saved: [SavedWord]
    @Query(filter: #Predicate<WordList> { !$0.removed }, sort: \WordList.created) private var lists: [WordList]
    @Environment(\.modelContext) private var context
    @State private var editing: Editing?

    /// The editor sheet: a new collection, or one being edited.
    private enum Editing: Identifiable {
        case new, edit(WordList)
        var id: String { if case .edit(let l) = self { l.id } else { "new" } }
    }

    var body: some View {
        // Only the HSK 3.0 course; words from a course the app no longer has are left out.
        let prefix = Catalog.prefix
        let shown = saved.filter { $0.wordId.hasPrefix(prefix) && Catalog.wordIndex[$0.wordId] != nil }
        let counts = shown.reduce(into: [String: Int]()) { counts, word in
            for id in word.inLists { counts[id, default: 0] += 1 }
        }
        // A grouped List: its page and cards are the app's own paper and white, and iOS still draws the swipe
        // and its grey highlight on the row.
        List {
            Section {
                row(.all, icon: "bookmark", tint: nil, subtitle: "Every word in your collections", count: shown.count)
            } header: {
                PageHeader(eyebrow: "\(shown.count) \(shown.count == 1 ? "word" : "words")", title: "Saved")
                    .textCase(nil).padding(.horizontal, -16).padding(.bottom, 10)
            }
            Section {
                // Default: no swipe, it can't be renamed or deleted.
                row(.standard, icon: "tray", tint: nil, subtitle: words(counts[WordList.defaultID, default: 0]), count: nil)
                ForEach(lists) { list in
                    row(.list(list), icon: list.symbol, tint: CollectionTint.color(list.color), subtitle: words(counts[list.id, default: 0]), count: nil)
                        .swipeActions {
                            // Icons only, as Messages does. Not role: .destructive, which would take the row away before the alert is answered.
                            Button { confirmDelete(list) } label: { Image(systemName: "trash") }.tint(.red).accessibilityLabel("Delete")
                            Button { editing = .edit(list) } label: { Image(systemName: "pencil") }.tint(.gray).accessibilityLabel("Edit")
                        }
                        .contextMenu {
                            Button("Edit", systemImage: "pencil") { editing = .edit(list) }
                            Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete(list) }
                        }
                }
                Button { editing = .new } label: {
                    Label("New Collection", systemImage: "plus").font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .foregroundStyle(Ink.secondary)
            } header: {
                SectionTitle(text: "Collections", trailing: "\(lists.count + 1)")
                    .textCase(nil).padding(.horizontal, -16).padding(.bottom, 4)
            } footer: {
                Text(lists.isEmpty ? "Group saved words to review them together." : "Swipe left on a collection to edit or delete it.")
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
        .sheet(item: $editing) { e in
            switch e {
            case .new: CollectionEditor(title: "New Collection", name: "", icon: "folder", color: nil) { Progress.addList($0, icon: $1, color: $2, in: context) }
            case .edit(let list): CollectionEditor(title: "Edit Collection", name: list.name, icon: list.symbol, color: CollectionTint.color(list.color) == nil ? nil : list.color) {
                    Progress.edit(list, name: $0, icon: $1, color: $2)
                }
            }
        }
    }

    private func words(_ n: Int) -> String {
        return "\(n) \(n == 1 ? "word" : "words")"
    }

    private func confirmDelete(_ list: WordList) {
        // The same centred alert as Erase All Progress, not a popover pointing at the row.
        confirmDestructive("Delete “\(list.name)”?", message: "Words that are in no other collection are unsaved.", action: "Delete Collection") {
            withAnimation(.smooth) { Progress.remove(list, in: context) }
        }
    }

    private func row(_ pick: Pick, icon: String, tint: Color?, subtitle: String, count: Int?) -> some View {
        // A NavigationLink, so the List draws the system's grey, rounded highlight on the row being swiped or tapped.
        NavigationLink { SavedWordsView(pick: pick) } label: {
            HStack(spacing: 14) {
                CollectionIcon(symbol: icon, tint: tint, size: 40)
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

/// All, Default, or one of the learner's collections.
enum Pick: Hashable {
    case all, standard, list(WordList)
    var title: String {
        switch self { case .all: "All"; case .standard: "Default"; case .list(let l): l.name }
    }
    /// The collection's id; nil for All.
    var id: String? {
        switch self { case .all: nil; case .standard: WordList.defaultID; case .list(let l): l.id }
    }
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
            return pick.id.map(s.inLists.contains) ?? true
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
                    LazyVStack(spacing: 0) {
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
            // From All it unsaves the word; from a collection it leaves that one, unsaved if it was the last.
            Button("Remove \(word.hanzi) from \(pick.title)", systemImage: "bookmark.fill") {
                withAnimation(.smooth) { Progress.save(word.id, in: pick.id.map { id in saved.inLists.filter { $0 != id } } ?? [], context: context) }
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

/// The bookmark on a word's sheet: Default and each collection, ticked while the word is in it, and a new one.
/// Ticking one saves the word; unticking the last unsaves it.
struct SaveMenu: View {
    let wordId: String
    @Query private var saved: [SavedWord]
    @Query(filter: #Predicate<WordList> { !$0.removed }, sort: \WordList.created) private var lists: [WordList]
    @Environment(\.modelContext) private var context
    @State private var naming = false

    init(wordId: String) {
        self.wordId = wordId
        _saved = Query(filter: #Predicate<SavedWord> { $0.wordId == wordId && $0.savedAt != nil })
    }

    var body: some View {
        let row = saved.first { $0.wordId == wordId }
        let mine = row?.inLists ?? []
        let isSaved = !mine.isEmpty
        Menu {
            Group {
                toggle("Default", WordList.defaultID, mine)
                ForEach(lists) { toggle($0.name, $0.id, mine) }
            }
            // The menu stays open, so several collections tick in one go.
            .menuActionDismissBehavior(.disabled)
            Button("New Collection…", systemImage: "plus") { naming = true }
        } label: {
            Label(isSaved ? "Saved" : "Save", systemImage: isSaved ? "bookmark.fill" : "bookmark")
        }
        .sensoryFeedback(.selection, trigger: mine.count)
        .sheet(isPresented: $naming) {
            // The word is saved to the new collection.
            CollectionEditor(title: "New Collection", name: "", icon: "folder", color: nil) {
                Progress.save(wordId, in: mine + [Progress.addList($0, icon: $1, color: $2, in: context).id], context: context)
            }
        }
    }
    /// A button with a fixed icon column: a Toggle adds its checkmark only when selected, which shifts the menu.
    private func toggle(_ name: String, _ id: String, _ mine: [String]) -> some View {
        let on = mine.contains(id)
        return Button(name, systemImage: on ? "checkmark" : "circle") {
            Progress.save(wordId, in: on ? mine.filter { $0 != id } : mine + [id], context: context)
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Names a collection and picks its colour and icon.
struct CollectionEditor: View {
    let title: String
    @State var name: String
    @State var icon: String
    @State var color: String?
    let done: (_ name: String, _ icon: String, _ color: String?) -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var typing: Bool

    var body: some View {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 16) {
                        CollectionIcon(symbol: icon, tint: CollectionTint.color(color), size: 76)
                        TextField("Name", text: $name)
                            .font(.title3.weight(.semibold)).multilineTextAlignment(.center)
                            .focused($typing).submitLabel(.done)
                            .padding(.vertical, 12).background(Ink.fill, in: .rect(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.vertical, 8)
                }
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 12) {
                        swatch(nil)
                        ForEach(CollectionTint.all, id: \.key) { swatch($0.key) }
                    }
                    .padding(.vertical, 8)
                }
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                        ForEach(WordList.icons, id: \.self) { s in
                            Button { icon = s } label: {
                                Image(systemName: s).font(.system(size: 18, weight: .semibold))
                                    .frame(width: 44, height: 44)
                                    .background(s == icon ? CollectionTint.color(color) ?? Ink.label : Ink.fill, in: .circle)
                                    .foregroundStyle(s == icon ? (color == nil ? Ink.card : .white) : Ink.label)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(s == icon ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { done(clean, icon, color); dismiss() }.disabled(clean.isEmpty)
                }
            }
            .sensoryFeedback(.selection, trigger: icon + (color ?? ""))
        }
        .onAppear { typing = name.isEmpty }
    }

    /// A colour to pick; nil is plain ink. The picked one has a ring.
    private func swatch(_ key: String?) -> some View {
        let on = key == color
        return Button { color = key } label: {
            Circle().fill(CollectionTint.color(key) ?? Ink.fill)
                .overlay { if key == nil { Image(systemName: "circle.slash").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ink.secondary) } }
                .frame(width: 34, height: 34)
                .padding(4)
                .overlay { Circle().strokeBorder(on ? Ink.label : .clear, lineWidth: 2.5) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(key?.capitalized ?? "No color")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The colours a collection can take: system colours, which shift for dark mode.
enum CollectionTint {
    static let all: [(key: String, color: Color)] = [("red", .red), ("orange", .orange), ("yellow", .yellow), ("green", .green),
        ("mint", .mint), ("teal", .teal), ("blue", .blue), ("indigo", .indigo), ("purple", .purple), ("pink", .pink),
        ("brown", .brown), ("gray", .gray)]
    /// Nil for no colour, or a key this build doesn't know (it came by sync).
    static func color(_ key: String?) -> Color? { all.first { $0.key == key }?.color }
}

/// A collection's icon on its rounded tile: tinted when it has a colour, plain ink otherwise.
struct CollectionIcon: View {
    let symbol: String
    let tint: Color?
    let size: CGFloat

    var body: some View {
        Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint ?? Ink.label)
            .frame(width: size, height: size)
            .background(tint.map { $0.opacity(0.16) } ?? Ink.fill, in: .rect(cornerRadius: size * 0.3, style: .continuous))
            .contentTransition(.symbolEffect(.replace))
    }
}
