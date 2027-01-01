import PencilKit
import SwiftUI
import SwiftData

struct LessonsView: View {
    @Binding var path: NavigationPath
    let cards: [Card]
    /// A level chosen on Home: opened and scrolled to, then cleared.
    @Binding var level: String?
    @Environment(\.modelContext) private var context
    @State private var printing: Book?
    /// The levels opened; nil until the page first shows, with the next lesson's level open.
    @State private var open: Set<String>?
    @AppStorage(LessonLayout.key) private var layout = LessonLayout.path

    var body: some View {
        let books = Catalog.books
        let learned = Set(cards.map(\.wordId))
        let next = Course.next(books, learned)
        let open = open ?? [level ?? next?.book.id ?? books[0].id]
        NavigationStack(path: $path) {
            ScrollViewReader { page in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        let lessons = books.flatMap(\.lessons)
                        PageHeader(eyebrow: "New HSK 3.0 · \(lessons.filter { $0.isDone(learned) }.count)/\(lessons.count) lessons", title: "Lessons", pose: .graduate)
                        if let next { LessonHero(lesson: next.lesson, book: next.book, learned: learned) } else { FinishedHero() }
                        HStack {
                            Text("Levels").font(.display(22, .heavy)).accessibilityAddTraits(.isHeader)
                            Spacer()
                            LessonLayout.Switch()
                        }
                        .padding(.top, 8)
                        // A card per level, each opening into its lessons.
                        VStack(spacing: 16) {
                            ForEach(books) { book in
                                LevelSection(layout: layout, book: book, learned: learned, isNext: book.id == next?.book.id, expanded: Binding {
                                    open.contains(book.id)
                                } set: { on in
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { self.open = on ? open.union([book.id]) : open.subtracting([book.id]) }
                                }, setLesson: { lesson, done in
                                    withAnimation(.smooth) { Progress.setLesson(lesson, done: done, cards: cards, in: context) }
                                })
                                .id(book.id)
                            }
                        }
                        // Here, as a change to a stored setting comes without the animation it was made in.
                        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: layout)
                    }
                    .foregroundStyle(Ink.label)
                    .page()
                }
                .syncRefreshable()
                .background(Ink.paper)
                .rootChrome(.lessons)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Section("Writing practice for a whole level") {
                                ForEach(books) { book in Button("\(book.name) · \(book.lessons.count) lessons") { printing = book } }
                            }
                        } label: { IconView(icon: .printer, size: 27) }
                            .accessibilityLabel("Print writing practice for a level")
                    }
                }
                .sheet(item: $printing) { WorksheetPreview(book: $0) }
                .appDestinations()
                .onAppear { self.open = open }
                .onChange(of: level, initial: true) { _, id in
                    guard let id else { return }
                    self.open = [id]; level = nil
                    // Once the levels above have closed, so it stops in the right place.
                    Task { try? await Task.sleep(for: .milliseconds(100)); withAnimation(.smooth) { page.scrollTo(id, anchor: .top) } }
                }
            }
        }
    }
}

