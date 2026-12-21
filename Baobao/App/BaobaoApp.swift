import SwiftUI
import SwiftData

@main
struct BaobaoApp: App {
    /// One container for the scene and for the Live Activity buttons, which run in this process without a window.
    static let container: ModelContainer = {
        adoptPreGroupStore()
        return try! ModelContainer(for: Card.self, ReviewLog.self, ReviewArchive.self, OldAnswers.self, StudyDay.self, RemoteDay.self, Forgotten.self, SavedWord.self, WordList.self, Earned.self)
    }()

    init() {
        Settings.migrate()
        Fonts.register()
        UINavigationBar.appearance().titleTextAttributes = [.font: Fonts.uiKit(18, .heavy), .foregroundColor: UIColor(Ink.label)]
        // The drawn arrow on the system's own Back button, so its swipe stays.
        let arrow = ImageRenderer(content: IconView(icon: .back, size: 24))
        arrow.scale = 3
        let back = arrow.uiImage?.withRenderingMode(.alwaysOriginal)
        UINavigationBar.appearance().backIndicatorImage = back
        UINavigationBar.appearance().backIndicatorTransitionMaskImage = back
        // Pulling to refresh shows Baobao instead (see SyncRefresh).
        UIRefreshControl.appearance().tintColor = .clear
        // Sound is set up when the window appears (RootView), not here: a widget or Lock Screen button launches the app
        // in the background, and every millisecond here is spent before its answer shows.
        LiveActions.handle = LiveStudy.handle
        Progress.restoreDueHours(in: Self.container.mainContext)
        Progress.fillReviewStates(in: Self.container.mainContext)
        Progress.dropOldCourse(in: Self.container.mainContext)
    }

    #if DEBUG
    /// Run when the window appears (RootView), not on background launches for a widget button.
    static func selfChecks() {
        FSRS.selfCheck()
        Reminders.selfCheck()
        QueueMemo.selfCheck()
        WidgetSnapshot.selfCheck()
        Question.selfCheck()
        Syllable.selfCheck()
        SearchView.selfCheck()
        CardStore.selfCheck()
        Achievements.selfCheck()
        ReviewArchive.selfCheck()
        WordMemory.selfCheck()
        Gemini.selfCheck()
        Task.detached(priority: .background) { Optimizer.selfCheck() } // seconds in a Debug build
    }
    #endif

    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(Self.container)
    }

    /// With the App Group entitlement (added for the widgets), SwiftData keeps its store in the group container
    /// instead of the app's own Application Support. Copy an older install's store there once, before SwiftData
    /// opens it, so updating doesn't start the learner from zero. The original stays where it was.
    private static func adoptPreGroupStore() {
        let fm = FileManager.default
        guard let group = fm.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.group) else { return }
        let from = URL.applicationSupportDirectory, to = group.appending(path: "Library/Application Support")
        guard fm.fileExists(atPath: from.appending(path: "default.store").path),
              !fm.fileExists(atPath: to.appending(path: "default.store").path) else { return }
        try? fm.createDirectory(at: to, withIntermediateDirectories: true)
        // The -wal file can hold the latest writes, so it travels with the store.
        for name in ["default.store", "default.store-wal", "default.store-shm"] where fm.fileExists(atPath: from.appending(path: name).path) {
            try? fm.copyItem(at: from.appending(path: name), to: to.appending(path: name))
        }
    }
}
