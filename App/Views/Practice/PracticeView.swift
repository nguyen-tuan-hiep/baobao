import SwiftUI
import SwiftData

/// Short games with the words already learned. They only read the cards: no answer here is kept, synced or backed up,
/// and none moves a word's review date.
enum Game: String, CaseIterable, Identifiable {
    case match, listen, tones, tricky
    var id: String { rawValue }
    var title: String { switch self { case .match: "Match pairs"; case .listen: "Listen"; case .tones: "Tones"; case .tricky: "Often forgotten" } }
    var about: String {
        switch self {
        case .match: "Join each word to its meaning"
        case .listen: "Hear a word, pick its hanzi"
        case .tones: "Which tone does it take?"
        case .tricky: "See them all, then practice them"
        }
    }
    var icon: Icon { switch self { case .match: .cards; case .listen: .ear; case .tones: .note; case .tricky: .brain } }
    static let length = 10
}

struct PracticeView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.selectTab) private var selectTab
    @State private var words: [Word] = []
    /// How many words are on the often-forgotten list.
    @State private var forgotten = 0
    @State private var loaded = false
    @State private var game: Game?
    @Namespace private var tiles

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "Play with words you know", title: "Practice", pose: .play)
                if loaded && words.count < Game.length {
                    VStack(spacing: 12) {
                        Text("Learn a lesson first, then come back to play with its words.")
                            .font(.ui(.body, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                        Button { selectTab(.lessons) } label: { Label("Go to Lessons", glyph: "arrow") }.buttonStyle(.inkPill)
                    }
                    .padding(24).frame(maxWidth: .infinity).glassCard()
                } else if loaded {
                    LazyVGrid(columns: columns(size == .regular ? 4 : 2, spacing: 14), spacing: 14) {
                        ForEach(Array(Game.allCases.enumerated()), id: \.element) { i, g in tile(g).popIn(i) }
                    }
                    Text("Just for fun: scores aren't kept, and your review schedule stays as it is.")
                        .font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                        .padding(.horizontal, 4)
                }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
        // The game grows out of its tile. Only Close leaves it: the zoom's own swipe down would drop a game half played.
        .fullScreenCover(item: $game) { g in GameView(game: g, words: words).studyTime().navigationTransition(.zoom(sourceID: g, in: tiles)).interactiveDismissDisabled() }
    }

    private func tile(_ g: Game) -> some View {
        let empty = g == .tricky && forgotten == 0
        let label =
            VStack(alignment: .leading, spacing: 4) {
                IconView(icon: g.icon, size: 52).padding(.bottom, 8)
                Text(g.title).font(.display(19, .black, relativeTo: .headline))
                Text(empty ? "None right now" : g.about)
                    .font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                    .multilineTextAlignment(.leading).lineLimit(2, reservesSpace: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        return Group {
            // Its words first, with the game on their page.
            if g == .tricky { NavigationLink { ForgottenView().studyTime().eventSky() } label: { label } } else { Button { game = g } label: { label } }
        }
        .buttonStyle(SoftStyle(radius: 26))
        .matchedTransitionSource(id: g, in: tiles)
        .disabled(empty).opacity(empty ? 0.55 : 1)
    }

    private func load() {
        let cards = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        words = cards.compactMap { Catalog.wordIndex[$0.wordId]?.word }
        forgotten = Progress.forgotten(cards).count
        loaded = true
    }
}

// MARK: - Questions

struct Question: Identifiable {
    enum Kind: Equatable { case listen, meaning, tone(Int) }
    let id = UUID()
    let word: Word
    let kind: Kind
    let options: [String]
    let answer: Int

    static func make(_ game: Game, from words: [Word]) -> [Question] {
        let all = Catalog.books.flatMap { $0.lessons.flatMap(\.words) }
        let pool = words.shuffled().filter { game != .tones || !toneSpots($0).isEmpty }.prefix(Game.length)
        return pool.enumerated().map { i, w in
            switch game {
            case .tones: tone(w)
            case .tricky: i % 3 == 0 ? pick(w, .meaning, all) : i % 3 == 1 || toneSpots(w).isEmpty ? pick(w, .listen, all) : tone(w)
            default: pick(w, .listen, words.count > 40 ? words : all)
            }
        }
    }

    /// The characters whose tone can be asked: every syllable marked, so marks and characters line up, and not 一 or 不,
    /// whose tone shifts with the next one.
    static func toneSpots(_ w: Word) -> [Int] {
        let chars = Array(w.hanzi)
        guard w.hanzi.unicodeScalars.allSatisfy(\.properties.isIdeographic), Tones.of(w.pinyin, count: 20).count(where: { $0 < 5 }) == chars.count else { return [] }
        return chars.indices.filter { !"一不".contains(chars[$0]) }
    }

    private static func tone(_ w: Word) -> Question {
        let spot = toneSpots(w).randomElement()!
        return Question(word: w, kind: .tone(spot), options: ["ā", "á", "ǎ", "à"], answer: Tones.of(w.pinyin, count: w.hanzi.count)[spot] - 1)
    }

    /// Three wrong answers beside the right one: never one that sounds, looks or means the same; words as long as this one first.
    private static func pick(_ w: Word, _ kind: Kind, _ from: [Word]) -> Question {
        var wrong: [Word] = []
        let mixed = from.shuffled()
        for other in mixed.filter({ $0.hanzi.count == w.hanzi.count }) + mixed {
            if wrong.count == 3 { break }
            if !(wrong + [w]).contains(where: { $0.hanzi == other.hanzi || $0.meaning == other.meaning || Pinyin.same($0.pinyin, other.pinyin) }) { wrong.append(other) }
        }
        let options = (wrong + [w]).shuffled()
        return Question(word: w, kind: kind, options: options.map { kind == .meaning ? $0.meaning : $0.hanzi }, answer: options.firstIndex(of: w)!)
    }

    #if DEBUG
    static func selfCheck() {
        let words = Array(Catalog.books.flatMap { $0.lessons.flatMap(\.words) }.prefix(60))
        for g in [Game.listen, .tones, .tricky] {
            let qs = make(g, from: words)
            assert(qs.count == Game.length && qs.allSatisfy { Set($0.options).count == 4 && $0.options.indices.contains($0.answer) }, "\(g) questions")
            assert(qs.allSatisfy { q in q.kind != .listen || q.options[q.answer] == q.word.hanzi }, "\(g) answers")
        }
        func spots(_ h: String, _ p: String) -> [Int] { toneSpots(Word(id: "", hanzi: h, pinyin: p, pos: "", meaning: "", emoji: nil)) }
        assert(spots("你好", "nǐ hǎo") == [0, 1] && spots("谢谢", "xièxie") == [] && spots("一切", "yíqiè") == [1] && spots("差点儿", "chàdiǎnr") == [])
        assert(Set(pairs(from: words).flatMap { $0 }.map(\.meaning)).count == Game.length)
    }
    #endif

    /// Match's rounds of five, no hanzi or meaning twice in the game.
    static func pairs(from words: [Word]) -> [[Word]] {
        var out: [Word] = []
        for w in words.shuffled() where out.count < Game.length && !out.contains(where: { $0.hanzi == w.hanzi || $0.meaning == w.meaning }) { out.append(w) }
        return stride(from: 0, to: out.count, by: 5).map { Array(out[$0..<min($0 + 5, out.count)]) }
    }
}

// MARK: - A game, from the first question to the score

struct GameView: View {
    let game: Game
    let words: [Word]
    @Environment(\.dismiss) private var dismiss
    @State private var round = 0
    @State private var done = 0.0
    @State private var result: Result?
    struct Result { let total: Int; let missed: [Word]; let seconds: Int }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button { dismiss() } label: { IconView(icon: .close, size: 26).frame(width: 44, height: 44).contentShape(.rect) }
                    .buttonStyle(.press).accessibilityLabel("Close").keyboardShortcut(.cancelAction)
                GameBar(done: $done, full: result != nil)
            }
            .padding(.trailing, 8)
            Group {
                if let result {
                    ScoreView(result: result, again: { done = 0; self.result = nil; round += 1 }, close: { dismiss() })
                } else if game == .match {
                    MatchGame(rounds: Question.pairs(from: words), done: $done) { finish($0, $1, $2) }
                } else {
                    QuizGame(questions: Question.make(game, from: words), done: $done) { finish($0, $1, $2) }
                }
            }
            .id(round)
        }
        .padding(.horizontal, 16).padding(.top, 8)
        .frame(maxWidth: 620).frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Ink.label)
        .background(Ink.paper)
    }

    private func finish(_ total: Int, _ missed: [Word], _ start: Date) {
        Sfx.play(missed.isEmpty ? .lesson : .caughtup)
        withAnimation(.smooth) { result = Result(total: total, missed: missed, seconds: Int(Date.now.timeIntervalSince(start))) }
    }
}