/// A level as a card that opens into its lessons: a path of stops, or a list.
private struct LevelSection: View {
    /// Read once, by the page: a level reading the setting itself would change before the page's animation.
    let layout: LessonLayout
    let book: Book
    let learned: Set<String>
    let isNext: Bool
    @Binding var expanded: Bool
    let setLesson: (Lesson, Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    /// Where a level's name starts: past the row's edge, its picture and the gap.
    private static let indent: CGFloat = 14 + 48 + 14

    var body: some View {
        let lessonsDone = book.lessons.filter { $0.isDone(learned) }.count
        let words = book.lessons.flatMap(\.words)
        let wordsDone = words.filter { learned.contains($0.id) }.count
        let list = layout == .list
        VStack(spacing: 0) {
            Button { expanded.toggle() } label: {
                HStack(spacing: 14) {
                    Landmark(scene: book.scene)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(book.name).font(.display(19, .black, relativeTo: .headline))
                            if isNext {
                                UpNextTag()
                            }
                        }
                        Text("\(lessonsDone) of \(book.lessons.count) lessons").font(.ui(.subheadline, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                    }
                    Spacer(minLength: 8)
                    // The share of the level's words learned.
                    let share = Double(wordsDone) / Double(max(1, words.count))
                    ZStack {
                        Circle().stroke(Ink.fill, lineWidth: 5)
                        RingFill(share: share, color: Color(hex: book.scene.sky), width: 5)
                        Text("\(Int((share * 100).rounded()))%").font(.ui(.caption2, .heavy)).monospacedDigit().rolls(Int((share * 100).rounded()))
                    }
                    .frame(width: 42, height: 42)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(wordsDone) of \(words.count) words learned")
                    Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary).rotationEffect(.degrees(expanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .frame(minHeight: 64)
                .contentShape(.rect)
            }
            .buttonStyle(LevelHeader())
            .accessibilityValue(expanded ? "Expanded" : "Collapsed")

            if expanded {
                // The lesson to do next on this level: the first not yet complete.
                let current = book.lessons.first { !$0.isDone(learned) }?.id
                VStack(spacing: 0) {
                    // Each layout comes in from its own side of the switch.
                    if !list {
                        LessonPath(book: book, learned: learned, current: current, setLesson: setLesson)
                            .transition(.opacity.combined(with: .offset(x: reduce ? 0 : -90)))
                    } else {
                        // Not lazy: opening, a lazy stack adds its rows a few frames late.
                        VStack(spacing: 0) {
                            ForEach(book.lessons) { lesson in
                                if lesson.id != book.lessons.first?.id { Ink.separator.frame(height: 2).padding(.leading, Self.indent) }
                                NavigationLink(value: lesson) {
                                    LessonStop(lesson: lesson, color: book.scene.sky, learned: learned, current: lesson.id == current, setDone: { setLesson(lesson, $0) })
                                }
                                .buttonStyle(.press)
                            }
                        }
                        // As in a Threads thread: the lessons' numbers hang on a line running down from the first, their titles under the level's name.
                        .background(alignment: .topLeading) {
                            Capsule().fill(Ink.separator).frame(width: 3).padding(.leading, 14 + 24 - 1.5).padding(.vertical, 30)
                        }
                        .transition(.opacity.combined(with: .offset(x: reduce ? 0 : 90)))
                    }
                }
                // A short drop, not .move(edge: .top): that starts the list a whole list-height up, over the rows above.
                .transition(.opacity.combined(with: .offset(y: -10)))
            }
        }
        // Closing, the level below slides up over lessons still fading out; the edge hides them like a drawer.
        .clipShape(.rect(cornerRadius: 22, style: .continuous))
        .padding(.bottom, GlassCard.depth)
        // One card for both layouts: changing it with the layout made it flash.
        .background { Color.clear.glassCard(radius: 22) }
    }
}

/// The top of a level's card: no dimming when pressed, or it would flash as the card opens.
private struct LevelHeader: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

/// A level's lessons along a road that runs to and fro like a board game's, three to a row so a whole level nearly fits
/// the screen, with the level's landmark at its end.
private struct LessonPath: View {
    let book: Book
    let learned: Set<String>
    let current: String?
    let setLesson: (Lesson, Bool) -> Void
    @Environment(\.horizontalSizeClass) private var size
    /// Rows have fixed heights, so the road can be drawn through the stops without measuring them.
    @ScaledMetric(relativeTo: .headline) private var title: CGFloat = 46
    /// Room over the current lesson's row for its Start bubble.
    private static let headroom: CGFloat = 38
    /// Room at each side for the road to turn in.
    private static let margin: CGFloat = 22

    var body: some View {
        let lessons = book.lessons
        let at = lessons.firstIndex { $0.id == current } ?? lessons.count
        let perRow = size == .regular ? 5 : 3
        let rows = lessons.count / perRow + 1
        // Baobao stands on the stop beside the current one: the one before it, or after it at the start of a row.
        let perch = at == lessons.count ? nil : at % perRow > 0 ? at - 1 : at + 1
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(0..<perRow, id: \.self) { c in
                        let i = r * perRow + (r % 2 == 0 ? c : perRow - 1 - c)
                        Group {
                            if i < lessons.count {
                                PathStop(lesson: lessons[i], color: book.scene.sky, learned: learned, current: i == at, slot: i, setDone: { setLesson(lessons[i], $0) })
                            } else if i == lessons.count {
                                finish(reached: at == lessons.count)
                            } else { Color.clear }
                        }
                        .frame(maxWidth: .infinity)
                        .overlay(alignment: .top) {
                            if i == perch { LiveMascot(.hello, size: 52).offset(y: -35).allowsHitTesting(false).accessibilityHidden(true) }
                        }
                    }
                }
                .frame(height: PathStop.box + title, alignment: .top)
                .padding(.top, at < lessons.count && r == at / perRow ? Self.headroom : 0)
            }
        }
        .padding(.horizontal, Self.margin)
        .background {
            GeometryReader { g in
                let cell = (g.size.width - 2 * Self.margin) / CGFloat(perRow)
                let points = (0...lessons.count).map { i in
                    let r = i / perRow, c = r % 2 == 0 ? i % perRow : perRow - 1 - i % perRow
                    return CGPoint(x: Self.margin + cell * (CGFloat(c) + 0.5),
                                   y: CGFloat(r) * (PathStop.box + title) + PathStop.box / 2 + (at < lessons.count && r >= at / perRow ? Self.headroom : 0))
                }
                let road = Self.road(points, width: g.size.width)
                road.stroke(Ink.dyn(0xededed, 0x2a3a42), style: StrokeStyle(lineWidth: 18, lineCap: .round, lineJoin: .round))
                road.stroke(Ink.card, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [5, 11]))
            }
            .accessibilityHidden(true)
        }
        // The road turns clear of the card's edge.
        .padding(.horizontal, 10).padding(.top, 14).padding(.bottom, 10)
    }

    /// Straight along a row; from its last stop out to the edge, down, and back in to the stop beneath.
    private static func road(_ points: [CGPoint], width: CGFloat) -> Path {
        Path { p in
            guard let first = points.first else { return }
            p.move(to: first)
            for (a, b) in zip(points, points.dropFirst()) {
                if a.y != b.y {
                    let edge = a.x < width / 2 ? 10 : width - 10
                    p.addArc(tangent1End: CGPoint(x: edge, y: a.y), tangent2End: CGPoint(x: edge, y: b.y), radius: 24)
                    p.addArc(tangent1End: CGPoint(x: edge, y: b.y), tangent2End: b, radius: 24)
                }
                p.addLine(to: b)
            }
        }
    }

    /// The end of the road: the level's landmark, grey until every lesson is done.
    private func finish(reached: Bool) -> some View {
        VStack(spacing: 2) {
            Landmark(scene: book.scene, size: 72)
                .clipShape(.circle)
                .overlay { Circle().strokeBorder(.white, lineWidth: 3) }
                .background { Circle().fill(Palette.edge(book.scene.sky)).padding(-3).offset(y: 4) }
                .background { Circle().fill(Color(hex: book.scene.sky)).padding(-3) }
                .saturation(reached ? 1 : 0)
                // Solid under the grey, so the road doesn't show through.
                .background(Ink.card, in: .circle)
                .frame(height: PathStop.box)
            Text(reached ? "Complete!" : "Finish").font(.ui(.footnote, .heavy)).foregroundStyle(reached ? Palette.good : Ink.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reached ? "\(book.name) complete" : "End of \(book.name)")
    }
}

