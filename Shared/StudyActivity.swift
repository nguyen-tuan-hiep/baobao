import ActivityKit
import AppIntents
import Foundation
import WidgetKit

/// The Live Activities Baobao shows on the Lock Screen and in the Dynamic Island: a review session in progress
/// and a streak about to break. Shared by the app (which starts and updates them) and
/// the widget extension (which draws them).
struct StudyActivity: ActivityAttributes {
    enum Kind: String, Codable, Hashable { case review, streak }

    struct ContentState: Codable, Hashable {
        /// The card being asked (review).
        var hanzi = "", pinyin = "", meaning = ""
        /// Review: cards still due, 0 once the session is done.
        var left = 0
        /// Review: cards answered since the activity started.
        var done = 0
        /// Review: the answer is shown, so the rating buttons are.
        var flipped = false
        var minutes = 0, goal = 15
        var streak = 0
    }

    let kind: Kind
    /// Streak: the study day ("2026-11-26") it watches, ending at 4 a.m. after it.
    var title = ""
}

/// The buttons on a Live Activity. A LiveActivityIntent runs in the app's process (launching it in the background if
/// needed), where `LiveActions.handle` does the work; the widget extension only needs the type to draw the button.
struct LiveAction: LiveActivityIntent {
    static let title: LocalizedStringResource = "Study action"
    static let isDiscoverable = false

    /// flip, again, hard, good, easy; sync from the Review widget.
    @Parameter(title: "Action") var action: String

    init() {}
    init(_ action: String) { self.action = action }

    func perform() async throws -> some IntentResult {
        if let handle = await LiveActions.handle { await handle(action) }
        return .result()
    }
}

/// Turns the medium Review widget's card over. A plain AppIntent runs in the widget extension itself, so the answer
/// shows at once instead of after waking the app (as LiveAction does).
struct WidgetFlip: AppIntent {
    static let title: LocalizedStringResource = "Show answer"
    static let isDiscoverable = false

    @Parameter(title: "Card") var id: String

    init() {}
    init(_ id: String) { self.id = id }

    func perform() async throws -> some IntentResult {
        if var snap = WidgetSnapshot.load(), snap.card(at: .now)?.id == id { snap.flipped = id; snap.save() }
        return .result()
    }
}

/// A rating on the medium Review widget. Also a plain AppIntent: waking the app to answer left the old card up for a second
/// or more. The widget moves on by itself, and the app counts the answer, at the time it was given, when it next runs
/// or when the widget's Sync button wakes it.
struct WidgetRate: AppIntent {
    static let title: LocalizedStringResource = "Rate card"
    static let isDiscoverable = false

    @Parameter(title: "Card") var id: String
    @Parameter(title: "Rating") var rating: Int

    init() {}
    init(_ id: String, _ rating: Int) { self.id = id; self.rating = rating }

    func perform() async throws -> some IntentResult {
        let now = Date.now
        // Only the card the widget shows: a second tap before it redraws would otherwise rate the same word twice.
        guard (1...4).contains(rating), var snap = WidgetSnapshot.load(), let card = snap.card(at: now), card.id == id, snap.flipped == id else { return .result() }
        WidgetSnapshot.answers.append(.init(id: id, rating: rating, date: now))
        UserDefaults.standard.register(defaults: snap.scheduler ?? [:])
        if let w = Weights(snap.weights), w != FSRS.weights { FSRS.adopt(w) }
        snap.answer(card, rating, at: now)
        snap.save()
        // The tapped widget redraws by itself; this one shows the count too.
        WidgetCenter.shared.reloadTimelines(ofKind: "Today")
        return .result()
    }
}

@MainActor enum LiveActions {
    /// Set by the app at launch; nil in the widget extension.
    static var handle: ((String) async -> Void)?
}

