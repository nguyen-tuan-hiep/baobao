import SwiftUI
import SwiftData

// MARK: - Navigation

enum AppTab: String, CaseIterable, Hashable {
    /// Search is last: the system sets it apart from the bar, in a circle of its own.
    case home, review, lessons, chat, search
    var title: String { ["Home", "Review", "Lessons", "Chat", "Search"][AppTab.allCases.firstIndex(of: self)!] }
}

/// A callback the root passes down the environment. Always equal to itself: the root makes a new one on every redraw,
/// and as a bare closure that redrew every view reading it (Review twice, every Lessons row, per answer) for nothing.
/// Safe because the closures only touch the root's @State, which outlives any one copy.
struct Action<Input>: Equatable {
    let run: (Input) -> Void
    func callAsFunction(_ input: Input) { run(input) }
    static func == (_: Self, _: Self) -> Bool { true }
}

/// Pages reached from the slide-out menu; they open on top of the current tab.
enum MenuPage: String, Hashable { case practice, radicals, pronunciation, saved, stats, achievements, settings, optimize }

struct MenuPageView: View {
    let page: MenuPage
    @Environment(\.horizontalSizeClass) private var size
    var body: some View {
        Group {
            switch page {
            case .practice: PracticeView()
            case .radicals: RadicalsView()
            case .pronunciation: PronunciationView()
            case .saved: SavedView()
            case .stats: StatsView()
            case .achievements: AchievementsView()
            case .settings: SettingsView()
            case .optimize: OptimizeView()
            }
        }
        // The page's menu icon in the middle of the bar, as the tabs have theirs (RootChrome).
        .toolbar {
            if size != .regular {
                ToolbarItem(placement: .principal) { IconView(icon: icon, size: 30) }.sharedBackgroundVisibility(.hidden)
            }
        }
    }
    private var icon: Icon {
        switch page {
        case .practice: .practice
        case .radicals: .radicals
        case .pronunciation: .speaker
        case .saved: .bookmark
        case .stats: .chart
        case .achievements: .trophy
        case .settings: .gear
        case .optimize: .sliders
        }
    }
}

extension EnvironmentValues {
    @Entry var menu = MenuControl()
    @Entry var selectTab = Action<AppTab> { _ in }
    /// Shows a level (a book's id) open on Lessons.
    @Entry var openLevel = Action<String> { _ in }
    /// Opens a lesson on the Lessons tab, straight over its list, so Back always returns there.
    @Entry var openLesson = Action<Lesson> { _ in }
    /// Plays Baobao's party for a lesson the learner has just finished.
    @Entry var celebrate = Action<Lesson> { _ in }
    /// The root's queue memo, so Review counts the queue only when the root hasn't already (once per answer, not twice).
    /// The tab's namespace for pages that grow out of what was tapped.
    @Entry var zoom: Namespace.ID? = nil
    @Entry var queueMemo: QueueMemo? = nil
}

/// What a menu is set to, with the app's own arrow.
struct MenuValue: View {
    let text: String
    var body: some View {
        HStack(spacing: 6) { Text(text).font(.ui(.subheadline, .heavy)); Glyph("chevronDown", size: 13) }
            .foregroundStyle(Ink.label).contentShape(.rect)
    }
}

/// Closes the sheet it sits in.
struct CloseButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button { dismiss() } label: { IconView(icon: .close, size: 24) }.accessibilityLabel("Close")
    }
}

/// The phone header of the web app: the menu button on the left, the tab's icon in the middle. Titles and Baobao live
/// in the page. On iPad the sidebar, with the icons, takes the menu's place, so there is neither.
struct RootChrome: ViewModifier {
    let tab: AppTab
    @Environment(\.menu) private var menu
    @Environment(\.horizontalSizeClass) private var size
    /// Chat puts its own under the box to ask in.
    @ViewBuilder private func skied(_ content: Content) -> some View { if tab == .chat { content } else { content.eventSky() } }
    func body(content: Content) -> some View {
        skied(content)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if size != .regular {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { menu.open() } label: { IconView(icon: .menu, size: 26) }.accessibilityLabel("Menu")
                    }
                    ToolbarItem(placement: .principal) { IconView(icon: tab.drawing, size: 30) }
                        .sharedBackgroundVisibility(.hidden)
                }
            }
    }
}

