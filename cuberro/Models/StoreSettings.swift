//
//  StoreSettings.swift
//  cuberro
//

import Foundation

struct StoreSettings: Codable, Equatable {
    var brandName: String?
    var publicWebsiteUrl: String?
    var heroVideoUrl: String?
    var heroVideoContentType: String?
    var adVideoUrl: String?
    var adVideoContentType: String?

    init(
        brandName: String? = nil,
        publicWebsiteUrl: String? = nil,
        heroVideoUrl: String? = nil,
        heroVideoContentType: String? = nil,
        adVideoUrl: String? = nil,
        adVideoContentType: String? = nil
    ) {
        self.brandName = brandName
        self.publicWebsiteUrl = publicWebsiteUrl
        self.heroVideoUrl = heroVideoUrl
        self.heroVideoContentType = heroVideoContentType
        self.adVideoUrl = adVideoUrl
        self.adVideoContentType = adVideoContentType
    }

    /// Resolves the admin hero video, matching web fallback to `/hero.mp4`.
    /// Relative paths resolve against the storefront host (same as the website),
    /// not `publicWebsiteUrl`, which may point at a marketing domain.
    func resolvedHeroVideoURL(siteBase: URL = CuberroTheme.baseURL) -> URL {
        let raw = heroVideoUrl?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let candidate = raw.isEmpty ? "/hero.mp4" : raw
        return Self.resolveMediaURL(candidate, siteBase: siteBase)
    }

    static func resolveMediaURL(_ raw: String, siteBase: URL) -> URL {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let absolute = URL(string: trimmed), let scheme = absolute.scheme, !scheme.isEmpty {
            return absolute
        }

        return URL(string: trimmed, relativeTo: siteBase)?.absoluteURL
            ?? siteBase.appendingPathComponent("hero.mp4")
    }
}

struct StoreSettingsResponse: Codable {
    let success: Bool?
    let data: StoreSettings?
    let message: String?
}
