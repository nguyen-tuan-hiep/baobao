import PencilKit
import SwiftUI
import SwiftData

/// Words picked for custom study: flipped through in order, outside the FSRS schedule.
struct CustomDeck: Equatable {
    var title: String
    var ids: [String]
    var index = 0
}

struct ReviewView: View {
    @Binding var path: NavigationPath
    /// From the root's query: each tab querying for itself re-read every card after every answer.
    let cards: [Card]
    @Environment(\.modelContext) private var context
    @Environment(\.selectTab) private var selectTab
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.scenePhase) private var phase
    @State private var now = Date.now
    @Environment(\.queueMemo) private var sharedMemo
    @State private var ownMemo = QueueMemo()
    private var memo: QueueMemo { sharedMemo ?? ownMemo }
    @State private var flipped = false
    @State private var graded = 0
    @State private var custom: CustomDeck?
    @State private var picking = false
    /// The card's drag while answering by swipe, and where it flies when let go. In an observable box read only by the
    /// card and Baobao's slot, so a drag redraws those two each frame, not the whole screen (queue, FSRS waits, stats).
    @State private var swipe = Swipe()
    /// The card just thrown off. It stays hidden until the next takes its place: the review list updates a beat
    /// after the answer, and without this the old card would snap back to centre, back face up, for a moment.
    @State private var gone: String?
    /// The answers take the place of Show answer under the same finger; they wait a beat after the flip so a quick
    /// second tap (or a tap that lands as they appear) doesn't grade the card unseen.
    @State private var armed = false
    /// Answers given this visit, newest last, so a mistaken rating can be taken back.
    @State private var undo: [Progress.Graded] = []
    /// The card held at the front until it's rated: one whose answer has been shown, or one just taken back.
    /// Without it, a card coming due could take its place, answer up and unseen.
    @State private var back: (id: String, reviewed: Date?)?
    @AppStorage(Settings.cardFront) private var cardFront = "hanzi"
    @AppStorage(Settings.typePinyin) private var typePinyin = false
    @AppStorage(Settings.writeHanzi) private var writeHanzi = false
    @AppStorage(Optimizer.offerKey) private var offerOptimize = false
    /// The keyboard is up for typing pinyin: the header steps aside so the card keeps its size above it.
    @State private var keyboard = false
    @State private var typed = TypedInput()
    @State private var todayDone = 0

    var body: some View {
        let prefix = Catalog.prefix
        // Stops at the first: the course's cards are listed only when something asks (see `mine`), not on every redraw.
        let none = !cards.contains { $0.wordId.hasPrefix(prefix) }
        let due = queue(prefix: prefix)
        // Right after the queue, which works it out.
        let next = memo.nextArrival.map { Self.next($0, now: now) }
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: 16) {
                if !keyboard {
                    // With the deck done, the card below says it.
                    PageHeader(eyebrow: custom != nil ? "Custom study" : due.isEmpty ? "Spaced repetition" : next ?? "Spaced repetition", title: custom == nil ? "Review" : custom!.title, pose: .hello,
                               mascot: AnyView(ReviewMascot(swipe: swipe)))
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                HStack(spacing: 8) {
                    if let custom {
                        Self.chip("\(min(custom.index + 1, custom.ids.count)) of \(custom.ids.count)", "stack")
                        Spacer()
                        Button { withAnimation(.smooth) { self.custom = nil; flipped = false } } label: {
                            Label("End", glyph: "cross", size: 12).font(.ui(.footnote, .bold)).padding(.horizontal, 12).frame(minHeight: 32)
                        }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(Ink.label)
                    } else {
                        let learning = due.filter { $0.state == .learning || $0.state == .relearning }.count
                        SessionProgress(learning: learning, review: due.count - learning, done: todayDone, swipe: swipe,
                                        undo: undo.isEmpty ? nil : { undoLast() },
                                        custom: none ? nil : { picking = true })
                    }
                }
                if offerOptimize && custom == nil && !keyboard {
                    NavigationLink(value: MenuPage.optimize) {
                        HStack(spacing: 10) {
                            IconView(icon: .sliders, size: 24)
                            Text("Time to optimize your reviews").font(.ui(.subheadline, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                            Spacer(minLength: 0)
                            Glyph("chevron", size: 14).foregroundStyle(Ink.tertiary)
                        }
                        .padding(.horizontal, 14).frame(minHeight: 44).glassCard()
                    }
                    .buttonStyle(.press)
                }
                if let deck = custom {
                    if deck.index < deck.ids.count, let entry = Catalog.wordIndex[deck.ids[deck.index]] {
                        // In a ZStack, as the review card: the old card leaves on top of the new one, not below it in the column.
                        ZStack { card(entry.word, id: "custom-\(deck.index)", rated: false) { _ in } }
                        if flipped {
                            Button { nextCustom() } label: { Text("Next").frame(minHeight: 58) }
                                .buttonStyle(.inkPillFull)
                                .keyboardShortcut(.space, modifiers: [])
                                .transition(.blurReplace)
                        } else {
                            showAnswer
                        }
                    } else {
                        empty(.cheer, title: "Deck done", text: "You went through \(deck.ids.count) words. Your review schedule is unchanged.") {
                            HStack(spacing: 10) {
                                Button { withAnimation(.smooth) { gone = nil; custom?.ids.shuffle(); custom?.index = 0 } } label: { Label("Again", glyph: "shuffle", size: 20) }.buttonStyle(.inkPill)
                                Button { withAnimation(.smooth) { custom = nil } } label: { Label("End", glyph: "cross", size: 16) }.buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.large).tint(Ink.label)
                            }
                        }
                    }
                } else if let card = due.first, let entry = Catalog.wordIndex[card.wordId] {
                    // In a ZStack that outlives each card: the old card leaves on top of the new one.
                    ZStack { self.card(entry.word, id: card.wordId) { r in grade(card, r, last: due.count == 1) } }
                    answerBar(card, last: due.count == 1)
                } else if none {
                    empty(.searching, title: "No words yet", text: "Learn words in a lesson and they come here for review at the right time.") {
                        Button { selectTab(.lessons) } label: { Label("Open Lessons", glyph: "arrow").labelStyle(TrailingIcon()) }.buttonStyle(.inkPill)
                    }
                } else {
                    empty(.asleep, title: "All caught up", text: next ?? "More new words tomorrow.") {
                        Button { picking = true } label: { Label("Custom study", glyph: "stack", size: 20) }.buttonStyle(.inkPill)
                    }
                }
            }
            .foregroundStyle(Ink.label)
            // Room for the dock, which the keyboard covers while it's up.
            .padding(.bottom, keyboard ? 0 : size == .regular ? 24 : 96)
            .readable()
            .frame(maxHeight: .infinity, alignment: .top)
            // On compact screens the card would shrink too much above the keyboard (the header makes the room instead);
            // on iPad the card is taller and must shrink to stay above the keyboard so the pinyin field isn't covered.
            .ignoresSafeArea(size == .regular ? [] : .keyboard)
            // Up only when the on-screen keyboard takes real room: a hardware keyboard still sends "will show" for its slim bar.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { n in
                let frame = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect) ?? .zero
                let up = frame.height > 150 && frame.minY < ((n.object as? UIScreen)?.bounds.height ?? .infinity) - 150
                if up != keyboard { withAnimation(.smooth) { keyboard = up } }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in withAnimation(.smooth) { keyboard = false } }
            // The keyboard goes away with a tap on the page around the card, or a swipe down anywhere on it.
            // Under the bars too: the tap gesture would otherwise keep the colour inside the safe area (black edges in dark mode).
            .background(Ink.paper.ignoresSafeArea().onTapGesture { hideKeyboard() })
            .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded { d in
                if d.translation.height > 60 && d.translation.height > abs(d.translation.width) * 2 { hideKeyboard() }
            }, including: keyboard ? .all : .subviews)
            .toolbar {
                // Tone keys on the keyboard's own bar, across its whole width (beside an iPad's sidebar too),
                // so marking a tone doesn't mean switching to the digit keys. Set before the keyboard opens: added after, it isn't shown.
                // Not tied to the flip or to Type pinyin: the bar only shows while the field is focused, and one added later
                // (Type pinyin turned on from the menu) never showed.
                do {
                    ToolbarItemGroup(placement: .keyboard) {
                        ForEach(1...4, id: \.self) { t in
                            Button {
                                // Only once a syllable is typed: a lone digit would stay in the answer.
                                let m = Pinyin.marked(typed.text + "\(t)"); if m != typed.text + "\(t)" { typed.text = m }
                            } label: {
                                // Drawn, not typed: the font's ˉ ˊ ˇ ˋ come in different weights and sizes.
                                ToneMark(tone: t).stroke(Palette.tone(t), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                                    .frame(width: 17, height: 11).frame(width: 44, height: 36)
                            }
                            .accessibilityLabel("Tone \(t)")
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // How the card looks only; the schedule and ratings stay the same.
                    Menu {
                        Picker("Card front", selection: $cardFront) {
                            Label("Chinese", menuGlyph: "wen").tag("hanzi")
                            Label("Meaning", menuGlyph: "lines").tag("meaning")
                        }
                        .pickerStyle(.inline)
                        Toggle(isOn: $typePinyin) { Label("Type pinyin", menuGlyph: "keyboard") }
                        Toggle(isOn: $writeHanzi) { Label("Write hanzi", menuGlyph: "pencil") }
                    } label: {
                        IconView(icon: .sliders, size: 26)
                    }
                    .accessibilityLabel("Card options")
                }
            }
            .rootChrome(.review)
            .appDestinations()
            .sensoryFeedback(.impact(weight: .light), trigger: graded)
            // The field is on the front: turned on with the answer showing, the card turns back to it.
            .onChange(of: typePinyin) { _, on in if on && flipped { withAnimation(.smooth(duration: 0.35)) { flipped = false } } }
            .onChange(of: writeHanzi) { _, on in
                // Writing the word asks for it from its meaning: with the hanzi showing there'd be nothing to recall.
                if on { cardFront = "meaning" }
                if on && flipped { withAnimation(.smooth(duration: 0.35)) { flipped = false } }
            }
            .onChange(of: cardFront) { _, f in if f == "hanzi" { writeHanzi = false } }
            // Answered on another device while its answer was up here: the next card starts on its front, and centred.
            .onChange(of: due.first?.wordId) { _, id in
                guard flipped, custom == nil, back?.id != id else { return }
                var t = Transaction(); t.disablesAnimations = true
                withTransaction(t) { flipped = false; if !swipe.flying { swipe.drag = .zero; swipe.rating = nil } }
            }
            .task(id: phase == .active ? Sync.status.key : nil) { if phase == .active { await Sync.listen() } }
            .onChange(of: flipped) { _, up in if up && custom == nil { back = due.first.map { ($0.wordId, $0.lastReview) } } }
            #if DEBUG
            // Screenshot hook: `-reaction 3` holds Baobao's Good reaction on screen.
            .onAppear { if let r = Rating(rawValue: UserDefaults.standard.integer(forKey: "reaction")) { swipe.reaction = r } }
            #endif
            .sheet(isPresented: $picking) {
                CustomStudySheet(cards: mine) { deck in
                    picking = false
                    gone = nil
                    withAnimation(.smooth) { custom = deck; flipped = false }
                }
            }
            // Learning steps come due within minutes; look again every half minute.
            // Ticks the moment a card comes due (as the tab bar's badge does), else every 30 s.
            .task { while !Task.isCancelled { now = .now; try? await Task.sleep(for: .seconds(min(max(memo.validUntil.timeIntervalSinceNow, 0.2), 30))) } }
            .task(id: "\(graded)-\(due.count)-\(prefix)-\(FSRS.studyDay(now).timeIntervalSinceReferenceDate)") {
                todayDone = doneToday(prefix)
            }
        }
    }

    /// The course's cards.
    private var mine: [Card] { cards.filter { $0.wordId.hasPrefix(Catalog.prefix) } }

    /// The card, a little wider than tall. Once turned over it answers by swipe:
    /// left Again, down Hard, right Good, up Easy, flying off that way.
    private func card(_ word: Word, id: String, rated: Bool = true, answer: @escaping (Rating) -> Void) -> some View {
        SwipeCard(word: word, flipped: $flipped, typed: typed, rated: rated, swipe: swipe) { end in
            if let r = Self.rating(end, from: swipe.rating), hypot(end.width, end.height) > Self.threshold { fly(r, id: id) { answer(r) } }
            else { withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { swipe.drag = .zero; swipe.rating = nil } }
        }
        .opacity(gone == id ? 0 : 1)
        .id(id)
        .transition(Self.arrive)
    }

    /// The next card fades and grows into place; the old one has already flown off. (A blur over the glass card dropped frames.)
    private static let arrive = AnyTransition.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.94)), removal: .identity)
    fileprivate static let threshold: CGFloat = 100
    /// Shorter drags head for no answer yet.
    fileprivate static let slack: CGFloat = 24
    /// `from` is the answer it's on: near the diagonal it keeps it, or a trembling finger flips the card between two.
    fileprivate static func rating(_ d: CGSize, from: Rating?) -> Rating? {
        guard hypot(d.width, d.height) > slack else { return nil }
        let bias: CGFloat = switch from { case .again, .good: 1.25; case .hard, .easy: 0.8; case nil: 1 }
        return abs(d.width) * bias > abs(d.height) ? (d.width < 0 ? .again : .good) : (d.height < 0 ? .easy : .hard)
    }

    /// Throws the card off screen toward its rating's side, then runs `then` (the answer), and the next card comes in.
    private func fly(_ r: Rating, id: String, then: @escaping () -> Void) {
        guard !swipe.flying else { return }
        swipe.flying = true
        withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { swipe.reaction = r }
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.easeOut(duration: 0.25)) { if swipe.reaction == r { swipe.reaction = nil } }
        }
        let far: CGFloat = 700
        let drag = swipe.drag
        let to: CGSize = switch r { case .again: CGSize(width: -far, height: drag.height); case .good: CGSize(width: far, height: drag.height)
                                    case .easy: CGSize(width: drag.width, height: -far); case .hard: CGSize(width: drag.width, height: far) }
        withAnimation(.easeIn(duration: 0.24)) { swipe.drag = to } completion: {
            then()
            // Hidden as it comes back to centre, in the same pass as the answer: set before it, the screen redrew once more.
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { gone = id; swipe.drag = .zero; swipe.rating = nil }
            swipe.flying = false
            // The same word can come straight back (Again, learn ahead); let it show again once it's turned to the front.
            Task {
                try? await Task.sleep(for: .milliseconds(400))
                withAnimation(.easeOut(duration: 0.2)) { if gone == id { gone = nil } }
            }
        }
    }

    private func nextCustom() {
        // The old card leaves at once (its removal is .identity); else it turns back over under the new one.
        gone = "custom-\(custom?.index ?? 0)"
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { custom?.index += 1; flipped = false; graded += 1 }
    }

    fileprivate static func chip(_ text: String, _ icon: String) -> some View {
        Label(text, glyph: icon, size: 16).font(.ui(.footnote, .bold)).monospacedDigit()
            .padding(.horizontal, 12).frame(minHeight: 32).glassCard(radius: 16)
    }

    private func empty<A: View>(_ pose: Pose, title: String, text: String, @ViewBuilder action: () -> A) -> some View {
        // Same size as the flashcard it stands in for; grows only if large text needs the room.
        ZStack {
            Color.clear.aspectRatio(1.12, contentMode: .fit)
            VStack(spacing: 10) {
                LiveMascot(pose, size: 112)
                Text(title).font(.display(24, .heavy))
                Text(text).font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                action().padding(.top, 4)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity)
        .glassCard(radius: 36)
        .transition(.blurReplace)
    }

    @ViewBuilder private func answerBar(_ card: Card, last: Bool) -> some View {
        if flipped {
            HStack(spacing: 8) {
                ForEach(Rating.allCases) { r in
                    Button { fly(r, id: card.wordId) { grade(card, r, last: last) } } label: {
                        VStack(spacing: 2) {
                            Text(r.label).font(.display(17, .black, relativeTo: .headline))
                            Text(wait(card, r)).font(.ui(.caption, .bold)).monospacedDigit()
                        }
                        // Again, Hard, Good, Easy: red, orange, green, blue, as the first four tones.
                        .foregroundStyle(Palette.tone(r.rawValue))
                        .frame(maxWidth: .infinity, minHeight: 58)
                    }
                    .buttonStyle(SoftStyle(radius: 18, tint: Self.tint(r)))
                    // 1 to 4 on a hardware keyboard (iPad), as in Anki; held back with the taps until the buttons settle.
                    .keyboardShortcut(armed ? KeyboardShortcut(KeyEquivalent(Character("\(r.rawValue)")), modifiers: []) : nil)
                }
            }
            // As the button they take the place of.
            .modifier(HatRoom())
            .allowsHitTesting(armed)
            .transition(.blurReplace)
            .task { armed = false; try? await Task.sleep(for: .milliseconds(400)); armed = true }
        } else {
            showAnswer
        }
    }

    /// The one action while the front is up, in the spot the answers will take (both 62pt tall).
    @ViewBuilder private var showAnswer: some View {
        // On iPad, don't reserve 62pt for the hidden button while typing so the card has room above the keyboard.
        if !(size == .regular && keyboard && typePinyin) {
            // Animated so the buttons under the card swap in place, the old blurring out as the new blur in.
            Button { withAnimation(.smooth(duration: 0.35)) { flipped = true } } label: {
                Label("Show answer", glyph: "eye", size: 22).frame(minHeight: 58)
            }
            .buttonStyle(.inkPillFull)
            // Space on a hardware keyboard, unless pinyin is being typed (there the return key turns the card).
            .keyboardShortcut(keyboard && typePinyin ? nil : KeyboardShortcut(.space, modifiers: []))
            // Under the tone keys while typing; the keyboard's return key turns the card.
            .opacity(keyboard && typePinyin ? 0 : 1)
            .transition(.blurReplace)
        }
    }

    fileprivate static func tint(_ r: Rating) -> UInt32 { [Palette.cherry, Palette.tangerine, Palette.grass, Palette.sky][r.rawValue - 1] }

    /// `last`: this was the only card due, so if it leaves the queue the learner is caught up.
    private func grade(_ card: Card, _ r: Rating, last: Bool) {
        // SwiftData invalidates every card/log query; keep that work out of the card's spring transaction.
        var transaction = Transaction(); transaction.disablesAnimations = true
        // The clock moves with the answer, so the redraw it causes counts the queue once, not again for `now`.
        // Face down in the same pass: the answer brings the next card in at once, and turned over later it showed
        // its answer for a moment, then flipped round in view. The old card is off screen by now.
        let answer = withTransaction(transaction) {
            let t = Date.now; now = t; flipped = false
            return Progress.grade(card, r, in: context, now: t)
        }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            undo.append(answer)
            if undo.count > 50 { undo.removeFirst() }
            back = nil
            graded += 1
        }
        // An Again or Hard can bring the card straight back as a learning step; only an emptied queue gets the arpeggio.
        if last && !Progress.isDue(card, now: now) { Sfx.play(.caughtup) } else { Sfx.answer(r) }
    }

    /// Answers today in this course. A count, not a @Query: that refetched every review of the day several times per answer
    /// (about 20 ms on an iPhone 15). Every answer, undo or synced review also changes a card, which redraws this screen.
    private func doneToday(_ prefix: String) -> Int {
        // The study day, as the schedule counts it: a session at 1 a.m. still belongs to the evening before.
        let start = FSRS.studyDay(.now)
        return (try? context.fetchCount(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.date >= start && $0.wordId.starts(with: prefix) }))) ?? 0
    }

    /// The review queue, with the held card at the front.
    private func queue(prefix: String) -> [Card] {
        // All the cards, as the root counts them, so the memo it shares answers both (the queue takes the course's itself).
        var due = memo.queue(cards, prefix: prefix, now: now)
        // Answered since (on the widget or another device), it lets go.
        if let back, let card = cards.first(where: { $0.wordId == back.id && $0.lastReview == back.reviewed }) {
            due.removeAll { $0.wordId == back.id }
            due.insert(card, at: 0)
        }
        return due
    }

    /// Takes back the last answer: the card returns, answer up, to be rated again.
    private func undoLast() {
        guard let g = undo.popLast() else { return }
        var transaction = Transaction(); transaction.disablesAnimations = true
        guard let card = cards.first(where: { $0.wordId == g.wordId }),
              withTransaction(transaction, { Progress.ungrade(g, card: card, in: context) }) else { return undoLast() }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            back = (g.wordId, card.lastReview)
            gone = nil
            swipe.reaction = nil
            flipped = true
            now = .now
            graded += 1
        }
    }

    /// "Next card in 12m, at 14:37", "Next card tomorrow at 10:55".
    private static func next(_ date: Date, now: Date) -> String {
        guard Calendar.current.isDate(date, inSameDayAs: now) else { return "Next card \(at(date, from: now))" }
        let m = max(1, Int((date.timeIntervalSince(now) / 60).rounded(.up)))
        return "Next card in \(m < 60 ? "\(m)m" : m % 60 == 0 ? "\(m / 60)h" : "\(m / 60)h \(m % 60)m"), \(at(date, from: now))"
    }

    /// When the card would come back after this answer: "1m", "10m", "3d", "2mo".
    private func wait(_ card: Card, _ r: Rating) -> String {
        let next = FSRS.next(card.memory, r, now: now, id: card.wordId)
        // Day intervals are due at the start of a study day, so count days, not hours.
        if next.state == .review {
            let d = FSRS.dayCount(from: now, to: next.due)
            switch d {
            case ..<30: return "\(d)d"
            case ..<365: return "\(Int((Double(d) / 30).rounded()))mo"
            default: return "\(Int((Double(d) / 365).rounded()))y"
            }
        }
        let s = next.due.timeIntervalSince(now)
        return s < 3600 ? "\(max(1, Int(s / 60)))m" : "\(Int(s / 3600))h"
    }
}

