import SwiftUI
import SwiftData
import UserNotifications
import WidgetKit

/// The five tabs in the system tab bar, inside the menu shell (the menu lies behind the page). On iPad (a regular
/// width) a sidebar holds the tabs and the menu's pages instead.
struct RootView: View {
    @State private var tab: AppTab = .home
    /// The menu page the iPad sidebar shows in place of a tab.
    @State private var menuPage: MenuPage?
    @Environment(\.horizontalSizeClass) private var size
    @State private var paths: [AppTab: NavigationPath] = [:]
    /// The tab a menu page was pushed onto; leaving that tab pops it, as leaving a web route would.
    @State private var menuTab: AppTab?
    @State private var splash = true
    @State private var celebrating: Lesson?
    /// Counts the times today's study time reaches the daily goal, for the haptic.
    @State private var goalReached = 0
    @State private var goalCard = false
    @State private var streakCard = false
    /// Badges just earned, shown once nothing else is being celebrated.
    @State private var earned: [Achievement] = []
    /// The streak card waits while the keyboard is up, so it never covers a field being typed in (the Sync Key alert).
    @State private var keyboardUp = false
    @State private var streakWaiting = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.modelContext) private var context
    @AppStorage(Settings.theme) private var theme = "system"
    @AppStorage(Settings.reminders) private var reminders = true
    private var cards: [Card] { CardStore.shared.cards }
    @State private var memo = QueueMemo()
    /// A level tapped on Home, for Lessons to open.
    @State private var level: String?
    /// A word opened from the Today widget (baobao://word/…).
    @State private var openWord: Word?
    /// The due count as the clock last saw it. Read by the tab bar, so cards coming due with time alone update the badge.
    @State private var dueSeen = 0
    /// The cards each tab last saw while on screen. A tab out of sight keeps them, so an answer in Review doesn't
    /// redraw Home and Lessons too; back on screen it gets the current ones.
    @State private var held: [AppTab: [Card]] = [:]
    /// The app's views are built only once the splash is moving (it plays on its own, so the build doesn't stall it):
    /// the launch screen goes as soon as the splash's first frame is drawn.
    @State private var built = false
    var body: some View {
        ZStack { Color.clear; if built { shell } }
        // On iPhone it falls inside each page instead, behind the glass of the bars (see eventSky).
        .overlay { if size == .regular { EventSky() } }
        .environment(\.selectTab, Action { tab = $0; menuPage = nil })
        .environment(\.openLevel, Action { level = $0; paths[.lessons] = NavigationPath(); menuPage = nil; tab = .lessons })
        .environment(\.openLesson, Action { paths[.lessons] = NavigationPath([$0]); menuPage = nil; tab = .lessons })
        .environment(\.queueMemo, memo)
        .environment(\.celebrate, Action { lesson in withAnimation(.easeOut(duration: 0.2)) { celebrating = lesson } })
        .onChange(of: tab) { old, _ in
            held[old] = cards
            if old == menuTab { paths[old] = NavigationPath(); menuTab = nil }
        }
        .overlay { if splash { SplashView(started: { built = true }) { built = true; splash = false } } }
        // In a window above the app's, so they cover an open sheet (the stroke sheet, a word) too.
        .background { TopWindow(shown: celebrating != nil || goalCard || streakCard || !earned.isEmpty) { celebrations } }
        .preferredColorScheme(scheme)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardUp = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
            keyboardUp = false
            if streakWaiting { streakWaiting = false; withAnimation(.easeOut(duration: 0.2)) { streakCard = true } }
        }
        .task(id: phase == .active) { await clock() }
        .task(id: phase == .active) { await dueWatch() }
        // Initial too: a cold launch starts out active, and the Live Activities should catch up then, not a minute later.
        .onChange(of: phase, initial: true) { _, now in
            if now == .active {
                LiveStudy.takeWidgetAnswers()
                UNUserNotificationCenter.current().setBadgeCount(0)
                // Asked once, after the first word is learned; the system remembers the answer.
                if reminders && !cards.isEmpty { Task { await Reminders.requestPermission() } }
                Task {
                    // Not during the opening, which they held up.
                    if splash { try? await Task.sleep(for: .seconds(2)) }
                    // What Search, Radicals and Pronunciation read on first use, ready before they're opened.
                    Task.detached(priority: .utility) {
                        SearchView.warm()
                        _ = (Catalog.radicals.count, Catalog.radicalChars.count, Catalog.sounds.count)
                    }
                    LiveStudy.planStreak()
                    await Sync.run()
                    checkAchievements()
                    await Optimizer.look(context)
                }
            } else if now == .background {
                Sync.inBackground()
                LiveStudy.planReminders(cards)
                if WidgetSnapshot.make(cards: cards, context: context).save() { WidgetCenter.shared.reloadAllTimelines() }
            }
        }
        // A moment later, so a lesson's own party starts first.
        .task(id: cards.count) {
            guard !splash else { return }
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { checkAchievements() }
        }
        .onOpenURL(perform: open)
        // Held back until the opening ends: a sheet would cover Baobao's leap.
        .sheet(item: splash ? .constant(nil) : $openWord) { WordSheet(word: $0) }
        .sensoryFeedback(.success, trigger: goalReached)
        // Only with a window: a widget button's background launch has no use for sound.
        .task { await Sfx.prepare() }
        #if DEBUG
        .onAppear { BaobaoApp.selfChecks(); debugHooks() }
        #endif
    }

    @ViewBuilder private var shell: some View {
        // The sidebar's badge redraws with the clock's recount too, as the tab bar's does (see pages).
        let _ = dueSeen
        if size == .regular {
            NavigationSplitView {
                Sidebar(selection: side, due: dueCount())
            } detail: {
                if let menuPage {
                    NavigationStack { MenuPageView(page: menuPage).appDestinations() }
                    .id(menuPage)
                } else {
                    tabView(tab).id(tab)
                }
            }
        } else {
            // Review swipes its card right to grade it, so there only the left edge opens the menu.
            MenuShell(edge: (paths[tab]?.isEmpty ?? true), anywhere: tab != .review) { page in
                paths[tab, default: NavigationPath()].append(page)
                menuTab = tab
            } content: {
                pages
            }
        }
    }

    /// The sidebar's row: a tab, or the page shown in its place.
    private var side: Binding<Sidebar.Item?> {
        Binding {
            menuPage.map { .page($0) } ?? .tab(tab)
        } set: {
            switch $0 {
            case .tab(let t)?: menuPage = nil; tab = t
            case .page(let p)?: menuPage = p
            case nil: break
            }
        }
    }

    private var scheme: ColorScheme? { theme == "light" ? .light : theme == "dark" ? .dark : nil }

    private var celebrations: some View {
        ZStack {
            Color.clear
            if let lesson = celebrating {
                LessonCelebration(lesson: lesson) { celebrating = nil }.transition(.opacity)
            }
            if streakCard {
                StreakCelebration { streakCard = false }.transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: celebrating?.id)
        .animation(.easeOut(duration: 0.2), value: streakCard)
        .floatingCard(isPresented: $goalCard) { GoalCard { goalCard = false } }
        .floatingCard(isPresented: Binding(get: { !earned.isEmpty && celebrating == nil && !streakCard && !goalCard }, set: { if !$0 { earned = [] } })) {
            AchievementCard(earned: earned) { earned = [] }
        }
        .modelContainer(context.container)
        .preferredColorScheme(scheme)
    }

    private var pages: some View {
        _ = dueSeen
        let due = dueCount()
        // The system tab bar: Liquid Glass, the lens under the finger, and it shrinks while scrolling down.
        return TabView(selection: $tab) {
            ForEach(AppTab.allCases, id: \.self) { t in
                // No soft scroll-edge blur under the tab bar (it frosted too much); a light paper wash instead, so the
                // glass shows what's behind it without being see-through. Raise the opacity to frost more.
                Tab(value: t, role: t == .search ? .search : nil) {
                    tabView(t)
                        .scrollEdgeEffectHidden(true, for: .bottom)
                        // The page stops at the tab bar's top: the wash hangs below it, behind the bar, past the screen's edge.
                        .overlay(alignment: .bottom) { wash([0, 0.2, 0.2], height: 110).offset(y: 110) }
                } label: {
                    // Icon only; VoiceOver still reads the tab's name.
                    Image(uiImage: DockIcon.image(t, active: false)).accessibilityLabel(t.title)
                }
                    .badge(t == .review ? due : 0)
            }
        }
        .task(id: tab) { await TabBarIcons.apply(); TabBarIcons.hop(tab) }
        .tint(Ink.label)
        .sensoryFeedback(.selection, trigger: tab)
    }

    /// Paper at these opacities, top to bottom.
    private func wash(_ opacities: [Double], height: CGFloat) -> some View {
        LinearGradient(colors: opacities.map { Ink.paper.opacity($0) }, startPoint: .top, endPoint: .bottom)
            .frame(height: height).allowsHitTesting(false)
    }

    @ViewBuilder private func tabView(_ t: AppTab) -> some View {
        // A projected binding, unlike one built from closures, compares equal from one pass to the next, so a tab
        // whose path didn't change isn't redrawn whenever the root is.
        let path = $paths[path: t]
        let shown = t == tab ? cards : held[t] ?? cards
        Group {
            switch t {
            case .home: HomeView(path: path, cards: shown)
            case .review: ReviewView(path: path, cards: shown)
            case .lessons: LessonsView(path: path, cards: shown, level: $level)
            // Chat has no stack of its own: the tab gives it one, with the tabs' bar.
            case .chat: NavigationStack(path: path) { ChatView() }
            case .search: SearchView(path: path)
            }
        }
    }

    private func dueCount() -> Int {
        let prefix = Catalog.prefix
        return memo.queue(cards, prefix: prefix, now: .now).count
    }

    /// baobao://review, baobao://home, baobao://lessons, baobao://word/好吃, from the widgets.
    private func open(_ url: URL) {
        // A cold launch from a widget still plays the opening; the tab switches under it.
        guard url.scheme == "baobao", let host = url.host() else { return }
        if host == "word" {
            // A word id; older widgets sent the hanzi, which can match two words.
            let key = url.lastPathComponent
            tab = .home
            menuPage = nil
            openWord = Catalog.wordIndex[key]?.word ?? Catalog.books.lazy.flatMap { $0.lessons.flatMap(\.words) }.first { $0.hanzi == key }
        } else if let t = AppTab(rawValue: host) {
            openWord = nil
            menuPage = nil
            tab = t
            paths[t] = NavigationPath()
        }
    }

    /// Counts time with the app open toward today's minutes and the streak, written once a minute: every save makes
    /// SwiftData refresh every query in the app, so writing more often only redraws pages for nothing. Leaving the app
    /// cancels the sleep, and the seconds since the last write are still counted.
    /// Recounts the badge the moment a card comes due, rather than at the next minute. Woken at least every 10 s too,
    /// in case an answer since brought that moment closer (an Again due in a minute); a recount then is a lookup.
    private func dueWatch() async {
        guard phase == .active else { return }
        while !Task.isCancelled {
            let due = dueCount()
            if due != dueSeen { dueSeen = due }
            let wait = min(max(memo.validUntil.timeIntervalSinceNow, 0.2), 10)
            try? await Task.sleep(for: .seconds(wait))
        }
    }

    private func clock() async {
        guard phase == .active else { return }
        var last = Date.now, unchecked = 0
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(60))
            let now = Date.now
            let seconds = Int(now.timeIntervalSince(last).rounded())
            last = now
            guard seconds > 0 else { continue }
            let key = now.dayKey
            let today = (try? context.fetch(FetchDescriptor<StudyDay>(predicate: #Predicate { $0.key == key })))?.first
            let goal = (UserDefaults.standard.object(forKey: Settings.dailyGoal) as? Int ?? 15) * 60
            let before = today?.seconds ?? 0
            if let today {
                today.seconds += seconds
                if before < goal && today.seconds >= goal { goalReached += 1; goalCard = true; Sfx.play(.goal) }
            } else { context.insert(StudyDay(key: key, seconds: seconds)) }
            // Today's first minute counts the day toward the streak (see Progress.streak).
            if before < 60 && before + seconds >= 60 && !goalCard { if keyboardUp { streakWaiting = true } else { streakCard = true } }
            let due = dueCount()
            if due != dueSeen { dueSeen = due }
            LiveStudy.planStreak()
            // Study time moves only the streak and hours badges: check on the day's first minute, else every 10 minutes
            // (a whole check was ~60 ms on the main thread each minute; an hours badge can wait that long).
            unchecked += 1
            if (before < 60 && before + seconds >= 60) || unchecked >= 10, !keyboardUp { unchecked = 0; checkAchievements() }
        }
    }

    private func checkAchievements() {
        // Not over a field being typed in; the next minute asks again.
        guard !keyboardUp else { return }
        earned += Achievements.check(context, cards: cards)
    }

    #if DEBUG
    /// Screenshot hooks: `simctl launch … -startTab review -openMenu YES -demo YES -word 你好 -restore /path/backup.json`.
    private func debugHooks() {
        assert(Tones.of("xièxie", count: 2) == [4, 5] && Tones.of("nǐ hǎo", count: 2) == [3, 3])
        let d = UserDefaults.standard
        if d.bool(forKey: "goalCard") { Task { try? await Task.sleep(for: .seconds(2.5)); goalCard = true } }
        if d.bool(forKey: "streakCard") { Task { try? await Task.sleep(for: .seconds(2.5)); streakCard = true } }
        if d.bool(forKey: "badgeCard") { Task { try? await Task.sleep(for: .seconds(4)); earned = Array(Achievements.all.suffix(3)) } }
        if d.bool(forKey: "celebrate") { Task { try? await Task.sleep(for: .seconds(4)); celebrating = Catalog.books.first?.lessons.first } }
        if let t = d.string(forKey: "startTab") { tab = AppTab(rawValue: t) ?? .home }
        if let p = d.string(forKey: "startPage") { menuPage = MenuPage(rawValue: p) }
        if let f = d.string(forKey: "restore") {
            do { try Backup.restore(try Backup.parse(try Data(contentsOf: URL(fileURLWithPath: f))), in: context); print("restore: ok") }
            catch { print("restore: \(error)") }
        }
        if let w = d.string(forKey: "word") { openWord = Catalog.books.lazy.flatMap { $0.lessons.flatMap(\.words) }.first { $0.hanzi == w } }
        if d.bool(forKey: "demo"), cards.isEmpty, let lesson = Catalog.books.first?.lessons.first {
            Progress.learn(lesson.words, lessonId: lesson.id, existing: [], in: context)
            context.insert(StudyDay(key: Date.now.dayKey, seconds: 9 * 60))
        }
    }
    #endif
}

extension Dictionary where Key == AppTab, Value == NavigationPath {
    /// A tab's path, empty until something is pushed; a hashable subscript so `$paths[path: t]` is a key-path binding.
    subscript(path tab: AppTab) -> NavigationPath {
        get { self[tab] ?? NavigationPath() }
        set { self[tab] = newValue }
    }
}

/// Opens the menu from anywhere below the shell. A class, so the environment value stays the same object while
/// the menu is dragged and pages reading it are not redrawn every frame.
final class MenuControl { var open: () -> Void = {} }

/// The shadow along the page's left edge, drawn as concentric rounded outlines so it hugs the corners.
private struct PageShadow: View {
    let corner: CGFloat
    let strength: CGFloat
    /// How far the shadow reaches past the page, in points.
    private static let reach: CGFloat = 26

    var body: some View {
        Canvas { ctx, size in
            let page = CGRect(origin: .zero, size: size).insetBy(dx: Self.reach, dy: Self.reach)
            // Thin, slightly overlapping outlines, so the fade reads as smooth rather than as steps.
            for i in 0..<26 {
                let d = CGFloat(i) + 0.5
                let outline = Path(roundedRect: page.insetBy(dx: -d, dy: -d), cornerRadius: corner + d, style: .continuous)
                let fade = pow(1 - d / Self.reach, 2.2)
                ctx.stroke(outline, with: .color(.black.opacity(0.04 * fade)), lineWidth: 1.4)
            }
        }
        // Outside the drawing, so sliding the menu fades one picture rather than drawing the whole page's edge each frame.
        .opacity(strength)
        .ignoresSafeArea()
        .padding(-Self.reach)
        .allowsHitTesting(false)
    }
}

/// The menu behind the page: the page slides right to show it (menu button, or a swipe from the left edge),
/// leaving a strip of the page in view. The drag lives here, apart from the tabs, so dragging redraws only this layer.
private struct MenuShell<Content: View>: View {
    /// Whether the left edge opens the menu (a tab's front page; deeper pages keep the system swipe-back).
    let edge: Bool
    /// Whether a rightward swipe anywhere on the page opens it, as in X and Threads, not just from the edge.
    let anywhere: Bool
    let openPage: (MenuPage) -> Void
    @ViewBuilder let content: Content
    @State private var shift: CGFloat = 0
    @State private var dragStart: CGFloat?
    @State private var control = MenuControl()
    @State private var isOpen = false
    /// Keeps the menu in the tree until the closing spring finishes. `shift` jumps to 0 the moment a tap closes it,
    /// so gating on `shift` alone pulled the menu out while the page was still sliding back over it.
    @State private var mounted = false

    @State private var screenWidth: CGFloat = 402
    /// The screen's own corner radius: the page keeps it all the way, as if the screen itself slid aside.
    @State private var corner: CGFloat = 0
    private var width: CGFloat { min(screenWidth * 0.82, 340) }

    var body: some View {
        let progress = min(1, shift / width)
        // Square at rest, or a screenshot would show grey corners. The change is never animated: it happens while the
        // page still covers the screen, whose own corners hide it.
        let rounding = mounted || shift > 0 ? corner : 0
        let page = RoundedRectangle(cornerRadius: rounding, style: .continuous)
        ZStack(alignment: .topLeading) {
            Ink.backdrop.ignoresSafeArea()
            if mounted || shift > 0.5 {
                MenuPanel(close: { settle(false) }, open: { page in openPage(page); settle(false) })
                    .frame(width: width)
                    .eventSky()
                    // Parallax: the menu drifts in a little behind the page, and fades in with it.
                    .offset(x: (shift - width) * 0.3)
                    .opacity(progress)
                    // A UIKit pan, as on the page: the menu scrolls, and its scroll view swallowed a SwiftUI drag.
                    .gesture(MenuPan(enabled: shift > 0.5, opens: false, changed: follow, ended: { release($0, fling: $1 * Animation.flick, velocity: $1) }))
            }
            content
                .environment(\.menu, control)
                .overlay {
                    // While the menu shows, the page is one big "close" target that also drags back. Always in the tree and
                    // inside the page's mask: inserted mid-animation with a mask of its own, it covered only part of the page.
                    Ink.paper.opacity(0.45 * progress)
                        .ignoresSafeArea()
                        .contentShape(.rect)
                        .onTapGesture { settle(false) }
                        .gesture(drag)
                        .allowsHitTesting(shift > 0.5)
                        .accessibilityElement()
                        .accessibilityLabel("Close menu")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { settle(false) }
                        .accessibilityHidden(shift <= 0.5)
                }
                .mask { page.animation(nil, value: rounding).ignoresSafeArea() }
                .overlay {
                    page.strokeBorder(Ink.separator, lineWidth: 1).animation(nil, value: rounding).opacity(progress)
                        .ignoresSafeArea().allowsHitTesting(false)
                }
                .overlay(alignment: .leading) {
                    // A thin strip on the left edge opens the menu with a swipe. It starts below the header,
                    // clear of the menu button, and stays while dragging: removing it mid-drag would cancel the gesture.
                    if (shift < 0.5 || dragStart != nil) && edge && !anywhere {
                        Color.clear.frame(width: 20).padding(.top, 110).contentShape(.rect).gesture(drag)
                    }
                }
                .gesture(MenuPan(enabled: edge && anywhere && shift < 0.5, opens: true, changed: follow, ended: { release($0, fling: $1 * Animation.flick, velocity: $1) }))
                // The page's soft edge shadow follows its rounded corners, like Threads: a few concentric outlines that fade
                // outward. (A blurred shadow of the whole page costs a frame now and then; this is a handful of strokes.)
                .background { PageShadow(corner: corner, strength: progress) }
                .offset(x: shift)
                .ignoresSafeArea(.keyboard)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
        .background { ScreenCorner(radius: $corner).ignoresSafeArea() }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: isOpen)
        .onAppear {
            control.open = { settle(true) }
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "openMenu") { Task { try? await Task.sleep(for: .milliseconds(300)); settle(true) } }
            #endif
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .onChanged { follow($0.translation.width) }
            .onEnded { release($0.translation.width, fling: $0.predictedEndTranslation.width - $0.translation.width, velocity: $0.velocity.width) }
    }

    private func follow(_ dx: CGFloat) {
        if dragStart == nil { dragStart = shift; hideKeyboard() }
        // Follows the finger 1:1, with a little resistance past fully open.
        let raw = (dragStart ?? 0) + dx
        shift = raw > width ? width + (raw - width) * 0.15 : max(0, raw)
    }

    private func release(_ dx: CGFloat, fling: CGFloat, velocity: CGFloat) {
        dragStart = nil
        settle(fling > 120 ? true : fling < -120 ? false : shift > width / 2, velocity: velocity)
    }

    private func settle(_ open: Bool, velocity: CGFloat = 0) {
        // It covered the bottom of the menu.
        if open { hideKeyboard(); OpenRow.shared.id = nil } // and a swiped row is put back
        isOpen = open
        mounted = true
        let target = open ? width : 0
        let distance = target - shift
        // `.removed`: the default calls it done while the page is still a few points out, and its corners went square there.
        withAnimation(.letGo(velocity: velocity, over: distance), completionCriteria: .removed) { shift = target } completion: {
            if !isOpen { mounted = false }
        }
    }
}

/// Reads the screen's corner radius: a view that fills the window and is concentric with it takes the same one.
private struct ScreenCorner: UIViewRepresentable {
    @Binding var radius: CGFloat
    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.cornerConfiguration = .corners(radius: .containerConcentric())
        view.isUserInteractionEnabled = false
        return view
    }
    func updateUIView(_ view: Probe, context: Context) { view.found = { if radius != $0 { radius = $0 } } }

    final class Probe: UIView {
        var found: (CGFloat) -> Void = { _ in }
        override func layoutSubviews() {
            super.layoutSubviews()
            // After this layout pass: changing state inside it isn't allowed.
            Task { [weak self] in
                guard let self, window != nil else { return }
                found(effectiveRadius(corner: .topLeft))
            }
        }
    }
}

