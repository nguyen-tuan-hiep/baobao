import AVFoundation
import CoreHaptics
import UIKit

/// The app's audio session. Normally ambient, so interface sounds mix with the learner's music, follow the volume
/// buttons and stay quiet with the silent switch. Chinese being read is playback instead: it plays even with the silent
/// switch on, like a dictionary app, and lowers other audio meanwhile.
@MainActor enum AudioSession {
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
    private let synth = AVSpeechSynthesizer()

    private override init() {
        super.init()
        synth.delegate = self
    }

    func say(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        AudioSession.speech()
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        let rate = UserDefaults.standard.object(forKey: Settings.speechRate) as? Double ?? Settings.defaultRate
        u.rate = Float(rate)
        synth.speak(u)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { done() }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { done() }

    /// Back to ambient once nothing is being read (a cancel also fires when the next word starts).
    private nonisolated func done() {
        Task { @MainActor in
            if !self.synth.isSpeaking { AudioSession.ambient() }
        }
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

/// Short interface sounds, made by tools/make-sounds.py. Played as media in the ambient session (see AudioSession):
/// they follow the volume buttons, mix with the learner's music instead of stopping it, and stay quiet with the silent
/// switch. Off when the learner turns Sound effects off in Settings.
@MainActor enum Sfx {
    enum Sound: String, CaseIterable { case learned, again, hard, good, easy, caughtup, lesson, goal }

    private static var players: [Sound: AVAudioPlayer] = [:]

    /// Loads every sound ahead, so the first one plays without delay.
    static func prepare() {
        for sound in Sound.allCases where players[sound] == nil {
            guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[sound] = player
        }
    }

    static func play(_ sound: Sound) {
        guard UserDefaults.standard.object(forKey: Settings.soundEffects) as? Bool ?? true else { return }
        prepare()
        guard let player = players[sound] else { return }
        player.currentTime = 0
        player.play()
    }

    static func learned() { play(.learned) }
    static func answer(_ r: Rating) { play([.again, .hard, .good, .easy][r.rawValue - 1]) }
}

/// Haptics stronger than SwiftUI's sensoryFeedback offers. Not tied to the Sound effects setting.
@MainActor enum Haptics {
    private static var engine: CHHapticEngine?

    /// A word marked learned: two full-strength knocks over a short rumble, like a stamp.
    static func learned() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            if engine == nil {
                let e = try CHHapticEngine()
                e.isAutoShutdownEnabled = true
                e.resetHandler = { Task { @MainActor in engine = nil } }
                engine = e
            }
            func knock(_ t: TimeInterval, _ i: Float) -> CHHapticEvent {
                CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: i), .init(parameterID: .hapticSharpness, value: 0.7)], relativeTime: t)
            }
            let rumble = CHHapticEvent(eventType: .hapticContinuous, parameters: [.init(parameterID: .hapticIntensity, value: 1), .init(parameterID: .hapticSharpness, value: 0.2)], relativeTime: 0, duration: 0.18)
            let fade = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [.init(relativeTime: 0, value: 1), .init(relativeTime: 0.18, value: 0)], relativeTime: 0)
            let pattern = try CHHapticPattern(events: [knock(0, 1), rumble, knock(0.1, 0.9)], parameterCurves: [fade])
            try engine?.start()
            try engine?.makePlayer(with: pattern).start(atTime: CHHapticTimeImmediate)
        } catch {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1)
        }
    }
}
