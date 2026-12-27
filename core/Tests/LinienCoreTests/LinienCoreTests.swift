import XCTest
@testable import LinienCore

final class LinienCoreTests: XCTestCase {
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 3600)!
        return c
    }

    func date(_ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute, second: second))!
    }

    func testSearchEncodesSpecialCharacters() {
        XCTAssertEqual(googleURL(for: "a&b #c +ü")?.absoluteString,
                       "https://www.google.com/search?q=a%26b%20%23c%20%2B%C3%BC")
    }

    func testBlankSearchDoesNothing() {
        XCTAssertNil(googleURL(for: ""))
        XCTAssertNil(googleURL(for: "   \n"))
    }

    func testRoutes() {
        XCTAssertEqual(route(for: URL(string: "linien://search")!), .search)
        XCTAssertEqual(route(for: URL(string: "linien://claude")!), .claude)
        XCTAssertNil(route(for: URL(string: "linien://x")!))
        XCTAssertNil(route(for: URL(string: "https://search")!))
    }

    func testMinuteDatesCrossMidnight() {
        XCTAssertEqual(minuteDates(from: date(27, 23, 59, 30), count: 3, calendar: calendar),
                       [date(27, 23, 59), date(28, 0, 0), date(28, 0, 1)])
    }

    func testPhaseChangesOncePerHour() {
        XCTAssertEqual(phase(for: date(27, 12, 0), calendar: calendar), phase(for: date(27, 12, 59), calendar: calendar))
        XCTAssertNotEqual(phase(for: date(27, 12, 59), calendar: calendar), phase(for: date(27, 13, 0), calendar: calendar))
    }

    func testContoursFillTheScreen() {
        let segments = contourSegments(width: 390, height: 844, phase: 0, cell: 9)
        XCTAssertFalse(segments.isEmpty)
        XCTAssertTrue(segments.contains { $0.isMain })
        XCTAssertTrue(segments.contains { !$0.isMain })
        XCTAssertTrue(segments.allSatisfy {
            min($0.x1, $0.x2) >= 0 && max($0.x1, $0.x2) <= 399 && min($0.y1, $0.y2) >= 0 && max($0.y1, $0.y2) <= 853
        })
    }

    func testEmptySizeGivesNoContours() {
        XCTAssertTrue(contourSegments(width: 0, height: 0, phase: 0, cell: 9).isEmpty)
    }
}

extension LinienCoreTests {
    // iOS may deliver the next timeline late; the clock must not freeze meanwhile
    func testWidgetTimelineOutlastsItsReload() {
        let plan = widgetPlan(from: date(27, 23, 30, 10), calendar: calendar)
        XCTAssertEqual(plan.dates.first, date(27, 23, 30))
        XCTAssertGreaterThanOrEqual(plan.dates.last!.timeIntervalSince(plan.reload), 29 * 60)
        XCTAssertEqual(plan.reload, date(28, 0, 30))
    }
}