/// Today's cards by where they stand: in learning, due, answered.
/// Its own view with a query from the study day's start (4 a.m.) on, so the drag redrawing the review screen every frame
/// doesn't run through the whole review history.
private struct SessionProgress: View {
    let learning: Int
    let review: Int
    let done: Int
    let swipe: Swipe
    var undo: (() -> Void)?
    var custom: (() -> Void)?

    var body: some View {
        // Hidden while a card flies off; read here, not by the Review screen, so a throw doesn't rebuild the whole page.
        let undo = swipe.flying ? nil : undo
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                if custom != nil {
                    // Always there, dim until there is an answer to take back, so the counts never move.
                    Button { undo?() } label: {
                        Glyph("undo", size: 24)
                            .foregroundStyle(Ink.label)
                            .opacity(self.undo == nil ? 0.25 : 1)
                            .frame(width: 48, height: 56)
                    }
                    .buttonStyle(SoftStyle(radius: 16))
                    .disabled(undo == nil)
                    .accessibilityLabel("Undo last answer")
                }
                stat(learning, "Learning", Palette.tone(1))
                stat(review, "Due", Palette.accentInk)
                stat(done, "Done", Palette.good)
                if let custom {
                    Button(action: custom) {
                        IconView(icon: .study, size: 30).frame(width: 48, height: 56)
                    }
                    .buttonStyle(SoftStyle(radius: 16))
                    .accessibilityLabel("Custom study")
                }
            }
            // How far through today's cards.
            ProgressBar(value: Double(done) / Double(max(1, done + learning + review)), fill: AnyShapeStyle(Color(hex: Palette.grass)), height: 16)
        }
        .animation(.snappy, value: [learning, review, done])
        .animation(.snappy, value: undo == nil)
    }

    /// A small card, its number in the count's colour.
    private func stat(_ n: Int, _ label: String, _ color: Color) -> some View {
        VStack(spacing: -2) {
            Text("\(n)").font(.display(20, .black, relativeTo: .title3)).monospacedDigit().foregroundStyle(color).contentTransition(.numericText())
            Text(label).font(.ui(.caption, .heavy)).foregroundStyle(Ink.secondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: 56)
        .glassCard(radius: 16)
        .accessibilityElement(children: .combine)
    }
}

