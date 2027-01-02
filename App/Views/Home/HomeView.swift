import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var path: NavigationPath
    let cards: [Card]
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    /// The study day on screen: the date, the greeting and the words of the day change with it at 4 a.m.
    @State private var day = Date.now.dayKey
    @Environment(\.openLevel) private var openLevel
    @AppStorage(Settings.event) private var event = SeasonEvent.none
    @Environment(\.horizontalSizeClass) private var width

    /// The lesson to go on with, or the path's end.
    @ViewBuilder private func hero(_ next: (lesson: Lesson, book: Book)?, _ learned: Set<String>) -> some View {
        if let next { LessonHero(lesson: next.lesson, book: next.book, learned: learned) } else { FinishedHero() }
    }

    var body: some View {
        let learned = Set(cards.map(\.wordId))
        let books = Catalog.books
        let next = Course.next(books, learned)
        let lessonsDone = books.reduce(0) { $0 + $1.lessons.filter { $0.isDone(learned) }.count }
        let lessonsAll = books.reduce(0) { $0 + $1.lessons.count }
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Baobao says hello; during an event its scene to play with takes the whole row instead.
                    if event != .none {
                        EventScene(event: event).id(event).popIn(0)
                    } else {
                        HStack(spacing: 14) {
                            // As tall as the bubble, not Baobao: taller, he'd widen the gap under it. He overhangs into the
                            // clear margins of his own picture.
                            Color.clear.frame(width: 96).overlay { LiveMascot(mood: .happy, size: 96, waves: true).offset(y: 96 * mascot.level) }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Date.now.studyNoon.formatted(.dateTime.weekday(.wide).month(.wide).day())).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                                Text("\(greeting) 👋").font(.display(25, .black, relativeTo: .largeTitle)).fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background { SpeechBubble().fill(Ink.card).overlay { SpeechBubble().stroke(Ink.cardEdge, style: StrokeStyle(lineWidth: 2, lineJoin: .round)) } }
                            .background { SpeechBubble().fill(Ink.cardEdge).offset(y: GlassCard.depth) }
                            .padding(.bottom, GlassCard.depth)
                        }
                        .popIn(0)
                    }
                    if width == .regular {
                        // Where an iPad has the room: the lesson to go on with on the left, the words of the day on the right,
                        // half each and as tall as each other.
                        HStack(alignment: .top, spacing: 16) {
                            hero(next, learned).frame(maxWidth: .infinity).popIn(1)
                            WordsOfDay(words: Course.wordsOfDay(books)).frame(maxWidth: .infinity).popIn(2)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    } else {
                        WordsOfDay(words: Course.wordsOfDay(books)).popIn(1)
                        hero(next, learned).popIn(2)
                    }
                    SectionTitle(text: "HSK journey", trailing: "\(lessonsDone)/\(lessonsAll) lessons")
                    // One column, or two where an iPad has the room.
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16)], spacing: 16) {
                        ForEach(Array(books.enumerated()), id: \.element.id) { i, book in
                            Button { openLevel(book.id) } label: { LevelRow(book: book, learned: learned, isNext: book.id == next?.book.id) }
                                .buttonStyle(.press)
                                .softScroll()
                                // Only the first rows wait their turn: further down, a row must be there as it is scrolled to.
                                .popIn(i < 2 ? 3 + i : 0)
                        }
                    }
                    if !Catalog.comingSoon.isEmpty { ComingSoon(books: Catalog.comingSoon).popIn() }
                }
                .foregroundStyle(Ink.label)
                .page()
            }
            .onScrollPhaseChange { _, now in HomeScroll.shared.moving = now.isScrolling }
            .syncRefreshable()
            .background(Ink.paper)
            .rootChrome(.home)
            .appDestinations()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { NavigationLink(value: MenuPage.stats) { StreakCount().id(day) } }
            }
        }
        .task(id: day) {
            try? await Task.sleep(for: .seconds(Date.now.dayEnd.timeIntervalSinceNow + 1))
            if !Task.isCancelled { day = Date.now.dayKey }
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        // Before 4 a.m. it is still the evening of the study day shown above.
        return h < Date.rolloverHour || h >= 18 ? "Good evening" : h < 12 ? "Good morning" : "Good afternoon"
    }
}

enum Course {
    /// Three words a day, the same all day, from the start of the course.
    static func wordsOfDay(_ books: [Book], on date: Date = .now) -> [Word] {
        let words = books.prefix(2).flatMap { $0.lessons.flatMap(\.words) }.filter { $0.hanzi.count <= 2 }
        guard !words.isEmpty else { return [] }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date.studyNoon) ?? 0
        return (0..<3).map { words[(day * 7919 + $0 * 104_729) % words.count] }
    }

    /// The first lesson in course order that still has words to learn.
    static func next(_ books: [Book], _ learned: Set<String>) -> (lesson: Lesson, book: Book)? {
        for book in books { for lesson in book.lessons where !lesson.isDone(learned) { return (lesson, book) } }
        return nil
    }
}

