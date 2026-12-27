import LinienCore
import SwiftUI

struct HomeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    @StateObject private var model = HomeModel()
    @State private var query = ""
    @FocusState private var searching: Bool
    @State private var pending: Route?
    @State private var shown = false

    private let claude = URL(string: "https://claude.ai/new")!

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            content(now: timeline.date)
        }
        .onOpenURL { pending = route(for: $0) }
        .onAppear { shown = true }
        .task(id: scenePhase == .active) {
            while scenePhase == .active, !Task.isCancelled {
                await model.refresh()
                try? await Task.sleep(for: .seconds(60))
            }
        }
        .task(id: Pending(route: pending, active: scenePhase == .active)) {
            guard scenePhase == .active, let target = pending else { return }
            switch target {
            case .claude:
                openURL(claude)
            case .search:
                // Right after a cold start the field may refuse focus for a moment
                for _ in 0..<10 where !searching {
                    searching = true
                    try? await Task.sleep(for: .milliseconds(150))
                    if Task.isCancelled { return }
                }
            }
            pending = nil
        }
    }

    private func content(now: Date) -> some View {
        let part = daypart(hour: Calendar.current.component(.hour, from: now))
        let accent = daypartColor(part)
        return VStack(spacing: 10) {
            VStack(spacing: 0) {
                Text(clockText(now))
                    .font(.system(size: 104, weight: .ultraLight).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                    .animation(.smooth(duration: 0.9), value: clockText(now))
                    .shadow(color: accent.opacity(0.35), radius: 24)
                Text(dayText(now))
                    .font(.system(size: 18))
                    .foregroundStyle(.white.opacity(0.72))
            }
            .padding(.top, 20)
            .allowsHitTesting(false)
            .modifier(Entrance(shown: shown, delay: 0, still: reduceMotion))
            Spacer()
            if !searching {
                WeatherCard(hours: model.forecast, accent: accent, locationDenied: model.locationDenied,
                            failed: model.weatherFailed, openSettings: openSettings)
                    .modifier(Entrance(shown: shown, delay: 0.25, still: reduceMotion))
                WorkCard(shift: model.shift, accent: accent, calendarDenied: model.calendarDenied,
                         openSettings: openSettings)
                    .modifier(Entrance(shown: shown, delay: 0.38, still: reduceMotion))
            }
            HStack(spacing: 10) {
                TextField("Bei Google suchen", text: $query)
                    .focused($searching)
                    .submitLabel(.search)
                    .onSubmit(search)
                    .padding(.horizontal, 20)
                    .frame(height: 54)
                    .glassEffect(.regular, in: Capsule())
                Button { openURL(claude) } label: {
                    Text("Claude fragen")
                        .padding(.horizontal, 20)
                        .frame(height: 54)
                        .glassEffect(.regular.interactive(), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .font(.system(size: 17))
            .modifier(Entrance(shown: shown, delay: 0.5, still: reduceMotion))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .animation(.smooth, value: searching)
        .background {
            LandscapeView(daypart: part, rainy: model.forecast.first?.isWet ?? false, still: reduceMotion,
                          paused: scenePhase != .active, onTap: { searching = false })
                .background(Color.ground)
                .ignoresSafeArea()
                .ignoresSafeArea(.keyboard)
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }

    private func search() {
        guard let url = googleURL(for: query) else { return }
        openURL(url)
        query = ""
    }
}

private struct Entrance: ViewModifier {
    let shown: Bool
    let delay: Double
    let still: Bool

    func body(content: Content) -> some View {
        content
            .opacity(shown || still ? 1 : 0)
            .offset(y: shown || still ? 0 : 26)
            .blur(radius: shown || still ? 0 : 8)
            .animation(.smooth(duration: 1.1).delay(delay), value: shown)
    }
}

private struct Pending: Equatable {
    let route: Route?
    let active: Bool
}
