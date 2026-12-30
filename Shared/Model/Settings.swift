import Foundation

enum Settings {
    static let dailyGoal = "dailyMinutes" // the web app's name, so sync carries it
    static let speechRate = "speechRate"
    static let theme = "theme"
    static let showPinyin = "showPinyin"
    static let showMeaning = "showMeaning"
    static let reminders = "reviewReminders"
    /// Time of the daily reminder in minutes after midnight, or -1 to remind as words come due.
    static let reminderTime = "reminderTime"
    static let soundEffects = "soundEffects"
    /// The picked `Mascot`: "baobao", "huhu"…
    static let mascot = "mascot"
    /// The seasonal event, a `SeasonEvent`: "none", "christmas"…
    static let event = "event"
    /// What the review card shows first: "hanzi", or "meaning" to recall the word from what it means.
    static let cardFront = "cardFront"
    /// A box on the card's front to type pinyin before turning it; the back shows it with a tick or a cross.
    static let typePinyin = "typePinyin"
    /// A pad on the card's front to write the word by hand (Apple Pencil or finger); the back shows it beside the answer, unchecked.
    static let writeHanzi = "writeHanzi"
    static let defaultRate = 0.42
    // Spaced repetition: the web app's names and defaults, so sync and backups carry them as-is.
    static let retention = "desiredRetention"
    static let maxInterval = "maximumInterval"
    static let learnAhead = "learnAheadMinutes"
    static let newPerDay = "newCardsPerDay"
    /// FSRS's 21 weights once fitted to the learner (see Optimizer); unset for the defaults.
    static let weights = "fsrsWeights"
    static let defaultRetention = 0.9
    static let defaultMaxInterval = 3650
    static let defaultLearnAhead = 20
    static let defaultNewPerDay = 20
    /// The settings sync carries, with the range each may take.
    static let synced: [(key: String, range: ClosedRange<Double>)] =
        [(retention, 0.7...0.99), (newPerDay, 0...999), (maxInterval, 1...36500), (learnAhead, 0...1440), (dailyGoal, 1...600)]

    /// Moves values saved under the old names (before they matched the web app's), once.
    static func migrate(_ d: UserDefaults = .standard) {
        for (old, new) in [("fsrsRetention", retention), ("fsrsMaxInterval", maxInterval), ("fsrsLearnAhead", learnAhead), ("dailyGoal", dailyGoal)] {
            guard let v = d.object(forKey: old) else { continue }
            if d.object(forKey: new) == nil { d.set(v, forKey: new) }
            d.removeObject(forKey: old)
        }
    }
}