@Observable private final class TypedInput {
    var text = ""
}

@Observable private final class Swipe {
    var drag = CGSize.zero
    /// The answer the drag is heading for.
    var rating: Rating?
    /// A card is on its way off; extra answers wait until it's gone.
    var flying = false
    /// Baobao's reaction to the last answer, held a moment by the header's Baobao. Here, not in Review's state,
    /// so his pop-in doesn't rebuild the screen (and recount the queue) in its first frames.
    var reaction: Rating?
}

/// Baobao under the buttons, only for a moment after an answer.
/// Review's one Baobao, in the header: waving, and reacting to the answer just given. It stays the same Baobao: his face
/// changes and he moves, never swapped for another. The swipe is read here, so a reaction redraws him and not the page.
private struct ReviewMascot: View {
    let swipe: Swipe
    static let size = PageHeader.mascot
    @Environment(\.accessibilityReduceMotion) private var reduce

    /// His face: calm while he waits (not Good's grin), the answer's while he reacts. The arms sway the same way in all of
    /// them, so a change of face never snaps an arm from a wave to his side.
    private static func film(_ r: Rating?) -> Film { .mark(r?.mood ?? .idle, size: size, waves: false) }

    var body: some View {
        let r = swipe.reaction
        ZStack {
            if let r, !reduce, r == .good || r == .easy {
                Burst(reach: r == .easy ? 100 : 70).frame(width: 50, height: 50).id(r)
            }
            Bouncing(rating: reduce ? nil : r, k: Self.size / 130) {
                Moving(film: Self.film(r), breathe: 0.025, period: 2)
            }
        }
        .frame(width: Self.size, height: Self.size)
        // The other pages' posing Baobao's box (props around him), so his bun sits where theirs does and the headers match.
        .padding(.top, PosedMascot.inset.y / 200 * Self.size)
        .frame(width: PosedMascot.frame(Self.size).width, height: PosedMascot.frame(Self.size).height, alignment: .top)
        .accessibilityHidden(true)
        // Each face's frames drawn ahead, a frame at a time, so the first reaction doesn't wait on them.
        .task {
            try? await Task.sleep(for: .seconds(1))
            for f in [nil, Rating.again, .hard, .good, .easy].map(Self.film) {
                for i in 0..<f.count { _ = f.frame(i); await Task.yield() }
                for i in [f.count / 2, f.count / 2 + 1] { _ = f.frame(i, blink: true); await Task.yield() }
            }
        }
    }
}

