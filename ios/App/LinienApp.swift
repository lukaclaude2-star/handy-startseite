import LinienCore
import SwiftUI

// Screenshot harness on this branch only: the page widget at its size, with sample data
@main
struct LinienApp: App {
    var body: some Scene {
        WindowGroup { Harness() }
    }
}

private struct Harness: View {
    @State private var hours: [HourPoint] = []

    var body: some View {
        PageView(date: .now, shift: Shift(start: .now.addingTimeInterval(10600), end: .now.addingTimeInterval(25000)), hours: hours)
            .frame(width: 370, height: 640)
            .background { Image("seite-abend").resizable().scaledToFill() }
            .clipShape(RoundedRectangle(cornerRadius: 28))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.black)
            .task {
                if let (data, _) = try? await URLSession.shared.data(from: forecastURL(latitude: 52.52, longitude: 13.40)),
                   let all = try? parseForecast(data) {
                    hours = upcomingHours(all, now: .now)
                }
            }
    }
}
