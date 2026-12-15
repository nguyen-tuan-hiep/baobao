import SwiftUI
import SwiftData

struct LessonsView: View {
    @Binding var path: NavigationPath
    let cards: [Card]
    @Environment(\.modelContext) private var context
    @State private var open: Set<String> = []
    @State private var opened = false

    var body: some View {
        let books = Catalog.books
        let learned = Set(cards.map(\.wordId))
        let next = Course.next(books, learned)
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PageHeader(eyebrow: "New HSK 3.0", title: "Lessons")
                    CourseHero(books: books, learned: learned, next: next)
                    HStack {
                        SectionTitle(text: "Levels")
                        Spacer()
                        LessonLayout.Switch()
                    }
                    // One grouped list, like iOS settings: rows split by hairlines, each opening into its lessons.
                    VStack(spacing: 0) {
                        ForEach(Array(books.enumerated()), id: \.element.id) { i, book in
                            if i > 0 { Divider().overlay(Ink.separator).padding(.leading, 72) }
                            LevelSection(book: book, learned: learned, isNext: book.id == next?.book.id, expanded: Binding {
                                open.contains(book.id)
                            } set: { on in
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { if on { open.insert(book.id) } else { open.remove(book.id) } }
                            }, setLesson: { lesson, done in
                                withAnimation(.smooth) { Progress.setLesson(lesson, done: done, cards: cards, in: context) }
                            })
                        }
                    }
                    .glassCard()
                    .clipShape(.rect(cornerRadius: 28, style: .continuous))
                }
                .foregroundStyle(Ink.label)
                .page()
            }
            .syncRefreshable()
            .background(Ink.paper)
            .rootChrome()
            .appDestinations()
            .onAppear { if !opened { opened = true; open = [next?.book.id ?? books[0].id] } }
        }
    }
}

/// The whole course at a glance, on the same sun-yellow glow tile as Home's Continue card, Baobao beside the button.
/// Progress and the next lesson over a painting: the whole course on Lessons, one level on its own page.
private struct CourseHero: View {
    let books: [Book]
    let learned: Set<String>
    let next: (lesson: Lesson, book: Book)?
    var tint = Palette.sun
    var art = "path-hero"

    var body: some View {
        let lessons = books.flatMap(\.lessons)
        let done = lessons.filter { $0.words.allSatisfy { learned.contains($0.id) } }.count
        let words = lessons.flatMap(\.words)
        let wordsDone = words.filter { learned.contains($0.id) }.count
        let share = Double(done) / Double(max(1, lessons.count))
        let percent = Int((share * 100).rounded())
        // Few words: the ring says how far along, the lesson says what's next. Counts of lessons and words live in Stats.
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().stroke(Glow.track(tint), lineWidth: 5)
                    Circle().trim(from: 0, to: max(0.02, share)).stroke(Glow.deep(tint), style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
                    Text("\(Text("\(percent)").font(.display(14, .heavy)))\(Text("%").font(.system(size: 9, weight: .bold)))")
                }
                .frame(width: 44, height: 44)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(percent) percent of the course complete, \(done) of \(lessons.count) lessons, \(wordsDone) of \(words.count) words")
                Text(next.map { "\($0.book.name) · Lesson \($0.lesson.number)" } ?? "\(done) of \(lessons.count) lessons")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary).monospacedDigit()
            }
            if let next {
                Text(next.lesson.title).font(.han(30)).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.6)
                    // Keeps the title clear of the painting's subject on the right.
                    .padding(.trailing, 140)
                NavigationLink(value: next.lesson) { Label("Continue", systemImage: "arrow.right").labelStyle(TrailingIcon()) }.buttonStyle(.inkPill)
            } else {
                // Finished: a title in the next lesson's place, so the card keeps its height and the painting shows whole.
                VStack(alignment: .leading, spacing: 4) {
                    Text("Course complete").font(.display(26, .heavy, relativeTo: .title)).lineLimit(1).minimumScaleFactor(0.7)
                    Text("\(wordsDone.formatted()) words learned").font(.subheadline).foregroundStyle(Ink.secondary).monospacedDigit()
                }
                // Above the painting's hills, clear of Baobao.
                .padding(.trailing, 160)
                .padding(.bottom, 64)
            }
        }
        .foregroundStyle(Ink.label)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .artTile(art, radius: 36)
    }
}

/// A level as a row that opens into its lessons, drawn as a path of stops. The caller sets it on a card.
private struct LevelSection: View {
    @AppStorage(LessonLayout.key) private var layout = LessonLayout.path
    let book: Book
    let learned: Set<String>
    let isNext: Bool
    @Binding var expanded: Bool
    let setLesson: (Lesson, Bool) -> Void

