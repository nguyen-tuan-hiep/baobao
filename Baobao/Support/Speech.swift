import AVFoundation
import UIKit

/// The app's audio session. Normally ambient, so interface sounds mix with the learner's music, follow the volume
/// buttons and stay quiet with the silent switch. Chinese being read is playback instead: it plays even with the silent
/// switch on, like a dictionary app, and lowers other audio meanwhile.
enum AudioSession {
    /// Where speech starts and stops: switching the session and interrupting a word hold up whichever thread asks,
    /// which on the main one delayed the tap that asked for it.
    static let queue = DispatchQueue(label: "baobao.speech", qos: .userInitiated)

    static func ambient() {
        let s = AVAudioSession.sharedInstance()
        guard s.category != .ambient else { return }
        // Hands the volume back to the learner's music.
        try? s.setActive(false, options: .notifyOthersOnDeactivation)
        try? s.setCategory(.ambient)
    }

    static func speech() {
        let s = AVAudioSession.sharedInstance()
        if s.category != .playback { try? s.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers]) }
        try? s.setActive(true)
    }
}

/// Speaks Chinese with the system zh-CN voice, at the rate set in Settings.
@MainActor final class Speech: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speech()
    /// Used on `AudioSession.queue` only, once set up.
    private nonisolated(unsafe) let synth = AVSpeechSynthesizer()
    private var starting: DispatchWorkItem?

    private override init() {
        super.init()
        synth.delegate = self
    }

    /// What is being read in turn, and who wants to know which one is heard (nil once all are).
    private var queue: [AVSpeechUtterance] = []
    private var heard: ((Int?) -> Void)?

    func say(_ text: String) { say([text]) }

    /// Reads several texts with a short pause between, telling `heard` the index of each as it starts and nil at the end.
    func say(_ texts: [String], heard: ((Int?) -> Void)? = nil) {
        let rate = UserDefaults.standard.object(forKey: Settings.speechRate) as? Double ?? Settings.defaultRate
        queue = texts.enumerated().map { i, text in
            let u = AVSpeechUtterance(string: text)
            u.rate = Float(rate)
            if i > 0 { u.preUtteranceDelay = 0.25 }
            return u
        }
        self.heard = heard
        let (synth, texts) = (synth, queue)
        run {
            synth.stopSpeaking(at: .immediate)
            AudioSession.speech()
            let voice = AVSpeechSynthesisVoice(language: "zh-CN")
            for u in texts { u.voice = voice; synth.speak(u) }
        }
    }

    /// Only the latest request matters: one still waiting is dropped.
    private func run(_ work: @escaping () -> Void) {
        starting?.cancel()
        let item = DispatchWorkItem(block: work)
        starting = item
        AudioSession.queue.async(execute: item)
    }

    func stop() {
        heard = nil
        queue = []
        run { [synth] in synth.stopSpeaking(at: .immediate) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            if let i = self.queue.firstIndex(where: { ObjectIdentifier($0) == id }) { self.heard?(i) }
        }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { done(utterance) }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { done(utterance) }

    /// Back to ambient once nothing is being read (a cancel also fires when the next word starts).
    private nonisolated func done(_ utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            // Between two texts read in turn nothing is being said either: only the last one ends it.
            guard self.queue.last.map({ ObjectIdentifier($0) == id }) ?? true else { return }
            self.heard?(nil)
            AudioSession.queue.async { [synth = self.synth] in if !synth.isSpeaking { AudioSession.ambient() } }
        }
    }
}

enum Settings {
    static let dailyGoal = "dailyMinutes" // the web app's name, so sync carries it
    static let speechRate = "speechRate"
    static let theme = "theme"
    static let showPinyin = "showPinyin"
    static let reminders = "reviewReminders"
    /// Time of the daily reminder in minutes after midnight, or -1 to remind as words come due.
    static let reminderTime = "reminderTime"
    static let soundEffects = "soundEffects"
    /// What the review card shows first: "hanzi", or "meaning" to recall the word from what it means.
    static let cardFront = "cardFront"
    /// A box on the card's front to type pinyin before turning it; the back shows it with a tick or a cross.
    static let typePinyin = "typePinyin"
    static let defaultRate = 0.42
    // Spaced repetition: the web app's names and defaults, so sync and backups carry them as-is.
    static let retention = "desiredRetention"
    static let maxInterval = "maximumInterval"
    static let learnAhead = "learnAheadMinutes"
    static let newPerDay = "newCardsPerDay"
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

/// Short interface sounds, made by tools/make-sounds.py. Played as media in the ambient session (see AudioSession):
/// they follow the volume buttons, mix with the learner's music instead of stopping it, and stay quiet with the silent
/// switch. Off when the learner turns Sound effects off in Settings.
@MainActor enum Sfx {
    enum Sound: String, CaseIterable { case learned, again, hard, good, easy, caughtup, lesson, goal }

    private static var players: [Sound: AVAudioPlayer] = [:]

    /// Sets up the session and loads every sound ahead, so the first one plays without delay. Off the main thread:
    /// it took some 150 ms there, in the middle of the opening.
    static func prepare() async {
        let loaded = await Task.detached(priority: .userInitiated) {
            let s = AVAudioSession.sharedInstance()
            // Still as the system gives it: a word may already be playing.
            if s.category == .soloAmbient { try? s.setCategory(.ambient) }
            return Sound.allCases.compactMap { sound in load(sound).map { (sound, $0) } }
        }.value
        for (sound, player) in loaded where players[sound] == nil { players[sound] = player }
    }

    private nonisolated static func load(_ sound: Sound) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        return player
    }

    private static func player(_ sound: Sound) -> AVAudioPlayer? {
        if let player = players[sound] { return player }
        players[sound] = load(sound)
        return players[sound]
    }

    static func play(_ sound: Sound) {
        guard UserDefaults.standard.object(forKey: Settings.soundEffects) as? Bool ?? true else { return }
        // Launched in the background for a Lock Screen answer, nothing is set up yet: this one sound, mixed as usual.
        if AVAudioSession.sharedInstance().category == .soloAmbient { AudioSession.ambient() }
        guard let player = player(sound) else { return }
        player.currentTime = 0
        player.play()
    }

    static func learned() { play(.learned) }
    static func answer(_ r: Rating) { play([.again, .hard, .good, .easy][r.rawValue - 1]) }
}

/// Haptics SwiftUI's sensoryFeedback can't time exactly. Not tied to the Sound effects setting.
@MainActor enum Haptics {
    private static let impact = UIImpactFeedbackGenerator(style: .medium)
    private static let pick = UISelectionFeedbackGenerator()
    private static let verdict = UINotificationFeedbackGenerator()

    static func picked() { pick.selectionChanged(); pick.prepare() }
    static func answered(_ right: Bool) { verdict.notificationOccurred(right ? .success : .error); verdict.prepare() }

    /// A word marked learned: the same medium knock as holding a card for its menu, fired with the chime.
    static func learned() {
        impact.impactOccurred()
        impact.prepare()
    }
}