@MainActor func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

/// A swipe anywhere on a page (rightward, to open the menu) or on the menu (leftward, to close it). UIKit, not a SwiftUI
/// drag: a UIKit pan can refuse to start unless the finger moves that way, so vertical scrolling, taps and horizontal
/// lists keep working as before.
private struct MenuPan: UIGestureRecognizerRepresentable {
    let enabled: Bool
    let opens: Bool
    let changed: (CGFloat) -> Void
    let ended: (_ dx: CGFloat, _ velocity: CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }
    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.enabled = enabled
        context.coordinator.opens = opens
    }
    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let dx = pan.translation(in: pan.view).x
        switch pan.state {
        case .changed: changed(dx)
        case .ended, .cancelled, .failed: ended(dx, pan.velocity(in: pan.view).x)
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var enabled = true, opens = true
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard enabled, let pan = g as? UIPanGestureRecognizer, let view = pan.view else { return false }
            let v = pan.velocity(in: view)
            // On the menu either way counts: a rightward drag only stretches it, but left unclaimed it tapped the row under it.
            guard (opens ? v.x : abs(v.x)) > abs(v.y) else { return false }
            guard opens else { return true }
            // A horizontal list scrolled away from its start scrolls back first, as in X.
            var hit = view.hitTest(pan.location(in: view), with: nil)
            while let h = hit, h !== view {
                // On a pushed page the swipe goes back instead. Asked of UIKit: not every push is in the tab's path.
                if let nav = h.next as? UINavigationController, nav.viewControllers.count > 1 { return false }
                if let s = h as? UIScrollView, s.contentSize.width > s.bounds.width + 1,
                   s.contentOffset.x > -s.adjustedContentInset.left + 1 { return false }
                hit = h.superview
            }
            return true
        }
    }
}

