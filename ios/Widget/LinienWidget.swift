import LinienCore
import SwiftUI
import WidgetKit

@main
struct LinienWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "linien", provider: Provider()) { entry in
            EntryView(entry: entry)
        }
        .configurationDisplayName("Linien")
        .description("Uhr, Wetter, Arbeit, Suche und Claude.")
        .supportedFamilies(families)
        .contentMarginsDisabled()
    }

    private var families: [WidgetFamily] {
        // The full page size exists from iOS 27 on
        if #available(iOS 27.0, *) { return [.systemExtraLargePortrait, .systemLarge] }
        return [.systemLarge]
    }
}

private struct EntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry

    var body: some View {
        let large = family == .systemLarge
        Group {
            if large {
                WidgetView(entry: entry)
            } else {
                PageView(date: entry.date, shift: entry.shift, hours: entry.hours)
            }
        }
        .containerBackground(for: .widget) {
            // Widgets cannot run the live shader, so each time of day has a still of it
            let part = daypart(hour: Calendar.current.component(.hour, from: entry.date)).rawValue
            Image((large ? "land-" : "seite-") + part)
                .resizable()
                .scaledToFill()
        }
    }
}

private struct WidgetView: View {
    let entry: Entry

    var body: some View {
        let status = workStatus(entry.shift, now: entry.date, calendar: .current)
        VStack(spacing: 4) {
            Text(clockText(entry.date))
                .font(.system(size: 82, weight: .ultraLight).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(dayText(entry.date))
                .font(.system(size: 16))
                .opacity(0.72)
            Spacer()
            if entry.shift != nil {
                Text("\(status.lead), \(status.trail)")
                    .font(.system(size: 15, weight: .medium))
                    .padding(.bottom, 8)
            }
            HStack(spacing: 10) {
                button("Suchen", "linien://search")
                button("Claude fragen", "linien://claude")
            }
        }
        .foregroundStyle(.white)
        .padding(20)
    }

    private func button(_ title: String, _ target: String) -> some View {
        Link(destination: URL(string: target)!) {
            Text(title)
                .font(.system(size: 16))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                // Translucent white stays readable in the tinted and clear home screen styles
                .background(.white.opacity(0.14), in: Capsule())
        }
    }
}
