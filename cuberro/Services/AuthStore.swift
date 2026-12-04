//
//  AuthStore.swift
//  cuberro
//

import Foundation
import Observation

@Observable
final class AuthStore {
    private let storageKey = "cuberro.client.auth"

    private(set) var token: String?
    private(set) var user: AuthUser?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// Set when `/users/me` could not be loaded (shown on the My account screen).
    private(set) var profileError: String?
    private(set) var isRefreshingProfile = false

    var isAuthenticated: Bool { token?.isEmpty == false }

    init() {
        restore()
        StorefrontAPI.tokenProvider = { [weak self] in self?.token }
    }

    @MainActor
    func login(email: String, password: String) async -> Bool {
        await login(identifier: email, isMobile: false, password: password)
    }

    @MainActor
    func login(identifier: String, isMobile: Bool, password: String) async -> Bool {
        let trimmed = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !password.isEmpty else {
            errorMessage = isMobile
                ? "Enter your mobile number and password."
                : "Enter your email and password."
            return false
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let body = LoginBody(
                email: isMobile ? nil : trimmed,
                phone: isMobile ? trimmed : nil,
                password: password
            )
            let payload: AuthSessionPayload = try await StorefrontAPI.post(
                "auth/login",
                body: body,
                authenticated: false
            )
            guard let token = payload.token, !token.isEmpty else {
                errorMessage = "Login failed."
                return false
            }
            self.token = token
            self.user = payload.user?.normalized()
            persist()
            await refreshProfile()
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Login failed."
            return false
        }
    }

    @MainActor
    func logout() async {
        if token != nil {
            struct Empty: Encodable {}
            _ = try? await StorefrontAPI.post(
                "auth/logout",
                body: Empty(),
                authenticated: true,
                as: StorefrontAPI.EmptyData.self
            )
        }
        clearSession()
        await WebSessionBridge.clearWebsiteSession()
    }

    /// The user signed in on cuberro.com inside a web view; adopt that session
    /// so native screens (orders, wishlist, My account) match the website.
    @MainActor
    func adoptWebSession(token newToken: String, userJSON: String?) async {
        guard !newToken.isEmpty, newToken != token else { return }
        token = newToken
        if let userJSON, let data = userJSON.data(using: .utf8),
           let dto = try? JSONDecoder().decode(AuthUserDTO.self, from: data) {
            user = dto.normalized()
        }
        persist()
        await refreshProfile()
    }

    /// The website dropped its stored session. That happens on an explicit
    /// sign-out or account deletion, but also when the site's own start-up
    /// check hits a network error. Only sign the app out if the session is
    /// really no longer valid.
    @MainActor
    func reconcileAfterWebSignOut() async {
        guard isAuthenticated else { return }
        do {
            let payload: FlexibleUserPayload = try await StorefrontAPI.get("users/me", authenticated: true)
            user = payload.user
            persist()
            return
        } catch let error as StorefrontAPI.APIError where error.isUnauthorized {
            // Server rejected the session; try a refresh before giving up.
        } catch {
            return // Offline / 5xx host issue: keep the app session.
        }
        if await refreshToken(), await refreshProfile() { return }
        clearSession()
    }

    /// Returns `nil` on success, or a user-facing error message if saving failed.
    @MainActor
    func updateProfile(name: String, phone: String) async -> String? {
        struct Body: Encodable {
            let name: String
            let phone: String
        }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return "Enter your name."
        }
        do {
            let payload: FlexibleUserPayload = try await StorefrontAPI.patch(
                "users/me",
                body: Body(name: trimmedName, phone: trimmedPhone)
            )
            user = payload.user
            profileError = nil
            persist()
            return nil
        } catch {
            return (error as? LocalizedError)?.errorDescription ?? "Couldn’t save your details."
        }
    }

    @MainActor
    func bootstrap() async {
        guard token != nil else { return }
        isRefreshingProfile = true
        defer { isRefreshingProfile = false }
        do {
            let payload: FlexibleUserPayload = try await StorefrontAPI.get(
                "users/me",
                authenticated: true
            )
            self.user = payload.user
            profileError = nil
            persist()
        } catch let error as StorefrontAPI.APIError where error.isUnauthorized {
            let refreshed = await refreshToken()
            if refreshed {
                _ = await refreshProfile()
            } else {
                clearSession()
            }
        } catch {
            // Offline or temporary server error: keep the saved session so the user isn't logged out.
        }
    }

    @MainActor
    @discardableResult
    func refreshProfile() async -> Bool {
        guard token != nil else { return false }
        isRefreshingProfile = true
        defer { isRefreshingProfile = false }
        do {
            let payload: FlexibleUserPayload = try await StorefrontAPI.get(
                "users/me",
                authenticated: true
            )
            self.user = payload.user
            profileError = nil
            persist()
            return true
        } catch {
            profileError = (error as? LocalizedError)?.errorDescription ?? "Couldn’t load your account."
            return false
        }
    }

    @MainActor
    private func refreshToken() async -> Bool {
        struct Empty: Encodable {}
        do {
            let payload: AuthSessionPayload = try await StorefrontAPI.post(
                "auth/refresh",
                body: Empty(),
                authenticated: true
            )
            guard let token = payload.token, !token.isEmpty else { return false }
            self.token = token
            persist()
            return true
        } catch {
            return false
        }
    }

    private func clearSession() {
        token = nil
        user = nil
        errorMessage = nil
        profileError = nil
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    private func persist() {
        guard let token else {
            UserDefaults.standard.removeObject(forKey: storageKey)
            return
        }
        let payload = PersistedAuth(token: token, user: user)
        if let data = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func restore() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode(PersistedAuth.self, from: data)
        else { return }
        token = saved.token
        user = saved.user
    }

    private struct LoginBody: Encodable {
        let email: String?
        let phone: String?
        let password: String
    }

    private struct PersistedAuth: Codable {
        let token: String
        let user: AuthUser?
    }
}
