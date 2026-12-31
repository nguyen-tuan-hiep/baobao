import SwiftUI
import SwiftData

/// The saved words' collections, one under another: All (every saved word) first, then Default and the learner's. Opened from the menu.
struct SavedView: View {
    @Query(filter: #Predicate<SavedWord> { $0.savedAt != nil }) private var saved: [SavedWord]
    @Query(filter: #Predicate<WordList> { !$0.removed }, sort: \WordList.created) private var lists: [WordList]
    @Environment(\.modelContext) private var context
    @State private var editing: Editing?
    /// Picking collections to delete several, or all, at once. Default can't be deleted, so it isn't picked.
    @State private var selecting = false
    @State private var picked: Set<String> = []
    @State private var opened: Pick?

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
        // Raised rows in a ScrollView, held to edit or delete. Not a List: beside the iPad sidebar a List took
        // the sidebar's width only at the end of its slide, and jumped.
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                PageHeader(eyebrow: counted(shown.count, "word"), title: "Saved", pose: .saved)
                    .padding(.bottom, 8)
                card(row(.all, icon: "bookmark", tint: Color(hex: Palette.tangerine), subtitle: "Every saved word", count: shown.count))
                    .disabled(selecting).opacity(selecting ? 0.5 : 1)
                collectionsTitle.padding(.vertical, 8)
                // Default: it can't be renamed or deleted.
                card(row(.standard, icon: "folder", tint: Color(hex: Palette.accent), subtitle: counted(counts[WordList.defaultID, default: 0], "word"), count: nil))
                    .disabled(selecting).opacity(selecting ? 0.5 : 1)
                ForEach(lists) { list in
                    card(row(.list(list), icon: list.symbol, tint: CollectionTint.color(list.color), subtitle: counted(counts[list.id, default: 0], "word"), count: nil),
                         picked: selecting && picked.contains(list.id))
                        .contextMenu {
                            Button { editing = .edit(list) } label: { Label("Edit", menuGlyph: "pencil") }
                            Button(role: .destructive) { confirmDelete(list) } label: { Label("Delete", menuGlyph: "trash") }
                        }
                        .rowSwipe(!selecting, [
                            RowAction(glyph: "pencil", label: "Edit", color: Color(hex: Palette.accent)) { editing = .edit(list) },
                            .delete { confirmDelete(list) },
                        ])
                }
                card(Button { editing = .new } label: {
                    HStack(spacing: 8) { Glyph("plus"); Text("New Collection").font(.ui(.headline, .heavy)) }
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .foregroundStyle(Palette.accentInk))
                .disabled(selecting).opacity(selecting ? 0.5 : 1)
                if !selecting {
                    Text(lists.isEmpty ? "Group saved words to review them together." : "Swipe a collection left to edit or delete it. Tap Select to delete several.")
                        .font(.ui(.footnote)).foregroundStyle(Ink.secondary)
                        .padding(.horizontal, 16).padding(.top, 4)
                }
            }
            .page()
        }
        .contentMargins(.bottom, selecting ? 80 : 0, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: picked)
        .overlay(alignment: .bottom) {
            if selecting {
                SelectActions(total: lists.count, picked: picked.count, toggleAll: toggleAll, delete: confirmDeletePicked)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationDestination(item: $opened) { SavedWordsView(pick: $0).eventSky() }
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

    /// "Collections", with the controls to pick collections and delete them. Default can't be, so isn't counted.
    private var collectionsTitle: some View {
        HStack(alignment: .center) {
            Text("Collections").font(.display(22, .heavy)).foregroundStyle(Ink.label).accessibilityAddTraits(.isHeader)
            Spacer()
            SelectBar(selecting: $selecting, total: lists.count, picked: picked.count, shown: lists.count + 1, toggleAll: toggleAll, delete: confirmDeletePicked)
        }
        .padding(.top, 8)
        .onChange(of: selecting) { picked = [] }
    }

    private func toggleAll() {
        withAnimation(.smooth(duration: 0.2)) { picked = picked.count == lists.count ? [] : Set(lists.map(\.id)) }
    }

    private func confirmDeletePicked() {
        let doomed = lists.filter { picked.contains($0.id) }
        let n = doomed.count
        confirmDestructive(n == 1 ? "Delete “\(doomed[0].name)”?" : n == lists.count ? "Delete all collections?" : "Delete \(n) collections?",
                           message: "Words that are in no other collection are unsaved.", action: n == 1 ? "Delete Collection" : "Delete \(n) Collections") {
            withAnimation(.smooth) {
                for list in doomed { Progress.remove(list, in: context) }
                picked = []
                selecting = false
            }
        }
    }

    private func confirmDelete(_ list: WordList) {
        // The same centred alert as Erase All Progress, not a popover pointing at the row.
        confirmDestructive("Delete “\(list.name)”?", message: "Words that are in no other collection are unsaved.", action: "Delete Collection") {
            withAnimation(.smooth) { Progress.remove(list, in: context) }
        }
    }

    /// One raised row.
    private func card(_ content: some View, picked: Bool = false) -> some View {
        content.padding(.horizontal, 16).padding(.vertical, 6).background(RaisedRow(picked: picked))
    }

    /// One button for both states, so entering Select only swaps the chevron for a pick mark: swapping in another
    /// view made each row fade out and back in.
    private func row(_ pick: Pick, icon: String, tint: Color?, subtitle: String, count: Int?) -> some View {
        let list: WordList? = if case .list(let l) = pick { l } else { nil }
        let on = list.map { picked.contains($0.id) } ?? false
        return Button {
            if selecting, let list {
                withAnimation(.smooth(duration: 0.2)) { picked.toggle(list.id) }
            } else { opened = pick }
        } label: {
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
                Group {
                    if selecting && list != nil { PickMark(on: on) } else { Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary) }
                }
                .frame(width: 26)
            }
            .padding(.top, 8).padding(.bottom, 12)
            .contentShape(.rect)
        }
        // The system's press dimmed the whole row for a moment on every pick.
        .buttonStyle(StillStyle())
        .foregroundStyle(Ink.label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A row drawn as a raised card of its own.
struct RaisedRow: View {
    /// Picked while selecting: edged in the accent, so the picked rows read at a glance.
    var picked = false
    var body: some View {
        // As round as the section, which clips its first and last rows.
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        // Picked: tinted as the review's Easy button, a pale face on a stronger edge.
        let face = picked ? GlassCard.pastel(Palette.sky, 0.16, 0.2) : Ink.card
        let edge = picked ? GlassCard.pastel(Palette.sky, 0.5, 0.5) : Ink.cardEdge
        ZStack {
            shape.fill(edge)
            shape.fill(face).overlay { shape.strokeBorder(edge, lineWidth: 2) }.padding(.bottom, GlassCard.depth)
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
    /// Picking words to remove several at once.
    @State private var selecting = false
    @State private var picked: Set<String> = []

    var body: some View {
        let prefix = Catalog.prefix
        let words = saved.filter { s in
            guard s.wordId.hasPrefix(prefix) else { return false }
            return pick.id.map(s.inLists.contains) ?? true
        }
        .compactMap { s in Catalog.wordIndex[s.wordId].map { (s, $0) } }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: counted(words.count, "word"), title: pick.title, pose: .saved)
                if words.isEmpty {
                    VStack(spacing: 10) {
                        LiveMascot(.searching, size: 96)
                        Text("No words here yet").font(.ui(.headline, .heavy))
                        Text("Open any word and tap the bookmark to save it.")
                            .font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36).padding(.horizontal, 24)
                    .glassCard()
                } else {
                    HStack {
                        Text("Words").font(.display(22, .heavy)).foregroundStyle(Ink.label).accessibilityAddTraits(.isHeader)
                        Spacer()
                        SelectBar(selecting: $selecting, total: words.count, picked: picked.count, toggleAll: { toggleAll(words.map(\.0)) }, delete: { confirmRemove(words.map(\.0)) }, verb: "Remove")
                    }
                    .padding(.bottom, -6)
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
        .contentMargins(.bottom, selecting ? 80 : 0, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: picked)
        .overlay(alignment: .bottom) {
            if selecting {
                SelectActions(total: words.count, picked: picked.count, verb: "Remove", toggleAll: { toggleAll(words.map(\.0)) }, delete: { confirmRemove(words.map(\.0)) })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: selecting) { picked = [] }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $open) { WordSheet(word: $0) }
    }

    private func toggleAll(_ all: [SavedWord]) {
        withAnimation(.smooth(duration: 0.2)) { picked = picked.count == all.count ? [] : Set(all.map(\.wordId)) }
    }

    private func confirmRemove(_ all: [SavedWord]) {
        let doomed = all.filter { picked.contains($0.wordId) }
        let n = doomed.count
        let what = counted(n, "word")
        confirmDestructive(pick.id == nil ? "Unsave \(what)?" : "Remove \(what) from \(pick.title)?",
                           message: pick.id == nil ? "They leave every collection." : "Words that are in no other collection are unsaved.",
                           action: n == 1 ? "Remove Word" : "Remove \(n) Words") {
            withAnimation(.smooth) {
                for s in doomed { remove(s) }
                picked = []
                selecting = false
            }
        }
    }

    private func row(_ word: Word, lesson: Lesson, book: Book, saved: SavedWord) -> some View {
        let on = picked.contains(word.id)
        return HStack(spacing: 12) {
            Button {
                if selecting { withAnimation(.smooth(duration: 0.2)) { picked.toggle(word.id) } } else { open = word }
            } label: {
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
            .accessibilityAddTraits(selecting && on ? .isSelected : [])
            if selecting {
                // Where the speaker and bookmark are, so the row doesn't move.
                PickMark(on: on).frame(width: 84, alignment: .trailing)
                    .onTapGesture { withAnimation(.smooth(duration: 0.2)) { picked.toggle(word.id) } }
            } else {
                SpeakButton(text: word.hanzi, size: 36, plain: true)
                // From All it unsaves the word; from a collection it leaves that one, unsaved if it was the last.
                Button { withAnimation(.smooth) { remove(saved) } } label: { IconView(icon: .bookmark, size: 26).frame(width: 36, height: 36).contentShape(.rect) }
                .buttonStyle(.press)
                .accessibilityLabel("Remove \(word.hanzi) from \(pick.title)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        // Picked: the pale blue of RaisedRow's picked face.
        .background(selecting && on ? GlassCard.pastel(Palette.sky, 0.16, 0.2) : .clear)
        .foregroundStyle(Ink.label)
        .rowSwipe(!selecting, [.delete("Remove") { withAnimation(.smooth) { remove(saved) } }])
        // Inside the card: the row slides under its edge, not out over the page.
        .clipped()
    }

    /// From All it unsaves the word; from a collection it leaves that one.
    private func remove(_ s: SavedWord) {
        Progress.save(s.wordId, in: pick.id.map { id in s.inLists.filter { $0 != id } } ?? [], context: context)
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
        Button { picking.toggle() } label: {
            ZStack {
                IconView(icon: .save, size: 26).swaps(mine.isEmpty)
                IconView(icon: .bookmark, size: 26).swaps(!mine.isEmpty)
            }
            .animation(.smooth(duration: 0.3), value: mine.isEmpty)
        }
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
                    .padding(.horizontal, 14)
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
                            .animation(.smooth(duration: 0.25), value: [icon, color])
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
                                    .animation(.smooth(duration: 0.2), value: s == icon ? [color] : nil)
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
                .overlay { Circle().strokeBorder(Ink.label, lineWidth: 2.5).opacity(on ? 1 : 0) }
                .animation(.smooth(duration: 0.2), value: on)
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
        // In a stack that stays: another symbol grows in over the last.
        ZStack { Glyph.image(symbol, size: (size * 0.6).rounded()).id(symbol).transition(.scale(scale: 0.4).combined(with: .opacity)) }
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
