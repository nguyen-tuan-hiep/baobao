import SwiftUI
import SwiftData

/// `count` equal columns, for a grid that shows more of them on an iPad than on a phone.
func columns(_ count: Int, spacing: CGFloat) -> [GridItem] {
    Array(repeating: GridItem(.flexible(), spacing: spacing), count: count)
}

/// The line between two rows. Not a Divider: one pixel of it came out uneven wherever the screen is shown smaller.
struct RowLine: View {
    var body: some View { Ink.separator.frame(height: 1) }
}

/// A Form's sections drawn in a ScrollView: header, rows in one rounded group with lines between, footer.
/// Not a Form: beside the iPad sidebar a List took the sidebar's width only at the end of its slide, and jumped.
struct FormStack<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group(sections: content) { sections in
                ForEach(sections) { section in
                    if !section.header.isEmpty {
                        VStack(alignment: .leading) { section.header }
                            .font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                            .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 8)
                    }
                    if !section.content.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(Array(section.content.enumerated()), id: \.element.id) { i, row in
                                if i > 0 { RowLine().padding(.leading, 56) }
                                row.frame(maxWidth: .infinity, minHeight: 50, alignment: .leading).padding(.horizontal, 16)
                            }
                        }
                        .background(Ink.group, in: .rect(cornerRadius: 26, style: .continuous))
                        .padding(.top, section.header.isEmpty ? 16 : 0)
                    }
                    if !section.footer.isEmpty {
                        VStack(alignment: .leading) { section.footer }
                            .font(.ui(.footnote)).foregroundStyle(Ink.secondary)
                            .padding(.horizontal, 16).padding(.top, 8)
                    }
                }
            }
        }
    }
}

/// The widest a page's column grows (iPad, Mac): past it, lines get too long to read and cards too wide for their art.
let readableWidth: CGFloat = 820
/// The column's margins at that size.
let readableInset: CGFloat = 28

private struct Readable: ViewModifier {
    @Environment(\.horizontalSizeClass) private var size
    func body(content: Content) -> some View {
        content.padding(.horizontal, size == .regular ? readableInset : 16)
            .frame(maxWidth: readableWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    /// The column every page's content keeps to, centred in a wide window.
    func readable() -> some View { modifier(Readable()) }
}

/// Cards and rows shrink and fade a little as they scroll out at the top; still under Reduce Motion. Not at the bottom, where
/// they are still to be read: only the tab bar's wash lies over them there.
private struct SoftScroll: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        if reduceMotion { content }
        else {
            content.scrollTransition { view, phase in
                view.opacity(phase == .topLeading ? 0.45 : 1).scaleEffect(phase == .topLeading ? 0.94 : 1)
            }
        }
    }
}
extension View { func softScroll() -> some View { modifier(SoftScroll()) } }

// MARK: - Progress pieces

struct ProgressBar: View {
    var value: Double
    var fill: AnyShapeStyle
    var track: Color = Ink.fill
    var height: CGFloat = 14
    /// Fills up from empty when it first shows.
    @State private var filled = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        Capsule().fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(fill)
                        // The glossy streak along a full bar.
                        .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.35)).frame(height: height * 0.25).padding(.horizontal, height * 0.5).padding(.top, height * 0.22) }
                        .frame(width: value <= 0 ? 0 : max(height, g.size.width * (filled || reduce ? min(1, value) : 0)))
                }
            }
            .frame(height: height)
            .animation(.smooth, value: value)
            .onAppear { withAnimation(.spring(duration: 0.9, bounce: 0.25).delay(0.25)) { filled = true } }
            .accessibilityElement()
            .accessibilityValue("\(Int(min(1, value) * 100)) percent")
    }
}

/// A ring's filled part, turning up from empty when it first shows and on to each new share.
struct RingFill: View {
    let share: Double
    let color: Color
    let width: CGFloat
    @State private var filled = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        // Nothing learned draws nothing: a round cap would leave a dot.
        Circle().trim(from: 0, to: filled || reduce ? share : 0)
            .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round)).rotationEffect(.degrees(-90))
            .opacity(share > 0 ? 1 : 0)
            .animation(.smooth(duration: 0.6), value: share)
            .onAppear { withAnimation(.smooth(duration: 0.9).delay(0.25)) { filled = true } }
    }
}

