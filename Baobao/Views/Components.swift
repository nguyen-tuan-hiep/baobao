import SwiftUI
import SwiftData

// MARK: - Navigation

enum AppTab: String, CaseIterable, Hashable {
    case home, review, lessons, pronunciation, radicals
    var title: String { ["Home", "Review", "Lessons", "Pronunciation", "Radicals"][AppTab.allCases.firstIndex(of: self)!] }
    var icon: String { ["house", "rectangle.on.rectangle", "graduationcap", "speaker.wave.2", "square.grid.2x2"][AppTab.allCases.firstIndex(of: self)!] }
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
enum MenuPage: Hashable { case saved, stats, settings }

extension EnvironmentValues {
    @Entry var menu = MenuControl()
    @Entry var selectTab = Action<AppTab> { _ in }
    /// A pushed page that acts as a tab's front page (menu button, edge swipe opens the menu) reports +1 on appear, -1 on disappear.
    @Entry var frontPage = Action<Int> { _ in }
    /// Plays Baobao's party for a lesson the learner has just finished.
    @Entry var celebrate = Action<Lesson> { _ in }
    /// The root's queue memo, so Review counts the queue only when the root hasn't already (once per answer, not twice).
    @Entry var queueMemo: QueueMemo? = nil
}

/// The phone header of the web app: menu button on the left, Baobao in the middle. Titles live in the page.
/// On iPad the sidebar takes the menu's place, so there is no menu button.
struct RootChrome: ViewModifier {
    @Environment(\.menu) private var menu
    @Environment(\.horizontalSizeClass) private var size
    @State private var searching = false
    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $searching) { SearchView() }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if size != .regular {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Menu", systemImage: "line.3.horizontal") { menu.open() }
                    }
                }
                ToolbarItem(placement: .principal) {
                    BaobaoMark().frame(width: 56, height: 56)
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Search", systemImage: "magnifyingglass") { searching = true }
                }
            }
    }
}

/// Every page any tab can push, so links work the same from wherever they are.
struct AppDestinations: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Book.self) { BookView(book: $0) }
            .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
            .navigationDestination(for: Radical.self) { RadicalDetailView(radical: $0) }
            .navigationDestination(for: MenuPage.self) { page in
                switch page {
                case .saved: SavedView()
                case .stats: StatsView()
                case .settings: SettingsView()
                }
            }
    }
}

extension View {
    func rootChrome() -> some View { modifier(RootChrome()) }
    func appDestinations() -> some View { modifier(AppDestinations()) }
    /// A tab's scrolling page: paper behind it, room above the floating dock.
    func page() -> some View { modifier(Page()) }
}

/// `count` equal columns, for a grid that shows more of them on an iPad than on a phone.
func columns(_ count: Int, spacing: CGFloat) -> [GridItem] {
    Array(repeating: GridItem(.flexible(), spacing: spacing), count: count)
}

/// A List (Settings) kept to the reading width on a wide screen, the scroll bar still at the window's edge.
struct ReadableList: ViewModifier {
    @Environment(\.horizontalSizeClass) private var size
    @State private var width: CGFloat = 0
    func body(content: Content) -> some View {
        if size == .regular {
            content
                .contentMargins(.horizontal, max(20, (width - readableWidth) / 2), for: .scrollContent)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        } else { content }
    }
}

/// The widest a page's column grows (iPad, Mac): past it, lines get too long to read and cards too wide for their art.
let readableWidth: CGFloat = 820

private struct Page: ViewModifier {
    @Environment(\.horizontalSizeClass) private var size
    func body(content: Content) -> some View {
        content.padding(.horizontal, size == .regular ? 28 : 16).padding(.bottom, 24)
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
    var fill: AnyShapeStyle = AnyShapeStyle(Palette.streakGradient)
    var track: Color = Ink.fill
    var height: CGFloat = 8
    var body: some View {
        Capsule().fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { g in Capsule().fill(fill).frame(width: max(height, g.size.width * min(1, max(0, value)))) }
            }
            .frame(height: height)
            .animation(.smooth, value: value)
            .accessibilityElement()
            .accessibilityValue("\(Int(min(1, value) * 100)) percent")
    }
}