    var body: some View {
        let lessonsDone = book.lessons.filter { $0.words.allSatisfy { learned.contains($0.id) } }.count
        let words = book.lessons.flatMap(\.words)
        let wordsDone = words.filter { learned.contains($0.id) }.count
        let tint = Palette.levelHex(book.level)
        VStack(spacing: 0) {
            Button { expanded.toggle() } label: {
                HStack(spacing: 14) {
                    // The level's landmark, from its painting.
                    Color.clear.frame(width: 48, height: 48)
                        .overlay(alignment: .trailing) { Image(book.art).resizable().scaledToFill() }
                        .clipShape(.rect(cornerRadius: 13, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Ink.cardEdge, lineWidth: 1) }
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(book.name).font(.display(17, .heavy, relativeTo: .headline))
                            if isNext {
                                Text("Up next").font(.caption2.weight(.bold)).padding(.horizontal, 8).padding(.vertical, 3)
                                    .foregroundStyle(Ink.pillFG).background(Ink.pillBG, in: .capsule)
                            }
                        }
                        Text("\(lessonsDone) of \(book.lessons.count) lessons").font(.subheadline).foregroundStyle(Ink.secondary).monospacedDigit()
                    }
                    Spacer(minLength: 8)
                    // The share of the level's words learned.
                    let share = Double(wordsDone) / Double(max(1, words.count))
                    ZStack {
                        Circle().stroke(Glow.track(tint), lineWidth: 4)
                        if share > 0 {
                            Circle().trim(from: 0, to: share).stroke(Glow.deep(tint), style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
                        }
                        Text("\(Int((share * 100).rounded()))%").font(.caption2.weight(.bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                    }
                    .frame(width: 42, height: 42)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(wordsDone) of \(words.count) words learned")
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Ink.tertiary).rotationEffect(.degrees(expanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                .frame(minHeight: 64)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .softScroll()
            .accessibilityValue(expanded ? "Expanded" : "Collapsed")

            if expanded {
                Group {
                    if layout == .path {
                        // The lesson to do next on this level: the first not yet complete.
                        let current = book.lessons.first { !$0.words.allSatisfy { learned.contains($0.id) } }?.id
                        VStack(spacing: 6) {
                            ForEach(Array(book.lessons.enumerated()), id: \.element.id) { i, lesson in
                                PathStop(lesson: lesson, level: book.level, learned: learned, current: lesson.id == current, slot: i,
                                         setDone: { setLesson(lesson, $0) })
                            }
                        }
                        .padding(.horizontal, 14).padding(.top, 4).padding(.bottom, 22)
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            let list = book.lessons
                            ForEach(Array(list.enumerated()), id: \.element.id) { i, lesson in
                                NavigationLink(value: lesson) {
                                    LessonStop(lesson: lesson, level: book.level, learned: learned, first: i == 0, last: i == list.count - 1,
                                               setDone: { setLesson(lesson, $0) })
                                }
                                .buttonStyle(.plain)
                                .softScroll()
                            }
                        }
                        .padding(.bottom, 10)
                    }
                }
                // A short drop, not .move(edge: .top): that starts the list a whole list-height up, over the rows above.
                .transition(.opacity.combined(with: .offset(y: -10)))
            }
        }
        // Closing, the level below slides up over lessons still fading out; the edge hides them like a drawer.
        .clipped()
    }
}

/// One lesson on the level's winding path: a raised round stop that opens the lesson, its title beneath.
/// Done lessons are ticked in the level's colour; the current one wears a ring of its words learned, a Start bubble
/// and Baobao beside it; the rest wait in grey (still open to tap). Holding a stop marks the lesson done or not.
private struct PathStop: View {
    let lesson: Lesson
    let level: Int
    let learned: Set<String>
    let current: Bool
    let slot: Int
    let setDone: (Bool) -> Void
    @Environment(\.celebrate) private var celebrate
    @State private var markedDone = 0
    @State private var markedNotDone = 0

    /// The path swings right, back through the middle, left, and back: a gentle S.
    private static let swing: [CGFloat] = [0, 52, 78, 52, 0, -52, -78, -52]
    static func face(_ tint: UInt32) -> Color { Color(uiColor: UIColor(hex: tint).shifted(saturation: 2.2, brightness: 0.86)) }
    static func edge(_ tint: UInt32) -> Color { Color(uiColor: UIColor(hex: tint).shifted(saturation: 2.6, brightness: 0.66)) }
    private static let greyFace = Ink.dyn(0xe5e5ea, 0x3a3a3c), greyEdge = Ink.dyn(0xc7c7cc, 0x2a2a2c)

    var body: some View {
        let tint = Palette.levelHex(level)
        let done = lesson.words.filter { learned.contains($0.id) }.count
        let complete = done == lesson.words.count
        let x = Self.swing[slot % Self.swing.count]
        let lit = complete || current
        VStack(spacing: 6) {
            ZStack {
                if current {
                    Circle().stroke(Ink.fill, lineWidth: 6)
                    Circle().trim(from: 0, to: Double(done) / Double(max(1, lesson.words.count)))
                        .stroke(Self.face(tint), style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                }
                NavigationLink(value: lesson) {
                    Group {
                        if complete {
                            Image(systemName: "checkmark").font(.system(size: 24, weight: .black))
                        } else if current {
                            Image(systemName: "star.fill").font(.system(size: 26, weight: .black))
                        } else {
                            Text("\(lesson.number)").font(.display(22, .black)).monospacedDigit()
                        }
                    }
                    .foregroundStyle(lit ? Color.white : Ink.tertiary)
                    .frame(width: 66, height: 60)
                    .contentShape(.ellipse)
                }
                .buttonStyle(Chunky(face: lit ? Self.face(tint) : Self.greyFace, edge: lit ? Self.edge(tint) : Self.greyEdge, shape: Ellipse(), depth: 7))
                .padding(.top, 7)
            }
            .frame(width: current ? 90 : 66, height: current ? 90 : 67)
            .overlay(alignment: .top) {
                if current {
                    Text(done == 0 ? "Start" : "Continue")
                        .font(.footnote.weight(.heavy)).foregroundStyle(Self.face(tint))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Ink.card, in: .rect(cornerRadius: 10, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Ink.separator, lineWidth: 1.5) }
                        .fixedSize()
                        .offset(y: -34)
                }
            }
            Text(lesson.title).font(.han(15)).lineLimit(1).frame(maxWidth: 150)
                .foregroundStyle(lit ? Ink.label : Ink.secondary)
        }
        .padding(.top, current ? 30 : 0)
        .overlay(alignment: x > 0 ? .leading : .trailing) {
            // Baobao keeps the current lesson company on the open side of the path.
            if current {
                Image("baobao-books").resizable().scaledToFit().frame(width: 96, height: 96)
                    .offset(x: x > 0 ? -118 : 118, y: 10)
                    .accessibilityHidden(true)
            }
        }
        .offset(x: x)
        .frame(maxWidth: .infinity)
        .contextMenu {
            if complete {
                Button("Mark as not done", systemImage: "arrow.uturn.backward", role: .destructive) { afterMenu(false) }
            } else {
                Button("Mark as done", systemImage: "checkmark.circle") { afterMenu(true) }
            }
        }
        .sensoryFeedback(.success, trigger: markedDone)
        .sensoryFeedback(.warning, trigger: markedNotDone)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Lesson \(lesson.number), \(lesson.title)")
        .accessibilityValue(complete ? "Learned" : "\(done) of \(lesson.words.count) words learned")
        .accessibilityAction(named: complete ? "Mark as not done" : "Mark as done") { complete ? confirmNotDone() : mark(true) }
    }

    /// The menu is still closing when its button runs; changing the lesson (or asking) then would clash with its dismissal.
    private func afterMenu(_ done: Bool) {
        Task { try? await Task.sleep(for: .milliseconds(350)); done ? mark(true) : confirmNotDone() }
    }

    private func confirmNotDone() {
        confirmDestructive("Mark this lesson as not done?", message: "Its \(lesson.words.count) words leave your review schedule.", action: "Mark as not done") { mark(false) }
    }

    private func mark(_ done: Bool) {
        setDone(done)
        if done { markedDone += 1; celebrate(lesson) } else { markedNotDone += 1 }
    }
}

/// One lesson on the level's path: a stop (tick when learned, a ring filling up while in progress) joined to the next.
/// The stop is a button that marks the lesson done; holding the row offers the same, and taking it back.
private struct LessonStop: View {
    let lesson: Lesson
    let level: Int
    let learned: Set<String>
    let first: Bool
    let last: Bool
    let setDone: (Bool) -> Void
    @Environment(\.celebrate) private var celebrate
    @State private var markedDone = 0
    @State private var markedNotDone = 0

    var body: some View {
        let done = lesson.words.filter { learned.contains($0.id) }.count
        let complete = done == lesson.words.count
        HStack(spacing: 6) {
            ZStack {
                VStack(spacing: 0) {
                    Rectangle().fill(first ? .clear : Ink.separator).frame(width: 2)
                    Rectangle().fill(last ? .clear : Ink.separator).frame(width: 2)
                }
                Button { complete ? confirmNotDone() : mark(true) } label: {
                    ZStack {
                        Circle().fill(complete ? Palette.level(level) : Ink.card)
                        if complete {
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .black)).foregroundStyle(Palette.ink)
                        } else {
                            Circle().strokeBorder(Ink.dayRing, lineWidth: 2)
                            Circle().trim(from: 0, to: Double(done) / Double(max(1, lesson.words.count))).stroke(Glow.deep(Palette.levelHex(level)), lineWidth: 2.5).rotationEffect(.degrees(-90)).padding(1)
                            Text("\(lesson.number)").font(.caption2.weight(.bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                        }
                    }
                    .frame(width: 28, height: 28)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHidden(true)
            }
            .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title).font(.han(20)).lineLimit(1)
                Text("\(lesson.translation.isEmpty ? "" : lesson.translation + " · ")\(lesson.words.count) words").font(.footnote).foregroundStyle(Ink.secondary).lineLimit(1)
            }
            .padding(.vertical, 10)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(Ink.tertiary)
        }
        .padding(.leading, 12).padding(.trailing, 20)
        .contentShape(.rect)
        .contextMenu {
            if complete {
                Button("Mark as not done", systemImage: "arrow.uturn.backward", role: .destructive) { afterMenu(false) }
            } else {
                Button("Mark as done", systemImage: "checkmark.circle") { afterMenu(true) }
            }
        }
        .sensoryFeedback(.success, trigger: markedDone)
        .sensoryFeedback(.warning, trigger: markedNotDone)
        .accessibilityElement(children: .combine)
        .accessibilityValue(complete ? "Learned" : "\(done) of \(lesson.words.count) words learned")
        .accessibilityAction(named: complete ? "Mark as not done" : "Mark as done") { complete ? confirmNotDone() : mark(true) }
    }

    /// The menu is still closing when its button runs; changing the lesson (or asking) then would clash with its dismissal.
    private func afterMenu(_ done: Bool) {
        Task { try? await Task.sleep(for: .milliseconds(350)); done ? mark(true) : confirmNotDone() }
    }

    private func confirmNotDone() {
        confirmDestructive("Mark this lesson as not done?", message: "Its \(lesson.words.count) words leave your review schedule.", action: "Mark as not done") { mark(false) }
    }

    private func mark(_ done: Bool) {
        setDone(done)
        if done { markedDone += 1; celebrate(lesson) } else { markedNotDone += 1 }
    }
}

/// One level's lessons on its own page (from the Home journey tiles).
struct BookView: View {
    let book: Book
    @Query private var cards: [Card]
    @Environment(\.modelContext) private var context
    @State private var expanded = true
    @State private var printing = false
    var body: some View {
        let learned = Set(cards.map(\.wordId))
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: book.textbook, title: book.name)
                let n = min(max(book.level, 1), 6)
                let next = book.lessons.first { !$0.words.allSatisfy { learned.contains($0.id) } }.map { (lesson: $0, book: book) }
                CourseHero(books: [book], learned: learned, next: next, tint: Palette.levelHex(n), art: book.art)
                LessonLayout.Switch().frame(maxWidth: .infinity, alignment: .trailing)
                LevelSection(book: book, learned: learned, isNext: false, expanded: $expanded) { lesson, done in
                    withAnimation(.smooth) { Progress.setLesson(lesson, done: done, cards: cards, in: context) }
                }
                    .glassCard()
                    .clipShape(.rect(cornerRadius: 28, style: .continuous))
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Writing practice sheet for all of \(book.name)", systemImage: "printer") { printing = true }
            }
        }
        .sheet(isPresented: $printing) { WorksheetPreview(book: book) }
    }
}