/// The streak flame, flickering; unlit, it's grey and still. `size` follows Dynamic Type like the text beside it.
struct StreakFlame: View {
    var lit: Bool
    var size: CGFloat = 20
    var body: some View { MovingIcon(lit ? .flame : .flameOff, size: size) }
}

/// Today's streak and minutes against the daily goal (the web TodayCard).
struct TodayCard: View {
    @Query private var days: [StudyDay]
    @AppStorage(Settings.dailyGoal) private var goal = 15
    var body: some View {
        let minutes = Progress.minutes(days), streak = Progress.streak(days)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) { StreakFlame(lit: minutes > 0, size: 24); Text("\(streak)-day streak").font(.display(17, .heavy, relativeTo: .headline)) }
            Text("\(Text("\(minutes)").font(.display(28, .bold)).monospacedDigit())\(Text(" / \(goal) min today").font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary))")
            ProgressBar(value: Double(minutes) / Double(goal), fill: AnyShapeStyle(Palette.streak)).padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .accessibilityElement(children: .combine)
    }
}

/// The streak in Home's top bar: the flame, lit once today is studied, and the days.
struct StreakCount: View {
    @Query private var days: [StudyDay]
    var body: some View {
        let streak = Progress.streak(days), today = Date.now.dayKey, lit = days.contains { $0.key == today && $0.seconds >= 60 }
        HStack(spacing: 3) {
            StreakFlame(lit: lit, size: 26)
            Text("\(streak)").font(.display(20, .black)).monospacedDigit().rolls(streak).foregroundStyle(Ink.label)
        }
        .accessibilityElement()
        .accessibilityLabel("\(streak)-day streak\(lit ? "" : ", not studied yet today")")
    }
}

/// An HSK level as a row: its landmark, name and words learned over a bar in the level's colour. "Up next" marks the level in progress.
struct LevelRow: View {
    let book: Book
    let learned: Set<String>
    var isNext = false
    var body: some View {
        let words = book.lessons.flatMap(\.words)
        let done = words.filter { learned.contains($0.id) }.count
        HStack(spacing: 14) {
            Landmark(scene: book.scene, size: 60)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(book.name).font(.display(20, .black, relativeTo: .title3))
                    if isNext {
                        UpNextTag()
                    }
                    Spacer(minLength: 0)
                    Text("\(done)/\(words.count) words").font(.ui(.footnote, .bold)).monospacedDigit().rolls(done).foregroundStyle(Ink.secondary)
                    if done == words.count { IconView(icon: .star, size: 22) }
                }
                .lineLimit(1).minimumScaleFactor(0.8)
                ProgressBar(value: Double(done) / Double(max(1, words.count)), fill: AnyShapeStyle(Color(hex: book.scene.sky)), height: 12)
            }
        }
        .padding(14)
        .glassCard(radius: 26)
        .accessibilityElement(children: .combine)
    }
}

/// Marks the level in progress, beside its name.
struct UpNextTag: View {
    var body: some View {
        Text("Up next").font(.ui(.caption2, .heavy)).foregroundStyle(Palette.accentInk).fixedSize()
            .padding(.horizontal, 8).padding(.vertical, 3).background(Palette.accentWash, in: .capsule)
    }
}