/// The streak flame, drawn from the web's two-tone SVG (StreakFlame.tsx) so both apps show the same one.
/// Unlit, it's a grey silhouette. `size` follows Dynamic Type like the text beside it. It sways like the web's.
struct StreakFlame: View {
    var lit: Bool
    @ScaledMetric private var side: CGFloat
    init(lit: Bool, size: CGFloat = 20) { self.lit = lit; _side = ScaledMetric(wrappedValue: size) }
    var body: some View {
        LoopingImage(name: "streak-flame", tint: lit ? nil : Ink.dayOff, tilt: 12)
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}

/// One of the two-tone icons drawn to match the streak flame (Assets: glyph-lessons, glyph-today(-hands), glyph-words;
/// the web's GlyphIcons.tsx has the same drawings). Each moves as on the web: lessons bobs, words tilts, the clock's hands turn.
struct Glyph: View {
    var name: String
    @ScaledMetric private var side: CGFloat
    init(_ name: String, size: CGFloat = 20) { self.name = name; _side = ScaledMetric(wrappedValue: size) }
    var body: some View {
        LoopingImage(name: "glyph-\(name)", tilt: name == "words" ? 8 : 0, bob: name == "lessons" ? side * 0.07 : 0)
            .overlay { if name == "today" { LoopingImage(name: "glyph-today-hands", spin: true) } }
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}

/// The icons' gentle loop on the web's 2.4 s beat (index.css .flame / .glyph-*); still under Reduce Motion.
/// Core Animation plays it in the render server: as a SwiftUI keyframe animation it redrew the page 120 times a
/// second for as long as an icon was on screen, so Home kept the CPU busy while it sat still.
private struct LoopingImage: UIViewRepresentable {
    let name: String
    var tint: Color? = nil
    var tilt = 0.0
    var bob: CGFloat = 0
    var spin = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    final class Box: UIView {
        let image = UIImageView()
        /// Where it turns: near the base for a sway, as on the web; the middle for the clock's hands.
        var pivot = 0.9 { didSet { image.layer.anchorPoint = CGPoint(x: 0.5, y: pivot); setNeedsLayout() } }
        override init(frame: CGRect) {
            super.init(frame: frame)
            image.contentMode = .scaleAspectFit
            image.layer.anchorPoint = CGPoint(x: 0.5, y: pivot)
            addSubview(image)
        }
        required init?(coder: NSCoder) { fatalError() }
        override func layoutSubviews() {
            super.layoutSubviews()
            image.bounds = bounds
            image.center = CGPoint(x: bounds.midX, y: bounds.minY + bounds.height * pivot)
        }
    }

    func makeUIView(context: Context) -> Box {
        let box = Box()
        // Take the frame SwiftUI gives, not the image's own size.
        for axis in [NSLayoutConstraint.Axis.horizontal, .vertical] {
            box.setContentHuggingPriority(.defaultLow, for: axis)
            box.setContentCompressionResistancePriority(.defaultLow, for: axis)
        }
        return box
    }

    func updateUIView(_ box: Box, context: Context) {
        let image = UIImage(named: name)
        box.image.image = tint == nil ? image : image?.withRenderingMode(.alwaysTemplate)
        box.image.tintColor = tint.map(UIColor.init)
        if box.pivot != (spin ? 0.5 : 0.9) { box.pivot = spin ? 0.5 : 0.9 }
        let layer = box.image.layer
        if reduce { layer.removeAllAnimations(); return }
        // Added once: re-adding on every SwiftUI update would restart the loop.
        func loop(_ key: String, _ values: [Double], _ times: [NSNumber]) {
            guard layer.animation(forKey: key) == nil else { return }
            let a = CAKeyframeAnimation(keyPath: key)
            a.values = values; a.keyTimes = times
            a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: values.count - 1)
            a.duration = 2.4; a.repeatCount = .infinity
            a.isRemovedOnCompletion = false  // keeps looping after the app comes back from the background
            layer.add(a, forKey: key)
        }
        // Like the CSS keyframes: tilt left at 25 %, right at 75 %; lift at 50 %; the hands one full turn.
        let r = tilt * .pi / 180
        if spin { loop("transform.rotation.z", [0, 2 * .pi], [0, 1]) }
        else if tilt != 0 { loop("transform.rotation.z", [0, -r, r, 0], [0, 0.25, 0.75, 1]) }
        if bob != 0 { loop("transform.translation.y", [0, -Double(bob), 0], [0, 0.5, 1]) }
    }
}

/// Today's streak and minutes against the daily goal (the web TodayCard).
struct TodayCard: View {
    @Query private var days: [StudyDay]
    @AppStorage(Settings.dailyGoal) private var goal = 15
    var body: some View {
        let minutes = Progress.minutes(days), streak = Progress.streak(days)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) { StreakFlame(lit: minutes > 0, size: 24); Text("\(streak)-day streak").font(.display(17, .heavy, relativeTo: .headline)) }
            Text("\(Text("\(minutes)").font(.display(28, .bold)).monospacedDigit())\(Text(" / \(goal) min today").font(.subheadline.weight(.semibold)).foregroundStyle(Ink.secondary))")
            ProgressBar(value: Double(minutes) / Double(goal)).padding(.top, 4)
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
                StreakFlame(lit: studied.contains(todayKey), size: 22)
                Text("\(Progress.streak(days))").font(.display(22, .heavy)).monospacedDigit()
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
                                Circle().fill(Palette.streak); Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(Palette.ink)
                            } else if future {
                                Circle().strokeBorder(Ink.dayRing, lineWidth: 1.5)
                            } else {
                                Circle().fill(Ink.dayOff)
                            }
                        }
                        .frame(width: 26, height: 26)
                        Text(d.formatted(.dateTime.weekday(.narrow))).font(.system(size: 10, weight: today ? .bold : .regular)).foregroundStyle(today ? Ink.label : Ink.secondary)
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