struct LessonDetailView: View {
    let lesson: Lesson
    /// Only this lesson's words: the page stays alive under the tab bar, and every answer in Review refetched all the cards.
    @Query private var cards: [Card]
    init(lesson: Lesson) {
        self.lesson = lesson
        let ids = lesson.words.map(\.id)
        _cards = Query(filter: #Predicate<Card> { ids.contains($0.wordId) })
    }
    @Environment(\.modelContext) private var context
    @AppStorage(Settings.showPinyin) private var showPinyin = true
    @State private var open: Word?
    @State private var filter = Filter.all
    @State private var printing = false
    @Environment(\.menu) private var menu
    @Environment(\.frontPage) private var frontPage
    @Environment(\.horizontalSizeClass) private var size

    enum Filter: String, CaseIterable { case all = "All", toLearn = "To learn", learned = "Learned" }

    private var book: Book { Catalog.wordIndex[lesson.words.first?.id ?? ""]?.book ?? Catalog.books[0] }
    /// Two on a phone, more as the page widens (four at the iPad's reading width).
    private static let columns = [GridItem(.adaptive(minimum: 160), spacing: 10)]

    /// The next lesson in the same course: later in this book, else the first of the next level.
    private var nextLesson: (lesson: Lesson, book: Book)? {
        let books = Catalog.books
        let all = books.flatMap { b in b.lessons.map { (lesson: $0, book: b) } }
        guard let i = all.firstIndex(where: { $0.lesson.id == lesson.id }), i + 1 < all.count else { return nil }
        return all[i + 1]
    }

    var body: some View {
        let learned = Set(cards.map(\.wordId))
        let done = lesson.words.filter { learned.contains($0.id) }.count
        let all = done == lesson.words.count
        let tint = Palette.levelHex(book.level)
        let shown = lesson.words.filter { filter == .all || (filter == .learned) == learned.contains($0.id) }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                hero(learned: learned, done: done, all: all, tint: tint)

                Picker("Show", selection: $filter.animation(.snappy)) {
                    ForEach(Filter.allCases, id: \.self) { f in
                        let n = f == .all ? lesson.words.count : f == .learned ? done : lesson.words.count - done
                        Text("\(f.rawValue) \(n)").tag(f)
                    }
                }
                .pickerStyle(.segmented)

                ToneKey()

                if shown.isEmpty {
                    VStack(spacing: 10) {
                        BaobaoMark(mood: filter == .toLearn ? .happy : .idle, live: true).frame(width: 84, height: 84)
                        Text(filter == .learned ? "No words learned yet. Tap the circle on a card to learn it." : "Every word in this lesson is learned.")
                            .font(.callout).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 28)
                } else {
                    LazyVGrid(columns: Self.columns, spacing: 10) {
                        ForEach(shown) { word in
                            let on = learned.contains(word.id)
                            WordCard(word: word, tint: tint, learned: on, showPinyin: showPinyin, toggle: { toggle(word, learned) })
                                .softScroll()
                                .onTapGesture { open = word }
                                .contextMenu {
                                    Button(on ? "Mark as not learned" : "Mark as learned", systemImage: on ? "arrow.uturn.backward" : "checkmark") { toggle(word, learned) }
                                    Button("Play", systemImage: "speaker.wave.2") { Speech.shared.say(word.hanzi) }
                                }
                        }
                    }
                }
                if !lesson.properNouns.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Proper nouns").font(.title3.weight(.bold))
                        Text("Names of people, places and things in this lesson. Not counted as new words or reviewed.")
                            .font(.footnote).foregroundStyle(Ink.secondary)
                    }
                    .padding(.top, 8)
                    .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                    LazyVGrid(columns: Self.columns, spacing: 10) {
                        ForEach(lesson.properNouns) { word in
                            WordCard(word: word, tint: tint, learned: false, showPinyin: showPinyin)
                                .softScroll()
                                .onTapGesture { open = word }
                        }
                    }
                }
                if let next = nextLesson { NextLesson(lesson: next.lesson, book: next.book).padding(.top, 6) }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        // A lesson stands as its own page on a phone: the menu button replaces Back (the dock's Lessons tab returns to
        // the list). The iPad sidebar has no menu, and picking the tab there again doesn't go back, so it keeps Back.
        .navigationBarBackButtonHidden(size != .regular)
        .onAppear { frontPage(1) }
        .onDisappear { frontPage(-1) }
        .toolbar {
            if size != .regular {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Menu", systemImage: "line.3.horizontal") { menu.open() }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Writing practice sheet", systemImage: "printer") { printing = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(showPinyin ? "Hide pinyin" : "Show pinyin", systemImage: showPinyin ? "eye" : "eye.slash") {
                    withAnimation(.smooth) { showPinyin.toggle() }
                }
            }
        }
        .sensoryFeedback(trigger: done, doneFeedback)
        .modifier(CelebrateWhenDone(lesson: lesson, done: done, sheetOpen: open != nil))
        .sensoryFeedback(.selection, trigger: filter)
        .sensoryFeedback(trigger: open) { _, new in new == nil ? nil : .impact(weight: .light) }
        .sensoryFeedback(.selection, trigger: showPinyin)
        .sheet(item: $open) { WordSheet(word: $0) }
        .sheet(isPresented: $printing) { WorksheetPreview(lesson: lesson, book: book) }
    }

    /// Title, one bead per word, and Baobao, who cheers once the lesson is learned.
    private func hero(learned: Set<String>, done: Int, all: Bool, tint: UInt32) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(book.name) · Lesson \(lesson.number)").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
            Text(lesson.title).font(.han(44)).fontWeight(.bold).lineLimit(2).minimumScaleFactor(0.5).padding(.top, 6)
            if !lesson.titlePinyin.isEmpty { Text(lesson.titlePinyin).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.good).padding(.top, 2) }
            if !lesson.translation.isEmpty { Text(lesson.translation).font(.subheadline).foregroundStyle(Ink.secondary).padding(.top, 2) }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(lesson.words) { w in
                        Capsule().fill(learned.contains(w.id) ? AnyShapeStyle(Glow.deep(tint)) : AnyShapeStyle(Glow.track(tint)))
                            .frame(height: 8).frame(maxWidth: 24)
                    }
                }
                Text("\(done) of \(lesson.words.count) words learned").font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.secondary)
                    .contentTransition(.numericText())
            }
            .padding(.top, 18)
            .padding(.trailing, 130)
            .accessibilityElement(children: .combine)
            Button { withAnimation(.smooth) { Progress.setLesson(lesson, done: !all, cards: cards, in: context) } } label: { Label(all ? "All learned" : "Learn all", systemImage: all ? "checkmark" : "plus") }
                .buttonStyle(.inkPill)
                .padding(.top, 16)
        }
        .foregroundStyle(Ink.label)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Baobao studies with the brush, then cheers once the lesson is learned through.
        .overlay(alignment: .bottomTrailing) {
            Image(all ? "baobao-cheer" : "baobao-brush").resizable().scaledToFit().frame(width: 130).padding(10)
                .id(all)
                .transition(.scale(scale: 0.4, anchor: .bottomTrailing).combined(with: .opacity))
                .accessibilityHidden(true)
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.6), value: all)
        .glowTile(tint, radius: 34, radii: CGSize(width: 0.8, height: 1.4))
        .clipShape(.rect(cornerRadius: 34, style: .continuous))
    }

    /// A success when the lesson is finished, a light tick for each single word.
    private func doneFeedback(_ old: Int, _ new: Int) -> SensoryFeedback? {
        if new == lesson.words.count { return .success }
        // A word learned gets its knock from Progress.learn; unmarking is a light tick.
        return new < old ? .selection : nil
    }

    private func toggle(_ word: Word, _ learned: Set<String>) {
        // Snappy, so the card turns with the chime and knock rather than after them.
        withAnimation(.snappy(duration: 0.25)) {
            if learned.contains(word.id) { Progress.forget([word.id], cards: cards, in: context) }
            else { Progress.learn([word], lessonId: lesson.id, existing: learned, in: context) }
        }
    }
}