/// The iPad sidebar: Baobao, today's streak as in the phone's menu, the tabs and the menu's pages.
private struct Sidebar: View {
    enum Item: Hashable { case tab(AppTab), page(MenuPage) }
    @Binding var selection: Item?
    let due: Int

    var body: some View {
        List(selection: $selection) {
            TodayCard()
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 12, trailing: 0)).listRowBackground(Color.clear).listRowSeparator(.hidden)
                .selectionDisabled()
            Group {
            Section {
                ForEach(AppTab.allCases, id: \.self) { t in
                    row(t.title) { Image(uiImage: DockIcon.image(t, active: selection == .tab(t))) }
                        .badge(t == .review ? due : 0)
                        .tag(Item.tab(t))
                }
            }
            Section {
                row("Practice") { IconView(icon: .practice, size: 28) }.tag(Item.page(.practice))
                row("Radicals") { IconView(icon: .radicals, size: 28) }.tag(Item.page(.radicals))
                row("Pronunciation") { IconView(icon: .speaker, size: 28) }.tag(Item.page(.pronunciation))
                row("Saved") { IconView(icon: .bookmark, size: 28) }.tag(Item.page(.saved))
                row("Stats") { IconView(icon: .chart, size: 28) }.tag(Item.page(.stats))
                row("Achievements") { IconView(icon: .trophy, size: 28) }.tag(Item.page(.achievements))
                row("Settings") { IconView(icon: .gear, size: 28) }.tag(Item.page(.settings))
            } header: {
                HStack {
                    Text("Library").font(.ui(.subheadline, .heavy)).foregroundStyle(Ink.tertiary)
                    Spacer(minLength: 0)
                }
            }
            }
            // The app's ink, as in the phone menu: the sidebar's own was black, and grey only on the chosen row.
            .foregroundStyle(Ink.label)
        }
        .listStyle(.sidebar)
        // Every row in sight on an 11-inch iPad held sideways.
        .environment(\.defaultMinListRowHeight, 44)
        .contentMargins(.top, 0, for: .scrollContent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // In the bar, beside the system's button that hides the sidebar: below it, the bar stood empty.
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: 10) {
                    LiveMascot(size: 40)
                    MascotName(size: 22).fixedSize()
                }
                .padding(.leading, 8)
                .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 340)
        .tint(Ink.label)
    }

    // HStack instead of Label: `.listStyle(.sidebar)` overrides `.font(...)` on bare Label/Text rows with SF Pro.
    private func row<I: View>(_ title: String, @ViewBuilder icon: () -> I) -> some View {
        HStack(spacing: 12) {
            icon().frame(width: 32)
            Text(title).font(.ui(.headline, .heavy))
        }
    }
}

