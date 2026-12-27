import EventKit
import LinienCore

func upcomingShift(in store: EKEventStore, now: Date) -> Shift? {
    guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return nil }
    let range = store.predicateForEvents(withStart: now, end: now.addingTimeInterval(14 * 86400), calendars: nil)
    let events = store.events(matching: range).map {
        CalendarEvent(title: $0.title ?? "", start: $0.startDate, end: $0.endDate, isAllDay: $0.isAllDay)
    }
    return nextShift(events, now: now)
}