/// The textbooks not out yet, side by side; not links.
struct ComingSoon: View {
    let books: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Coming soon")
            HStack(spacing: 8) {
                ForEach(books, id: \.self) { book in
                    VStack(spacing: 6) {
                        Landmark(scene: .level(book), size: 60)
                        Text("HSK \(book)").font(.display(16, .black, relativeTo: .headline))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(Ink.secondary)
            .padding(14)
            .glassCard(radius: 26)
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: - Small controls

/// "1 word", "12 words".
func counted(_ n: Int, _ noun: String) -> String { "\(n) \(noun)\(n == 1 ? "" : "s")" }

struct SpeakButton: View {
    let text: String
    var size: CGFloat = 40
    /// Just the blue speaker, with no key under it: for lists, where a key on every row was too much.
    var plain = false
    /// The plain speaker's colour: on a tinted card, the card's.
    var ink = Color(hex: Palette.accent)
    var body: some View {
        // While this text is read, the speaker is a stop button: a long passage can't otherwise be cut short.
        let on = Speech.shared.playing == text
        Button { if on { Speech.shared.stop() } else { Speech.shared.say(text) }; tapped += 1 } label: {
            // A word over before the change is done turns it back from where it is.
            ZStack {
                SpeakerMark(plays: 0, size: size * (plain ? 0.66 : 0.56)).swaps(!on)
                RoundedRectangle(cornerRadius: size * 0.08, style: .continuous).fill(.foreground).frame(width: size * 0.4, height: size * 0.4).swaps(on)
            }
                .animation(.smooth(duration: 0.3), value: on)
                .frame(width: size, height: size).foregroundStyle(plain ? ink : .white)
                .contentShape(.rect)
        }
        .buttonStyle(Chunky(face: plain ? .clear : Color(hex: Palette.accent), edge: plain ? .clear : Palette.edge(Palette.accent),
                            shape: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous), depth: 3))
        .accessibilityLabel(on ? "Stop" : "Play \(text)")
        .sensoryFeedback(.impact(weight: .light), trigger: tapped)
    }
    @State private var tapped = 0
}

/// Copies Chinese text; a tick says it did.
struct CopyButton: View {
    let text: String
    var size: CGFloat = 40
    @State private var copied = 0
    @State private var done = false
    var body: some View {
        Button { UIPasteboard.general.string = text; copied += 1; withAnimation(.snappy) { done = true } } label: {
            ZStack {
                if done { CheckTick(size: size * 0.5).foregroundStyle(.white) } else { IconView(icon: .copyGlyph, size: size * 0.56) }
            }
            .frame(width: size, height: size)
        }
        // A key like SpeakButton's, in its own colour.
        .buttonStyle(Chunky(face: Color(hex: Palette.grape), edge: Palette.edge(Palette.grape),
                            shape: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous), depth: 3))
        .accessibilityLabel(done ? "Copied" : "Copy \(text)")
        .sensoryFeedback(.success, trigger: copied)
        .task(id: copied) {
            guard copied > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { withAnimation(.snappy) { done = false } }
        }
    }
}

struct SectionTitle: View {
    let text: String
    var trailing: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text).font(.display(22, .heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing { Text(trailing).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary) }
        }
        .foregroundStyle(Ink.label)
        .padding(.top, 8)
    }
}

/// A section title's trailing count and the button that starts and stops picking rows, in the title's own line so nothing moves.
struct SelectBar: View {
    @Binding var selecting: Bool
    let total: Int
    let picked: Int
    /// What the title shows beside it when not selecting, if not `total` (Saved counts Default, which can't be picked).
    var shown: Int? = nil
    /// On iPad the pick-all and delete buttons sit here, next to the list; on iPhone they're on `SelectActions` at the foot.
    var toggleAll: () -> Void = {}
    var delete: () -> Void = {}
    /// What the red button says: Delete, or Remove where nothing is lost.
    var verb = "Delete"
    @Environment(\.horizontalSizeClass) private var size
    var body: some View {
        HStack(spacing: 10) {
            // Count first, then the actions, then Done: read left to right as "what, do, finish".
            Text(selecting ? "\(picked) of \(total)" : "\(shown ?? total)")
                .font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary).monospacedDigit()
                .contentTransition(.numericText())
            if selecting && size == .regular {
                let all = picked == total && total > 0
                Button(all ? "Deselect All" : "Select All", action: toggleAll)
                    .font(.ui(.headline, .heavy)).foregroundStyle(Palette.accentInk)
                Button(role: .destructive, action: delete) {
                    HStack(spacing: 6) {
                        Glyph("trash", size: 14)
                        Text(picked == 0 ? verb : "\(verb) \(picked)").monospacedDigit().contentTransition(.numericText())
                    }
                    .font(.ui(.subheadline, .heavy))
                    .foregroundStyle(picked == 0 ? Ink.tertiary : .white)
                    .padding(.horizontal, 14).frame(height: 32)
                    .background(picked == 0 ? AnyShapeStyle(Ink.fill) : AnyShapeStyle(Color.red), in: .capsule)
                }
                .disabled(picked == 0)
                .padding(.leading, 6)
            }

            if total > 0 || selecting {
                Button { withAnimation(.smooth) { selecting.toggle() } } label: {
                    // Select and Done, as in Photos and Mail. One text that changes, not two that cross-fade over the count.
                    Text(selecting ? "Done" : "Select").font(.ui(.headline, .heavy)).foregroundStyle(Palette.accentInk)
                        .frame(height: 32).contentShape(.rect)
                        .contentTransition(.interpolate)
                }
                .buttonStyle(.pressSmall)
                .accessibilityLabel(selecting ? "Done" : "Select")
            }
        }
        // As tall as the title beside it, so the row takes no more room than a plain SectionTitle.
        .frame(height: 36).padding(.vertical, -3)
    }
}

