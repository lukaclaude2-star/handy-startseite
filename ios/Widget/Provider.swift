import EventKit
import LinienCore
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    var shift: Shift?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now, shift: upcomingShift(in: EKEventStore(), now: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let plan = widgetPlan(from: .now, calendar: .current)
        let shift = upcomingShift(in: EKEventStore(), now: .now)
        completion(Timeline(entries: plan.dates.map { Entry(date: $0, shift: shift) }, policy: .after(plan.reload)))
    }
}