/// The green tick on a finished lesson's number.
private struct DoneBadge: View {
    var body: some View {
        CheckTick(size: 11).foregroundStyle(.white).frame(width: 22, height: 22)
            .background(Color(hex: Palette.grass), in: .circle)
            .overlay { Circle().stroke(Ink.card, lineWidth: 2.5) }
    }
}

/// A lesson that can be marked done or not: by holding it, by VoiceOver's action, and by `toggle`, for a button inside it.
/// Taking it back is always asked first; marking it done, only when held.
private struct MarkableLesson<Content: View>: View {
    let lesson: Lesson
    let learned: Set<String>
    let setDone: (Bool) -> Void
    @ViewBuilder let content: (_ done: Int, _ complete: Bool, _ toggle: @escaping () -> Void) -> Content
    @Environment(\.celebrate) private var celebrate
    @State private var markedDone = 0
    @State private var markedNotDone = 0

    var body: some View {
        let done = lesson.words.filter { learned.contains($0.id) }.count
        let complete = done == lesson.words.count
        let toggle = { complete ? confirmNotDone() : mark(true) }
        content(done, complete, toggle)
            .onHold { complete ? confirmNotDone() : confirmDone() }
            .sensoryFeedback(.success, trigger: markedDone)
            .sensoryFeedback(.warning, trigger: markedNotDone)
            .accessibilityElement(children: .combine)
            .accessibilityValue(complete ? "Learned" : "\(done) of \(lesson.words.count) words learned")
            .accessibilityAction(named: complete ? "Mark as not done" : "Mark as done", toggle)
    }

    private func confirmDone() {
        confirmDestructive("Mark this lesson as done?", message: "Its \(lesson.words.count) words join your reviews.", action: "Mark as done", style: .default) { mark(true) }
    }

    private func confirmNotDone() {
        confirmDestructive("Mark this lesson as not done?", message: "Its \(lesson.words.count) words leave your review schedule.", action: "Mark as not done") { mark(false) }
    }

    private func mark(_ done: Bool) {
        setDone(done)
        if done { markedDone += 1; celebrate(lesson) } else { markedNotDone += 1 }
    }
}

