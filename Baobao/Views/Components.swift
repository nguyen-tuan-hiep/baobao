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
    func body(content: Content) -> some View {
        content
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
    func body(content: Content) -> some View {
        content.background(PlainBack())
            .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0).id($0.id).background(PlainBack()) }
            .navigationDestination(for: Radical.self) { RadicalDetailView(radical: $0).background(PlainBack()) }
            .navigationDestination(for: MenuPage.self) { MenuPageView(page: $0).background(PlainBack()) }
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

extension View {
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

/// This week as seven dots: done (orange tick), today (orange ring), missed (faint dot), still to come (outline).
struct WeekStreak: View {
    @Query private var days: [StudyDay]
    var body: some View {
        let cal = Calendar.current
        // Noon of each day, so each dot's key is that day's, and the week turns over with the study day.
        let week = cal.dateInterval(of: .weekOfYear, for: Date.now.studyNoon)!.start.addingTimeInterval(12 * 3600)
        let studied = Set(days.filter { $0.seconds >= 60 }.map(\.key))
        let todayKey = Date.now.dayKey
        HStack(spacing: 12) {
            HStack(spacing: 3) {
                StreakFlame(lit: studied.contains(todayKey), size: 32)
                Text("\(Progress.streak(days))").font(.display(26, .black)).monospacedDigit()
            }
            HStack(spacing: 2) {
                ForEach(0..<7, id: \.self) { i in
                    let d = cal.date(byAdding: .day, value: i, to: week)!
                    let key = d.dayKey, done = studied.contains(key), today = key == todayKey, future = d > .now && !today
                    VStack(spacing: 3) {
                        ZStack {
                            if today {
                                Circle().fill(Palette.streak.opacity(0.15)); Circle().strokeBorder(Palette.streak, lineWidth: 2.5)
                                StreakFlame(lit: done, size: 13)
                            } else if done {
                                Circle().fill(Palette.streak); CheckTick(size: 13).foregroundStyle(.white)
                            } else if future {
                                Circle().strokeBorder(Ink.dayRing, lineWidth: 1.5)
                            } else {
                                Circle().fill(Ink.dayOff)
                            }
                        }
                        .frame(width: 26, height: 26)
                        Text(d.formatted(.dateTime.weekday(.narrow))).font(.display(11, today ? .black : .bold)).foregroundStyle(today ? Ink.label : Ink.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement()
                    .accessibilityLabel("\(d.formatted(.dateTime.weekday(.wide))): \(done ? "studied" : future ? "not yet" : "missed")\(today ? ", today" : "")")
                }
            }
        }
        .padding(.vertical, 10).padding(.leading, 16).padding(.trailing, 10)
        .glassCard()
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
                    Text("\(done)/\(words.count) words").font(.ui(.footnote, .bold)).monospacedDigit().foregroundStyle(Ink.secondary)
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
    var body: some View {
        Button { Speech.shared.say(text); tapped += 1 } label: {
            SpeakerMark(plays: tapped, size: size * (plain ? 0.66 : 0.56))
                .frame(width: size, height: size).foregroundStyle(plain ? Color(hex: Palette.accent) : .white)
                .contentShape(.rect)
        }
        .buttonStyle(Chunky(face: plain ? .clear : Color(hex: Palette.accent), edge: plain ? .clear : Palette.edge(Palette.accent),
                            shape: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous), depth: 3))
        .accessibilityLabel("Play \(text)")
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
                .buttonStyle(.plain)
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
        .buttonStyle(.plain)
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
/// faster than it came. Tapping outside closes it.
private struct FloatingCard<Card: View>: ViewModifier {
    @Binding var isPresented: Bool
    let card: () -> Card

    func body(content: Content) -> some View {
        content.overlay {
            // Always here, so each layer below gets its own transition.
            ZStack(alignment: .bottom) {
                if isPresented {
                    Color.black.opacity(0.28).ignoresSafeArea()
                        .onTapGesture { isPresented = false }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    card()
                        .padding(.horizontal, 24).padding(.top, 28).padding(.bottom, 30)
                        .frame(maxWidth: .infinity)
                        .background(Ink.card, in: .rect(cornerRadius: 46, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 30, y: 10)
                        .padding(8)
                        .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .scale(scale: 0.92, anchor: .bottom)),
                                                removal: .move(edge: .bottom)))
                        .accessibilityAddTraits(.isModal)
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .animation(isPresented ? .spring(duration: 0.4, bounce: 0.18) : .easeIn(duration: 0.2), value: isPresented)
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

/// Pull down at the top of a page to sync now: Baobao comes out as the page is pulled, and stays while it syncs. A pull that
/// can't sync says why instead of passing for done. iOS still does the pulling and holding; its spinner is clear (BaobaoApp).
private struct SyncRefresh: ViewModifier {
    @State private var pull: CGFloat = 0
    @State private var busy = false
    @State private var failed: String?
    @State private var off = false
    func body(content: Content) -> some View {
        let out = busy ? 1 : min(1, pull / 80)
        content
            .refreshable {
                busy = true
                // A task of its own: the redraws a sync causes would cancel the page's.
                await Task {
                    async let least: Void? = try? Task.sleep(for: .seconds(1))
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
                    VStack(spacing: -2) {
                        LiveBaobao(mood: .happy, size: 40)
                        if busy { Loading(size: 30).transition(.scale.combined(with: .opacity)) }
                    }
                    .scaleEffect(0.5 + 0.5 * out, anchor: .top).opacity(out).offset(y: -6)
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
