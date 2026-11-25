import ActivityKit
import AppIntents
import Foundation

/// The Live Activities Baobao shows on the Lock Screen and in the Dynamic Island: a review session in progress,
/// a streak about to break, and a lesson being read aloud. Shared by the app (which starts and updates them) and
/// the widget extension (which draws them).
struct StudyActivity: ActivityAttributes {
    enum Kind: String, Codable, Hashable { case review, streak, listen }

    struct ContentState: Codable, Hashable {
        /// The card being asked (review) or the word being read (listen).
        var hanzi = "", pinyin = "", meaning = ""
        /// Review: cards still due, 0 once the session is done. Listen: the word's place in the lesson, from 1.
        var left = 0
        /// Review: cards answered since the activity started. Listen: words in the lesson.
        var done = 0
        /// Review: the answer is shown, so the rating buttons are.
        var flipped = false
        var minutes = 0, goal = 15
        var streak = 0
        /// Listen: reading, not paused.
        var playing = false
    }

    let kind: Kind
    /// Listen: the lesson's title. Streak: the study day ("2026-11-26") it watches, ending at 4 a.m. after it.
    var title = ""
}

/// The buttons on a Live Activity. A LiveActivityIntent runs in the app's process (launching it in the background if
/// needed), where `LiveActions.handle` does the work; the widget extension only needs the type to draw the button.
struct LiveAction: LiveActivityIntent {
    static let title: LocalizedStringResource = "Study action"
    static let isDiscoverable = false

    /// flip, again, hard, good, easy (review); pause, play, next, stop (listen).
    @Parameter(title: "Action") var action: String

    init() {}
    init(_ action: String) { self.action = action }

    func perform() async throws -> some IntentResult {
        if let handle = await LiveActions.handle { await handle(action) }
        return .result()
    }
}

@MainActor enum LiveActions {
    /// Set by the app at launch; nil in the widget extension.
    static var handle: ((String) async -> Void)?
}

