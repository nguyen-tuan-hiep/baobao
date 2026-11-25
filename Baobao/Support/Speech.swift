import AVFoundation

/// Speaks Chinese with the system zh-CN voice, at the rate set in Settings.
@MainActor final class Speech {
    static let shared = Speech()
    private let synth = AVSpeechSynthesizer()

    private init() {
        // Play even with the silent switch on, like a dictionary app, and lower other audio meanwhile.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
    }

    func say(_ text: String) {
        Listener.shared.stop()
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        let rate = UserDefaults.standard.object(forKey: Settings.speechRate) as? Double ?? Settings.defaultRate
        u.rate = Float(rate)
        synth.speak(u)
    }
}

enum Settings {
    static let version = "hskVersion"
    static let dailyGoal = "dailyGoal"
    static let speechRate = "speechRate"
    static let theme = "theme"
    static let showPinyin = "showPinyin"
    static let reminders = "reviewReminders"
    /// Time of the daily reminder in minutes after midnight, or -1 to remind as words come due.
    static let reminderTime = "reminderTime"
    static let soundEffects = "soundEffects"
    static let defaultRate = 0.42
    // Spaced repetition, with the web app's defaults.
    static let retention = "fsrsRetention"
    static let maxInterval = "fsrsMaxInterval"
    static let learnAhead = "fsrsLearnAhead"
    static let defaultRetention = 0.9
    static let defaultMaxInterval = 3650
    static let defaultLearnAhead = 20
}

/// Short interface sounds, made by tools/make-sounds.py. System sounds rather than an audio player: they mix with the
/// learner's music instead of stopping it, stay quiet with the silent switch, and start without delay.
/// Off when the learner turns Sound effects off in Settings.
@MainActor enum Sfx {
    enum Sound: String { case learned, again, hard, good, easy, caughtup, lesson, goal }

    private static var ids: [Sound: SystemSoundID] = [:]

    static func play(_ sound: Sound) {
        guard UserDefaults.standard.object(forKey: Settings.soundEffects) as? Bool ?? true else { return }
        if ids[sound] == nil, let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav") {
            var id: SystemSoundID = 0
            if AudioServicesCreateSystemSoundID(url as CFURL, &id) == noErr { ids[sound] = id }
        }
        if let id = ids[sound] { AudioServicesPlaySystemSound(id) }
    }

    static func learned() { play(.learned) }
    static func answer(_ r: Rating) { play([.again, .hard, .good, .easy][r.rawValue - 1]) }
}
