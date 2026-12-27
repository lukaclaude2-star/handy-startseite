import LinienCore
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let plan = widgetPlan(from: .now, calendar: .current)
        completion(Timeline(entries: plan.dates.map(Entry.init), policy: .after(plan.reload)))
    }
}
