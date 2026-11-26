import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// The Lock Screen banner and Dynamic Island for a review session, a streak at risk and a lesson read aloud.
struct StudyLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivity.self) { context in
            LockScreen(kind: context.attributes.kind, title: context.attributes.title, s: context.state, stale: context.isStale)
                .padding(16)
                // Clear lets the Lock Screen's own glass show through, as behind notifications.
                .activityBackgroundTint(.clear)
                .activitySystemActionForegroundColor(.primary)
                .widgetURL(link(context.attributes.kind))
        } dynamicIsland: { context in
            let kind = context.attributes.kind, s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(s.left == 0 && kind == .review ? "baobao-sleep" : "baobao-cheer").resizable().scaledToFit()
                        .frame(width: 44, height: 44).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if kind == .listen {
                        Text("\(s.left)/\(s.done)").font(.display(17, .black)).monospacedDigit().padding(.trailing, 4)
                    } else {
                        GoalRing(minutes: s.minutes, goal: s.goal, streak: kind == .streak ? s.streak : nil).frame(width: 44, height: 44)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Island(kind: kind, title: context.attributes.title, s: s, stale: context.isStale)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Controls(kind: kind, s: s).padding(.top, 4)
                }
            } compactLeading: {
                Image("baobao-cheer").resizable().scaledToFit().frame(width: 24, height: 24)
            } compactTrailing: {
                Compact(kind: kind, s: s)
            } minimal: {
                Compact(kind: kind, s: s)
            }
            .widgetURL(link(kind))
            .keylineTint(Palette.streak)
        }
    }

    private func link(_ kind: StudyActivity.Kind) -> URL { DeepLink.tab(kind == .listen ? "lessons" : "review") }
}

/// The few characters beside the camera: cards left, the streak, or that a lesson is playing.
private struct Compact: View {
    let kind: StudyActivity.Kind
    let s: StudyActivity.ContentState
    var body: some View {
        switch kind {
        case .review:
            if s.left == 0 { Image(systemName: "checkmark").foregroundStyle(Palette.tone(3)) }
            else { Text("\(s.left)").font(.display(15, .black)).monospacedDigit().foregroundStyle(Palette.streak) }
        case .streak:
            HStack(spacing: 2) { Image(systemName: "flame.fill"); Text("\(s.streak)").font(.display(15, .black)) }.foregroundStyle(Palette.streak)
        case .listen:
            Image(systemName: s.playing ? "waveform" : "pause.fill").foregroundStyle(Palette.streak)
                .symbolEffect(.variableColor.iterative, isActive: s.playing)
        }
    }
}

/// The middle of the expanded island: the word, or the streak's countdown.
private struct Island: View {
    let kind: StudyActivity.Kind
    let title: String
    let s: StudyActivity.ContentState
    let stale: Bool
    var body: some View {
        VStack(spacing: 2) {
            switch kind {
            case .review where s.left == 0:
                Text("All caught up").font(.display(17, .heavy))
                Text("\(s.done) cards · \(s.minutes) min today").font(.caption).foregroundStyle(.secondary)
            case .review, .listen:
                Text(s.hanzi).font(.han(30)).lineLimit(1).minimumScaleFactor(0.5)
                if kind == .listen || s.flipped {
                    Text("\(s.pinyin) · \(s.meaning)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                } else {
                    Text("\(s.left) left · \(s.done) done").font(.caption).foregroundStyle(.secondary)
                }
            case .streak:
                StreakLine(s: s, day: title, stale: stale)
            }
        }
    }
}

/// The buttons under a review card or a lesson being read. Each runs `LiveAction` in the app.
private struct Controls: View {
    let kind: StudyActivity.Kind
    let s: StudyActivity.ContentState
    var body: some View {
        switch kind {
        case .review where s.left > 0:
            if s.flipped {
                HStack(spacing: 6) {
                    ForEach(Array(["Again", "Hard", "Good", "Easy"].enumerated()), id: \.offset) { i, label in
                        Button(intent: LiveAction(label.lowercased())) {
                            Text(label).font(.footnote.weight(.bold)).foregroundStyle(Palette.tone(i + 1)).frame(maxWidth: .infinity, minHeight: 30)
                        }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(Palette.tone(i + 1))
                    }
                }
            } else {
                Button(intent: LiveAction("flip")) {
                    Label("Show answer", systemImage: "arrow.trianglehead.2.clockwise.rotate.90").font(.footnote.weight(.bold)).frame(maxWidth: .infinity, minHeight: 30)
                        .foregroundStyle(Palette.ink)
                }
                // Solid orange like the streak ring, with dark text as on the app's orange.
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(Palette.streak)
            }
        case .listen:
            HStack(spacing: 10) {
                control(s.playing ? "pause" : "play", s.playing ? "pause.fill" : "play.fill", s.playing ? "Pause" : "Play")
                control("next", "forward.fill", "Next word")
                control("stop", "xmark", "Stop")
            }
        default:
            EmptyView()
        }
    }