/// Reads `done` here, not in GameView: there every answer drew fresh questions from the whole course, only to drop them.
private struct GameBar: View {
    @Binding var done: Double
    let full: Bool
    var body: some View { ProgressBar(value: full ? 1 : done, fill: AnyShapeStyle(Color(hex: Palette.grass)), height: 16) }
}

private struct QuizGame: View {
    /// State, so a redraw of the game doesn't draw new questions.
    @State var questions: [Question]
    @Binding var done: Double
    let finish: (Int, [Word], Date) -> Void
    @State private var at = 0
    @State private var chosen: Int?
    @State private var missed: [Word] = []
    @State private var start = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        let q = questions[at]
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 28) {
                    Text(q.kind == .listen ? "Which word do you hear?" : q.kind == .meaning ? "What does it mean?" : "Which tone is the blue one?")
                        .font(.display(24, .black, relativeTo: .title2)).frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    prompt(q).frame(maxWidth: .infinity, minHeight: 130)
                    LazyVGrid(columns: columns(q.kind == .meaning ? 1 : 2, spacing: 12), spacing: 12) {
                        ForEach(q.options.indices, id: \.self) { i in option(q, i) }
                    }
                    .allowsHitTesting(chosen == nil)
                }
                .padding(.top, 20).padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            if let chosen { verdict(q, right: chosen == q.answer).transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .id(at)
        .transition(.next(still: reduce))
        .onAppear { hear(q) }
    }

    /// The word is heard as a Listen question opens; the others would give their answer away.
    private func hear(_ q: Question) { if q.kind == .listen { Speech.shared.say(q.word.hanzi) } }

    @ViewBuilder private func prompt(_ q: Question) -> some View {
        switch q.kind {
        case .listen: SpeakButton(text: q.word.hanzi, size: 112)
        case .meaning: Text(q.word.hanzi).font(.han(72)).lineLimit(1).minimumScaleFactor(0.4)
        case .tone(let spot):
            HStack(spacing: 6) {
                ForEach(Array(q.word.hanzi.enumerated()), id: \.offset) { i, c in
                    Text(String(c)).font(.han(72)).lineLimit(1).minimumScaleFactor(0.4)
                        .foregroundStyle(i == spot ? Palette.accentInk : Ink.label)
                        .padding(.bottom, 8)
                        .overlay(alignment: .bottom) { if i == spot { Capsule().fill(Color(hex: Palette.accent)).frame(height: 6) } }
                }
            }
            .accessibilityElement()
            .accessibilityLabel("\(q.word.hanzi), the tone of \(String(Array(q.word.hanzi)[spot]))")
        }
    }

    private func option(_ q: Question, _ i: Int) -> some View {
        let tint: UInt32? = chosen == nil ? nil : i == q.answer ? Palette.grass : i == chosen ? Palette.cherry : nil
        return Button { choose(q, i) } label: {
            Group {
                switch q.kind {
                case .listen: Text(q.options[i]).font(.han(34)).lineLimit(1).minimumScaleFactor(0.4)
                case .meaning: Text(q.options[i]).font(.ui(.headline, .bold)).lineLimit(3).minimumScaleFactor(0.7)
                case .tone: VStack(spacing: 0) {
                    Text(q.options[i]).font(.pinyin(.largeTitle, .bold)).foregroundStyle(Palette.tone(i + 1))
                    Text("Tone \(i + 1)").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                }
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: q.kind == .meaning ? 60 : 86)
        }
        .buttonStyle(SoftStyle(radius: 20, tint: tint))
        .opacity(chosen != nil && tint == nil ? 0.5 : 1)
        // Chosen wrong, only the wrong one moves; the right one just turns green.
        .answered(chosen == i ? i == q.answer : nil)
    }

    private func choose(_ q: Question, _ i: Int) {
        guard chosen == nil else { return }
        let right = i == q.answer
        if !right { missed.append(q.word) }
        Sfx.answer(right ? .good : .again)
        Haptics.answered(right)
        withAnimation(.spring(duration: 0.35, bounce: 0.2)) { chosen = i; done = Double(at + 1) / Double(questions.count) }
        AccessibilityNotification.Announcement("\(right ? "Correct" : "Wrong"). \(q.word.hanzi), \(q.word.meaning)").post()
    }

    private func verdict(_ q: Question, right: Bool) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                RatingReaction(rating: right ? .good : .again).frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(right ? "Correct!" : "Not quite").font(.display(20, .black, relativeTo: .title3))
                        .foregroundStyle(right ? Palette.good : Palette.tone(1))
                    Text("\(Text(q.word.hanzi).font(.han(20)))  \(Text(q.word.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk))")
                    Text(q.word.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(2)
                }
                Spacer(minLength: 0)
                SpeakButton(text: q.word.hanzi, size: 40)
            }
            .padding(14).glassCard(radius: 24, tint: right ? Palette.grass : Palette.cherry)
            Button("Continue") { next() }.buttonStyle(.inkPillFull).keyboardShortcut(.defaultAction)
        }
        .padding(.bottom, 12)
    }

    private func next() {
        guard at + 1 < questions.count else { return finish(questions.count, missed, start) }
        withAnimation(.smooth(duration: 0.4)) { chosen = nil; at += 1 }
    }
}

