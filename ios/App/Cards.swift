import LinienCore
import SwiftUI

private let dim = Color.white.opacity(0.68)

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

private struct ForecastChart: View, Animatable {
    let hours: [HourPoint]
    let accent: Color
    var marker: Double

    var animatableData: Double {
        get { marker }
        set { marker = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let last = hours.count - 1
            func x(_ i: Double) -> CGFloat { 4 + i / Double(last) * (size.width - 8) }
            let temps = hours.map(\.temp)
            let lowest = temps.min()!, range = max(4, temps.max()! - lowest)
            func y(_ temp: Double) -> CGFloat { 34 - (temp - lowest) / range * 24 }

            var rain = smooth(hours.enumerated().map { CGPoint(x: x(Double($0.offset)), y: 58 - $0.element.rain * 34) })
            rain.addLine(to: CGPoint(x: x(Double(last)), y: 58))
            rain.addLine(to: CGPoint(x: x(0), y: 58))
            let blue = Color(hex: 0x6eb9ff)
            context.fill(rain, with: .linearGradient(Gradient(colors: [blue.opacity(0.7), blue.opacity(0.04)]),
                                                     startPoint: CGPoint(x: 0, y: 24), endPoint: CGPoint(x: 0, y: 58)))

            let line = smooth(temps.enumerated().map { CGPoint(x: x(Double($0.offset)), y: y($0.element)) })
            var glowing = context
            glowing.addFilter(.shadow(color: accent, radius: 6))
            glowing.stroke(line, with: .color(accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

            let below = min(Int(marker), last - 1)
            let temp = temps[below] + (temps[below + 1] - temps[below]) * (marker - Double(below))
            let dot = CGPoint(x: x(marker), y: y(temp))
            context.stroke(Path { $0.move(to: dot); $0.addLine(to: CGPoint(x: dot.x, y: 58)) },
                           with: .color(.white.opacity(0.22)))
            context.fill(Path(ellipseIn: CGRect(x: dot.x - 4.5, y: dot.y - 4.5, width: 9, height: 9)), with: .color(.white))

            for i in stride(from: 0, through: last, by: 3) {
                let label = i == 0 ? "Jetzt" : "\(Calendar.current.component(.hour, from: hours[i].date)) Uhr"
                let anchor: UnitPoint = i == 0 ? .leading : i == last ? .trailing : .center
                context.draw(Text(label).font(.system(size: 11)).foregroundStyle(dim),
                             at: CGPoint(x: i == 0 ? 0 : i == last ? size.width : x(Double(i)), y: 68), anchor: anchor)
            }
        }
    }

    /// Catmull-Rom through all points.
    private func smooth(_ points: [CGPoint]) -> Path {
        var path = Path()
        path.move(to: points[0])
        for i in 0..<points.count - 1 {
            let p0 = points[max(i - 1, 0)], p1 = points[i], p2 = points[i + 1], p3 = points[min(i + 2, points.count - 1)]
            path.addCurve(to: p2,
                          control1: CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6),
                          control2: CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6))
        }
        return path
    }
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
