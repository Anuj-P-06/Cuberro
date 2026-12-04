//
//  AuthUser.swift
//  cuberro
//

import Foundation

struct AuthUser: Codable, Equatable, Hashable {
    let id: String?
    let name: String?
    let email: String?
    let phone: String?

    var displayName: String {
        if let name, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return name
        }
        if let email, !email.isEmpty { return email }
        if let phone, !phone.isEmpty { return phone }
        return "Cuberro member"
    }
}

struct AuthSessionPayload: Codable {
    let token: String?
    let user: AuthUserDTO?
}

struct AuthUserDTO: Codable {
    let id: String?
    let _id: String?
    let name: String?
    let email: String?
    let phone: String?

    init(id: String? = nil, _id: String? = nil, name: String?, email: String?, phone: String?) {
        self.id = id
        self._id = _id
        self.name = name
        self.email = email
        self.phone = phone
    }

    /// Lenient: a single unexpected field type (e.g. numeric phone or id)
    /// must not make the whole profile fail to load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func string(_ key: CodingKeys) -> String? {
            if let value = try? c.decodeIfPresent(String.self, forKey: key) { return value }
            if let value = try? c.decodeIfPresent(Int.self, forKey: key) { return String(value) }
            if let value = try? c.decodeIfPresent(Double.self, forKey: key) { return String(value) }
            return nil
        }
        id = string(.id)
        _id = string(._id)
        name = string(.name)
        email = string(.email)
        phone = string(.phone)
    }

    private enum CodingKeys: String, CodingKey {
        case id, _id, name, email, phone
    }

    func normalized() -> AuthUser {
        AuthUser(
            id: _id ?? id,
            name: name,
            email: email,
            phone: phone
        )
    }
}

struct AuthProfilePayload: Codable {
    let user: AuthUserDTO?
}

/// `/users/me` may return `{ user: {...} }` or the user object directly.
struct FlexibleUserPayload: Decodable {
    let user: AuthUser

    init(from decoder: Decoder) throws {
        if let container = try? decoder.container(keyedBy: CodingKeys.self),
           let dto = try container.decodeIfPresent(AuthUserDTO.self, forKey: .user) {
            user = dto.normalized()
            return
        }
        user = try AuthUserDTO(from: decoder).normalized()
    }

    private enum CodingKeys: String, CodingKey {
        case user
    }
}