private struct MatchGame: View {
    /// State, so a redraw of the game doesn't deal again.
    @State var rounds: [[Word]]
    @Binding var done: Double
    let finish: (Int, [Word], Date) -> Void
    @State private var at = 0
    /// The meanings' order in this round.
    @State private var right: [Word] = []
    @State private var picked: Pick?
    /// The two just joined wrongly, red for a moment.
    @State private var wrong: [Pick] = []
    @State private var joined: Set<String> = []
    @State private var missed: [Word] = []
    @State private var start = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduce
    struct Pick: Equatable { let id: String; let hanzi: Bool }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Tap the pairs").font(.display(24, .black, relativeTo: .title2)).accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: 12) {
                column(rounds[at], hanzi: true)
                column(right, hanzi: false)
            }
            .id(at)
            .transition(.next(still: reduce))
            Spacer(minLength: 0)
        }
        .padding(.top, 20)
        .onAppear { right = rounds[0].shuffled() }
    }

    private func column(_ words: [Word], hanzi: Bool) -> some View {
        VStack(spacing: 14) {
            ForEach(words) { w in
                let me = Pick(id: w.id, hanzi: hanzi), out = joined.contains(w.id)
                let tint: UInt32? = out ? Palette.grass : wrong.contains(me) ? Palette.cherry : picked == me ? Palette.sky : nil
                Button { tap(me, w) } label: {
                    Group {
                        if hanzi { Text(w.hanzi).font(.han(30)).lineLimit(1).minimumScaleFactor(0.4) }
                        else { Text(w.meaning).font(.ui(.subheadline, .bold)).lineLimit(3).minimumScaleFactor(0.7).multilineTextAlignment(.center) }
                    }
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity).frame(height: 84)
                }
                .buttonStyle(SoftStyle(radius: 20, tint: tint))
                .opacity(out ? 0.35 : 1)
                .answered(out ? true : wrong.contains(me) ? false : nil)
                .allowsHitTesting(!out)
                .accessibilityAddTraits(picked == me ? .isSelected : [])
                .accessibilityHidden(out)
            }
        }
    }

    private func tap(_ me: Pick, _ word: Word) {
        guard let first = picked, first.hanzi != me.hanzi else {
            // At once, with no fade: the tile must answer the finger.
            picked = picked == me ? nil : me; wrong = []
            Haptics.picked()
            if me.hanzi { Speech.shared.say(word.hanzi) }
            return
        }
        picked = nil
        let ok = first.id == me.id
        Haptics.answered(ok)
        Sfx.answer(ok ? .good : .again)
        guard ok else {
            // The word they were asked about is the hanzi's.
            if let w = rounds[at].first(where: { $0.id == (me.hanzi ? me.id : first.id) }), !missed.contains(w) { missed.append(w) }
            withAnimation(.snappy(duration: 0.2)) { wrong = [first, me] }
            Task { try? await Task.sleep(for: .milliseconds(600)); withAnimation(.smooth) { if wrong == [first, me] { wrong = [] } } }
            return
        }
        let total = rounds.reduce(0) { $0 + $1.count }
        withAnimation(.spring(duration: 0.3)) {
            joined.insert(me.id); wrong = []
            done = Double(joined.count) / Double(total)
        }
        guard rounds[at].allSatisfy({ joined.contains($0.id) }) else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            if at + 1 < rounds.count { withAnimation(.smooth) { at += 1; right = rounds[at].shuffled() } } else { finish(total, missed, start) }
        }
    }
}