/// Every page any tab can push, so links work the same from wherever they are.
struct AppDestinations: ViewModifier {
    @Namespace private var space
    func body(content: Content) -> some View {
        content.background(PlainBack()).environment(\.zoom, space)
            .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0).id($0.id).eventSky().background(PlainBack()) }
            // A radical grows out of the tile tapped, and shrinks back into it.
            .navigationDestination(for: Radical.self) { RadicalDetailView(radical: $0).eventSky().background(PlainBack()).navigationTransition(.zoom(sourceID: $0.id, in: space)) }
            .navigationDestination(for: MenuPage.self) { MenuPageView(page: $0).eventSky().background(PlainBack()).environment(\.zoom, space) }
            .navigationDestination(for: SettingsPage.self) { SettingsView(page: $0).eventSky().background(PlainBack()) }
    }
}

/// Gives the pages pushed from this one a Back button without the system's long-press history: these pages have no
/// titles in the bar, so it opened as an empty bubble. Still the system's button, so swiping back works.
private struct PlainBack: UIViewRepresentable {
    private final class Item: UIBarButtonItem {
        // The system sets the history here.
        override var menu: UIMenu? { get { nil } set {} }
    }
    final class Probe: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            var next: UIResponder? = self
            while let r = next {
                if let page = r as? UIViewController, page.parent is UINavigationController {
                    if !(page.navigationItem.backBarButtonItem is Item) {
                        let item = Item(title: "", style: .plain, target: nil, action: nil)
                        item.accessibilityLabel = "Back"
                        page.navigationItem.backBarButtonItem = item
                    }
                    return
                }
                next = r.next
            }
        }
    }
    func makeUIView(context: Context) -> Probe { let v = Probe(); v.isUserInteractionEnabled = false; return v }
    func updateUIView(_ view: Probe, context: Context) {}
}

/// What a page opened with the zoom grows out of.
private struct ZoomSource: ViewModifier {
    let id: String
    @Environment(\.zoom) private var space
    func body(content: Content) -> some View {
        if let space { content.matchedTransitionSource(id: id, in: space) } else { content }
    }
}

extension View {
    func zoomSource(_ id: String) -> some View { modifier(ZoomSource(id: id)) }
    func rootChrome(_ tab: AppTab) -> some View { modifier(RootChrome(tab: tab)) }
    func appDestinations() -> some View { modifier(AppDestinations()) }
    /// A tab's scrolling page: paper behind it, room above the floating dock.
    func page() -> some View { padding(.bottom, 24).readable() }
    /// The column every page's content keeps to, centred in a wide window.
    func readable() -> some View { modifier(Readable()) }
}

