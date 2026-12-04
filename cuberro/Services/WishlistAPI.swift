//
//  WishlistAPI.swift
//  cuberro
//

import Foundation

enum WishlistAPI {
    struct AddBody: Encodable {
        let productId: String
    }

    struct WishlistPayload: Decodable {
        let items: [WishlistItem]

        init(from decoder: Decoder) throws {
            if let array = try? decoder.singleValueContainer().decode([RemoteItem].self) {
                items = array.compactMap { $0.normalized() }
                return
            }

            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let wishlist = try container.decodeIfPresent(WishlistBox.self, forKey: .wishlist) {
                items = wishlist.items.compactMap { $0.normalized() }
            } else if let items = try container.decodeIfPresent([RemoteItem].self, forKey: .items) {
                self.items = items.compactMap { $0.normalized() }
            } else {
                items = []
            }
        }

        private enum CodingKeys: String, CodingKey {
            case wishlist, items
        }

        private struct WishlistBox: Decodable {
            let items: [RemoteItem]
        }
    }

    struct RemoteItem: Decodable {
        let productId: FlexibleProductRef?

        func normalized() -> WishlistItem? {
            guard let snap = productId?.snapshot else { return nil }
            return snap
        }
    }

    /// productId may be a string id or a populated product object.
    struct FlexibleProductRef: Decodable {
        let snapshot: WishlistItem?

        init(from decoder: Decoder) throws {
            if let id = try? decoder.singleValueContainer().decode(String.self), !id.isEmpty {
                snapshot = WishlistItem(
                    productId: id,
                    name: "Saved item",
                    imageURL: nil,
                    productURL: URL(string: "/products/\(id)", relativeTo: CuberroTheme.baseURL)!.absoluteURL.absoluteString,
                    price: nil
                )
                return
            }

            let container = try decoder.container(keyedBy: CodingKeys.self)
            let id = (try container.decodeIfPresent(String.self, forKey: ._id)
                ?? container.decodeIfPresent(String.self, forKey: .id)
                ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty else {
                snapshot = nil
                return
            }

            let name = (try container.decodeIfPresent(String.self, forKey: .name)
                ?? "Product").trimmingCharacters(in: .whitespacesAndNewlines)
            let slug = try container.decodeIfPresent(String.self, forKey: .slug)
            let image = try container.decodeIfPresent(String.self, forKey: .image)
                ?? container.decodeIfPresent(String.self, forKey: .imageUrl)
                ?? container.decodeIfPresent(String.self, forKey: .thumbnail)
            let priceValue = try container.decodeIfPresent(Double.self, forKey: .price)
                ?? (try container.decodeIfPresent(Int.self, forKey: .price)).map(Double.init)
            let price = priceValue.map { value -> String in
                if value <= 0 { return "See details" }
                return String(format: "£%.2f", value)
            }
            let path = slug?.isEmpty == false ? "/products/\(slug!)" : "/products/\(id)"
            let url = URL(string: path, relativeTo: CuberroTheme.baseURL)!.absoluteURL.absoluteString

            snapshot = WishlistItem(
                productId: id,
                name: name.isEmpty ? "Product" : name,
                imageURL: image,
                productURL: url,
                price: price
            )
        }

        private enum CodingKeys: String, CodingKey {
            case id, _id, name, slug, image, imageUrl, thumbnail, price
        }
    }

    static func fetchMine() async throws -> [WishlistItem] {
        let payload: WishlistPayload = try await StorefrontAPI.get(
            "wishlists/me",
            authenticated: true
        )
        return payload.items
    }

    static func addItem(productId: String) async throws {
        _ = try await StorefrontAPI.post(
            "wishlists/me/items",
            body: AddBody(productId: productId),
            authenticated: true,
            as: WishlistPayload.self
        )
    }

    static func removeItem(productId: String) async throws {
        _ = try await StorefrontAPI.delete(
            "wishlists/me/items/\(productId)",
            authenticated: true,
            as: StorefrontAPI.EmptyData.self
        )
    }
}
