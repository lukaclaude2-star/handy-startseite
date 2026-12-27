import EventKit
import LinienCore
import WidgetKit

struct Entry: TimelineEntry {
    let date: Date
    var shift: Shift?
    var hours: [HourPoint] = []
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        Task { @MainActor in
            let hours = upcomingHours(await widgetForecast(), now: .now)
            completion(Entry(date: .now, shift: upcomingShift(in: EKEventStore(), now: .now), hours: hours))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task { @MainActor in
            let plan = widgetPlan(from: .now, calendar: .current)
            let shift = upcomingShift(in: EKEventStore(), now: .now)
            let forecast = await widgetForecast()
            let entries = plan.dates.map { Entry(date: $0, shift: shift, hours: upcomingHours(forecast, now: $0)) }
            completion(Timeline(entries: entries, policy: .after(plan.reload)))
        }
    }
}
