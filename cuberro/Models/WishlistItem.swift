//
//  WishlistItem.swift
//  cuberro
//

import Foundation

struct WishlistItem: Identifiable, Codable, Equatable, Hashable {
    /// Prefer Mongo product id when synced; fall back to product URL for guest saves.
    var id: String { (productId?.isEmpty == false ? productId! : productURL) }

    var productId: String?
    let name: String
    let imageURL: String?
    let productURL: String
    let price: String?
    let savedAt: Date

    init(
        productId: String? = nil,
        name: String,
        imageURL: String?,
        productURL: String,
        price: String?,
        savedAt: Date = .now
    ) {
        self.productId = productId
        self.name = name
        self.imageURL = imageURL
        self.productURL = productURL
        self.price = price
        self.savedAt = savedAt
    }

    var slugOrIdFromURL: String? {
        Self.productSlug(from: productURL)
    }

    static func productSlug(from urlString: String) -> String? {
        guard let url = URL(string: urlString) else { return nil }
        return productSlug(from: url)
    }

    static func productSlug(from url: URL) -> String? {
        let parts = url.path.split(separator: "/").map(String.init)
        guard let index = parts.firstIndex(of: "products"), index + 1 < parts.count else {
            return nil
        }
        let value = parts[index + 1].trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
