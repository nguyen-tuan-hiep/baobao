import ActivityKit
import SwiftUI
import WidgetKit

/// The Lock Screen banner and Dynamic Island for a streak at risk.
struct StudyLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivity.self) { context in
            let _ = WidgetSnapshot.adoptMascot()
            let s = context.state
            HStack(alignment: .center, spacing: 12) {
                PosedBaobao(pose: .cheer, size: 42).accessibilityHidden(true)
                StreakLine(s: s, day: context.attributes.title, stale: context.isStale).frame(maxWidth: .infinity, alignment: .leading)
                GoalRing(s: s).frame(width: 46, height: 46)
            }
            .foregroundStyle(.primary)
            .padding(16)
            // Clear lets the Lock Screen's own glass show through, as behind notifications.
            .activityBackgroundTint(.clear)
            .activitySystemActionForegroundColor(.primary)
            .widgetURL(DeepLink.tab("review"))
        } dynamicIsland: { context in
            WidgetSnapshot.adoptMascot()
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { PosedBaobao(pose: .cheer, size: 36).padding(.leading, 4) }
                DynamicIslandExpandedRegion(.trailing) { GoalRing(s: s).frame(width: 44, height: 44) }
                DynamicIslandExpandedRegion(.center) { StreakLine(s: s, day: context.attributes.title, stale: context.isStale) }
            } compactLeading: {
                BaobaoMark(mood: .happy).frame(width: 26, height: 26)
            } compactTrailing: {
                Compact(streak: s.streak)
            } minimal: {
                Compact(streak: s.streak)
            }
            .widgetURL(DeepLink.tab("review"))
            .keylineTint(Palette.streak)
        }
    }
}

/// The few characters beside the camera: the streak.
private struct Compact: View {
    let streak: Int
    var body: some View {
        HStack(spacing: 2) { IconView(icon: .flame, size: 18); Text("\(streak)").font(.display(15, .black)) }.foregroundStyle(Palette.streak)
    }
}

/// Today's minutes against the goal, with the streak in the middle.
private struct GoalRing: View {
    let s: StudyActivity.ContentState
    var body: some View {
        ZStack {
            Circle().stroke(Palette.streak.opacity(0.25), lineWidth: 5)
            Circle().trim(from: 0, to: min(1, Double(s.minutes) / Double(max(s.goal, 1)))).stroke(Palette.streak, style: StrokeStyle(lineWidth: 5, lineCap: .round)).rotationEffect(.degrees(-90))
            Text("\(s.streak)").font(.display(14, .black))
        }
        .accessibilityElement()
        .accessibilityLabel("\(s.minutes) of \(s.goal) minutes today")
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
                Text("Start a new one today.").font(.ui(.caption)).foregroundStyle(.secondary)
            } else {
                Text("\(s.streak)-day streak at risk").font(.display(17, .heavy))
                HStack(spacing: 4) {
                    Text("Study a minute in").foregroundStyle(.secondary)
                    Text(timerInterval: Date.now...end, countsDown: true).monospacedDigit().foregroundStyle(Palette.streak)
                }
                .font(.ui(.caption, .bold))
            }
        }
    }

    static func end(of day: String) -> Date {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.calendar = .current; f.timeZone = .current
        return (f.date(from: day) ?? .now).addingTimeInterval(12 * 3600).dayEnd
    }
}

#Preview("Streak", as: .content, using: StudyActivity(kind: .streak, title: Date.now.dayKey)) { StudyLiveActivity() } contentStates: {
    StudyActivity.ContentState(goal: 15, streak: 12)
}