private struct ScoreView: View {
    let result: GameView.Result
    let again: () -> Void
    let close: () -> Void
    @State private var word: Word?
    /// The score as it counts up.
    @State private var counted = 0

    var body: some View {
        let right = result.total - result.missed.count, perfect = result.missed.isEmpty
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 8) {
                    LiveMascot(right * 2 >= result.total ? .cheer : .hello, size: 150)
                        .overlay { if perfect { Burst(reach: 170) } }
                        .padding(.top, 30)
                    Text(perfect ? "Perfect!" : right * 2 >= result.total ? "Well done!" : "Keep going!").font(.display(32, .black, relativeTo: .largeTitle)).popIn(3)
                    Text("\(counted) of \(result.total) right · \(Duration.seconds(result.seconds).formatted(.time(pattern: .minuteSecond)))")
                        .font(.ui(.headline, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                        .contentTransition(.numericText(value: Double(counted))).popIn(5)
                        .onAppear { withAnimation(.smooth(duration: 0.8).delay(0.5)) { counted = right } }
                        .accessibilityLabel("\(right) of \(result.total) right")
                    if !perfect {
                        SectionTitle(text: "Look again").padding(.top, 20).popIn(6)
                        VStack(spacing: 0) {
                            ForEach(Array(result.missed.enumerated()), id: \.element.id) { i, w in
                                if i > 0 { Divider().overlay(Ink.separator) }
                                Button { word = w } label: {
                                    HStack(spacing: 12) {
                                        Text(w.hanzi).font(.han(24)).lineLimit(1).minimumScaleFactor(0.6)
                                        VStack(alignment: .leading, spacing: 0) {
                                            Text(w.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk)
                                            Text(w.meaning).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                                        }
                                        Spacer(minLength: 0)
                                        Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
                                    }
                                    .padding(.horizontal, 16).padding(.vertical, 10).contentShape(.rect)
                                }
                                .buttonStyle(.press)
                            }
                        }
                        .glassCard(radius: 24)
                        .popIn(7)
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            VStack(spacing: 6) {
                Button("Play again", action: again).buttonStyle(.inkPillFull)
                Button("Done", action: close).buttonStyle(.press).font(.ui(.headline, .heavy)).foregroundStyle(Palette.accentInk).frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.bottom, 8)
        }
        .sheet(item: $word) { WordSheet(word: $0) }
    }
}