/// Tones read off pinyin marks, one per hanzi.
enum Tones {
    private static let marks: [Character: Int] = Dictionary(uniqueKeysWithValues:
        Array("āēīōūǖ").map { ($0, 1) } + Array("áéíóúǘ").map { ($0, 2) } + Array("ǎěǐǒǔǚ").map { ($0, 3) } + Array("àèìòùǜ").map { ($0, 4) })
    /// shortcut: unmarked syllables are taken as the last ones (neutral tones sit at the end of most words); segment pinyin if a mid-word neutral shows up.
    static func of(_ pinyin: String, count: Int) -> [Int] {
        let found = pinyin.compactMap { marks[$0] }
        return (0..<count).map { $0 < found.count ? found[$0] : 5 }
    }
}

/// The hanzi with each character in its tone's colour.
struct ToneHanzi: View {
    let word: Word
    var body: some View {
        let chars = Array(word.hanzi)
        let tones = Tones.of(word.pinyin, count: chars.count)
        Text(chars.indices.reduce(into: AttributedString()) { a, i in
            var c = AttributedString(String(chars[i])); c.foregroundColor = Palette.tone(tones[i]); a += c
        })
    }
}

/// The five tone colours, so the colours on the cards read at a glance.
private struct ToneKey: View {
    var body: some View {
        HStack(spacing: 14) {
            ForEach(Array(["mā", "má", "mǎ", "mà", "ma"].enumerated()), id: \.offset) { i, s in
                HStack(spacing: 5) {
                    Circle().fill(Palette.tone(i + 1)).frame(width: 8, height: 8)
                    Text(s).font(.footnote.weight(.semibold)).foregroundStyle(Palette.tone(i + 1))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .accessibilityLabel("Hanzi are coloured by tone: first, second, third, fourth and neutral.")
    }
}

/// A word as a card: the hanzi in tone colours and the speaker on top, emoji and pinyin, the meaning, the learned check in the corner.
private struct WordCard: View {
    let word: Word
    let tint: UInt32
    let learned: Bool
    let showPinyin: Bool
    /// Marks the word learned; without it the card has no circle (a proper noun, shown but not studied).
    var toggle: (() -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 6) {
                ToneHanzi(word: word).font(.han(word.hanzi.count > 2 ? 30 : 38)).lineLimit(1).minimumScaleFactor(0.5)
                    .frame(height: 46, alignment: .leading)
                Spacer(minLength: 0)
                SpeakButton(text: word.hanzi, size: 38)
            }
            HStack(alignment: .bottom, spacing: 6) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        if let e = word.emoji { Text(e).font(.body).accessibilityHidden(true) }
                        // Hidden pinyin keeps its line, so hiding it doesn't move the card.
                        Text(word.pinyin).font(.subheadline.weight(.semibold)).foregroundStyle(Palette.good).lineLimit(1).minimumScaleFactor(0.7)
                            .opacity(showPinyin ? 1 : 0)
                            .accessibilityHidden(!showPinyin)
                    }
                    Text(word.meaning).font(.subheadline).foregroundStyle(Ink.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                if let toggle { Button(action: toggle) {
                    ZStack {
                        if learned {
                            // Stamped on: lands from large and faint, with one small bounce.
                            Image(systemName: "checkmark").font(.system(size: 15, weight: .black)).foregroundStyle(Ink.card)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Palette.good, in: .circle)
                                .transition(.asymmetric(insertion: .scale(scale: 1.35).combined(with: .opacity), removal: .opacity))
                        } else {
                            Circle().strokeBorder(Ink.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                                .transition(.opacity)
                        }
                    }
                    .animation(.snappy(duration: 0.2, extraBounce: 0.12), value: learned)
                    .frame(width: 38, height: 38)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .padding(.trailing, -3).padding(.bottom, -3)
                .accessibilityLabel(learned ? "Learned" : "Not learned")
                .accessibilityHint("Double tap to change")
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(learned ? AnyShapeStyle(Glow.track(tint)) : AnyShapeStyle(Ink.card))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(learned ? Glow.deep(tint).opacity(0.35) : Ink.separator, lineWidth: 1)
        }
        .contentShape(.rect(cornerRadius: 22))
        .accessibilityElement(children: .contain)
    }
}

/// The lesson after this one in course order, at the foot of the page.
private struct NextLesson: View {
    let lesson: Lesson
    let book: Book
    var body: some View {
        NavigationLink(value: lesson) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Next · \(book.name) · Lesson \(lesson.number)").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Text(lesson.title).font(.han(24)).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.6)
                    if !lesson.translation.isEmpty { Text(lesson.translation).font(.subheadline).foregroundStyle(Ink.secondary).lineLimit(1) }
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.right").font(.headline).foregroundStyle(Ink.card)
                    .frame(width: 44, height: 44).background(Ink.label, in: .circle)
            }
            .foregroundStyle(Ink.label)
            .padding(18)
            .glowTile(Palette.levelHex(book.level), radius: 26)
        }
        .buttonStyle(.press)
    }
}

/// Baobao's party when the last word of a lesson is learned. Learned from the word sheet, it waits for the sheet to close.
private struct CelebrateWhenDone: ViewModifier {
    let lesson: Lesson
    let done: Int
    let sheetOpen: Bool
    @Environment(\.celebrate) private var celebrate
    @State private var waiting = false