/// One lesson on the road: a raised round stop with its number, its name beneath. Done lessons wear the level's colour and
/// a tick; a started one wears a ring of its words learned, and the current one a Start bubble too; the rest wait in grey
/// (still open to tap).
/// Holding a stop marks the lesson done or not.
private struct PathStop: View {
    let lesson: Lesson
    /// The level's own colour.
    let color: UInt32
    let learned: Set<String>
    let current: Bool
    let slot: Int
    let setDone: (Bool) -> Void
    @Environment(\.colorScheme) private var scheme

    /// The height of the stop itself, above its name.
    static let box: CGFloat = 80
    fileprivate static let greyFace = Ink.cardEdge, greyEdge = Ink.dyn(0xcfcfcf, 0x283740)

    var body: some View {
        let face = Color(hex: color)
        MarkableLesson(lesson: lesson, learned: learned, setDone: setDone) { done, complete, _ in
            let lit = complete || current
            NavigationLink(value: lesson) {
                VStack(spacing: 2) {
                    ZStack {
                        if current || done > 0 && !complete {
                            Circle().fill(Ink.card)
                            if current { Moving(film: .ring(color, size: 76), ripple: 0.3, period: 2) }
                            Circle().stroke(Self.greyFace, lineWidth: 6)
                            RingFill(share: Double(done) / Double(max(1, lesson.words.count)), color: face, width: 6)
                        }
                        Text("\(lesson.number)").font(.display(24, .black)).monospacedDigit()
                            .foregroundStyle(lit ? Color.white : Ink.secondary)
                            .frame(width: 60, height: 54)
                            .background(lit ? face : Self.greyFace, in: .ellipse)
                            .background { Ellipse().fill(lit ? Palette.edge(color) : Self.greyEdge).offset(y: 6) }
                            .offset(y: -3)
                            .overlay(alignment: .topTrailing) {
                                if complete { DoneBadge().offset(x: 5, y: -6) }
                            }
                    }
                    .frame(width: 76, height: 76)
                    .frame(height: Self.box)
                    .overlay(alignment: .top) {
                        if current {
                            Moving(film: .bubble(done == 0 ? "Start" : "Continue", color, dark: scheme == .dark), bob: 5, period: 1.4).offset(y: -38)
                        }
                    }
                    Text(lesson.title).font(.han(15, relativeTo: .headline)).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center)
                        .foregroundStyle(lit ? Ink.label : Ink.secondary)
                        .padding(.horizontal, 2)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.press)
            .popIn(slot)
        }
        .accessibilityLabel("Lesson \(lesson.number), \(lesson.title)")
    }
}

/// One lesson in the list: a row with its number on a tile (a green tick beside it when learned), the next one
/// with a bar of its words learned. The tile is a button that marks the lesson done; holding the row asks the same, or takes it back.
private struct LessonStop: View {
    let lesson: Lesson
    /// The level's own colour.
    let color: UInt32
    let learned: Set<String>
    let current: Bool
    let setDone: (Bool) -> Void

