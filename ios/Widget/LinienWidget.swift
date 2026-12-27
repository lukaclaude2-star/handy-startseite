import LinienCore
import SwiftUI
import WidgetKit

@main
struct LinienWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "linien", provider: Provider()) { entry in
            WidgetView(date: entry.date)
                .containerBackground(for: .widget) {
                    LinesView(phase: phase(for: entry.date, calendar: .current))
                        .background(Color.ground)
                }
        }
        .configurationDisplayName("Linien")
        .description("Uhr, Suche und Claude.")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}

private struct WidgetView: View {
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(clockText(date))
                .font(.system(size: 84, weight: .ultraLight).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(dayText(date))
                .font(.system(size: 16))
                .foregroundStyle(Color.dateText)
            Spacer()
            button("Suchen", "linien://search")
            button("Claude fragen", "linien://claude")
        }
        .foregroundStyle(Color.text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
    }

    private func button(_ title: String, _ target: String) -> some View {
        Link(destination: URL(string: target)!) {
            Text(title)
                .font(.system(size: 16))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Color.ground.opacity(0.84), in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.border))
        }
    }
}
