import ActivityKit
import AVFoundation
import Foundation
import SwiftData

/// Starts, updates and ends Baobao's Live Activities (drawn by StudyLiveActivity in the widget extension).
/// Everything is local: no push server, so an activity only changes while the app runs (or a button wakes it).
@MainActor enum LiveStudy {
    /// When the streak banner appears on a day not yet studied.
    static let streakHour = 20

    private static var context: ModelContext { BaobaoApp.container.mainContext }
    private static var goal: Int { UserDefaults.standard.object(forKey: Settings.dailyGoal) as? Int ?? 15 }
    private static var days: [StudyDay] { (try? context.fetch(FetchDescriptor<StudyDay>())) ?? [] }

    private static func live(_ kind: StudyActivity.Kind) -> [Activity<StudyActivity>] {
        Activity<StudyActivity>.activities.filter { $0.attributes.kind == kind && ($0.activityState == .active || $0.activityState == .pending || $0.activityState == .stale) }
    }

    /// The buttons on the activities (LiveAction).
    static func handle(_ action: String) async {
        let ratings = ["again", "hard", "good", "easy"]
        if action == "flip" { flip() }
        else if let i = ratings.firstIndex(of: action), let r = Rating(rawValue: i + 1) { grade(r) }
        else { Listener.shared.handle(action) }
    }

    // MARK: Review session (ideas 1–3)

    private static func queue() -> [Card] {
        let prefix = (HSKVersion(rawValue: UserDefaults.standard.string(forKey: Settings.version) ?? "") ?? .v3).prefix
        return Progress.queue((try? context.fetch(FetchDescriptor<Card>())) ?? [], prefix: prefix)
    }

    /// Call after every answer (`answered`) and when the app comes back. The first answer starts the session's activity;
    /// later calls move it to the next card, and an empty queue ends it with a short "All caught up".
    static func review(answered: Bool) {
        let q = queue()
        let current = live(.review).first
        guard answered || current != nil else { return }
        var s = current?.content.state ?? .init()
        if answered { s.done += 1 }
        s.flipped = false
        s.left = q.count
        if let card = q.first, let entry = Catalog.wordIndex[card.wordId] {
            s.hanzi = entry.word.hanzi; s.pinyin = entry.word.pinyin; s.meaning = entry.word.meaning
        }
        s.minutes = Progress.minutes(days); s.goal = goal
        // Left mid-session, the card shown goes stale after a few hours rather than lingering all day.
        let content = ActivityContent(state: s, staleDate: .now.addingTimeInterval(4 * 3600))
        if let current {
            Task { q.isEmpty ? await current.end(content, dismissalPolicy: .after(.now.addingTimeInterval(30))) : await current.update(content) }
        } else if !q.isEmpty {
            _ = try? Activity.request(attributes: StudyActivity(kind: .review), content: content)
        }
    }

    private static func flip() {
        guard let current = live(.review).first else { return }
        var s = current.content.state
        s.flipped = true
        Task { await current.update(ActivityContent(state: s, staleDate: current.content.staleDate)) }
    }

    /// An answer given on the Lock Screen: the same as in the Review tab, for the card the activity shows.
    private static func grade(_ r: Rating) {
        guard let card = queue().first else { review(answered: false); return }
        Progress.grade(card, r, in: context)
        try? context.save()
        Sfx.answer(r)
        review(answered: true)
    }

    /// Today's minutes moved on (the app's clock, once a minute).
    static func minutesChanged() {
        if let current = live(.review).first {
            var s = current.content.state
            let minutes = Progress.minutes(days)
            if s.minutes != minutes || s.goal != goal {
                s.minutes = minutes; s.goal = goal
                Task { await current.update(ActivityContent(state: s, staleDate: current.content.staleDate)) }
            }
        }
        planStreak()
    }

    // MARK: Streak at risk (idea 4)