/// Moves what it holds as a rating's reaction (RatingReaction's moves, on the render server), and back to rest when
/// the rating goes: from wherever he is in the move, by a short spring, so he settles rather than jumps.
private struct Bouncing<Content: View>: UIViewRepresentable {
    let rating: Rating?
    let k: Double
    @ViewBuilder let content: Content

    final class Host: UIView {
        let hosting: UIHostingController<Content>
        var shown: Rating?
        init(_ content: Content) {
            hosting = UIHostingController(rootView: content)
            hosting.safeAreaRegions = []
            hosting.view.backgroundColor = .clear
            super.init(frame: .zero)
            hosting.view.layer.anchorPoint = CGPoint(x: 0.5, y: 1)
            addSubview(hosting.view)
        }
        required init?(coder: NSCoder) { nil }
        override func layoutSubviews() {
            super.layoutSubviews()
            hosting.view.bounds = bounds
            hosting.view.layer.position = CGPoint(x: bounds.midX, y: bounds.maxY)
        }
    }

    func makeUIView(context: Context) -> Host { let h = Host(content); h.isUserInteractionEnabled = false; return h }

    func updateUIView(_ host: Host, context: Context) {
        host.hosting.rootView = content
        guard rating != host.shown else { return }
        host.shown = rating
        let layer = host.hosting.view.layer
        // From where he is now, so a new move or the rest starts without a jump.
        let now = layer.presentation()?.transform ?? CATransform3DIdentity
        layer.removeAllAnimations()
        if let rating {
            RatingReaction.play(rating, on: layer, k: k)
        } else {
            let settle = CASpringAnimation(keyPath: "transform")
            settle.fromValue = NSValue(caTransform3D: now); settle.toValue = NSValue(caTransform3D: CATransform3DIdentity)
            settle.stiffness = pow(2 * .pi / 0.35, 2); settle.damping = 0.8 * 2 * sqrt(settle.stiffness)
            settle.duration = settle.settlingDuration
            layer.add(settle, forKey: "settle")
        }
    }
}

