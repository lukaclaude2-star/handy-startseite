import Foundation

public struct CalendarEvent {
    public let title: String
    public let start, end: Date
    public let isAllDay: Bool

    public init(title: String, start: Date, end: Date, isAllDay: Bool) {
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
    }
}

public struct Shift: Equatable {
    public let start, end: Date

    public init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }
}

public struct WorkStatus: Equatable {
    public let lead, trail: String
    public let progress: Double

    public init(lead: String, trail: String, progress: Double) {
        self.lead = lead
        self.trail = trail
        self.progress = progress
    }
}

/// Whole words only, so "Klassenarbeit" is not work.
public func isWork(title: String) -> Bool {
    title.lowercased().split { !$0.isLetter }.contains { $0 == "arbeit" || $0 == "arbeiten" }
}

/// The running shift, or else the next one.
public func nextShift(_ events: [CalendarEvent], now: Date) -> Shift? {
    events
        .filter { !$0.isAllDay && $0.end > now && isWork(title: $0.title) }
        .min { $0.start < $1.start }
        .map { Shift(start: $0.start, end: $0.end) }
}

func timeText(_ date: Date, _ calendar: Calendar) -> String {
    let c = calendar.dateComponents([.hour, .minute], from: date)
    return String(format: "%02d:%02d", c.hour!, c.minute!)
}

public func workStatus(_ shift: Shift?, now: Date, calendar: Calendar) -> WorkStatus {
    guard let shift, shift.end > now else {
        return WorkStatus(lead: "Keine Arbeit eingetragen", trail: "", progress: 0)
    }
    if shift.start <= now {
        let share = now.timeIntervalSince(shift.start) / shift.end.timeIntervalSince(shift.start)
        return WorkStatus(lead: "Arbeit läuft", trail: "bis " + timeText(shift.end, calendar), progress: share)
    }
    let trail = "ab " + timeText(shift.start, calendar)
    let minutes = Int((shift.start.timeIntervalSince(now) / 60).rounded(.up))
    if minutes >= 24 * 60 {
        let days = ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
        let day = days[calendar.component(.weekday, from: shift.start) - 1]
        return WorkStatus(lead: "Arbeit am " + day, trail: trail, progress: 0.03)
    }
    let span = minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    return WorkStatus(lead: "Arbeit in " + span, trail: trail, progress: max(0.03, 1 - Double(minutes) / 1440))
}