/// `count` equal columns, for a grid that shows more of them on an iPad than on a phone.
func columns(_ count: Int, spacing: CGFloat) -> [GridItem] {
    Array(repeating: GridItem(.flexible(), spacing: spacing), count: count)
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
                                if i > 0 { Divider().padding(.leading, 56) }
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

/// Cards and rows shrink and fade a little as they scroll toward the screen's edges; still under Reduce Motion.
private struct SoftScroll: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        if reduceMotion { content }
        else {
            content.scrollTransition { view, phase in
                view.opacity(phase.isIdentity ? 1 : 0.45).scaleEffect(phase.isIdentity ? 1 : 0.94)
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
                        Text("Up next").font(.ui(.caption2, .heavy)).foregroundStyle(Palette.accentInk).fixedSize()
                            .padding(.horizontal, 8).padding(.vertical, 3).background(Ink.dyn(0xddf4ff, 0x20394a), in: .capsule)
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
            Group {
                if on { RoundedRectangle(cornerRadius: size * 0.08, style: .continuous).fill(.foreground).frame(width: size * 0.4, height: size * 0.4) }
                else { SpeakerMark(plays: tapped, size: size * (plain ? 0.66 : 0.56)) }
            }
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
        .frame(height: 36)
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
            StreakFlame(lit: true, size: 84).background { Moving(film: .ring(Palette.sun, size: 84), ripple: 0.9, period: 1.8) }.overlay { Burst(reach: 130) }.padding(.bottom, 4)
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

/// A round button a row shows when swiped left, as in Messages.
struct RowAction {
    let glyph: String, label: String
    let color: Color
    let perform: () -> Void

    static func delete(_ label: String = "Delete", _ perform: @escaping () -> Void) -> RowAction {
        RowAction(glyph: "trash", label: label, color: Color(hex: Palette.cherry), perform: perform)
    }
}

extension View {
    /// Swipe left and the row slides aside, staying open on its buttons. A swipe most of the way across runs the last one.
    func rowSwipe(_ enabled: Bool = true, _ actions: [RowAction]) -> some View { modifier(RowSwipe(enabled: enabled, actions: actions)) }
}

/// The one row standing open (nil when none): opening another closes it, as does a tap or a swipe right on any row.
@Observable @MainActor final class OpenRow {
    static let shared = OpenRow()
    var id: UUID?
}

private struct RowSwipe: ViewModifier {
    let enabled: Bool
    let actions: [RowAction]
    @State private var id = UUID()
    @State private var x: CGFloat = 0
    /// Where the row stood as the finger came down.
    @State private var start: CGFloat?
    @State private var width: CGFloat = 0
    /// A button's size, growing with the text size; the space beside it and its glyph follow.
    @ScaledMetric private var size: CGFloat = 52
    private var gap: CGFloat { size / 5 }
    /// How much of the row's width a swipe covers to run the last action: well past half, so it isn't run by accident.
    private static let fullShare: CGFloat = 0.6
    private var shelf: CGFloat { CGFloat(actions.count) * (size + gap) }
    /// At least half a button past the shelf, so a narrow row can still just stand open.
    private var mark: CGFloat { max(shelf + size / 2, width * Self.fullShare) }
    private var full: Bool { -x > mark }

    func body(content: Content) -> some View {
        let open = x < 0
        content
            // While a row stands open, a tap on any row only closes it: it doesn't also open what was tapped.
            .overlay { if OpenRow.shared.id != nil { Color.clear.contentShape(.rect).onTapGesture { OpenRow.shared.id = nil } } }
            .offset(x: x)
            // Always there, only as wide as the strip uncovered: put in and taken out, they vanished before the row was back.
            .overlay(alignment: .trailing) { buttons.allowsHitTesting(x < 0).accessibilityHidden(true) }
            .gesture(RowPan(enabled: enabled, open: OpenRow.shared.id != nil, changed: follow, ended: release))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            // Scrolled away from: it closes. Only an open row is followed: the others have nothing to report as the list scrolls.
            .onGeometryChange(for: CGFloat?.self) { open ? $0.frame(in: .scrollView).minY.rounded() : nil } action: { old, new in
                if let old, let new, old != new, start == nil { close() }
            }
            .onChange(of: OpenRow.shared.id) { _, open in if open != id && x < 0 { close() } }
            .onChange(of: enabled) { close() }
            // Left behind (another screen or tab, or deleted): no row stays open.
            .onDisappear { close() }
            // Past the mark, and back short of it while the finger is still down: not as the row springs shut.
            .sensoryFeedback(.impact, trigger: full) { _, now in now || start != nil }
            .accessibilityActions { ForEach(actions.indices, id: \.self) { i in Button(actions[i].label, action: actions[i].perform) } }
    }

    private var buttons: some View {
        let uncovered = max(0, -x), shown = min(1, uncovered / shelf)
        // Past the shelf the last one grows with the finger, point for point: switched on at the mark, it leapt to an oval.
        let stretch = max(0, uncovered - shelf)
        // The others fade as it takes over.
        let faded = width > 0 ? min(1, stretch / (width * Self.fullShare)) : 0
        return HStack(spacing: gap) {
            ForEach(actions.indices, id: \.self) { i in
                let last = i == actions.count - 1
                Button { close(); actions[i].perform() } label: {
                    Glyph(actions[i].glyph, size: size * 0.4).foregroundStyle(.white)
                        // Past the mark the glyph slides to the leading end and rides the finger, as in Messages: letting go now runs it.
                        .modifier(Slide(share: last && full ? 1 : 0, room: last ? stretch / 2 : 0))
                        .animation(.snappy(duration: 0.25), value: full)
                        .frame(width: size + (last ? stretch : 0), height: size)
                        .background(actions[i].color, in: .capsule)
                }
                .buttonStyle(.press)
                .opacity(last ? 1 : 1 - 0.7 * faded)
                .accessibilityLabel(actions[i].label)
            }
        }
        .scaleEffect(0.5 + 0.5 * shown, anchor: .trailing)
        .opacity(shown)
        .frame(width: uncovered, alignment: .trailing)
        .clipped()
    }

    private func follow(_ dx: CGFloat) {
        if start == nil { start = x; OpenRow.shared.id = id }
        x = min(0, (start ?? 0) + dx)
    }

    private func release(_ finished: Bool, velocity: CGFloat) {
        // Where the finger left the row decides, not how fast it was going; the speed only carries into the spring.
        let go = finished && full
        let open = !go && x < -shelf / 2
        settle(open ? -shelf : 0, velocity: velocity)
        if go { actions.last?.perform() }
    }

    private func close() { settle(0) }

    private func settle(_ target: CGFloat, velocity: CGFloat = 0) {
        start = nil
        if target == 0, OpenRow.shared.id == id { OpenRow.shared.id = nil }
        let distance = target - x
        // Only over a real distance: a flick ending a few points short would be thrown far past.
        withAnimation(.letGo(velocity: abs(distance) > size ? velocity : 0, over: distance)) { x = target }
    }
}

/// Moves its content `share` of the way across `room`. Only the share animates: the room follows the finger as it is, so
/// the slide keeps going, either way, while the finger moves.
private struct Slide: ViewModifier, Animatable {
    var share: CGFloat
    let room: CGFloat
    nonisolated var animatableData: CGFloat {
        get { share }
        set { share = newValue }
    }
    func body(content: Content) -> some View { content.offset(x: -share * room) }
}

/// UIKit, as the menu's pan is: it can refuse to start unless the finger goes sideways, so scrolling and taps keep working.
private struct RowPan: UIGestureRecognizerRepresentable {
    let enabled: Bool
    let open: Bool
    let changed: (CGFloat) -> Void
    let ended: (_ finished: Bool, _ velocity: CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }
    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.enabled = enabled
        context.coordinator.open = open
    }
    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        // Counted from where the pan is recognised: from the touch, the row jumped those first points at once.
        case .began: pan.setTranslation(.zero, in: pan.view)
        case .changed: changed(pan.translation(in: pan.view).x)
        case .ended: ended(true, pan.velocity(in: pan.view).x)
        case .cancelled, .failed: ended(false, 0)
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var enabled = true, open = false
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard enabled, let pan = g as? UIPanGestureRecognizer else { return false }
            let v = pan.velocity(in: pan.view)
            // Rightward only while a row is open, to close it: otherwise it opens the menu.
            return abs(v.x) > abs(v.y) && (open || v.x < 0)
        }
    }
}