    /// Keeps one streak banner scheduled for the next evening that could break the streak: today at `streakHour` if
    /// today has no study yet, otherwise tomorrow. iOS 26 starts a scheduled activity by itself, so no server is needed.
    /// Studying a minute that day replaces it with the next day's.
    static func planStreak(now: Date = .now) {
        let cal = Calendar.current
        let studied = Set(days.filter { $0.seconds >= 60 }.map(\.key))
        let day = studied.contains(now.dayKey) ? cal.date(byAdding: .day, value: 1, to: now)! : now
        let streak = Streak.count(studied, today: day)
        let current = live(.streak)
        for a in current where a.attributes.title != day.dayKey || streak == 0 {
            Task { await a.end(nil, dismissalPolicy: .immediate) }
        }
        guard streak > 0, !current.contains(where: { $0.attributes.title == day.dayKey }) else { return }
        var s = StudyActivity.ContentState()
        s.streak = streak; s.goal = goal
        let content = ActivityContent(state: s, staleDate: day.dayEnd)
        let attributes = StudyActivity(kind: .streak, title: day.dayKey)
        let start = cal.date(bySettingHour: streakHour, minute: 0, second: 0, of: day.studyNoon)!
        if start <= now {
            _ = try? Activity.request(attributes: attributes, content: content)
        } else {
            let alert = AlertConfiguration(title: "Keep your \(streak)-day streak", body: "Study a minute before 4 a.m.", sound: .default)
            _ = try? Activity.request(attributes: attributes, content: content, style: .standard, alertConfiguration: alert, start: start)
        }
    }
}

/// Reads a lesson's words one after another (idea 5), on in the background and on the Lock Screen, with its own
/// Live Activity to pause, skip or stop.
@MainActor @Observable final class Listener: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Listener()
    private(set) var lesson: Lesson?
    private(set) var index = 0
    private(set) var playing = false
    @ObservationIgnored private let synth = AVSpeechSynthesizer()
    @ObservationIgnored private var activity: Activity<StudyActivity>?

    private override init() {
        super.init()
        synth.delegate = self
    }

    func start(_ lesson: Lesson) {
        guard !lesson.words.isEmpty else { return }
        stop()
        _ = Speech.shared // sets the playback audio session
        try? AVAudioSession.sharedInstance().setActive(true)
        self.lesson = lesson
        index = 0
        playing = true
        activity = try? Activity.request(attributes: StudyActivity(kind: .listen, title: lesson.title), content: content())
        speak()
    }

    func stop() {
        guard lesson != nil else { return }
        synth.stopSpeaking(at: .immediate)
        lesson = nil
        playing = false
        let a = activity
        activity = nil
        Task { await a?.end(nil, dismissalPolicy: .immediate) }
    }

    func handle(_ action: String) {
        guard lesson != nil else { return }
        switch action {
        case "pause": playing = false; synth.stopSpeaking(at: .immediate)
        case "play": playing = true; speak()
        case "next": advance()
        case "stop": stop(); return
        default: return
        }
        update()
    }

    private func speak() {
        guard let lesson, index < lesson.words.count else { return }
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: lesson.words[index].hanzi)
        u.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        u.rate = Float(UserDefaults.standard.object(forKey: Settings.speechRate) as? Double ?? Settings.defaultRate)
        // A beat after each word to say it back.
        u.postUtteranceDelay = 1.5
        synth.speak(u)
    }

    private func advance() {
        guard let lesson else { return }
        index += 1
        if index >= lesson.words.count { stop(); return }
        if playing { speak() }
        update()
    }

    private func content() -> ActivityContent<StudyActivity.ContentState> {
        var s = StudyActivity.ContentState()
        if let lesson, index < lesson.words.count {
            let w = lesson.words[index]
            s.hanzi = w.hanzi; s.pinyin = w.pinyin; s.meaning = w.meaning
            s.left = index + 1; s.done = lesson.words.count
        }
        s.playing = playing
        return ActivityContent(state: s, staleDate: nil)
    }

    private func update() {
        guard let activity else { return }
        let c = content()
        Task { await activity.update(c) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in if self.playing { self.advance() } }
    }
}
