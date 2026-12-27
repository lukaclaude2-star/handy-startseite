import LinienCore
import SwiftUI

let dim = Color.white.opacity(0.68)

struct ForecastChart: View, Animatable {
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