/// The picked mascot's name, beside it at the head of the menu.
private struct MascotName: View {
    let size: CGFloat
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao

    var body: some View { Text(mascot.name).font(.display(size, .black)).id(mascot) }
}

/// The phone menu behind the page (the web MobileMenu): the mascot, today's streak and the pages outside the tabs.
private struct MenuPanel: View {
    let close: () -> Void
    let open: (MenuPage) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    LiveMascot(mood: .happy, size: 60, waves: true)
                    MascotName(size: 28)
                }
                .padding(.horizontal, 4)
                TodayCard().padding(.top, 16)
                LearnedCard().padding(.top, 16)
                VStack(spacing: 0) {
                    row("Practice", "Games with your words", .practice, .practice)
                    Divider().overlay(Ink.separator).padding(.leading, 64).padding(.trailing, 2)
                    row("Radicals", "Parts of characters", .radicals, .radicals)
                    Divider().overlay(Ink.separator).padding(.leading, 64).padding(.trailing, 2)
                    row("Pronunciation", "Tones and pinyin", .speaker, .pronunciation)
                    Divider().overlay(Ink.separator).padding(.leading, 64).padding(.trailing, 2)
                    row("Saved", "Words you saved", .bookmark, .saved)
                    Divider().overlay(Ink.separator).padding(.leading, 64).padding(.trailing, 2)
                    row("Stats", "Study time and progress", .chart, .stats)
                    Divider().overlay(Ink.separator).padding(.leading, 64).padding(.trailing, 2)
                    row("Achievements", "Badges you have earned", .trophy, .achievements)
                    Divider().overlay(Ink.separator).padding(.leading, 64).padding(.trailing, 2)
                    row("Settings", "Goal, reviews, speech", .gear, .settings)
                }
                .glassCard()
                .padding(.top, 16)
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Menu")
        .accessibilityAction(.escape, close)
    }

    private func row(_ title: String, _ sub: String, _ icon: Icon, _ page: MenuPage) -> some View {
        Button { open(page) } label: {
            HStack(spacing: 14) {
                IconView(icon: icon, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.ui(.headline, .heavy))
                    Text(sub).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
    }
}

/// Words learned in the chosen course, out of all its words.
private struct LearnedCard: View {
    var body: some View {
        let learned = CardStore.shared.cards.filter { $0.wordId.hasPrefix(Catalog.prefix) }.count
        let total = Catalog.books.reduce(0) { $0 + $1.lessons.reduce(0) { $0 + $1.words.count } }
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                MovingIcon(.words, size: 26)
                Text("Words learned").font(.display(17, .heavy, relativeTo: .headline))
            }
            Text("\(Text("\(learned)").font(.display(28, .bold)).monospacedDigit())\(Text(" / \(total) words").font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary))")
            ProgressBar(value: Double(learned) / Double(max(total, 1)), fill: AnyShapeStyle(Color(hex: Palette.sky))).padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .accessibilityElement(children: .combine)
    }
}