    var body: some View {
        MarkableLesson(lesson: lesson, learned: learned, setDone: setDone) { done, complete, toggle in
            let lit = complete || current
            HStack(spacing: 14) {
                Button(action: toggle) {
                    Text("\(lesson.number)").font(.display(18, .black)).monospacedDigit()
                        .foregroundStyle(lit ? .white : Ink.secondary)
                        .frame(width: 42, height: 38)
                }
                .buttonStyle(Chunky(face: lit ? Color(hex: color) : PathStop.greyFace,
                                    edge: lit ? Palette.edge(color) : PathStop.greyEdge,
                                    shape: RoundedRectangle(cornerRadius: 13, style: .continuous), depth: 4))
                .overlay(alignment: .topTrailing) { if complete { DoneBadge().offset(x: 7, y: -7) } }
                .accessibilityHidden(true)
                .frame(width: 48)  // as wide as the level's picture, so the tile hangs under its middle
                VStack(alignment: .leading, spacing: 2) {
                    Text(lesson.title).font(.han(21)).lineLimit(1).minimumScaleFactor(0.7)
                    if !lesson.translation.isEmpty {
                        Text(lesson.translation).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    if done > 0 && !complete || current {
                        HStack(spacing: 8) {
                            ProgressBar(value: Double(done) / Double(max(1, lesson.words.count)), fill: AnyShapeStyle(Color(hex: color)), height: 10)
                            Text("\(done)/\(lesson.words.count)").font(.ui(.caption, .heavy)).monospacedDigit().foregroundStyle(Ink.secondary)
                        }
                        .padding(.top, 5)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !current {
                    Text("\(lesson.words.count) words").font(.ui(.caption, .bold)).monospacedDigit().foregroundStyle(Ink.secondary).fixedSize()
                }
            }
            .padding(.leading, 14).padding(.trailing, 16).padding(.vertical, 12)
            .contentShape(.rect)
        }
    }
}

/// A lesson's page; the next lesson takes its place, so Back still leads to the list, pushing this one off to the left.
struct LessonPage: View {
    let lesson: Lesson
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        ZStack { LessonDetailView(lesson: lesson).id(lesson.id).transition(.next(still: reduce)) }
            .animation(.smooth(duration: 0.4), value: lesson.id)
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
    @AppStorage(Settings.showMeaning) private var showMeaning = true
    @State private var open: Word?
    @State private var part = Part.words
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var filter = Filter.all
    @State private var printing = false
    /// The bar names the lesson once its big title has scrolled under it.
    @State private var titled = false

    private enum Part { case words, grammar }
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
        let shown = lesson.words.filter { filter == .all || (filter == .learned) == learned.contains($0.id) }
        ScrollViewReader { page in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    hero(learned: learned, done: done, all: all)

                    Segmented(options: [(Part.words, "Vocabulary"), (.grammar, "Grammar")], selection: $part, glyphs: [.words: "stack", .grammar: "lines"])

                    // Each part comes in from its own tab's side.
                    if part == .grammar {
                        LessonGrammar(lesson: lesson, book: book, showPinyin: showPinyin, showMeaning: showMeaning, page: page, open: $open)
                            .transition(.opacity.combined(with: .offset(x: reduce ? 0 : 90)))
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(filter == .all ? "\(lesson.words.count) words" : filter == .toLearn ? "\(lesson.words.count - done) to learn" : "\(done) learned")
                                        .font(.display(20, .black, relativeTo: .title3)).monospacedDigit().accessibilityAddTraits(.isHeader)
                                    ToneKey()
                                }
                                Segmented(options: Filter.allCases.map { ($0, $0.rawValue) }, selection: $filter,
                                          glyphs: [.all: "allWords", .toLearn: "toLearn", .learned: "learned"], iconOnly: true)
                                    .frame(width: 144)
                            }

                            if shown.isEmpty {
                                VStack(spacing: 10) {
                                    LiveMascot(filter == .toLearn ? .cheer : .searching, size: 84)
                                    Text(filter == .learned ? "No words learned yet. Tap the circle on a card to learn it." : "Every word in this lesson is learned.")
                                        .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 28)
                            } else {
                                LazyVGrid(columns: Self.columns, spacing: 10) {
                                    ForEach(shown) { word in
                                        let on = learned.contains(word.id)
                                        WordCard(word: word, learned: on, showPinyin: showPinyin, showMeaning: showMeaning, toggle: { toggle(word, learned) })
                                            .softScroll()
                                            .onTapGesture { open = word }
                                    }
                                }
                            }
                            if !lesson.properNouns.isEmpty {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Proper nouns").font(.ui(.title3, .heavy))
                                    Text("Names of people, places and things in this lesson. Not counted as new words or reviewed.")
                                        .font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                                }
                                .padding(.top, 8)
                                .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                                LazyVGrid(columns: Self.columns, spacing: 10) {
                                    ForEach(lesson.properNouns) { word in
                                        WordCard(word: word, learned: false, showPinyin: showPinyin, showMeaning: showMeaning)
                                            .softScroll()
                                            .onTapGesture { open = word }
                                    }
                                }
                            }
                            LessonPassage(lesson: lesson, book: book, open: $open)
                        }
                        .transition(.opacity.combined(with: .offset(x: reduce ? 0 : -90)))
                    }
                    if let next = nextLesson { NextLesson(lesson: next.lesson, book: next.book) }
                }
                .animation(.spring(response: 0.45, dampingFraction: 0.85), value: part)
                .foregroundStyle(Ink.label)
                .page()
            }
        }
        .background(Ink.paper)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 75 } action: { _, on in withAnimation(.smooth(duration: 0.25)) { titled = on } }
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(lesson.title).font(.headline).lineLimit(1).opacity(titled ? 1 : 0).offset(y: titled ? 0 : 8)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { printing = true } label: { IconView(icon: .printer, size: 27) }.accessibilityLabel("Writing practice sheet")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { withAnimation(.smooth) { showMeaning.toggle() } } label: { IconView(icon: showMeaning ? .translate : .translateOff, size: 27) }
                    .accessibilityLabel(showMeaning ? "Hide meaning" : "Show meaning")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { withAnimation(.smooth) { showPinyin.toggle() } } label: { IconView(icon: showPinyin ? .eye : .eyeOff, size: 27) }
                    .accessibilityLabel(showPinyin ? "Hide pinyin" : "Show pinyin")
            }
        }
        .sensoryFeedback(trigger: done, doneFeedback)
        .modifier(CelebrateWhenDone(lesson: lesson, done: done, sheetOpen: open != nil))
        .sensoryFeedback(trigger: open) { _, new in new == nil ? nil : .impact(weight: .light) }
        .sensoryFeedback(.selection, trigger: showPinyin)
        .sensoryFeedback(.selection, trigger: showMeaning)
        .sheet(item: $open) { WordSheet(word: $0) }
        .sheet(isPresented: $printing) { WorksheetPreview(lesson: lesson, book: book) }
    }

    /// Title, one bead per word, and Baobao, who cheers once the lesson is learned.
    private func hero(learned: Set<String>, done: Int, all: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(book.name) · Lesson \(lesson.number)").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
            Text(lesson.title).font(.han(44)).fontWeight(.bold).lineLimit(2).minimumScaleFactor(0.5).padding(.top, 6)
            if !lesson.titlePinyin.isEmpty { Text(lesson.titlePinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk).padding(.top, 2) }
            if !lesson.translation.isEmpty { Text(lesson.translation).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).padding(.top, 2) }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(Array(lesson.words.enumerated()), id: \.element.id) { i, w in
                        let on = learned.contains(w.id)
                        Capsule().fill(on ? Color(hex: Palette.grass) : Ink.fill)
                            .frame(height: 8).frame(maxWidth: 24)
                            .scaleEffect(y: on ? 1 : 0.7)
                            // Learn all lights them one after another.
                            .animation(.spring(duration: 0.4, bounce: 0.5).delay(all ? Double(i) * 0.025 : 0), value: on)
                    }
                }
                Text("\(done) of \(lesson.words.count) words learned").font(.ui(.footnote, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                    .contentTransition(.numericText())
            }
            .padding(.top, 18)
            .padding(.trailing, 130)
            .accessibilityElement(children: .combine)
            Button {
                let set = { withAnimation(.smooth) { Progress.setLesson(lesson, done: !all, cards: cards, in: context) } }
                // Taking them all back drops their schedules: asked first, as on the lesson path.
                if all {
                    confirmDestructive("Mark this lesson as not done?", message: "Its \(lesson.words.count) words leave your review schedule.", action: "Mark as not done", perform: set)
                } else { set() }
            } label: { Label(all ? "All learned" : "Learn all", glyph: all ? "tick" : "plus") }
                .buttonStyle(.inkPill)
                .padding(.top, 22)
        }
        .foregroundStyle(Ink.label)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Baobao studies with the brush, then cheers once the lesson is learned through.
        .overlay(alignment: .bottomTrailing) {
            LiveMascot(all ? .cheer : .brush, size: 108).padding(.trailing, 2).padding(.bottom, 8)
                .id(all)
                .transition(.scale(scale: 0.4, anchor: .bottomTrailing).combined(with: .opacity))
                .accessibilityHidden(true)
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.6), value: all)
        .glassCard(radius: 34)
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
        HStack(spacing: 10) {
            ForEach(Array(["mā", "má", "mǎ", "mà", "ma"].enumerated()), id: \.offset) { i, s in
                HStack(spacing: 5) {
                    Circle().fill(Palette.tone(i + 1)).frame(width: 8, height: 8)
                    Text(s).font(.ui(.footnote, .bold)).foregroundStyle(Palette.tone(i + 1)).fixedSize()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel("Hanzi are coloured by tone: first, second, third, fourth and neutral.")
    }
}

/// A word as a card: the hanzi in tone colours and the speaker on top, emoji and pinyin, the meaning, the learned check in the corner.
private struct WordCard: View {
    let word: Word
    let learned: Bool
    let showPinyin: Bool
    let showMeaning: Bool
    /// Marks the word learned; without it the card has no circle (a proper noun, shown but not studied).
    var toggle: (() -> Void)? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 6) {
                ToneHanzi(word: word).font(.han(word.hanzi.count > 2 ? 30 : 38)).lineLimit(1).minimumScaleFactor(0.5)
                    .frame(height: 46, alignment: .leading)
                Spacer(minLength: 0)
                SpeakButton(text: word.hanzi, size: 38, plain: true)
            }
            HStack(alignment: .bottom, spacing: 6) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        if let e = word.emoji { Text(e).font(.ui(.body, .semibold)).accessibilityHidden(true) }
                        // Hidden pinyin or meaning keeps its line, so hiding it doesn't move the card.
                        Text(word.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk).lineLimit(1).minimumScaleFactor(0.7)
                            .opacity(showPinyin ? 1 : 0)
                            .accessibilityHidden(!showPinyin)
                    }
                    Text(word.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1).minimumScaleFactor(0.8)
                        .opacity(showMeaning ? 1 : 0)
                        .accessibilityHidden(!showMeaning)
                }
                Spacer(minLength: 0)
                if let toggle { LearnedCheck(learned: learned, toggle: toggle).padding(.trailing, -3).padding(.bottom, -3) }
            }
        }
        .padding(14)
        // As tall as its neighbour: a meaning shrunk to fit made its card a little shorter.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassCard(radius: 22, tint: learned ? Palette.grass : nil)
        .contentShape(.rect(cornerRadius: 22))
        .accessibilityElement(children: .contain)
    }
}

