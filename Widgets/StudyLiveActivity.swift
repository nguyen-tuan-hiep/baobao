import ActivityKit
import SwiftUI
import WidgetKit

/// The Lock Screen banner and Dynamic Island for a streak at risk: how long is left to keep it.
struct StudyLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivity.self) { context in
            let _ = WidgetSnapshot.adoptMascot()
            let end = Countdown.end(of: context.attributes.title), over = context.isStale || end <= .now
            HStack(alignment: .center, spacing: 12) {
                PosedMascot(pose: .cheer, size: 42).accessibilityHidden(true)
                StreakLine(streak: context.state.streak, over: over).frame(maxWidth: .infinity, alignment: .leading)
                if !over { Countdown(end: end, size: 26).frame(width: 108) }
            }
            .foregroundStyle(.primary)
            .padding(16)
            // Clear lets the Lock Screen's own glass show through, as behind notifications.
            .activityBackgroundTint(.clear)
            .activitySystemActionForegroundColor(.primary)
            .widgetURL(DeepLink.tab("review"))
        } dynamicIsland: { context in
            WidgetSnapshot.adoptMascot()
            let end = Countdown.end(of: context.attributes.title), over = context.isStale || end <= .now
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { PosedMascot(pose: .cheer, size: 36).padding(.leading, 4) }
                DynamicIslandExpandedRegion(.trailing) { if !over { Countdown(end: end, size: 20).frame(width: 84).frame(maxHeight: .infinity) } }
                DynamicIslandExpandedRegion(.center) { StreakLine(streak: context.state.streak, over: over).frame(maxWidth: .infinity, alignment: .leading) }
            } compactLeading: {
                IconView(icon: over ? .flameOff : .flame, size: 22)
            } compactTrailing: {
                if !over { Countdown(end: end, size: 14).frame(width: 56) }
            } minimal: {
                IconView(icon: over ? .flameOff : .flame, size: 20)
            }
            .widgetURL(DeepLink.tab("review"))
            .keylineTint(Palette.streak)
        }
    }
}

/// "3:41:07", down to the end of the watched day (4 a.m.).
private struct Countdown: View {
    let end: Date
    let size: CGFloat
    var body: some View {
        Text(timerInterval: Date.now...max(end, .now), countsDown: true)
            .font(.display(size, .black)).monospacedDigit().multilineTextAlignment(.trailing).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(Palette.streak)
    }

    static func end(of day: String) -> Date {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.calendar = .current; f.timeZone = .current
        return (f.date(from: day) ?? .now).addingTimeInterval(12 * 3600).dayEnd
    }
}

private struct StreakLine: View {
    let streak: Int
    let over: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(over ? "Streak ended" : "\(streak)-day streak at risk").font(.display(17, .heavy)).lineLimit(1).minimumScaleFactor(0.7)
            Text(over ? "Start a new one today." : "Study a minute to keep it.").font(.ui(.caption)).foregroundStyle(.secondary)
        }
    }
}

#Preview("Streak", as: .content, using: StudyActivity(kind: .streak, title: Date.now.dayKey)) { StudyLiveActivity() } contentStates: {
    StudyActivity.ContentState(streak: 12)
}
