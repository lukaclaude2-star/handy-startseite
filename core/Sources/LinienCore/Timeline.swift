import Foundation

/// Full minutes starting with the one that contains `start`.
public func minuteDates(from start: Date, count: Int, calendar: Calendar) -> [Date] {
    let first = calendar.dateInterval(of: .minute, for: start)?.start ?? start
    return (0..<count).compactMap { calendar.date(byAdding: .minute, value: $0, to: first) }
}

/// Shape of the widget's lines: stays for an hour, then moves on.
public func phase(for date: Date, calendar: Calendar) -> Double {
    let hour = calendar.dateInterval(of: .hour, for: date)?.start ?? date
    return (hour.timeIntervalSince1970 / 3600).truncatingRemainder(dividingBy: 1000) * 0.6
}

public func widgetPlan(from start: Date, calendar: Calendar) -> (dates: [Date], reload: Date) {
    (minuteDates(from: start, count: 90, calendar: calendar), minuteDates(from: start, count: 1, calendar: calendar)[0].addingTimeInterval(3600))
}