/// The learned circle: dashed while not, a green tick stamped on with a burst once it is.
struct LearnedCheck: View {
    let learned: Bool
    let toggle: () -> Void
    @State private var bursts = 0
    var body: some View {
        Button(action: toggle) {
            ZStack {
                if learned {
                    // Stamped on: lands from large and faint, with one small bounce.
                    CheckTick(size: 20).foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(hex: Palette.grass), in: .circle)
                        .transition(.asymmetric(insertion: .scale(scale: 1.35).combined(with: .opacity), removal: .opacity))
                } else {
                    Circle().strokeBorder(Ink.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .transition(.opacity)
                }
            }
            .animation(.snappy(duration: 0.2, extraBounce: 0.12), value: learned)
            .overlay { if bursts > 0 { Burst(reach: 70).id(bursts) } }
            .onChange(of: learned) { _, on in if on { bursts += 1 } }
            .frame(width: 38, height: 38)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel(learned ? "Learned" : "Not learned")
        .accessibilityHint("Double tap to change")
    }
}

/// A course word's learned circle, on its own: it reads and changes the word's card.
private struct WordLearned: View {
    let word: Word
    let lessonId: String
    @Query private var cards: [Card]
    @Environment(\.modelContext) private var context

    init(word: Word, lessonId: String) {
        self.word = word
        self.lessonId = lessonId
        let id = word.id
        _cards = Query(filter: #Predicate { $0.wordId == id })
    }

    var body: some View {
        let learned = !cards.isEmpty
        LearnedCheck(learned: learned) {
            withAnimation(.snappy(duration: 0.25)) {
                if learned { Progress.forget([word.id], cards: cards, in: context) }
                else { Progress.learn([word], lessonId: lessonId, existing: [], in: context) }
            }
        }
    }
}

/// The lesson after this one in course order, at the foot of the page.
private struct NextLesson: View {
    let lesson: Lesson
    let book: Book
    @Environment(\.openLesson) private var openLesson
    var body: some View {
        Button { openLesson(lesson) } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Next · \(book.name) · Lesson \(lesson.number)").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                    Text(lesson.title).font(.han(24)).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.6)
                    if !lesson.translation.isEmpty { Text(lesson.translation).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1) }
                }
                Spacer(minLength: 8)
                Glyph("arrow", size: 22).foregroundStyle(Ink.pillFG)
                    .frame(width: 44, height: 44).background(Ink.pillBG, in: .circle)
            }
            .foregroundStyle(Ink.label)
            .padding(18)
            .glassCard(radius: 26)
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

/// The sheet's writing square, holding its own drawing: each stroke redraws this, not the whole sheet.
/// A new character (`.id`) starts it empty.
private struct PracticePad: View {
    let char: String
    @Binding var trace: Bool
    @State private var drawing = PKDrawing()
    var body: some View { WritingPad(drawing: $drawing, trace: trace ? char : nil, tracing: $trace) }
}

/// A word up close: sound, meaning and the stroke order of each character.
struct WordSheet: View {
    let word: Word
    /// Opened from a radical's page: its strokes show in colour.
    var radical: Radical? = nil
    @State private var pick = 0
    @State private var saving = false
    /// Watch the strokes drawn, or write the character in the same square. Every word opens on Watch.
    private static let pad = UIDevice.current.userInterfaceIdiom == .pad
    @State private var writing = false
    @AppStorage("traceHanzi") private var trace = true
    /// While writing, the frames below can be hidden so they don't give the strokes away. For this sheet only.
    @State private var orderHidden = false
    /// Over a home indicator the characters sit a little lower, into its room; not over a keyboard, or on a device without one.
    @State private var overHomeIndicator = false