    func body(content: Content) -> some View {
        content
            .onChange(of: done) { old, new in
                guard new == lesson.words.count, old < new else { return }
                if sheetOpen { waiting = true } else { celebrate(lesson) }
            }
            .onChange(of: sheetOpen) { _, open in
                guard !open, waiting else { return }
                waiting = false
                if done == lesson.words.count { celebrate(lesson) }
            }
    }
}

/// A word up close: sound, meaning and the stroke order of each character.
struct WordSheet: View {
    let word: Word
    /// Opened from a radical's page: its strokes show in colour.
    var radical: Radical? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var pick = 0

    var body: some View {
        let headword = word.hanzi.prefix { $0 != "（" && $0 != "(" }
        let chars = headword.filter { $0.unicodeScalars.allSatisfy { $0.properties.isIdeographic } }.map(String.init)
        let char = chars.indices.contains(pick) ? chars[pick] : chars.first
        NavigationStack {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // The word beside its reading, as on the web "How to write" header; a long word (笔记本（电脑）) goes above it,
                // so the pinyin keeps one line.
                let reading = VStack(alignment: .leading, spacing: 3) {
                    Text(word.pinyin).font(.title2.weight(.semibold))
                    Text(word.meaning).font(.subheadline).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                }
                let hanzi = Text(word.hanzi).font(.han(chars.count > 2 ? 48 : 64))
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: 16) { hanzi.lineLimit(1); reading; Spacer(minLength: 0) }
                    VStack(alignment: .leading, spacing: 8) { hanzi.lineLimit(1).minimumScaleFactor(0.5); reading }
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 8)

