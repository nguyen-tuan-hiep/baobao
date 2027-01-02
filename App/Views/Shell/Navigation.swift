import SwiftUI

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

/// Pages reached from the slide-out menu.
enum MenuPage: String, Hashable { case translate, explore, practice, radicals, pronunciation, saved, stats, achievements, settings, optimize }

/// A page chosen in the iPhone's menu. It lies on the tab's stack, so the tab keeps its state, but stands as a tab does:
/// the menu's button, no way back. A bare `MenuPage` is one linked to from another page, and goes back to it.
struct MainPage: Hashable { let page: MenuPage }

struct MenuPageView: View {
    let page: MenuPage
    var main = false
    @Environment(\.menu) private var menu
    @Environment(\.horizontalSizeClass) private var size
    var body: some View {
        Group {
            switch page {
            case .translate: TranslateView()
            case .explore: ExploreView()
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
                if main {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { menu.open() } label: { IconView(icon: .menu, size: 26) }.accessibilityLabel("Menu")
                    }
                }
            }
        }
        .navigationBarBackButtonHidden(main)
        .studyTime([.practice, .radicals, .pronunciation].contains(page))
    }
    private var icon: Icon {
        switch page {
        case .translate: .translate
        case .explore: .explore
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
    /// The tab a page lies on.
    @Entry var tab = AppTab.home
    /// Opened from another page, and so without the tab bar (see innerPage). One chosen in the menu stands as a tab does.
    @Entry var inner = false
    @Entry var selectTab = Action<AppTab> { _ in }
    /// Shows a level (a book's id) open on Lessons.
    @Entry var openLevel = Action<String> { _ in }
    /// Opens a lesson on the Lessons tab, straight over its list, so Back always returns there.
    @Entry var openLesson = Action<Lesson> { _ in }
    /// Told as study pages come and go (see studyTime).
    @Entry var studying = Action<(page: UUID, shown: Bool)> { _ in }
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
            .studyTime(tab == .review || tab == .lessons)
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
            .navigationDestination(for: Lesson.self) { LessonPage(lesson: $0).studyTime().eventSky().innerPage().background(PlainBack()) }
            // A radical grows out of the tile tapped, and shrinks back into it.
            .navigationDestination(for: Radical.self) { RadicalDetailView(radical: $0).studyTime().eventSky().innerPage().background(PlainBack()).navigationTransition(.zoom(sourceID: $0.id, in: space)) }
            .navigationDestination(for: MenuPage.self) { MenuPageView(page: $0).eventSky($0 != .translate).innerPage().background(PlainBack()).environment(\.zoom, space) }
            .navigationDestination(for: MainPage.self) { MenuPageView(page: $0.page, main: true).eventSky($0.page != .translate).background(PlainBack(main: true)).environment(\.zoom, space) }
            .navigationDestination(for: SettingsPage.self) { SettingsView(page: $0).eventSky().innerPage().background(PlainBack()) }
    }
}

/// Gives the pages pushed from this one a Back button without the system's long-press history: these pages have no
/// titles in the bar, so it opened as an empty bubble. Still the system's button, so swiping back works.
/// On a main page it also turns off the swipe that would go back.
private struct PlainBack: UIViewRepresentable {
    var main = false
    private final class Item: UIBarButtonItem {
        // The system sets the history here.
        override var menu: UIMenu? { get { nil } set {} }
    }
    final class Probe: UIView {
        var main = false
        private weak var pages: UINavigationController?
        private func swipesBack(_ on: Bool) {
            pages?.interactivePopGestureRecognizer?.isEnabled = on
            pages?.interactiveContentPopGestureRecognizer?.isEnabled = on
        }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { if main { swipesBack(true) }; return }
            var next: UIResponder? = self
            while let r = next {
                if let page = r as? UIViewController, page.parent is UINavigationController {
                    if !(page.navigationItem.backBarButtonItem is Item) {
                        let item = Item(title: "", style: .plain, target: nil, action: nil)
                        item.accessibilityLabel = "Back"
                        page.navigationItem.backBarButtonItem = item
                    }
                    guard main, let nav = page.navigationController else { return }
                    pages = nav
                    // Coming back from a deeper page by a swipe, turning the swipe off now would cancel it.
                    if let going = nav.transitionCoordinator {
                        going.animate(alongsideTransition: nil) { [weak self, weak page] _ in
                            if let self, window != nil, page?.navigationController?.topViewController === page { swipesBack(false) }
                        }
                    } else { swipesBack(false) }
                    return
                }
                next = r.next
            }
        }
    }
    func makeUIView(context: Context) -> Probe { let v = Probe(); v.main = main; v.isUserInteractionEnabled = false; return v }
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

/// Time with this page on screen is study time. Each page answers for itself, so it doesn't matter which of two hears first
/// when one takes the other's place.
private struct StudyTime: ViewModifier {
    let counts: Bool
    @Environment(\.studying) private var studying
    @State private var id = UUID()
    func body(content: Content) -> some View {
        content.onAppear { if counts { studying((id, true)) } }.onDisappear { if counts { studying((id, false)) } }
    }
}

extension View {
    func studyTime(_ counts: Bool = true) -> some View { modifier(StudyTime(counts: counts)) }
    func zoomSource(_ id: String) -> some View { modifier(ZoomSource(id: id)) }
    func rootChrome(_ tab: AppTab) -> some View { modifier(RootChrome(tab: tab)) }
    func appDestinations() -> some View { modifier(AppDestinations()) }
    /// A tab's scrolling page: paper behind it, room above the floating dock.
    func page() -> some View { padding(.bottom, 24).readable() }
}
