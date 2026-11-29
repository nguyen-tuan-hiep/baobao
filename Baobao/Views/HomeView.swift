import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var path: NavigationPath
    @AppStorage(Settings.version) private var versionRaw = HSKVersion.v3.rawValue
    @Query private var cards: [Card]
    /// The study day on screen: the date, the greeting and the words of the day change with it at 4 a.m.
    @State private var day = Date.now.dayKey

    private var version: HSKVersion { HSKVersion(rawValue: versionRaw) ?? .v3 }

    var body: some View {
        let learned = Set(cards.map(\.wordId))
        let books = Catalog.books(version)
        let next = Course.next(books, learned)
        let lessonsDone = books.reduce(0) { $0 + $1.lessons.filter { $0.words.allSatisfy { learned.contains($0.id) } }.count }
        let lessonsAll = books.reduce(0) { $0 + $1.lessons.count }
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Date.now.studyNoon.formatted(.dateTime.weekday(.wide).month(.wide).day())).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                        Text(greeting).font(.display(30, .black, relativeTo: .largeTitle)).fixedSize(horizontal: false, vertical: true)
                        Text("\(learned.filter { $0.hasPrefix(version.prefix) }.count) words learned.").font(.subheadline).foregroundStyle(Ink.secondary)
                    }
                    WordsOfDay(words: Course.wordsOfDay(books))
                    WeekStreak()
                    if let next { LessonHero(lesson: next.lesson, book: next.book, learned: learned) } else { FinishedHero() }
                    SectionTitle(text: "HSK journey", trailing: "\(lessonsDone)/\(lessonsAll) lessons")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 18) {
                        ForEach(books) { book in
                            NavigationLink(value: book) { LevelTile(book: book, learned: learned, isNext: book.id == next?.book.id) }
                                .buttonStyle(.press)
                        }
                    }
                    .padding(.top, 4)
                }
                .foregroundStyle(Ink.label)
                .page()
            }
            .syncRefreshable()
            .background(Ink.paper)
            .rootChrome()
            .appDestinations()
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
        for book in books { for lesson in book.lessons where !lesson.words.allSatisfy({ learned.contains($0.id) }) { return (lesson, book) } }
        return nil
    }
}

/// The lesson to continue: the hero of Home, on a sun-yellow glow with Baobao sitting in the light.
struct LessonHero: View {
    let lesson: Lesson
    let book: Book
    let learned: Set<String>
    private let tint = Palette.sun

    var body: some View {
        let done = lesson.words.filter { learned.contains($0.id) }.count
        let pct = Int((Double(done) / Double(max(1, lesson.words.count)) * 100).rounded())
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 7) {
                    Circle().fill(Glow.deep(tint)).frame(width: 8, height: 8)
                    Text("HSK \(book.level) · Lesson \(lesson.number)")
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                Text(lesson.title).font(.han(44)).fontWeight(.bold).lineLimit(2).minimumScaleFactor(0.5)
                if !lesson.titleEn.isEmpty { Text(lesson.titleEn).font(.callout.weight(.medium)).foregroundStyle(Ink.secondary) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Clear of Baobao, who reads on the right half of the painting.
            .padding(.trailing, 120)
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                ProgressBar(value: Double(pct) / 100, fill: AnyShapeStyle(Glow.deep(tint)), track: Glow.track(tint), height: 6).frame(maxWidth: 170)
                Text("\(pct)%").font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.secondary)
            }
            NavigationLink(value: lesson) { Label(done == 0 ? "Start" : "Continue", systemImage: "arrow.right").labelStyle(TrailingIcon()) }
                .buttonStyle(.inkPill)
        }
        .foregroundStyle(Ink.label)
        .padding(24)
        .frame(maxWidth: .infinity, minHeight: 230, alignment: .topLeading)
        .artTile("home-hero", radius: 36)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Current lesson")
    }
}

private struct FinishedHero: View {
    @Environment(\.selectTab) private var selectTab
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image("baobao-cheer").resizable().scaledToFit().frame(width: 110).accessibilityHidden(true)
            Text("You have finished the whole path").font(.display(26, .heavy))
            Text("Keep reviewing your word cards so they stay fresh.").font(.callout).foregroundStyle(Ink.secondary)
            Button { selectTab(.review) } label: { Label("Review", systemImage: "arrow.right").labelStyle(TrailingIcon()) }.buttonStyle(.inkPill).padding(.top, 6)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glowTile(Palette.yellow, radius: 36)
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
                    Text("Words of the day").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Spacer()
                    Picker("Word", selection: $pick.animation(.snappy)) {
                        ForEach(words.indices, id: \.self) { Text(words[$0].hanzi).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .sensoryFeedback(.selection, trigger: pick)
                }
                HStack(spacing: 12) {
                    Image("baobao-books").resizable().scaledToFit().frame(width: 76).padding(.leading, -6).padding(.bottom, -16)
                        .accessibilityHidden(true)
                    Text(w.hanzi).font(.han(44)).lineLimit(1).minimumScaleFactor(0.6)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(w.pinyin).font(.headline).foregroundStyle(Palette.good)
                        Text(w.meaning).font(.subheadline).foregroundStyle(Ink.secondary).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    if let e = w.emoji { Text(e).font(.largeTitle) }
                    SpeakButton(text: w.hanzi, size: 44)
                }
                .id(pick)
                .transition(.opacity)
                // Tapping the word opens how to write it; the speaker button keeps its own tap.
                .contentShape(.rect)
                .onTapGesture { open = w }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Shows how to write it")
            }
            .padding(16)
            .glassCard(radius: 26)
            .sheet(item: $open) { WordSheet(word: $0) }
        }
    }
}

/// "Continue →": text first, icon after.
struct TrailingIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) { configuration.title; configuration.icon.font(.footnote.weight(.bold)) }
    }
}