/// An HSK level as a glow tile: name, lessons done, a bar, words learned. "Up next" marks the level in progress.
struct LevelTile: View {
    let book: Book
    let learned: Set<String>
    var isNext = false
    var body: some View {
        let words = book.lessons.flatMap(\.words)
        let done = words.filter { learned.contains($0.id) }.count
        // The painting's own shape sets the size (full column width), so the scene is never cropped away.
        Color.clear.aspectRatio(1.6, contentMode: .fit)
        .overlay(alignment: .topLeading) {
            // Kept to two short lines at the top left: Baobao and the scene fill the rest of every painting.
            VStack(alignment: .leading, spacing: 2) {
                Text(book.name).font(.display(22, .heavy, relativeTo: .title3))
                Text("\(done)/\(words.count) words").font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.secondary)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(Ink.label)
            .padding(14)
        }
        .artTile(book.art)
        .overlay(alignment: .topTrailing) {
            if isNext {
                Text("Up next").font(.caption2.weight(.bold)).padding(.horizontal, 9).padding(.vertical, 3)
                    .foregroundStyle(Ink.pillFG).background(Ink.pillBG, in: .capsule).offset(x: -14, y: -9)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A textbook not out yet: its painting, name and a white "Coming soon" tag; not a link.
struct ComingSoonTile: View {
    let book: String
    var body: some View {
        Color.clear.aspectRatio(1.6, contentMode: .fit)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("HSK \(book)").font(.display(22, .heavy, relativeTo: .title3))
                    Text("Lessons on the way").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .foregroundStyle(Ink.label)
                .padding(14)
            }
            .artTile(Catalog.art(book))
            .overlay(alignment: .topTrailing) {
                Text("Coming soon").font(.caption2.weight(.bold)).padding(.horizontal, 9).padding(.vertical, 3)
                    .foregroundStyle(Color.black).background(.white, in: .capsule).offset(x: -14, y: -9)
            }
            .accessibilityElement(children: .combine)
    }
}

// MARK: - Small controls

struct SpeakButton: View {
    let text: String
    var size: CGFloat = 40
    var body: some View {
        Button { Speech.shared.say(text); tapped += 1 } label: {
            Image(systemName: "speaker.wave.2.fill").font(.system(size: size * 0.4, weight: .semibold))
                .frame(width: size, height: size).background(Ink.fill, in: .circle).foregroundStyle(Ink.label)
        }
        .buttonStyle(.press)
        .accessibilityLabel("Play \(text)")
        .sensoryFeedback(.impact(weight: .light), trigger: tapped)
    }
    @State private var tapped = 0
}

struct SectionTitle: View {
    let text: String
    var trailing: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text).font(.display(22, .heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing { Text(trailing).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary) }
        }
        .foregroundStyle(Ink.label)
        .padding(.top, 8)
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
            StreakFlame(lit: true, size: 64).padding(.bottom, 4)
            Text("Daily goal reached").font(.display(28, .black, relativeTo: .title)).foregroundStyle(Ink.label)
            Text("\(goal) minutes of Chinese today. Your streak is safe.")
                .font(.callout).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            Button("Nice", action: close).buttonStyle(.inkPillFull).padding(.top, 10)
        }
    }
}

/// Pull down at the top of a page to sync now. Only while sync is on; a failure says so instead of passing for done.
private struct SyncRefresh: ViewModifier {
    @State private var failed: String?
    func body(content: Content) -> some View {
        if Sync.status.key != nil {
            content
                .refreshable {
                    await Sync.refresh()
                    failed = Sync.status.error
                }
                .alert("Couldn't sync", isPresented: Binding(get: { failed != nil }, set: { if !$0 { failed = nil } })) {
                    Button("OK", role: .cancel) {}
                } message: { Text(failed ?? "") }
        } else {
            content
        }
    }
}

extension View {
    func syncRefreshable() -> some View { modifier(SyncRefresh()) }
}
