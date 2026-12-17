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
            Group {
                Section {
                    row(.all, icon: "bookmark", tint: Color(hex: Palette.tangerine), subtitle: "Every saved word", count: shown.count)
                } header: {
                    PageHeader(eyebrow: "\(shown.count) \(shown.count == 1 ? "word" : "words")", title: "Saved", pose: .fan)
                        .textCase(nil).padding(.horizontal, -16).padding(.bottom, 10)
                }
                Section {
                    // Default: no swipe, it can't be renamed or deleted.
                    row(.standard, icon: "folder", tint: Color(hex: Palette.accent), subtitle: words(counts[WordList.defaultID, default: 0]), count: nil)
                    ForEach(lists) { list in
                        row(.list(list), icon: list.symbol, tint: CollectionTint.color(list.color), subtitle: words(counts[list.id, default: 0]), count: nil)
                            .swipeActions {
                                // Icons only, as Messages does. Not role: .destructive, which would take the row away before the alert is answered.
                                Button { confirmDelete(list) } label: { Glyph.image("trash", size: 24, white: true) }.tint(.red).accessibilityLabel("Delete")
                                Button { editing = .edit(list) } label: { Glyph.image("pencil", size: 24, white: true) }.tint(.gray).accessibilityLabel("Edit")
                            }
                            .contextMenu {
                                Button { editing = .edit(list) } label: { Label("Edit", menuGlyph: "pencil") }
                                Button(role: .destructive) { confirmDelete(list) } label: { Label("Delete", menuGlyph: "trash") }
                            }
                    }
                    Button { editing = .new } label: {
                        HStack(spacing: 8) { Glyph("plus"); Text("New Collection").font(.ui(.headline, .heavy)) }
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .foregroundStyle(Palette.accentInk)
                } header: {
                    SectionTitle(text: "Collections", trailing: "\(lists.count + 1)")
                        .textCase(nil).padding(.horizontal, -16).padding(.bottom, 4)
                } footer: {
                    Text(lists.isEmpty ? "Group saved words to review them together." : "Swipe left on a collection to edit or delete it.").font(.ui(.footnote))
                }
            }
            .listRowBackground(RaisedRow())
            .listRowSeparator(.hidden)
        }
        .listRowSpacing(8)
        .listStyle(.insetGrouped)
        .listSectionSpacing(24)
        .modifier(ReadableList())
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
                    Text(pick.title).font(.ui(.headline, .heavy)).lineLimit(1)
                    Text(subtitle).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                if let count {
                    Text("\(count)").font(.display(20, .heavy)).monospacedDigit()
                }
                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
            }
            .padding(.top, 8).padding(.bottom, 12)
            .contentShape(.rect)
        }
        .navigationLinkIndicatorVisibility(.hidden)
        .foregroundStyle(Ink.label)
    }
}