/// The card, a little wider than tall. Once turned over it answers by swipe:
/// left Again, down Hard, right Good, up Easy; `release` gets where the throw would land.
private struct SwipeCard: View {
    let word: Word
    @Binding var flipped: Bool
    let typed: TypedInput
    let rated: Bool
    let swipe: Swipe
    let release: (CGSize) -> Void
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        let drag = swipe.drag
        let r = ReviewView.rating(drag, from: swipe.rating)
        // From 0 where an answer is first picked, so its colour starts from nothing.
        let reach = min(1, max(0, hypot(drag.width, drag.height) - ReviewView.slack) / (ReviewView.threshold - ReviewView.slack))
        Flashcard(word: word, flipped: $flipped, typed: typed)
            // Always the full width; on a short screen it gives up height instead. 280 clears the tone keys above the keyboard.
            .frame(maxWidth: .infinity, maxHeight: size == .regular ? 520 : 280)
            // A swipe right grades it.
            .keepsSwipes()
            // While dragging, the card turns into the button of the answer it's heading for, firming up as it nears the threshold.
            .overlay {
                // A blank card under the colours: while one fades into another, the word showed through both.
                Color.clear.glassCard(radius: 36).compositingGroup().animation(.easeOut(duration: 0.2)) { $0.opacity(reach) }
                // All four stay in place, so turning to another answer fades one colour into the other.
                ForEach(Rating.allCases) { one in
                    let shown = one == r ? reach : 0
                    Text(one.label).font(.display(40, .black)).foregroundStyle(Palette.tone(one.rawValue))
                        // The same for all four: by its own, a label shrank at once when the card turned to another answer.
                        .scaleEffect(0.7 + 0.3 * reach)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .glassCard(radius: 36, tint: ReviewView.tint(one))
                        // Fades as one picture: apart, its dark edge showed through its face and the colour dipped.
                        .compositingGroup()
                        // Trails the finger a little, so a quick flick fades in too. The opacity only: the place must stay on the card.
                        .animation(.easeOut(duration: 0.2)) { $0.opacity(shown) }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .offset(drag)
            .rotationEffect(.degrees(Double(drag.width) / 22), anchor: .bottom)
            .gesture(DragGesture(minimumDistance: 12)
                .onChanged {
                    swipe.drag = $0.translation
                    let rating = ReviewView.rating($0.translation, from: swipe.rating)
                    if swipe.rating != rating { swipe.rating = rating }
                }
                .onEnded { v in
                    release(CGSize(width: v.translation.width + (v.predictedEndTranslation.width - v.translation.width) * 0.4,
                                   height: v.translation.height + (v.predictedEndTranslation.height - v.translation.height) * 0.4))
                },
                including: flipped && rated ? .all : .subviews)
            .sensoryFeedback(.selection, trigger: reach >= 1 ? r : nil)
    }
}

/// The card turns over like a real one; each face shows only while it faces the viewer.
private struct Flashcard: View {
    let word: Word
    @Binding var flipped: Bool
    @AppStorage(Settings.cardFront) private var front = "hanzi"
    @AppStorage(Settings.typePinyin) private var typing = false
    /// Owned by the Review page, whose tone keys sit on the keyboard; cleared for each new word.
    @Bindable var typed: TypedInput
    @AppStorage(Settings.writeHanzi) private var writing = false
    /// Owned per card so pen strokes don't redraw the whole Review screen.
    @State private var drawings: [PKDrawing] = []
    /// The writing as pictures for the back, made once per turn over, not per stroke; kept while it turns back.
    @State private var wrote: [UIImage] = []
    @Environment(\.colorScheme) private var scheme
    /// An iPad's card is bigger; its words grow with it so it isn't a small word in a big empty card.
    @Environment(\.horizontalSizeClass) private var size
    private var k: CGFloat { size == .regular ? 1.4 : 1 }
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            face(spacing: writing ? 8 : 10, vertical: writing ? 16 : 22) {
                if writing {
                    // The word to write, by its meaning; the pinyin too unless that is being asked for as well.
                    HStack(spacing: 6) {
                        Text(word.meaning).font(.display(20 * k, .heavy)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6)
                        if let e = word.emoji { Text(e).font(.title3) }
                    }
                    .allowsHitTesting(false)
                    if !typing { Text(word.pinyin).font(.pinyin(.headline, .bold)).foregroundStyle(Palette.accentInk).lineLimit(1).allowsHitTesting(false) }
                    // A square for each character, side by side.
                    HStack(spacing: 8) {
                        ForEach(drawings.indices, id: \.self) { i in WritingPad(drawing: cell(i), active: !flipped) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Spacer(minLength: 0)
                    if front == "meaning" {
                        HStack(spacing: 8) {
                            Text(word.meaning).font(.display(30 * k, .heavy)).multilineTextAlignment(.center).minimumScaleFactor(0.5)
                            if let e = word.emoji { Text(e).font(.largeTitle) }
                        }
                    } else {
                        Text(word.hanzi).font(.han(96 * k)).minimumScaleFactor(0.4).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                if typing {
                    TextField("Type pinyin", text: $typed.text)
                        .font(.pinyin(.title3)).multilineTextAlignment(.center)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.done)
                        // ASCII keyboards only, so a Vietnamese Telex keyboard doesn't turn "xue" into "xuê".
                        .keyboardType(.asciiCapable)
                        .focused($focused)
                        .onChange(of: typed.text) { _, t in if Pinyin.marked(t) != t { typed.text = Pinyin.marked(t) } }
                        .onSubmit { withAnimation(.smooth(duration: 0.35)) { flipped = true } }
                        .padding(.horizontal, 16).frame(minHeight: 48)
                        .background(Ink.fill, in: .capsule)
                        .overlay { Capsule().strokeBorder(focused ? Color(hex: Palette.accent) : Ink.cardEdge, lineWidth: 2.5) }
                }
            }
            .modifier(FaceVisibility(angle: flipped ? 180 : 0, back: false))
            .onAppear { typed.text = ""; wrote = []; drawings = Array(repeating: PKDrawing(), count: max(1, WritingPad.characters(word.hanzi).count)) }
            // Each new card opens the keyboard, so typing starts without tapping the field; after a beat, once it's on screen.
            // Turned on from the options menu, it opens for the card already showing.
            // With the pad up too, the keyboard waits for a tap on the field so it doesn't cover the writing.
            // Not when turned back to the front: the keyboard rising then shifted the page under the card; a tap on the field opens it.
            .task(id: typing && !writing) { if typing && !writing && !flipped { try? await Task.sleep(for: .milliseconds(350)); focused = true } }
            // Closer rows when there's more to fit, so a long meaning shows whole and the hanzi keeps its size.
            let long = word.meaning.count > 40
            face(spacing: long || !typed.text.isEmpty || !wrote.isEmpty ? 4 : 10, vertical: 14) {
                Spacer(minLength: 0)
                Text(word.hanzi).font(.han(52 * k)).minimumScaleFactor(0.4).lineLimit(1)
                Text(word.pinyin).font(.pinyin(size == .regular ? .largeTitle : .title2, .bold)).foregroundStyle(Palette.accentInk).lineLimit(1).minimumScaleFactor(0.6)
                if !typed.text.isEmpty {
                    let right = Pinyin.same(typed.text, word.pinyin)
                    HStack(spacing: 6) {
                        Text("You typed: \(typed.text)").foregroundStyle(Ink.tertiary)
                        Glyph(right ? "tick" : "cross", size: 15).foregroundStyle(right ? Palette.good : Palette.tone(1))
                    }
                    .font(.pinyin(.callout, .semibold)).lineLimit(1)
                    .accessibilityLabel("You typed \(typed.text), \(right ? "correct" : "wrong")")
                }
                if !wrote.isEmpty {
                    // Shown to compare by eye, not marked.
                    HStack(spacing: 8) {
                        Text("You wrote:").font(.pinyin(.callout, .semibold)).foregroundStyle(Ink.tertiary)
                        ForEach(wrote.indices, id: \.self) { i in
                            Image(uiImage: wrote[i]).resizable().scaledToFit().frame(maxWidth: 44, maxHeight: 44)
                        }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("Your writing")
                }
                HStack(spacing: 8) {
                    Text(word.meaning).font(.ui(long ? .callout : size == .regular ? .title : .title3, .semibold)).multilineTextAlignment(.center).foregroundStyle(Ink.secondary).minimumScaleFactor(0.7)
                    if let e = word.emoji { Text(e).font(.ui(.title2, .semibold)) }
                }
                .layoutPriority(1)
                HStack(spacing: 12) {
                    SpeakButton(text: word.hanzi, size: 40 * k)
                    AIButton(word: word, size: 40 * k)
                }
                Spacer(minLength: 0)
            }
            .modifier(FaceVisibility(angle: flipped ? 180 : 0, back: true))
            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
        }
        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
        .modifier(TurnDip(angle: flipped ? 180 : 0))
        .animation(.spring(response: 0.55, dampingFraction: 0.82), value: flipped)
        // Not while writing on the front: a dot stroke would turn the card. Show answer does it there.
        .onTapGesture { if !(writing && !flipped) { withAnimation(.smooth(duration: 0.35)) { flipped.toggle() } } }
        .sensoryFeedback(.impact(weight: .light), trigger: flipped)
        .onChange(of: flipped) { _, up in
            guard up else { return }
            focused = false
            wrote = drawings.filter { !$0.strokes.isEmpty }.map { WritingPad.image($0, dark: scheme == .dark) }
        }
        .accessibilityElement(children: (typing || writing) && !flipped ? .contain : .combine)
        .accessibilityHint(flipped ? "" : "Double tap to show the answer")
        .accessibilityAddTraits(.isButton)
    }

    /// The drawing for one character, safe while the list is being swapped for a new word's.
    private func cell(_ i: Int) -> Binding<PKDrawing> {
        Binding(get: { drawings.indices.contains(i) ? drawings[i] : PKDrawing() },
                set: { if drawings.indices.contains(i) { drawings[i] = $0 } })
    }

    private func face<C: View>(spacing: CGFloat = 10, vertical: CGFloat = 22, @ViewBuilder _ content: () -> C) -> some View {
        VStack(spacing: spacing, content: content)
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 22).padding(.vertical, vertical)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                // Outside the writing pads, tapping the card's blank area still flips it; the pads stay above this so dot strokes don't.
                if writing && !flipped {
                    Color.clear.contentShape(.rect).onTapGesture { withAnimation(.smooth(duration: 0.35)) { flipped = true } }
                }
            }
            .glassCard(radius: 36)
    }
}

/// Draws the card back a little as it turns, so its near edge doesn't swing past the screen's.
private struct TurnDip: ViewModifier, Animatable {
    var angle: Double
    var animatableData: Double { get { angle } set { angle = newValue } }
    func body(content: Content) -> some View { content.scaleEffect(1 - 0.08 * abs(sin(angle * .pi / 180))) }
}

/// Swaps the faces exactly when the card is edge-on (90°), following the animated angle frame by frame.
private struct FaceVisibility: ViewModifier, Animatable {
    var angle: Double
    let back: Bool
    var animatableData: Double { get { angle } set { angle = newValue } }
    func body(content: Content) -> some View { content.opacity((angle >= 90) == back ? 1 : 0) }
}

/// Custom study (as Anki's): every learned word, or one lesson's, picked by HSK level.
private struct CustomStudySheet: View {
    let cards: [Card]
    let start: (CustomDeck) -> Void
    @State private var picked: String?
    /// 0 by level, 1 by lesson.
    @State private var mode = 0

