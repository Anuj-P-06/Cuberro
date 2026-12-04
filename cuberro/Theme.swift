//
//  Theme.swift
//  cuberro
//

import SwiftUI

enum CuberroTheme {
    /// Matches site theme-color (#4DB395).
    static let accent = Color(red: 77 / 255, green: 179 / 255, blue: 149 / 255)
    static let accentDeep = Color(red: 45 / 255, green: 130 / 255, blue: 108 / 255)
    static let background = Color(red: 247 / 255, green: 251 / 255, blue: 249 / 255)
    static let surface = Color.white
    static let textPrimary = Color(red: 28 / 255, green: 36 / 255, blue: 34 / 255)
    static let textSecondary = Color(red: 90 / 255, green: 102 / 255, blue: 98 / 255)
    static let baseURL = URL(string: "https://cuberro.com")!

    static var appVersionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Version \(version) (\(build))"
    }

    static func shopSearchURL(query: String) -> URL {
        var components = URLComponents(url: baseURL.appendingPathComponent("shop"), resolvingAgainstBaseURL: false)!
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            components.queryItems = [URLQueryItem(name: "q", value: trimmed)]
        }
        return components.url ?? baseURL.appendingPathComponent("shop")
    }

    static func isProductURL(_ url: URL?) -> Bool {
        guard let url else { return false }
        return url.path.lowercased().contains("/products/")
    }
}