    var body: some View {
        let headword = word.hanzi.prefix { $0 != "（" && $0 != "(" }
        let chars = headword.filter { $0.unicodeScalars.allSatisfy { $0.properties.isIdeographic } }.map(String.init)
        let char = chars.indices.contains(pick) ? chars[pick] : chars.first
        // Radicals and proper nouns aren't words in the course, so they can't be saved.
        let savable = radical == nil && Catalog.wordIndex[word.id] != nil
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // The word beside its reading, as on the web "How to write" header; a long word (笔记本（电脑）) goes above it,
                    // so the pinyin keeps one line.
                    let reading = VStack(alignment: .leading, spacing: 3) {
                        Text(word.pinyin).font(.pinyin(.title2, .heavy)).foregroundStyle(Palette.accentInk)
                        Text(word.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    let hanzi = Text(word.hanzi).font(.han(chars.count > 2 ? 48 : 64))
                    // A course word's learned circle level with the word, under the close button.
                    HStack(alignment: .center, spacing: 8) {
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .center, spacing: 16) { hanzi.lineLimit(1); reading; Spacer(minLength: 0) }
                            VStack(alignment: .leading, spacing: 8) { hanzi.lineLimit(1).minimumScaleFactor(0.5); reading }
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if savable, let lesson = Catalog.wordIndex[word.id]?.lesson { WordLearned(word: word, lessonId: lesson.id).padding(.trailing, -4) }
                    }
                    .padding(.top, 8)

                    if let char {
                        VStack(spacing: 14) {
                            // Writing needs the iPad's room; the iPhone only shows the strokes.
                            if Self.pad { Segmented(options: [(false, "Watch"), (true, "Write")], selection: $writing, glyphs: [false: "eye", true: "pencil"]).frame(width: 220) }
                            Group {
                                if writing { PracticePad(char: char, trace: $trace).id(char) }
                                else { StrokeOrderView(char: char, highlightRadical: radical != nil).id(char) }
                            }
                            // The iPad's page-sized sheet has room for a bigger one to write along with.
                            .frame(maxWidth: Self.pad ? 240 : 180)
                            .padding(6)
                            .glassCard(radius: 28)
                            // The word's sound centred under the strokes, and its characters to take elsewhere.
                            HStack(spacing: 12) {
                                SpeakButton(text: word.hanzi, size: 48)
                                CopyButton(text: word.hanzi, size: 48)
                            }
                            if let radical {
                                Text("\(radical.form) (\(radical.meaning)) in colour.")
                                    .font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        StrokeSequence(char: char, hidden: writing ? $orderHidden : nil)
                    }
                    if radical == nil { WordAI(word: word) }
                    if savable { WordMemory(wordId: word.id) }
                }
                .foregroundStyle(Ink.label)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            // The system's Liquid Glass, with paper over most of it: the sheet is for reading, so the page behind only shows faintly.
            .background(Ink.paper.opacity(0.7))
            .overlay(alignment: .topLeading) { if savable { SaveMenu(wordId: word.id, picking: $saving) } }
            .navigationTitle("How to write")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if savable { ToolbarItem(placement: .topBarLeading) { SaveButton(wordId: word.id, picking: $saving) } }
                ToolbarItem(placement: .topBarTrailing) { CloseButton() }
            }
            // The word's characters along the bottom.
            // A bar (not an inset), so the strokes scrolling under it fade out behind the characters.
            .safeAreaBar(edge: .bottom) {
                if chars.count > 1 {
                    Segmented(options: chars.enumerated().map { ($0.offset, $0.element) }, selection: $pick, font: .han(24))
                        .frame(maxWidth: CGFloat(chars.count) * 76)
                        .padding(.horizontal, 20).padding(.bottom, overHomeIndicator ? -12 : 4)
                }
            }
        }
        .onGeometryChange(for: Bool.self) { (20...50).contains($0.safeAreaInsets.bottom) } action: { overHomeIndicator = $0 }
        // Nearly full height at once: the strokes sit below the fold, so half a sheet always needed a drag up.
        // Not .large: iOS 26 makes a full-height sheet opaque, and a hair under it keeps the Liquid Glass.
        .presentationDetents([.fraction(0.97)])
        // On iPad a page-sized sheet, not the small form one: the strokes need the room.
        .presentationSizing(.page)
        .presentationDragIndicator(.visible)
    }
}

/// How a level shows its lessons: a winding path of stops, or the compact list. Remembered across launches.
enum LessonLayout: String {
    case path, list
    static let key = "lessonLayout"

    struct Switch: View {
        @AppStorage(LessonLayout.key) private var layout = LessonLayout.path
        var body: some View {
            Segmented(options: [(LessonLayout.path, "Path"), (.list, "List")], selection: $layout, glyphs: [.path: "path", .list: "lines"], iconOnly: true)
                .frame(width: 112)
                .accessibilityLabel("Lesson layout")
        }
    }
}