/// While picking rows: pick all on the left, delete on the right, on glass at the foot of the page, over the list.
struct SelectActions: View {
    let total: Int
    let picked: Int
    var verb = "Delete"
    let toggleAll: () -> Void
    let delete: () -> Void
    @Environment(\.horizontalSizeClass) private var size
    var body: some View {
        // iPad has these in the title's line instead (SelectBar).
        if size != .regular { bar }
    }
    private var bar: some View {
        let all = picked == total && total > 0
        return HStack {
            Button(action: toggleAll) {
                HStack(spacing: 10) {
                    PickMark(on: all, size: 22)
                    Text(all ? "Deselect All" : "Select All")
                }
                .padding(.leading, 6).frame(height: 44).contentShape(.rect)
            }
            .foregroundStyle(Ink.label)
            Spacer()
            Button(role: .destructive, action: delete) {
                HStack(spacing: 8) {
                    Glyph("trash", size: 16)
                    Text(picked == 0 ? verb : "\(verb) \(picked)").monospacedDigit().contentTransition(.numericText())
                }
                .foregroundStyle(picked == 0 ? Ink.tertiary : .white)
                .padding(.horizontal, 18).frame(height: 44)
                .background(picked == 0 ? AnyShapeStyle(Ink.fill) : AnyShapeStyle(Color.red), in: .capsule)
            }
            .disabled(picked == 0)
        }
        .font(.ui(.headline, .bold))
        .buttonStyle(.pressSmall)
        .padding(6)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16).padding(.bottom, 8)
        .readable()
        .animation(.smooth(duration: 0.2), value: picked)
    }
}

extension Set {
    /// Picks a row, or lets it go.
    mutating func toggle(_ member: Element) { if remove(member) == nil { insert(member) } }
}

