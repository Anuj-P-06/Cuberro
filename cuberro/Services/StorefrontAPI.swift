//
//  StorefrontAPI.swift
//  cuberro
//

import Foundation

enum StorefrontAPI {
    static let primaryBase = URL(string: "https://cuberro-backend.onrender.com/api/v1")!
    static let fallbackBase = URL(string: "https://cuberro.com/api/v1")!

    /// Injected by `AuthStore` so authenticated calls can send the JWT.
    static var tokenProvider: () -> String? = { nil }

    struct Envelope<T: Decodable>: Decodable {
        let success: Bool?
        let data: T?
        let message: String?
    }

    struct EmptyData: Decodable {}

    struct APIError: Error, LocalizedError {
        let message: String
        let statusCode: Int?

        init(message: String, statusCode: Int? = nil) {
            self.message = message
            self.statusCode = statusCode
        }

        var errorDescription: String? { message }
        var isUnauthorized: Bool { statusCode == 401 || statusCode == 403 }
        var isClientError: Bool {
            guard let statusCode else { return false }
            return (400 ... 499).contains(statusCode)
        }
    }

    static func get<T: Decodable>(
        _ path: String,
        query: [URLQueryItem] = [],
        authenticated: Bool = false,
        as type: T.Type = T.self
    ) async throws -> T {
        try await send(
            path,
            method: "GET",
            query: query,
            body: nil as EmptyBody?,
            authenticated: authenticated,
            as: type
        )
    }

    static func post<Body: Encodable, T: Decodable>(
        _ path: String,
        body: Body,
        authenticated: Bool = false,
        as type: T.Type = T.self
    ) async throws -> T {
        try await send(
            path,
            method: "POST",
            query: [],
            body: body,
            authenticated: authenticated,
            as: type
        )
    }

    static func patch<Body: Encodable, T: Decodable>(
        _ path: String,
        body: Body,
        authenticated: Bool = true,
        as type: T.Type = T.self
    ) async throws -> T {
        try await send(
            path,
            method: "PATCH",
            query: [],
            body: body,
            authenticated: authenticated,
            as: type
        )
    }

    static func delete<T: Decodable>(
        _ path: String,
        authenticated: Bool = true,
        as type: T.Type = T.self
    ) async throws -> T {
        try await send(
            path,
            method: "DELETE",
            query: [],
            body: nil as EmptyBody?,
            authenticated: authenticated,
            as: type
        )
    }

    private struct EmptyBody: Encodable {}

    private static func send<Body: Encodable, T: Decodable>(
        _ path: String,
        method: String,
        query: [URLQueryItem],
        body: Body?,
        authenticated: Bool,
        as type: T.Type
    ) async throws -> T {
        do {
            return try await send(
                path,
                method: method,
                query: query,
                body: body,
                authenticated: authenticated,
                base: primaryBase,
                as: type
            )
        } catch let error as APIError where error.isClientError || error.statusCode == nil {
            // Don't hide real auth/validation errors behind a second host retry.
            throw error
        } catch {
            // Network / host / 5xx server issues: try the public site API proxy.
            return try await send(
                path,
                method: method,
                query: query,
                body: body,
                authenticated: authenticated,
                base: fallbackBase,
                as: type
            )
        }
    }

    private static func send<Body: Encodable, T: Decodable>(
        _ path: String,
        method: String,
        query: [URLQueryItem],
        body: Body?,
        authenticated: Bool,
        base: URL,
        as type: T.Type
    ) async throws -> T {
        let cleaned = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        var endpoint = base
        for part in cleaned.split(separator: "/") {
            endpoint.appendPathComponent(String(part))
        }
        guard var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if authenticated, let token = tokenProvider(), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body {
            request.httpBody = try JSONEncoder().encode(body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        if !(200 ... 299).contains(http.statusCode) {
            if let envelope = try? JSONDecoder().decode(Envelope<EmptyData>.self, from: data),
               let message = envelope.message,
               !message.isEmpty {
                throw APIError(message: message, statusCode: http.statusCode)
            }
            throw APIError(
                message: HTTPURLResponse.localizedString(forStatusCode: http.statusCode),
                statusCode: http.statusCode
            )
        }

        // Successful no-content / null-data responses (e.g. logout).
        if T.self == EmptyData.self {
            if let envelope = try? JSONDecoder().decode(Envelope<EmptyData>.self, from: data),
               envelope.success == false {
                throw APIError(message: envelope.message ?? "Request failed")
            }
            return EmptyData() as! T
        }

        let envelope = try JSONDecoder().decode(Envelope<T>.self, from: data)
        if envelope.success == false {
            throw APIError(message: envelope.message ?? "Request failed")
        }
        guard let payload = envelope.data else {
            throw APIError(message: envelope.message ?? "Empty response")
        }
        return payload
    }
}
