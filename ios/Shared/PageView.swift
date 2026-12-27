import LinienCore
import SwiftUI

/// The full home screen page as a widget: the app's start screen without motion.
struct PageView: View {
    let date: Date
    let shift: Shift?
    let hours: [HourPoint]

    var body: some View {
        let accent = daypartColor(daypart(hour: Calendar.current.component(.hour, from: date)))
        let status = workStatus(shift, now: date, calendar: .current)
        VStack(spacing: 10) {
            Text(clockText(date))
                .font(.system(size: 92, weight: .ultraLight).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .shadow(color: accent.opacity(0.35), radius: 24)
            Text(dayText(date))
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.72))
            Spacer(minLength: 0)
            weather(accent)
                .modifier(PageCard())
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    Text(status.lead).font(.system(size: 18, weight: .medium))
                    Spacer()
                    Text(status.trail).font(.system(size: 16)).foregroundStyle(dim)
                }
                Capsule().fill(.white.opacity(0.1)).frame(height: 4)
                    .overlay(alignment: .leading) {
                        GeometryReader { space in
                            Capsule().fill(accent).frame(width: space.size.width * status.progress)
                        }
                    }
            }
            .modifier(PageCard())
            HStack(spacing: 10) {
                button("Bei Google suchen", "linien://search")
                button("Claude fragen", "linien://claude")
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }

    @ViewBuilder private func weather(_ accent: Color) -> some View {
        if hours.count < 2 {
            Text("Wetter: einmal die App öffnen")
                .foregroundStyle(dim)
        } else {
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int(hours[0].temp.rounded()))°")
                        .font(.system(size: 30, weight: .light))
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(forecastText(hours, calendar: .current)).foregroundStyle(dim)
                        Text("Open-Meteo").font(.system(size: 10)).foregroundStyle(dim.opacity(0.6))
                    }
                }
                ForecastChart(hours: hours, accent: accent, marker: 0)
                    .frame(height: 74)
            }
        }
    }

    private func button(_ title: String, _ target: String) -> some View {
        Link(destination: URL(string: target)!) {
            Text(title)
                .font(.system(size: 16))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(.white.opacity(0.14), in: Capsule())
        }
    }
}

/// Widgets have no glass, so the cards are a dark translucent panel.
private struct PageCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(.black.opacity(0.32), in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white.opacity(0.1)))
    }
}