    private func control(_ action: String, _ icon: String, _ label: String) -> some View {
        Button(intent: LiveAction(action)) {
            Image(systemName: icon).font(.headline).frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(.bordered).buttonBorderShape(.capsule).tint(Palette.streak)
        .accessibilityLabel(label)
    }
}

/// Today's minutes against the goal, with the streak (or a flame once the goal is met) in the middle.
private struct GoalRing: View {
    let minutes: Int, goal: Int
    var streak: Int?
    var body: some View {
        let p = min(1, Double(minutes) / Double(max(goal, 1)))
        ZStack {
            Circle().stroke(Palette.streak.opacity(0.25), lineWidth: 4)
            Circle().trim(from: 0, to: p).stroke(Palette.streakGradient, style: StrokeStyle(lineWidth: 4, lineCap: .round)).rotationEffect(.degrees(-90))
            if let streak { Text("\(streak)").font(.display(14, .black)) }
            else if p >= 1 { Image(systemName: "flame.fill").font(.system(size: 15)).foregroundStyle(Palette.streakGradient) }
            else { Text("\(minutes)").font(.display(14, .black)).monospacedDigit() }
        }
        .accessibilityElement()
        .accessibilityLabel("\(minutes) of \(goal) minutes today")
    }
}

/// "12-day streak · 3:41:07 left to keep it", counting down to the end of the watched day (4 a.m.).
private struct StreakLine: View {
    let s: StudyActivity.ContentState
    let day: String
    let stale: Bool
    var body: some View {
        let end = Self.end(of: day)
        VStack(alignment: .leading, spacing: 2) {
            if stale || end <= .now {
                Text("Streak ended").font(.display(17, .heavy))
                Text("Start a new one today.").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("\(s.streak)-day streak at risk").font(.display(17, .heavy))
                HStack(spacing: 4) {
                    Text("Study a minute in").foregroundStyle(.secondary)
                    Text(timerInterval: Date.now...end, countsDown: true).monospacedDigit().foregroundStyle(Palette.streak)
                }
                .font(.caption.weight(.semibold))
            }
        }
    }

    static func end(of day: String) -> Date {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.calendar = .current; f.timeZone = .current
        return (f.date(from: day) ?? .now).addingTimeInterval(12 * 3600).dayEnd
    }
}

/// The banner on the Lock Screen.
private struct LockScreen: View {
    let kind: StudyActivity.Kind
    let title: String
    let s: StudyActivity.ContentState
    let stale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                Image(kind == .review && s.left == 0 ? "baobao-sleep" : "baobao-cheer").resizable().scaledToFit().frame(width: 48, height: 48)
                    .accessibilityHidden(true)
                main.frame(maxWidth: .infinity, alignment: .leading)
                if kind == .listen {
                    Text("\(s.left)/\(s.done)").font(.display(17, .black)).monospacedDigit().foregroundStyle(.secondary)
                } else {
                    GoalRing(minutes: s.minutes, goal: s.goal, streak: kind == .streak ? s.streak : nil).frame(width: 46, height: 46)
                }
            }
            Controls(kind: kind, s: s)
        }
        .foregroundStyle(.primary)
    }

    @ViewBuilder private var main: some View {
        switch kind {
        case .review where s.left == 0:
            VStack(alignment: .leading, spacing: 1) {
                Text("All caught up").font(.display(19, .heavy))
                Text("\(s.done) \(s.done == 1 ? "card" : "cards") reviewed · \(s.minutes) / \(s.goal) min today").font(.footnote).foregroundStyle(.secondary)
            }
        case .review, .listen:
            HStack(spacing: 12) {
                Text(s.hanzi).font(.han(38)).lineLimit(1).minimumScaleFactor(0.5).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 1) {
                    if kind == .listen || s.flipped {
                        Text(s.pinyin).font(.display(16, .heavy)).foregroundStyle(Palette.good).lineLimit(1)
                        Text(s.meaning).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                    } else {
                        Text("Review").font(.display(16, .heavy))
                        Text("\(s.left) left · \(s.done) done").font(.footnote).monospacedDigit().foregroundStyle(.secondary)
                    }
                    if kind == .listen { Text(title).font(.caption2.weight(.semibold)).foregroundStyle(.tertiary).lineLimit(1) }
                }
            }
        case .streak:
            StreakLine(s: s, day: title, stale: stale)
        }
    }
}

#Preview("Review", as: .content, using: StudyActivity(kind: .review)) { StudyLiveActivity() } contentStates: {
    StudyActivity.ContentState(hanzi: "好吃", pinyin: "hǎochī", meaning: "delicious", left: 12, done: 5, minutes: 18, goal: 45)
    StudyActivity.ContentState(hanzi: "好吃", pinyin: "hǎochī", meaning: "delicious", left: 12, done: 5, flipped: true, minutes: 18, goal: 45)
}
