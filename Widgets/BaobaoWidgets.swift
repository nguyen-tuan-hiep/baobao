import SwiftUI
import WidgetKit

@main
struct BaobaoWidgets: WidgetBundle {
    init() { Fonts.register() }
    var body: some Widget {
        ReviewWidget()
        StreakWidget()
        TodayWidget()
        StudyLiveActivity()
    }
}

// MARK: - Timeline

struct Entry: TimelineEntry {
    let date: Date
    /// Nil until the app has run once with widgets around.
    let snap: WidgetSnapshot?
    /// Answers given on the widget that the app hasn't counted yet.
    var waiting = 0
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, snap: .preview) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now, snap: context.isPreview ? .preview : WidgetSnapshot.load() ?? .preview))
    }

    /// One entry now and one at every moment a number changes (a card coming due, a new day at 4 a.m.); the app reloads on change.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date.now
        let snap = WidgetSnapshot.load()
        let waiting = WidgetSnapshot.answers.count
        let times = [now] + (snap?.changes(after: now) ?? [])
        completion(Timeline(entries: times.map { Entry(date: $0, snap: snap, waiting: waiting) }, policy: .atEnd))
    }
}
