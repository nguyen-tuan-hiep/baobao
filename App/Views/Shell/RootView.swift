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
    /// The page the iPhone's menu put on a tab, and that tab; leaving the tab takes it off, as leaving a web route would.
    @State private var menuTab: AppTab?
    @State private var mainPage: MenuPage?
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
    /// The study pages on screen; with none, the study clock stands still.
    @State private var studying: Set<UUID> = []
    var body: some View {
        ZStack { Color.clear; if built { shell } }
        // On iPhone it falls inside each page instead, behind the glass of the bars (see eventSky).
        .overlay { if size == .regular && menuPage != .translate { EventSky() } }
        .environment(\.selectTab, Action { tab = $0; menuPage = nil })
        .environment(\.openLevel, Action { level = $0; paths[.lessons] = NavigationPath(); menuPage = nil; tab = .lessons })
        .environment(\.openLesson, Action { paths[.lessons] = NavigationPath([$0]); menuPage = nil; tab = .lessons })
        .environment(\.studying, Action { if $0.shown { studying.insert($0.page) } else { studying.remove($0.page) } })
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
        .task(id: phase == .active && !studying.isEmpty) { await clock() }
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
            let depth = paths[tab]?.count ?? 0, main = depth == 1 && menuTab == tab ? mainPage : nil
            MenuShell(edge: depth == 0 || main != nil, strip: main.map { $0 == .explore } ?? (tab == .review), below: main == nil ? 0 : 1) { page in
                // At once: the menu slides away from a page already in place, not from one still being pushed.
                withTransaction(\.disablesAnimations, true) { 
                    // Live Translate takes the whole screen, and goes back to the tab it was opened over.
                    paths[tab] = page == .translate ? NavigationPath([page]) : NavigationPath([MainPage(page: page)])
                }
                (menuTab, mainPage) = (page == .translate ? nil : tab, page)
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
        // The system tab bar: Liquid Glass, the lens under the finger. It slides away while scrolling down (TabBarSlide).
        return TabView(selection: $tab) {
            ForEach(AppTab.allCases, id: \.self) { t in
                // No soft scroll-edge blur under the tab bar (it frosted too much); a light paper wash instead, so the
                // glass shows what's behind it without being see-through. Raise the opacity to frost more.
                Tab(value: t, role: t == .search ? .search : nil) {
                    tabView(t)
                        .scrollEdgeEffectHidden(true, for: .bottom)
                } label: {
                    // Icon only; VoiceOver still reads the tab's name.
                    Image(uiImage: DockIcon.image(t, active: false)).accessibilityLabel(t.title)
                }
                    .badge(t == .review ? due : 0)
            }
        }
        .tabBarMinimizeBehavior(.never)
        .onChange(of: menuTab == tab && mainPage == .explore && paths[tab]?.isEmpty == false, initial: true) { TabBarSlide.shared.stays = $1 }
        .task(id: tab) {
            await TabBarIcons.apply()
            if let bar = TabBarIcons.shown() { TabBarSlide.shared.follow(bar) }
            TabBarSlide.shared.show()
            TabBarIcons.hop(tab)
        }
        .tint(Ink.label)
        .sensoryFeedback(.selection, trigger: tab)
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
        .environment(\.tab, t)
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

    /// Counts time on the study pages (see studyTime) toward today's minutes and the streak, written once a minute: every save makes
    /// SwiftData refresh every query in the app, so writing more often only redraws pages for nothing. Leaving them or the app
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
        guard phase == .active, !studying.isEmpty else { return }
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

/// Paper behind the tab bar, thicker toward the screen's edge, which comes and goes with it. Apart from the pages, which
/// would be gone through each time.
struct BarWash: View {
    var body: some View {
        let away = TabBarSlide.shared.away
        LinearGradient(colors: [0, 0.6, 0.8].map { Ink.paper.opacity($0) }, startPoint: .top, endPoint: .bottom)
            // The page stops at the tab bar's top: this hangs below it.
            .frame(height: 110).offset(y: 110).allowsHitTesting(false)
            .opacity(away ? 0 : 1).animation(.smooth(duration: 0.38), value: away)
    }
}
