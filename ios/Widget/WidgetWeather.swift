import CoreLocation
import LinienCore

/// The widget fetches on its own: it shares no storage with the app.
@MainActor
func widgetForecast() async -> [HourPoint] {
    let defaults = UserDefaults.standard
    let manager = CLLocationManager()
    if manager.isAuthorizedForWidgetUpdates, let position = manager.location?.coordinate {
        defaults.set(position.latitude, forKey: "latitude")
        defaults.set(position.longitude, forKey: "longitude")
    }
    if defaults.object(forKey: "latitude") != nil {
        let url = forecastURL(latitude: defaults.double(forKey: "latitude"),
                              longitude: defaults.double(forKey: "longitude"))
        if let (data, _) = try? await URLSession.shared.data(from: url), (try? parseForecast(data)) != nil {
            defaults.set(data, forKey: "forecast")
        }
    }
    // Without a connection the last answer still covers the coming hours
    return defaults.data(forKey: "forecast").flatMap { try? parseForecast($0) } ?? []
}
