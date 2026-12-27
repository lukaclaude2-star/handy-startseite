import XCTest
@testable import LinienCore

final class InfoTests: XCTestCase {
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 3600)!
        return c
    }

    func date(_ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute, second: second))!
    }

    func event(_ title: String, _ start: Date, hours: Double = 4, allDay: Bool = false) -> CalendarEvent {
        CalendarEvent(title: title, start: start, end: start.addingTimeInterval(hours * 3600), isAllDay: allDay)
    }

    func hours(_ rain: [Double], from start: Date) -> [HourPoint] {
        rain.enumerated().map { HourPoint(date: start.addingTimeInterval(Double($0) * 3600), temp: 3, rain: $1, millimeters: 0) }
    }

    func testOnlyTheWordArbeitCountsAsWork() {
        XCTAssertTrue(isWork(title: "Arbeit"))
        XCTAssertTrue(isWork(title: "arbeiten bei Müller"))
        XCTAssertTrue(isWork(title: "Schicht (Arbeit)"))
        XCTAssertFalse(isWork(title: "Klassenarbeit Mathe"))
        XCTAssertFalse(isWork(title: "Facharbeit abgeben"))
        XCTAssertFalse(isWork(title: "Arbeitsblatt drucken"))
    }

    func testNextShiftSkipsPastAllDayAndOtherEvents() {
        let now = date(27, 13, 0)
        let events = [event("Arbeit", date(29, 16, 0)), event("Arbeit", date(27, 6, 0)),
                      event("Arbeit", date(27, 0, 0), hours: 24, allDay: true),
                      event("Zahnarzt", date(27, 14, 0)), event("Arbeit", date(28, 16, 0))]
        XCTAssertEqual(nextShift(events, now: now)?.start, date(28, 16, 0))
    }

    func testRunningShiftWinsOverLaterOne() {
        let events = [event("Arbeit", date(27, 18, 0)), event("Arbeit", date(27, 12, 0))]
        XCTAssertEqual(nextShift(events, now: date(27, 13, 0))?.start, date(27, 12, 0))
    }

    func testStatusCountsDownWithinADay() {
        let shift = Shift(start: date(27, 16, 0), end: date(27, 20, 0))
        let status = workStatus(shift, now: date(27, 13, 2, 30), calendar: calendar)
        XCTAssertEqual(status.lead, "Arbeit in 2 h 58 min")
        XCTAssertEqual(status.trail, "ab 16:00")
        XCTAssertEqual(workStatus(shift, now: date(27, 15, 15), calendar: calendar).lead, "Arbeit in 45 min")
    }

    func testStatusNamesTheDayWhenFurtherAway() {
        // 29.12.2026 is a Tuesday
        let shift = Shift(start: date(29, 16, 0), end: date(29, 20, 0))
        XCTAssertEqual(workStatus(shift, now: date(27, 13, 0), calendar: calendar).lead, "Arbeit am Dienstag")
    }

    func testStatusDuringShiftShowsEndAndElapsedShare() {
        let shift = Shift(start: date(27, 16, 0), end: date(27, 20, 0))
        let status = workStatus(shift, now: date(27, 17, 0), calendar: calendar)
        XCTAssertEqual(status, WorkStatus(lead: "Arbeit läuft", trail: "bis 20:00", progress: 0.25))
    }

    func testStatusWithoutShift() {
        XCTAssertEqual(workStatus(nil, now: date(27, 13, 0), calendar: calendar),
                       WorkStatus(lead: "Keine Arbeit eingetragen", trail: "", progress: 0))
    }

    func testForecastAddressRoundsThePosition() {
        let url = forecastURL(latitude: 51.123456, longitude: 6.987654).absoluteString
        XCTAssertTrue(url.contains("latitude=51.12&longitude=6.99&"), url)
        XCTAssertTrue(url.contains("timeformat=unixtime"), url)
    }

    func testForecastIsParsed() throws {
        let json = #"{"hourly":{"time":[1798372800,1798376400],"temperature_2m":[3.4,2.9],"precipitation_probability":[20,null],"precipitation":[0,0.3]}}"#
        XCTAssertEqual(try parseForecast(Data(json.utf8)), [
            HourPoint(date: Date(timeIntervalSince1970: 1798372800), temp: 3.4, rain: 0.2, millimeters: 0),
            HourPoint(date: Date(timeIntervalSince1970: 1798376400), temp: 2.9, rain: 0, millimeters: 0.3),
        ])
    }

    func testPastHoursAreDropped() {
        let all = hours([0, 0, 0], from: date(27, 11, 0))
        XCTAssertEqual(upcomingHours(all, now: date(27, 12, 30)).first?.date, date(27, 12, 0))
        XCTAssertEqual(upcomingHours(all, now: date(27, 18, 0)), [])
    }

    func testForecastSentence() {
        func say(_ rain: [Double]) -> String { forecastText(hours(rain, from: date(27, 13, 0)), calendar: calendar) }
        XCTAssertEqual(say([0, 0.2, 0.4]), "Bleibt trocken")
        XCTAssertEqual(say([0, 0.8, 0]), "Regen ab gleich")
        XCTAssertEqual(say([0, 0, 0, 0.8]), "Regen ab 16 Uhr")
        XCTAssertEqual(say([0.9, 0.9, 0.1]), "Regen bis 15 Uhr")
        XCTAssertEqual(say([0.9, 0.9]), "Regen hält an")
    }

    func testDayparts() {
        XCTAssertEqual([7, 8, 15, 16, 19, 20].map(daypart(hour:)), [.nacht, .tag, .tag, .abend, .abend, .nacht])
    }
}
