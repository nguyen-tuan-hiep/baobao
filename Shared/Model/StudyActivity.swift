import ActivityKit
import AppIntents
import Foundation
import WidgetKit

/// The Live Activity Baobao shows on the Lock Screen and in the Dynamic Island: a streak about to break. Shared by the
/// app (which starts it) and the widget extension (which draws it).
struct StudyActivity: ActivityAttributes {
    /// `review` is no longer started: kept so that one an older version left can be found and ended.
    enum Kind: String, Codable, Hashable { case review, streak }

    struct ContentState: Codable, Hashable {
        var minutes = 0, goal = 15
        var streak = 0
    }

    let kind: Kind
    /// The study day ("2026-11-26") it watches, ending at 4 a.m. after it.
    var title = ""
}

/// The Review widget's Sync button. A LiveActivityIntent runs in the app's process (launching it in the background if
/// needed), where `LiveActions.sync` does the work; the widget extension only needs the type to draw the button.
struct LiveAction: LiveActivityIntent {
    static let title: LocalizedStringResource = "Sync answers"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        if let sync = await LiveActions.sync { await sync() }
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
    static var sync: (() async -> Void)?
}

