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
@Observable @MainActor final class Speech: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speech()
    /// Used on `AudioSession.queue` only, once set up.
    private nonisolated(unsafe) let synth = AVSpeechSynthesizer()
    @ObservationIgnored private var starting: DispatchWorkItem?

    private override init() {
        super.init()
        synth.delegate = self
    }

    /// The text being read, so its speaker can turn into a stop button; nil when quiet.
    private(set) var playing: String?

    /// What is being read in turn, and who wants to know which one is heard (nil once all are).
    @ObservationIgnored private var queue: [AVSpeechUtterance] = []
    @ObservationIgnored private var heard: ((Int?) -> Void)?

    func say(_ text: String) { say([text]) }

    /// Course words the system voice gets wrong, and what it reads in their place: characters of the same sound it can't
    /// mistake. On its own 教 came out jiào and 弹 dàn, and 女儿 had a hard break in the middle.
    /// shortcut: 得 (děi) is still read de: no other character has that sound.
    private static let respelled = ["女儿": "女而", "首都": "首督", "教": "交", "为": "位", "弹": "谈", "待": "呆", "呀": "鸭"]

    /// The best zh-CN voice on the device: one downloaded in iOS Settings sounds far better than the one it comes with.
    private nonisolated static func voice() -> AVSpeechSynthesisVoice? {
        let usual = AVSpeechSynthesisVoice(language: "zh-CN")
        let best = AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "zh-CN" }.max { $0.quality.rawValue < $1.quality.rawValue }
        return (best?.quality.rawValue ?? 0) > (usual?.quality.rawValue ?? 0) ? best : usual
    }

    /// Reads several texts with a short pause between, telling `heard` the index of each as it starts and nil at the end.
    func say(_ texts: [String], heard: ((Int?) -> Void)? = nil) {
        let rate = UserDefaults.standard.object(forKey: Settings.speechRate) as? Double ?? Settings.defaultRate
        queue = texts.enumerated().map { i, text in
            let u = AVSpeechUtterance(string: Self.respelled[text] ?? text)
            u.rate = Float(rate)
            if i > 0 { u.preUtteranceDelay = 0.25 }
            return u
        }
        self.heard = heard
        playing = texts.joined()
        let (synth, texts) = (synth, queue)
        run {
            synth.stopSpeaking(at: .immediate)
            AudioSession.speech()
            let voice = Self.voice()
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
        playing = nil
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
            self.playing = nil
            AudioSession.queue.async { if !self.synth.isSpeaking { AudioSession.ambient() } }
        }
    }
}

/// Short interface sounds, synthesised soft bells. Played as media in the ambient session (see AudioSession):
/// they follow the volume buttons, mix with the learner's music instead of stopping it, and stay quiet with the silent
/// switch. Off when the learner turns Sound effects off in Settings.
@MainActor enum Sfx {
    /// A sound is named as its file is; an event's, for a tap on its scene, as the event is.
    struct Sound: Hashable {
        let rawValue: String
        static let learned = Sound(rawValue: "learned"), again = Sound(rawValue: "again"), hard = Sound(rawValue: "hard"), good = Sound(rawValue: "good"), easy = Sound(rawValue: "easy")
        static let caughtup = Sound(rawValue: "caughtup"), lesson = Sound(rawValue: "lesson"), goal = Sound(rawValue: "goal")
        static let all = [learned, again, hard, good, easy, caughtup, lesson, goal] + SeasonEvent.allCases.map { Sound(rawValue: $0.rawValue) }
    }

    private static var players: [Sound: AVAudioPlayer] = [:]

    /// Sets up the session and loads every sound ahead, so the first one plays without delay. Off the main thread:
    /// it took some 150 ms there, in the middle of the opening.
    static func prepare() async {
        let loaded = await Task.detached(priority: .userInitiated) {
            let s = AVAudioSession.sharedInstance()
            // Still as the system gives it: a word may already be playing.
            if s.category == .soloAmbient { try? s.setCategory(.ambient) }
            return Sound.all.compactMap { sound in load(sound).map { (sound, $0) } }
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
        // Before `prepare` has set the session up: mixed as usual.
        if AVAudioSession.sharedInstance().category == .soloAmbient { AudioSession.ambient() }
        guard let player = player(sound) else { return }
        // Off the main thread: starting the audio queue took ~8 ms there, as the next card was sliding in.
        nonisolated(unsafe) let p = player
        playing.async { p.currentTime = 0; p.play() }
    }
    private static let playing = DispatchQueue(label: "sfx", qos: .userInteractive)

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