    var body: some View {
        let ids = Set(cards.map(\.wordId))
        let books = Catalog.books
        let shown = books.first { $0.id == (picked ?? books.first { b in b.lessons.contains { l in l.words.contains { ids.contains($0.id) } } }?.id) } ?? books.first
        NavigationStack {
            List {
                Section {
                    Button { start(CustomDeck(title: "All learned", ids: ids.sorted().shuffled())) } label: {
                        HStack(spacing: 14) {
                            MovingIcon(.cards, size: 40)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("All learned words").font(.ui(.headline, .heavy))
                                Text("\(ids.count) words").font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                            }
                            Spacer()
                            Glyph("play", size: 24).foregroundStyle(Color(hex: Palette.grass))
                        }
                        .foregroundStyle(Ink.label)
                        .padding(16)
                    }
                    .buttonStyle(SoftStyle(radius: 28))
                    .listRowBackground(Color.clear)
                    // Clear of the section's own rounder corners, which would clip the cards'.
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                } footer: { Text("Flip through words you have learned. It does not change your review schedule.").font(.ui(.footnote)) }

                // Every word of a level, learned or not, in random order: a run-through that saves nothing.
                // Two to a row.
                if mode == 0 { Section {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                        // One tile per textbook (HSK 4A, 4B), as the course has them.
                        ForEach(books) { book in
                            let words = Array(Set(book.lessons.flatMap(\.words).map(\.id)))
                            Button { start(CustomDeck(title: book.name, ids: words.shuffled())) } label: {
                                HStack(spacing: 10) {
                                    Landmark(scene: book.scene, size: 44)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(book.name).font(.display(18, .black, relativeTo: .headline))
                                        Text("\(words.count) words").font(.ui(.caption, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
                                    }
                                    .lineLimit(1).minimumScaleFactor(0.8)
                                }
                                .foregroundStyle(Ink.label)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(SoftStyle())
                            .accessibilityLabel("\(book.name), \(words.count) words, \(words.filter(ids.contains).count) learned")
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                } header: { Text("By level").font(.ui(.headline, .heavy)) } footer: { Text("Every word of the level, learned or not, shuffled.").font(.ui(.footnote)) } }

                if mode == 1, let shown {
                    Section {
                        let lessons = shown.lessons.filter { $0.words.contains { ids.contains($0.id) } }
                        if lessons.isEmpty {
                            Text("No \(shown.name) words learned yet.").foregroundStyle(Ink.secondary)
                        }
                        ForEach(lessons) { lesson in
                            let mine = lesson.words.filter { ids.contains($0.id) }
                            Button { start(CustomDeck(title: lesson.title, ids: mine.map(\.id).shuffled())) } label: {
                                HStack(spacing: 12) {
                                    Text("\(lesson.number)").font(.ui(.footnote, .heavy)).monospacedDigit()
                                        .frame(width: 30, height: 30).background(Color(hex: Palette.accent), in: .circle).foregroundStyle(.white)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(lesson.title).font(.han(17)).lineLimit(1)
                                        Text("\(mine.count)/\(lesson.words.count) words learned").font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                                    }
                                }
                            }
                            .listRowBackground(Ink.group)
                        }
                    } header: {
                        // The books in the header, not a row: a row's corners are cut by the section's round card, and its own
                        // section put a section's gap between it and the lessons.
                        VStack(alignment: .leading, spacing: 10) {
                            Text("By lesson").font(.ui(.headline, .heavy))
                            Segmented(options: books.map { ($0.id, "\($0.level)\($0.volume)") }, selection: Binding(get: { shown.id }, set: { picked = $0 }))
                        }
                        .textCase(nil)
                    }
                }
            }
            .tint(Ink.label)
            .foregroundStyle(Ink.label)
            .scrollContentBackground(.hidden)
            .background(Ink.paper)
            .safeAreaBar(edge: .bottom) {
                Segmented(options: [(0, "By level"), (1, "By lesson")], selection: $mode, glyphs: [0: "steps", 1: "book"]).background(Ink.paper, in: .rect(cornerRadius: 16, style: .continuous)).frame(width: 240).padding(.bottom, 4)
            }
            .navigationTitle("Custom study")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { CloseButton() } }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Ink.paper)
    }
}

/// A tone mark as a stroke: level, rising, dipping, falling.
private struct ToneMark: Shape {
    let tone: Int
    func path(in r: CGRect) -> Path {
        Path { p in
            switch tone {
            case 1: p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            case 2: p.move(to: CGPoint(x: r.minX + r.width * 0.2, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX - r.width * 0.2, y: r.minY))
            case 3: p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            default: p.move(to: CGPoint(x: r.minX + r.width * 0.2, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX - r.width * 0.2, y: r.maxY))
            }
        }
    }
}