                if let char {
                    VStack(spacing: 14) {
                        StrokeOrderView(char: char, highlightRadical: radical != nil)
                            .id(char)
                            // The iPad's page-sized sheet has room for a bigger one to write along with.
                            .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad ? 440 : 260)
                            // Styled as the stroke tiles below: white, a hairline border, rounded corners.
                            .background(Ink.card)
                            .clipShape(.rect(cornerRadius: 20, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Ink.separator, lineWidth: 1))
                        // The word's sound centred under the strokes.
                        SpeakButton(text: word.hanzi, size: 48)
                        if let radical {
                            Text("\(radical.form) (\(radical.meaning)) in colour.")
                                .font(.footnote).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    StrokeSequence(char: char)
                }
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        // The system's Liquid Glass, with paper over most of it: the sheet is for reading, so the page behind only shows faintly.
        .background(Ink.paper.opacity(0.7))
        .navigationTitle("How to write")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Radicals and proper nouns aren't words in the course, so they can't be saved.
            if radical == nil, Catalog.wordIndex[word.id] != nil {
                ToolbarItem(placement: .topBarLeading) { SaveMenu(wordId: word.id) }
            }
            ToolbarItem(placement: .topBarTrailing) { Button("Close", systemImage: "xmark") { dismiss() } }
        }
        // The word's characters along the bottom, in the system's segmented control (its Liquid Glass press and drag),
        // without the track: only the chosen one sits on the stroke-card surface.
        // A bar (not an inset), so the strokes scrolling under it fade out behind the characters.
        .safeAreaBar(edge: .bottom) {
            if chars.count > 1 {
                CharacterPicker(chars: chars, pick: $pick)
                    .frame(maxWidth: CGFloat(chars.count) * 76, minHeight: 48, maxHeight: 48)
                    .padding(.horizontal, 20)
                    // Sits a little into the home-indicator margin; an iPad sheet has none to sit in.
                    .padding(.bottom, UIDevice.current.userInterfaceIdiom == .pad ? 0 : -14)
            }
        }
        }
        // Nearly full height at once: the strokes sit below the fold, so half a sheet always needed a drag up.
        // Not .large: iOS 26 makes a full-height sheet opaque, and a hair under it keeps the Liquid Glass.
        .presentationDetents([.fraction(0.97)])
        // On iPad a page-sized sheet, not the small form one: the strokes need the room.
        .presentationSizing(.page)
        .presentationDragIndicator(.visible)
    }
}

