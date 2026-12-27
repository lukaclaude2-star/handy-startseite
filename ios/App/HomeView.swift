import LinienCore
import SwiftUI

struct HomeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    @State private var query = ""
    @FocusState private var searching: Bool
    @State private var pending: Route?

    private let claude = URL(string: "https://claude.ai/new")!

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                VStack(alignment: .leading, spacing: 4) {
                    Text(clockText(timeline.date))
                        .font(.system(size: 108, weight: .ultraLight).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(dayText(timeline.date))
                        .font(.system(size: 17))
                        .foregroundStyle(Color.dateText)
                }
            }
            Spacer()
            TextField("Bei Google suchen", text: $query)
                .focused($searching)
                .submitLabel(.search)
                .onSubmit(search)
                .modifier(Panel())
            Button { openURL(claude) } label: {
                Text("Claude fragen").frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .modifier(Panel())
        }
        .foregroundStyle(Color.text)
        .padding(.horizontal, 26)
        .padding(.vertical, 24)
        .background {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || scenePhase != .active)) { timeline in
                LinesView(phase: reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate / 14)
            }
            .background(Color.ground)
            .ignoresSafeArea()
            .ignoresSafeArea(.keyboard)
            .onTapGesture { searching = false }
        }
        .onOpenURL { pending = route(for: $0) }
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

    private func search() {
        guard let url = googleURL(for: query) else { return }
        openURL(url)
        query = ""
    }
}

private struct Pending: Equatable {
    let route: Route?
    let active: Bool
}

private struct Panel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(size: 17))
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(Color.ground.opacity(0.84), in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.border))
    }
}
