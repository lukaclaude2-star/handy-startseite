import Foundation

public struct HourPoint: Equatable, Codable {
    public let date: Date
    public let temp: Double
    /// Probability from 0 to 1.
    public let rain: Double
    public let millimeters: Double

    public init(date: Date, temp: Double, rain: Double, millimeters: Double) {
        self.date = date
        self.temp = temp
        self.rain = rain
        self.millimeters = millimeters
    }

    public var isWet: Bool { millimeters >= 0.1 || rain >= 0.5 }
}

public enum Daypart: String {
    case tag, abend, nacht
}

public func daypart(hour: Int) -> Daypart {
    switch hour {
    case 8..<16: return .tag
    case 16..<20: return .abend
    default: return .nacht
    }
}

public func forecastURL(latitude: Double, longitude: Double) -> URL {
    // Two decimals are about a kilometre: enough for weather, not a home address
    let position = String(format: "latitude=%.2f&longitude=%.2f", latitude, longitude)
    return URL(string: "https://api.open-meteo.com/v1/forecast?\(position)&hourly=temperature_2m,precipitation_probability,precipitation&forecast_hours=24&timeformat=unixtime&timezone=auto")!
}

private struct Response: Decodable {
    struct Hourly: Decodable {
        let time: [Double]
        let temperature_2m: [Double]
        let precipitation_probability: [Double?]
        let precipitation: [Double?]
    }

    let hourly: Hourly
}

public func parseForecast(_ data: Data) throws -> [HourPoint] {
    let h = try JSONDecoder().decode(Response.self, from: data).hourly
    let count = min(h.time.count, h.temperature_2m.count, h.precipitation_probability.count, h.precipitation.count)
    return (0..<count).map {
        HourPoint(date: Date(timeIntervalSince1970: h.time[$0]), temp: h.temperature_2m[$0],
                  rain: (h.precipitation_probability[$0] ?? 0) / 100, millimeters: h.precipitation[$0] ?? 0)
    }
}

/// The current hour and the twelve after it.
public func upcomingHours(_ hours: [HourPoint], now: Date) -> [HourPoint] {
    Array(hours.drop { $0.date.addingTimeInterval(3600) <= now }.prefix(13))
}

public func forecastText(_ hours: [HourPoint], calendar: Calendar) -> String {
    func clock(_ point: HourPoint) -> String { "\(calendar.component(.hour, from: point.date)) Uhr" }
    guard let first = hours.firstIndex(where: \.isWet) else { return "Bleibt trocken" }
    if first == 0 {
        guard let dry = hours.first(where: { !$0.isWet }) else { return "Regen hält an" }
        return "Regen bis " + clock(dry)
    }
    return first == 1 ? "Regen ab gleich" : "Regen ab " + clock(hours[first])
}
