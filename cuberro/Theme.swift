//
//  Theme.swift
//  cuberro
//

import SwiftUI

enum CuberroTheme {
    // MARK: - cuberro.com exact design tokens (index-B1OUzi2B.css)

    /// Primary page canvas (#FFFFFF).
    static let background = Color.white
    /// Warm editorial cream section background (#F7F4ED).
    static let cream = Color(red: 247 / 255, green: 244 / 255, blue: 237 / 255)
    /// Soft cream section gradient / subtle fill (#F8F7F3).
    static let creamSoft = Color(red: 248 / 255, green: 247 / 255, blue: 243 / 255)
    /// Warm cream hairline border (#E4DFD6).
    static let creamBorder = Color(red: 228 / 255, green: 223 / 255, blue: 214 / 255)
    /// Soft neutral image backdrop (#EBE8E2).
    static let surfaceSoft = Color(red: 235 / 255, green: 232 / 255, blue: 226 / 255)
    /// Card surface (#FFFFFF).
    static let surface = Color.white
    /// Crisp 1pt hairline border (#E5E5E5).
    static let border = Color(red: 229 / 255, green: 229 / 255, blue: 229 / 255)

    /// Primary charcoal text (#2F2F2F).
    static let textPrimary = Color(red: 47 / 255, green: 47 / 255, blue: 47 / 255)
    /// Secondary muted text (#6C6C6C).
    static let textSecondary = Color(red: 108 / 255, green: 108 / 255, blue: 108 / 255)
    /// Tertiary light gray (#9A9A9A).
    static let textMuted = Color(red: 154 / 255, green: 154 / 255, blue: 154 / 255)

    /// Boutique deep teal CTA & links (#00666B).
    static let accentDeep = Color(red: 0 / 255, green: 102 / 255, blue: 107 / 255)
    /// Brand mint highlight (#4DB394).
    static let accent = Color(red: 77 / 255, green: 179 / 255, blue: 148 / 255)
    /// Terracotta editorial eyebrow (#B85C38).
    static let terracotta = Color(red: 184 / 255, green: 92 / 255, blue: 56 / 255)
    /// Editorial charcoal primary button (#222222).
    static let charcoal = Color(red: 34 / 255, green: 34 / 255, blue: 34 / 255)

    /// Semantic status colors
    static let danger = Color(red: 180 / 255, green: 35 / 255, blue: 24 / 255)
    static let dangerSoft = Color(red: 253 / 255, green: 236 / 255, blue: 236 / 255)
    static let warning = Color(red: 154 / 255, green: 103 / 255, blue: 0 / 255)
    static let warningSoft = Color(red: 254 / 255, green: 245 / 255, blue: 231 / 255)
    static let successSoft = Color(red: 232 / 255, green: 245 / 255, blue: 240 / 255)

    /// Editorial sharp corner radius matching cuberro.com.
    static let radius: CGFloat = 2
    /// Comfortable max readable width on iPad / landscape.
    static let readableMaxWidth: CGFloat = 680

    static let baseURL = URL(string: "https://cuberro.com")!

    // MARK: - Typography helpers (Avenir Next + Georgia Serif)

    static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .medium: name = "AvenirNext-Medium"
        case .semibold, .bold, .heavy, .black: name = "AvenirNext-DemiBold"
        default: name = "AvenirNext-Regular"
        }
        return .custom(name, size: size, relativeTo: .body)
    }

    static func serif(_ size: CGFloat, italic: Bool = false) -> Font {
        let base = Font.custom("Georgia", size: size, relativeTo: .title2)
        return italic ? base.italic() : base
    }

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

// MARK: - Reusable Editorial Components

struct CuberroSectionKicker: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(CuberroTheme.ui(11, weight: .semibold))
            .tracking(1.4)
            .foregroundStyle(CuberroTheme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CuberroCard<Content: View>: View {
    var background: Color = CuberroTheme.surface
    var borderColor: Color = CuberroTheme.border
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: 1)
            )
    }
}

struct CuberroDivider: View {
    var body: some View {
        Rectangle()
            .fill(CuberroTheme.border)
            .frame(height: 1)
    }
}

struct CuberroPrimaryButtonStyle: ButtonStyle {
    var background: Color = CuberroTheme.charcoal
    var uppercase: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CuberroTheme.ui(13, weight: .semibold))
            .tracking(uppercase ? 1.2 : 0.3)
            .textCase(uppercase ? .uppercase : nil)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 16)
            .background(
                background.opacity(configuration.isPressed ? 0.85 : 1),
                in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
            )
    }
}

struct CuberroOutlineButtonStyle: ButtonStyle {
    var uppercase: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CuberroTheme.ui(13, weight: .semibold))
            .tracking(uppercase ? 1.2 : 0.3)
            .textCase(uppercase ? .uppercase : nil)
            .foregroundStyle(CuberroTheme.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                (configuration.isPressed ? CuberroTheme.cream : Color.white),
                in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                    .strokeBorder(CuberroTheme.textPrimary, lineWidth: 1)
            )
    }
}
