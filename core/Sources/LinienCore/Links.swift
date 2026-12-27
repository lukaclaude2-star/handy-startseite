import Foundation

public enum Route: Equatable {
    case search, claude
}

public func googleURL(for query: String) -> URL? {
    let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
    // Only unreserved characters stay, so "&", "#" and "+" reach Google as typed
    let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
    guard !text.isEmpty, let encoded = text.addingPercentEncoding(withAllowedCharacters: allowed) else { return nil }
    return URL(string: "https://www.google.com/search?q=" + encoded)
}

public func route(for url: URL) -> Route? {
    guard url.scheme == "linien" else { return nil }
    switch url.host {
    case "search": return .search
    case "claude": return .claude
    default: return nil
    }
}
