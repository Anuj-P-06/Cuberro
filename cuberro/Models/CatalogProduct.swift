//
//  CatalogProduct.swift
//  cuberro
//

import Foundation

struct CatalogProduct: Identifiable, Hashable, Codable {
    /// Unique per listing row (`listKey` / variant key) so SwiftUI `LazyVGrid`
    /// never collapses multiple color variants of the same product into blank slots.
    let id: String
    /// Parent Mongo product `_id` (used for wishlist sync and product URLs).
    let productId: String
    let name: String
    let slug: String?
    let price: Double
    let wasPrice: Double?
    let imageURL: URL?
    let badge: String?
    let category: String?
    let variant: String?

    var formattedPrice: String {
        if price <= 0 {
            return "See details"
        }
        return Self.gbpFormatter.string(from: NSNumber(value: price)) ?? String(format: "£%.2f", price)
    }

    var formattedWasPrice: String? {
        guard let wasPrice, wasPrice > price, wasPrice > 0 else { return nil }
        return Self.gbpFormatter.string(from: NSNumber(value: wasPrice))
    }

    var webURL: URL {
        if let slug, !slug.isEmpty {
            return URL(string: "/products/\(slug)", relativeTo: CuberroTheme.baseURL)!.absoluteURL
        }
        return URL(string: "/products/\(productId)", relativeTo: CuberroTheme.baseURL)!.absoluteURL
    }

    private static let gbpFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "GBP"
        formatter.locale = Locale(identifier: "en_GB")
        return formatter
    }()
}

struct CatalogProductsPage: Decodable {
    let items: [CatalogProductDTO]
    let pagination: CatalogPagination?
}

struct CatalogPagination: Decodable {
    let page: Int?
    let limit: Int?
    let total: Int?
    let totalPages: Int?
}

/// Raw API product row before normalizing for the UI.
struct CatalogProductDTO: Decodable {
    let id: String?
    let _id: String?
    let listKey: String?
    let listVariantId: String?
    let sku: String?
    let name: String?
    let title: String?
    let slug: String?
    let price: Double?
    let salePrice: Double?
    let wasPrice: Double?
    let mrp: Double?
    let originalPrice: Double?
    let imageUrl: String?
    let image: String?
    let thumbnail: String?
    let thumbnailUrl: String?
    let badge: String?
    let category: CatalogCategoryRef?
    let variantLabel: String?
    let variant: String?
    let color: String?
    let media: [CatalogMediaDTO]?

    struct CatalogCategoryRef: Decodable {
        let name: String?
        // API sometimes returns category as a plain string — handled in init(from:)
    }

    struct CatalogMediaDTO: Decodable {
        let url: String?
        let isPrimary: Bool?
    }

    func normalized() -> CatalogProduct? {
        let resolvedProductID = (_id ?? id ?? slug ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !resolvedProductID.isEmpty else { return nil }

        let resolvedName = (name ?? title ?? "Product").trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = price ?? salePrice ?? 0
        let was = wasPrice ?? mrp ?? originalPrice

        func nonEmpty(_ value: String?) -> String? {
            guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
                return nil
            }
            return trimmed
        }

        // Prefer the variant row's own `imageUrl` / `image` over generic gallery `media`.
        let primaryMedia = nonEmpty(media?.first(where: { $0.isPrimary == true })?.url)
            ?? nonEmpty(media?.first?.url)
        let imageString = nonEmpty(imageUrl)
            ?? nonEmpty(image)
            ?? primaryMedia
            ?? nonEmpty(thumbnailUrl)
            ?? nonEmpty(thumbnail)
        let imageURL = imageString.map { StoreSettings.resolveMediaURL($0, siteBase: CuberroTheme.baseURL) }

        let resolvedVariant = nonEmpty(variantLabel) ?? nonEmpty(variant) ?? nonEmpty(color)

        // Guarantee a strictly unique `id` per variant card in SwiftUI grids.
        let uniqueRowID: String = {
            if let key = nonEmpty(listKey) { return key }
            if let varId = nonEmpty(listVariantId) { return "\(resolvedProductID):\(varId)" }
            let extra = [nonEmpty(sku), resolvedVariant, imageString].compactMap { $0 }.joined(separator: "|")
            return extra.isEmpty ? resolvedProductID : "\(resolvedProductID):\(extra)"
        }()

        return CatalogProduct(
            id: uniqueRowID,
            productId: resolvedProductID,
            name: resolvedName.isEmpty ? "Product" : resolvedName,
            slug: nonEmpty(slug),
            price: amount,
            wasPrice: was,
            imageURL: imageURL,
            badge: nonEmpty(badge),
            category: category?.name,
            variant: resolvedVariant
        )
    }
}

extension CatalogProductDTO {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(String.self, forKey: .id)
        _id = try? container.decodeIfPresent(String.self, forKey: ._id)
        listKey = try? container.decodeIfPresent(String.self, forKey: .listKey)
        listVariantId = try? container.decodeIfPresent(String.self, forKey: .listVariantId)
        sku = try? container.decodeIfPresent(String.self, forKey: .sku)
        name = try? container.decodeIfPresent(String.self, forKey: .name)
        title = try? container.decodeIfPresent(String.self, forKey: .title)
        slug = try? container.decodeIfPresent(String.self, forKey: .slug)
        price = Self.decodeFlexibleDouble(container, forKey: .price)
        salePrice = Self.decodeFlexibleDouble(container, forKey: .salePrice)
        wasPrice = Self.decodeFlexibleDouble(container, forKey: .wasPrice)
        mrp = Self.decodeFlexibleDouble(container, forKey: .mrp)
        originalPrice = Self.decodeFlexibleDouble(container, forKey: .originalPrice)
        imageUrl = try? container.decodeIfPresent(String.self, forKey: .imageUrl)
        image = try? container.decodeIfPresent(String.self, forKey: .image)
        thumbnail = try? container.decodeIfPresent(String.self, forKey: .thumbnail)
        thumbnailUrl = try? container.decodeIfPresent(String.self, forKey: .thumbnailUrl)
        badge = try? container.decodeIfPresent(String.self, forKey: .badge)
        variantLabel = try? container.decodeIfPresent(String.self, forKey: .variantLabel)
        variant = try? container.decodeIfPresent(String.self, forKey: .variant)
        color = try? container.decodeIfPresent(String.self, forKey: .color)
        media = try? container.decodeIfPresent([CatalogMediaDTO].self, forKey: .media)

        if let object = try? container.decode(CatalogCategoryRef.self, forKey: .category) {
            category = object
        } else if let name = try? container.decode(String.self, forKey: .category) {
            category = CatalogCategoryRef(name: name)
        } else {
            category = nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, _id, listKey, listVariantId, sku, name, title, slug
        case price, salePrice, wasPrice, mrp, originalPrice
        case imageUrl, image, thumbnail, thumbnailUrl, badge, category
        case variantLabel, variant, color, media
    }

    private static func decodeFlexibleDouble(
        _ container: KeyedDecodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) -> Double? {
        if let value = try? container.decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        if let value = try? container.decodeIfPresent(Int.self, forKey: key) {
            return Double(value)
        }
        if let value = try? container.decodeIfPresent(String.self, forKey: key) {
            return Double(value)
        }
        return nil
    }
}
