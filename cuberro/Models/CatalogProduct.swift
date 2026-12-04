//
//  CatalogProduct.swift
//  cuberro
//

import Foundation

struct CatalogProduct: Identifiable, Hashable, Codable {
    let id: String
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
        return URL(string: "/products/\(id)", relativeTo: CuberroTheme.baseURL)!.absoluteURL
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
    let badge: String?
    let category: CatalogCategoryRef?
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
        let resolvedID = (_id ?? id ?? slug ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !resolvedID.isEmpty else { return nil }

        let resolvedName = (name ?? title ?? "Product").trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = price ?? salePrice ?? 0
        let was = wasPrice ?? mrp ?? originalPrice

        let primaryMedia = media?.first(where: { $0.isPrimary == true })?.url
            ?? media?.first?.url
        let imageString = primaryMedia ?? image ?? imageUrl ?? thumbnail
        let imageURL = imageString.flatMap { URL(string: $0) }

        let categoryName: String? = {
            if let category {
                return category.name
            }
            return nil
        }()

        return CatalogProduct(
            id: resolvedID,
            name: resolvedName.isEmpty ? "Product" : resolvedName,
            slug: slug,
            price: amount,
            wasPrice: was,
            imageURL: imageURL,
            badge: badge,
            category: categoryName,
            variant: variant ?? color
        )
    }
}

extension CatalogProductDTO {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        _id = try container.decodeIfPresent(String.self, forKey: ._id)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        slug = try container.decodeIfPresent(String.self, forKey: .slug)
        price = try Self.decodeFlexibleDouble(container, forKey: .price)
        salePrice = try Self.decodeFlexibleDouble(container, forKey: .salePrice)
        wasPrice = try Self.decodeFlexibleDouble(container, forKey: .wasPrice)
        mrp = try Self.decodeFlexibleDouble(container, forKey: .mrp)
        originalPrice = try Self.decodeFlexibleDouble(container, forKey: .originalPrice)
        imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        image = try container.decodeIfPresent(String.self, forKey: .image)
        thumbnail = try container.decodeIfPresent(String.self, forKey: .thumbnail)
        badge = try container.decodeIfPresent(String.self, forKey: .badge)
        variant = try container.decodeIfPresent(String.self, forKey: .variant)
        color = try container.decodeIfPresent(String.self, forKey: .color)
        media = try container.decodeIfPresent([CatalogMediaDTO].self, forKey: .media)

        if let object = try? container.decode(CatalogCategoryRef.self, forKey: .category) {
            category = object
        } else if let name = try? container.decode(String.self, forKey: .category) {
            category = CatalogCategoryRef(name: name)
        } else {
            category = nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, _id, name, title, slug, price, salePrice, wasPrice, mrp, originalPrice
        case imageUrl, image, thumbnail, badge, category, variant, color, media
    }

    private static func decodeFlexibleDouble(
        _ container: KeyedDecodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) throws -> Double? {
        if let value = try container.decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        if let value = try container.decodeIfPresent(Int.self, forKey: key) {
            return Double(value)
        }
        if let value = try container.decodeIfPresent(String.self, forKey: key) {
            return Double(value)
        }
        return nil
    }
}