/// The lesson to continue.
struct LessonHero: View {
    let lesson: Lesson
    let book: Book
    let learned: Set<String>
    @Environment(\.openLesson) private var openLesson

    var body: some View {
        let done = lesson.words.filter { learned.contains($0.id) }.count
        let pct = Int((Double(done) / Double(max(1, lesson.words.count)) * 100).rounded())
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(book.name) · Lesson \(lesson.number)").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                    Text(lesson.title).font(.han(30)).fontWeight(.bold).lineLimit(1).minimumScaleFactor(0.6)
                    if !lesson.translation.isEmpty { Text(lesson.translation).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                LiveMascot(.reading, size: 76).accessibilityHidden(true)
            }
            HStack(spacing: 10) {
                ProgressBar(value: Double(pct) / 100, fill: AnyShapeStyle(Color(hex: Palette.grass)))
                Text("\(pct)%").font(.ui(.footnote, .heavy)).monospacedDigit().rolls(pct).foregroundStyle(Ink.secondary)
                Button { openLesson(lesson) } label: { Label(done == 0 ? "Start" : "Continue", glyph: "arrow").labelStyle(TrailingIcon()) }
                    .buttonStyle(.inkPill).fixedSize().padding(.leading, 6)
            }
            // Beside the words of the day on an iPad, the bar keeps to the bottom of the taller card.
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(16)
        .glassCard(radius: 26)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Current lesson")
    }
}

/// Every lesson done.
struct FinishedHero: View {
    @Environment(\.selectTab) private var selectTab
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Path complete!").font(.display(22, .black)).lineLimit(1).minimumScaleFactor(0.7)
                Text("Review to keep every word fresh.").font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
                Button { selectTab(.review) } label: { Label("Review", glyph: "arrow").labelStyle(TrailingIcon()) }.buttonStyle(.inkPill).padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            LiveMascot(.cheer, size: 96).accessibilityHidden(true)
        }
        .frame(maxHeight: .infinity)
        .padding(16)
        .glassCard(radius: 26)
    }
}

/// Today's three words: one shown large, the three as a small switch below.
private struct WordsOfDay: View {
    let words: [Word]
    @State private var pick = 0
    @State private var open: Word?
    var body: some View {
        if words.indices.contains(pick) {
            let w = words[pick]
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Words of the day").font(.display(17, .black, relativeTo: .headline))
                    Spacer()
                    Segmented(options: words.indices.map { ($0, words[$0].hanzi) }, selection: $pick).fixedSize()
                }
                HStack(spacing: 12) {
                    Text(w.hanzi).font(.han(44)).lineLimit(1).minimumScaleFactor(0.6).popIn(0)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(w.pinyin).font(.pinyin(.headline, .bold)).foregroundStyle(Palette.accentInk)
                        Text(w.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    .popIn(1)
                    Spacer(minLength: 0)
                    if let e = w.emoji { Text(e).font(.largeTitle).popIn(2) }
                    SpeakButton(text: w.hanzi, size: 44)
                }
                // The old word goes at once and the new one pops in: they never fade through each other.
                .id(pick)
                // Tapping the word opens how to write it; the speaker button keeps its own tap.
                .contentShape(.rect)
                .onTapGesture { open = w }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Shows how to write it")
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(16)
            .glassCard(radius: 26)
            .sheet(item: $open) { WordSheet(word: $0) }
        }
    }
}

/// A rounded box with a tail pointing at whoever is speaking: on its left side, or on top at the picture above its `up` end.
struct SpeechBubble: Shape {
    var up: HorizontalAlignment?
    func path(in r: CGRect) -> Path {
        let tail = Path { p in
            if let up {
                let x = up == .trailing ? r.maxX - 30 : r.minX + 30
                p.move(to: CGPoint(x: x - 10, y: r.minY + 2)); p.addLine(to: CGPoint(x: x, y: r.minY - 9)); p.addLine(to: CGPoint(x: x + 10, y: r.minY + 2))
                p.closeSubpath()
                return
            }
            p.move(to: CGPoint(x: r.minX + 2, y: r.midY - 10)); p.addLine(to: CGPoint(x: r.minX - 10, y: r.midY)); p.addLine(to: CGPoint(x: r.minX + 2, y: r.midY + 10))
            p.closeSubpath()
        }
        return Path(roundedRect: r, cornerRadius: 20, style: .continuous).union(tail)
    }
}

/// "Continue →": text first, icon after.
struct TrailingIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) { configuration.title; configuration.icon }
    }
}
