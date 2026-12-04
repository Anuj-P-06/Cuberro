//
//  StoreSettingsStore.swift
//  cuberro
//

import Foundation
import Observation

@Observable
final class StoreSettingsStore {
    /// Matches frontend `VITE_API_BASE_URL` + `/api/v1`.
    private let settingsURL = URL(string: "https://cuberro-backend.onrender.com/api/v1/store/settings")!
    private let fallbackSettingsURL = URL(string: "https://cuberro.com/api/v1/store/settings")!

    private(set) var settings: StoreSettings?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var lastLoadedAt: Date?

    var heroVideoURL: URL {
        (settings ?? StoreSettings()).resolvedHeroVideoURL()
    }

    @MainActor
    func loadIfNeeded(force: Bool = false) async {
        if !force, settings != nil, let lastLoadedAt, Date().timeIntervalSince(lastLoadedAt) < 60 {
            return
        }
        await refresh()
    }

    @MainActor
    func refresh() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            settings = try await fetchSettings()
            lastLoadedAt = Date()
        } catch {
            errorMessage = error.localizedDescription
            // Keep prior settings if we have them; otherwise empty settings use /hero.mp4 fallback.
            if settings == nil {
                settings = StoreSettings()
            }
        }
    }

    private func fetchSettings() async throws -> StoreSettings {
        do {
            return try await fetchSettings(from: settingsURL)
        } catch {
            return try await fetchSettings(from: fallbackSettingsURL)
        }
    }

    private func fetchSettings(from url: URL) async throws -> StoreSettings {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ... 299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(StoreSettingsResponse.self, from: data)
        if decoded.success == false {
            throw URLError(.cannotParseResponse)
        }
        return decoded.data ?? StoreSettings()
    }
}