/// A List row drawn as a raised card of its own.
private struct RaisedRow: View {
    var body: some View {
        // As round as the section, which clips its first and last rows.
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        ZStack {
            shape.fill(Ink.cardEdge)
            shape.fill(Ink.card).overlay { shape.strokeBorder(Ink.cardEdge, lineWidth: 2) }.padding(.bottom, GlassCard.depth)
        }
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
                PageHeader(eyebrow: "\(words.count) \(words.count == 1 ? "word" : "words")", title: pick.title, pose: .fan)
                if words.isEmpty {
                    VStack(spacing: 10) {
                        LiveBaobao(.searching, size: 96)
                        Text("No words here yet").font(.ui(.headline, .heavy))
                        Text("Open any word and tap the bookmark to save it.")
                            .font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36).padding(.horizontal, 24)
                    .glassCard()
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(words.enumerated()), id: \.element.1.word.id) { i, pair in
                            if i > 0 { Divider().overlay(Ink.separator).padding(.leading, 84).padding(.trailing, 2) }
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
                        Text(word.pinyin).font(.pinyin(.headline, .bold))
                        Text(word.meaning).font(.ui(.subheadline, .semibold)).lineLimit(1)
                        Text("\(book.name) · Lesson \(lesson.number)").font(.ui(.caption, .semibold)).foregroundStyle(Ink.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.press)
            SpeakButton(text: word.hanzi, size: 36, plain: true)
            // From All it unsaves the word; from a collection it leaves that one, unsaved if it was the last.
            Button {
                withAnimation(.smooth) { Progress.save(word.id, in: pick.id.map { id in saved.inLists.filter { $0 != id } } ?? [], context: context) }
            } label: { IconView(icon: .bookmark, size: 26).frame(width: 36, height: 36).contentShape(.rect) }
            .buttonStyle(.press)
            .accessibilityLabel("Remove \(word.hanzi) from \(pick.title)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .foregroundStyle(Ink.label)
    }
}

/// The bookmark on a word's sheet, filled while the word is saved. It opens SaveMenu.
struct SaveButton: View {
    @Binding var picking: Bool
    @Query private var saved: [SavedWord]

    init(wordId: String, picking: Binding<Bool>) {
        _picking = picking
        _saved = Query(filter: #Predicate<SavedWord> { $0.wordId == wordId && $0.savedAt != nil })
    }

    var body: some View {
        let mine = saved.first?.inLists ?? []
        Button { picking.toggle() } label: { IconView(icon: mine.isEmpty ? .save : .bookmark, size: 26) }
            .accessibilityLabel(mine.isEmpty ? "Save" : "Saved")
            .sensoryFeedback(.selection, trigger: mine.count)
    }
}

/// Where a word is saved: Default and each collection, ticked while the word is in it, and a new one.
/// Ticking one saves the word; unticking the last unsaves it. Laid over the word's page, just under SaveButton,
/// rather than a popover: closing, that shrank its white glass into the button, which then jumped to its own grey, and
/// opened from anywhere else its shadow greyed the whole page.
struct SaveMenu: View {
    let wordId: String
    @Binding var picking: Bool
    @Query private var saved: [SavedWord]
    @Query(filter: #Predicate<WordList> { !$0.removed }, sort: \WordList.created) private var lists: [WordList]
    @Environment(\.modelContext) private var context
    @State private var naming = false

    init(wordId: String, picking: Binding<Bool>) {
        self.wordId = wordId
        _picking = picking
        _saved = Query(filter: #Predicate<SavedWord> { $0.wordId == wordId && $0.savedAt != nil })
    }

    var body: some View {
        let mine = saved.first?.inLists ?? []
        ZStack(alignment: .topLeading) {
            if picking {
                // Anywhere else on the page closes it.
                Color.clear.contentShape(.rect).onTapGesture { picking = false }.accessibilityHidden(true)
                // Stays open, so several collections tick in one go.
                VStack(alignment: .leading, spacing: 6) {
                    Text("Save to").font(.display(18, .black, relativeTo: .headline)).padding(.horizontal, 16).accessibilityAddTraits(.isHeader)
                    // Scrolls only when there are too many to show; the height cuts a row in half, so it's plain there are more.
                    ViewThatFits(in: .vertical) {
                        choices(mine)
                        ScrollView { choices(mine) }
                    }
                    .frame(maxHeight: 325)
                    .fixedSize(horizontal: false, vertical: true)
                    Button { naming = true } label: {
                        HStack(spacing: 8) { Glyph("plus"); Text("New Collection").font(.ui(.headline, .heavy)) }
                            .foregroundStyle(Palette.accentInk)
                            .frame(maxWidth: .infinity, minHeight: 46)
                    }
                    .buttonStyle(SoftStyle(radius: 16))
                    .padding(.horizontal, 14).padding(.bottom, GlassCard.depth)
                }
                .padding(.vertical, 16)
                .frame(width: 290)
                .foregroundStyle(Ink.label)
                .glassEffect(.regular.tint(Ink.card.opacity(0.7)), in: .rect(cornerRadius: 30, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(Ink.cardEdge, lineWidth: 2).allowsHitTesting(false) }
                .shadow(color: .black.opacity(0.1), radius: 14, y: 6)
                .padding(.leading, 16)
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
                .accessibilityAction(.escape) { picking = false }
                .transition(.scale(scale: 0.2, anchor: UnitPoint(x: 0.12, y: 0)).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.82), value: picking)
        .sheet(isPresented: $naming) {
            // The word is saved to the new collection.
            CollectionEditor(title: "New Collection", name: "", icon: "folder", color: nil) {
                Progress.save(wordId, in: mine + [Progress.addList($0, icon: $1, color: $2, in: context).id], context: context)
            }
        }
    }

    private func choices(_ mine: [String]) -> some View {
        VStack(spacing: 0) {
            choice("Default", WordList.defaultID, "folder", Color(hex: Palette.accent), mine)
            ForEach(lists) { list in
                Ink.separator.frame(height: 2).padding(.leading, 66)
                choice(list.name, list.id, list.symbol, CollectionTint.color(list.color), mine)
            }
        }
    }

    /// A collection, with a green tick while the word is in it.
    private func choice(_ name: String, _ id: String, _ symbol: String, _ tint: Color?, _ mine: [String]) -> some View {
        let on = mine.contains(id)
        return Button { Progress.save(wordId, in: on ? mine.filter { $0 != id } : mine + [id], context: context) } label: {
            HStack(spacing: 14) {
                CollectionIcon(symbol: symbol, tint: tint, size: 36)
                Text(name).font(.ui(.headline, .heavy)).lineLimit(1)
                Spacer(minLength: 8)
                ZStack {
                    Circle().strokeBorder(Ink.cardEdge, lineWidth: 2.5)
                    if on { CheckTick(size: 13).foregroundStyle(.white).frame(width: 26, height: 26).background(Color(hex: Palette.grass), in: .circle) }
                }
                .frame(width: 26, height: 26)
            }
            .padding(.horizontal, 16).padding(.top, 9).padding(.bottom, 12)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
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
                            .font(.ui(.title3, .bold)).multilineTextAlignment(.center)
                            .focused($typing).submitLabel(.done)
                            .padding(.vertical, 12)
                            .background {
                                let box = RoundedRectangle(cornerRadius: 16, style: .continuous)
                                box.fill(Ink.card).overlay { box.strokeBorder(typing ? Color(hex: Palette.accent) : Ink.cardEdge, lineWidth: 2.5) }
                            }
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Ink.group)
                }
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 12) {
                        swatch(nil)
                        ForEach(CollectionTint.all, id: \.key) { swatch($0.key) }
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Ink.group)
                } header: { Text("Color").font(.ui(.headline, .heavy)) }
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                        ForEach(WordList.icons, id: \.self) { s in
                            Button { icon = s } label: {
                                Glyph(s, size: 26)
                                    .frame(width: 44, height: 44)
                                    .background(s == icon ? CollectionTint.color(color) ?? Ink.label : Ink.fill, in: .circle)
                                    .foregroundStyle(s == icon ? (color == nil ? Ink.card : .white) : Ink.label)
                            }
                            .buttonStyle(.press)
                            .accessibilityAddTraits(s == icon ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Ink.group)
                } header: { Text("Icon").font(.ui(.headline, .heavy)) }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Ink.paper)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { CloseButton() }
                // Not .confirmationAction, which puts the icon on a filled circle of its own.
                ToolbarItem(placement: .topBarTrailing) {
                    Button { done(clean, icon, color); dismiss() } label: {
                        IconView(icon: .check, size: 24).saturation(clean.isEmpty ? 0 : 1).opacity(clean.isEmpty ? 0.4 : 1)
                    }
                    .disabled(clean.isEmpty)
                    .accessibilityLabel("Done")
                }
            }
            .sensoryFeedback(.selection, trigger: icon + (color ?? ""))
        }
        .presentationBackground(Ink.paper)
        .onAppear { typing = name.isEmpty }
    }

    /// A colour to pick; nil is plain ink. The picked one has a ring.
    private func swatch(_ key: String?) -> some View {
        let on = key == color
        return Button { color = key } label: {
            Circle().fill(CollectionTint.color(key) ?? Ink.fill)
                .overlay { if key == nil { Glyph("slash", size: 20).foregroundStyle(Ink.secondary) } }
                .frame(width: 34, height: 34)
                .padding(4)
                .overlay { Circle().strokeBorder(on ? Ink.label : .clear, lineWidth: 2.5) }
        }
        .buttonStyle(.press)
        .accessibilityLabel(key?.capitalized ?? "No color")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// The colours a collection can take, from the app's palette. The keys are stored and synced.
enum CollectionTint {
    static let all: [(key: String, color: Color)] = [("red", Palette.cherry), ("orange", Palette.tangerine), ("yellow", 0xffc800), ("green", Palette.grass),
        ("mint", 0x5fe0b7), ("teal", Palette.teal), ("blue", Palette.sky), ("indigo", Palette.indigo), ("purple", Palette.grape), ("pink", Palette.rose),
        ("brown", 0xa5673f), ("gray", 0x8e9aa0)].map { ($0.0, Color(hex: $0.1)) }
    /// Nil for no colour, or a key this build doesn't know (it came by sync).
    static func color(_ key: String?) -> Color? { all.first { $0.key == key }?.color }
}

/// A collection's icon on its rounded tile: tinted when it has a colour, plain ink otherwise.
struct CollectionIcon: View {
    let symbol: String
    let tint: Color?
    let size: CGFloat

    var body: some View {
        Glyph.image(symbol, size: (size * 0.6).rounded())
            .foregroundStyle(tint == nil ? Ink.label : .white)
            .frame(width: size, height: size)
            // A solid tile on a darker lower edge, like the buttons.
            .background(tint ?? Ink.fill, in: .rect(cornerRadius: size * 0.3, style: .continuous))
            .background {
                let shape = RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                shape.fill(tint ?? Ink.dayOff).overlay(shape.fill(.black.opacity(tint == nil ? 0 : 0.22))).offset(y: size * 0.07)
            }
    }
}