/// A row's pick circle, where its chevron is: ticked or empty.
struct PickMark: View {
    let on: Bool
    var size: CGFloat = 26
    var body: some View {
        ZStack {
            Circle().strokeBorder(Ink.tertiary, lineWidth: 2).opacity(on ? 0 : 1)
            if on { Circle().fill(Palette.accentInk); CheckTick(size: size * 0.5).foregroundStyle(.white) }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Floating card

/// A card floating over dimmed paper, inset from the screen's edges: it rises and grows into place, and drops away
/// faster than it came. Tapping outside closes it, and so does pulling it down.
private struct FloatingCard<Card: View>: ViewModifier {
    @Binding var isPresented: Bool
    let card: () -> Card
    /// How far a finger has pulled the card down.
    @State private var pull: CGFloat = 0

    func body(content: Content) -> some View {
        content.overlay {
            // Always here, so each layer below gets its own transition.
            ZStack(alignment: .bottom) {
                if isPresented {
                    Color.black.opacity(0.28 * (1 - min(1, max(0, pull) / 500))).ignoresSafeArea()
                        .onTapGesture { isPresented = false }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    card()
                        .padding(.horizontal, 24).padding(.top, 28).padding(.bottom, 30)
                        .frame(maxWidth: .infinity)
                        .background(Ink.card, in: .rect(cornerRadius: 46, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 30, y: 10)
                        .padding(8)
                        .offset(y: pull)
                        .gesture(DragGesture(minimumDistance: 8, coordinateSpace: .global)
                            // Down with the finger; up, it only gives a little.
                            .onChanged { let y = $0.translation.height; pull = y > 0 ? y : y * 0.12 }
                            .onEnded { v in
                                if v.translation.height + v.velocity.height * Animation.flick > 140 { isPresented = false }
                                else { withAnimation(.letGo(velocity: v.velocity.height, over: -pull)) { pull = 0 } }
                            })
                        .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .scale(scale: 0.92, anchor: .bottom)),
                                                removal: .move(edge: .bottom)))
                        .accessibilityAddTraits(.isModal)
                }
            }
            .ignoresSafeArea(edges: .bottom)
            // Let go mid-pull it is already moving, so it carries on instead of starting from rest.
            .animation(isPresented ? .spring(duration: 0.4, bounce: 0.18) : pull > 0 ? .easeOut(duration: 0.25) : .easeIn(duration: 0.2), value: isPresented)
            // Not as it closes: it would climb back while it drops.
            .onChange(of: isPresented) { _, on in if on { pull = 0 } }
        }
    }
}

extension View {
    func floatingCard<Card: View>(isPresented: Binding<Bool>, @ViewBuilder card: @escaping () -> Card) -> some View {
        modifier(FloatingCard(isPresented: isPresented, card: card))
    }
}

/// Shown once when today's study time reaches the daily goal.
struct GoalCard: View {
    let close: () -> Void
    @AppStorage(Settings.dailyGoal) private var goal = 15
    var body: some View {
        VStack(spacing: 10) {
            GoalFlame()
            Text("Daily goal reached").font(.display(28, .black, relativeTo: .title)).foregroundStyle(Ink.label)
            Text("\(goal) minutes of Chinese today. Your streak is safe.")
                .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            Button("Nice", action: close).buttonStyle(.inkPillFull).padding(.top, 10)
        }
    }
}

/// Pull down at the top of a page to sync now: the mascot does its act as the page is pulled, and goes on with it while it syncs. A pull that
/// can't sync says why instead of passing for done. iOS still does the pulling and holding; its spinner is clear (BaobaoApp).
private struct SyncRefresh: ViewModifier {
    @State private var pull: CGFloat = 0
    @State private var busy = false
    @State private var failed: String?
    @State private var off = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        let out = busy ? 1 : min(1, pull / 80)
        content
            .refreshable {
                busy = true
                // A task of its own: the redraws a sync causes would cancel the page's.
                await Task {
                    // Once through the act, however fast the sync.
                    async let least: Void? = try? Task.sleep(for: .seconds(PullScene.film.seconds))
                    if Sync.on { await Sync.refresh() }
                    _ = await least
                }.value
                withAnimation(.smooth) { busy = false }
                // Only once the page has slid back: an alert over it stopped it halfway, for good.
                Task {
                    try? await Task.sleep(for: .milliseconds(600))
                    if Sync.on { failed = Sync.status.error } else { off = true }
                }
            }
            .onScrollGeometryChange(for: CGFloat.self) { min(80, max(0, -($0.contentOffset.y + $0.contentInsets.top)).rounded()) } action: { _, y in pull = y }
            .overlay(alignment: .top) {
                if out > 0 {
                    let film = PullScene.film
                    ZStack {
                        // The finger winds the loop on, once through by the end of the pull, where the playing one takes over.
                        if busy { Moving(film: film).accessibilityLabel("Loading") } else { Image(uiImage: film.frame(reduce ? 0 : Int(out * CGFloat(film.count)) % film.count)).accessibilityHidden(true) }
                    }
                    .scaleEffect(0.6 + 0.4 * out, anchor: .top).opacity(min(1, out * 1.6)).offset(y: -6)
                    .allowsHitTesting(false)
                }
            }
            .alert("Sync is off", isPresented: $off) {
                Button("OK", role: .cancel) {}
            } message: { Text("Turn it on in Settings › Sync to get your progress from your other devices.") }
            .alert("Couldn't sync", isPresented: Binding(get: { failed != nil }, set: { if !$0 { failed = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(failed ?? "") }
    }
}

extension View {
    func syncRefreshable() -> some View { modifier(SyncRefresh()) }
}

extension Animation {
    /// Seconds of its speed a flick carries on for, to tell where it was heading.
    static let flick: CGFloat = 0.2

    /// The spring for what a finger lets go of (the menu, a swiped row): it takes over the finger's speed, so there's no jolt.
    static func letGo(velocity: CGFloat, over distance: CGFloat) -> Animation {
        .interpolatingSpring(mass: 1, stiffness: 260, damping: 30, initialVelocity: abs(distance) > 1 ? Double(velocity / distance) : 0)
    }
}