/// The system segmented control with a clear track, so only the chosen segment shows on a card; a hanzi per segment.
/// The system segmented control without its track: the track is drawn by its own image views, while the selected pill
/// (the Liquid Glass lens, its press and drag) lives in a separate view and stays.
/// shortcut: relies on UIKit's private layout (iOS 26), so a later iOS may show the track again; recheck after updates.
final class Trackless: UISegmentedControl {
    override func layoutSubviews() {
        super.layoutSubviews()
        for v in subviews where v is UIImageView { v.isHidden = true }
    }
}

private struct CharacterPicker: UIViewRepresentable {
    let chars: [String]
    @Binding var pick: Int

    func makeUIView(context: Context) -> UISegmentedControl {
        let c = Trackless(items: chars)
        c.setContentHuggingPriority(.defaultLow, for: .vertical)  // take the frame's height, not the default 32pt
        c.selectedSegmentTintColor = UIColor(Ink.card)  // match the stroke card in both appearances
        let font = UIFont(name: "LXGW WenKai GB", size: 24) ?? .systemFont(ofSize: 24)
        c.setTitleTextAttributes([.font: font, .foregroundColor: UIColor.secondaryLabel], for: .normal)
        c.setTitleTextAttributes([.font: font, .foregroundColor: UIColor.label], for: .selected)
        c.addAction(UIAction { [binding = $pick] action in
            if let c = action.sender as? UISegmentedControl { binding.wrappedValue = c.selectedSegmentIndex }
        }, for: .valueChanged)
        return c
    }

    func updateUIView(_ c: UISegmentedControl, context: Context) { c.selectedSegmentIndex = pick }
}

/// How a level shows its lessons: a winding path of stops, or the compact list. Remembered across launches.
enum LessonLayout: String {
    case path, list
    static let key = "lessonLayout"

    struct Switch: View {
        @AppStorage(LessonLayout.key) private var layout = LessonLayout.path
        var body: some View {
            Segmented(options: [(LessonLayout.path, "Path"), (.list, "List")], selection: $layout)
                .frame(width: 140)
                .accessibilityLabel("Lesson layout")
        }
    }
}
