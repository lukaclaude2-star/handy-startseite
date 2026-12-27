import LinienCore
import SwiftUI

extension View {
    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct WeatherCard: View {
    let hours: [HourPoint]
    let accent: Color
    let locationDenied: Bool
    let failed: Bool
    let openSettings: () -> Void

    @State private var marker = 0.0
    @State private var width: CGFloat = 1

    var body: some View {
        if hours.count < 2 {
            Button { if locationDenied { openSettings() } } label: {
                Text(locationDenied ? "Standort erlauben, dann kommt hier das Wetter"
                     : failed ? "Kein Wetter: keine Verbindung" : "Wetter wird geladen")
                    .foregroundStyle(dim)
                    .card()
            }
            .buttonStyle(.plain)
        } else {
            chart
        }
    }

    private var chart: some View {
        let last = Double(hours.count - 1)
        let position = min(marker, last)
        let index = Int(position.rounded())
        let below = min(Int(position), hours.count - 2)
        let temp = hours[below].temp + (hours[below + 1].temp - hours[below].temp) * (position - Double(below))
        return VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(temp.rounded()))°")
                    .font(.system(size: 30, weight: .light))
                    .contentTransition(.numericText())
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(index == 0 ? forecastText(hours, calendar: .current)
                         : "\(hour(index)) Uhr, \(hours[index].isWet ? "Regen" : "trocken")")
                        .foregroundStyle(dim)
                    Link("Open-Meteo", destination: URL(string: "https://open-meteo.com/")!)
                        .font(.system(size: 10))
                        .foregroundStyle(dim.opacity(0.6))
                }
            }
            ForecastChart(hours: hours, accent: accent, marker: position)
                .frame(height: 74)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        marker = min(last, max(0, drag.location.x / max(width, 1) * last))
                    }
                    .onEnded { _ in withAnimation(.smooth(duration: 0.6)) { marker = 0 } })
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        }
        .card()
    }

    private func hour(_ index: Int) -> Int { Calendar.current.component(.hour, from: hours[index].date) }
}

struct WorkCard: View {
    let shift: Shift?
    let accent: Color
    let calendarDenied: Bool
    let openSettings: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let status = workStatus(shift, now: timeline.date, calendar: .current)
            Button { if calendarDenied { openSettings() } } label: {
                VStack(alignment: .leading, spacing: 11) {
                    HStack {
                        Text(calendarDenied ? "Kalender erlauben" : status.lead)
                            .font(.system(size: 18, weight: .medium))
                            .contentTransition(.numericText())
                        Spacer()
                        Text(calendarDenied ? "für Arbeit" : shift == nil ? "Termin „Arbeit“ anlegen" : status.trail)
                            .font(.system(size: shift == nil ? 13 : 16))
                            .foregroundStyle(dim)
                    }
                    Capsule().fill(.white.opacity(0.1)).frame(height: 4)
                        .overlay(alignment: .leading) {
                            GeometryReader { space in
                                Capsule().fill(accent).shadow(color: accent, radius: 6)
                                    .frame(width: space.size.width * status.progress)
                            }
                        }
                }
                .card()
            }
            .buttonStyle(.plain)
        }
    }
}
