import Combine
import CoreLocation
import EventKit
import LinienCore
import WidgetKit

@MainActor
final class HomeModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var forecast: [HourPoint] = []
    @Published private(set) var shift: Shift?
    @Published private(set) var locationDenied = false
    @Published private(set) var calendarDenied = false
    @Published private(set) var weatherFailed = false

    private let store = EKEventStore()
    private let location = CLLocationManager()
    private let defaults = UserDefaults.standard

    override init() {
        super.init()
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    private var fetched: Date { defaults.object(forKey: "fetched") as? Date ?? .distantPast }

    func refresh() async {
        showCached()
        // Calendar first: the two permission questions must not collide on the first start
        if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
            _ = try? await store.requestFullAccessToEvents()
            store.reset()
        }
        let status = EKEventStore.authorizationStatus(for: .event)
        calendarDenied = status != .fullAccess && status != .notDetermined
        let next = upcomingShift(in: store, now: .now)
        if next != shift {
            shift = next
            WidgetCenter.shared.reloadAllTimelines()
        }
        updateLocation()
    }

    private func updateLocation() {
        switch location.authorizationStatus {
        case .notDetermined:
            location.requestWhenInUseAuthorization()
        case .denied, .restricted:
            locationDenied = true
        default:
            locationDenied = false
            if Date.now.timeIntervalSince(fetched) > 1800 { location.requestLocation() }
        }
    }

    private func showCached() {
        guard Date.now.timeIntervalSince(fetched) < 3 * 3600, let data = defaults.data(forKey: "forecast"),
              let hours = try? JSONDecoder().decode([HourPoint].self, from: data) else {
            forecast = []
            return
        }
        forecast = upcomingHours(hours, now: .now)
    }

    private func load(latitude: Double, longitude: Double) async {
        do {
            let (data, _) = try await URLSession.shared.data(from: forecastURL(latitude: latitude, longitude: longitude))
            let hours = try parseForecast(data)
            defaults.set(try JSONEncoder().encode(hours), forKey: "forecast")
            defaults.set(Date.now, forKey: "fetched")
            weatherFailed = false
            showCached()
        } catch {
            weatherFailed = true
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            if self.location.authorizationStatus != .notDetermined { self.updateLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let position = locations.last?.coordinate else { return }
        Task { @MainActor in await self.load(latitude: position.latitude, longitude: position.longitude) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.weatherFailed = true }
    }
}
