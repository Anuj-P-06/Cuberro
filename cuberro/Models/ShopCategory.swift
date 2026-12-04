//
//  ShopCategory.swift
//  cuberro
//

import Foundation

struct ShopCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let path: String
    let imagePath: String
    /// Slug for `GET /api/v1/products?category=`
    let apiSlug: String?

    var url: URL {
        URL(string: path, relativeTo: CuberroTheme.baseURL)!.absoluteURL
    }

    var imageURL: URL {
        URL(string: imagePath, relativeTo: CuberroTheme.baseURL)!.absoluteURL
    }

    var catalogQuery: CatalogQuery {
        CatalogQuery(categorySlug: apiSlug)
    }

    /// Homepage “Shop by category” tiles (live site).
    static let all: [ShopCategory] = [
        .init(id: "pushchairs", title: "Pushchairs & Travel", path: "/collections/pushchairs", imagePath: "/shop-tiles/pushchairs.webp", apiSlug: "pushchairs-travel"),
        .init(id: "nursery", title: "Nursery Furniture", path: "/collections/baby-furniture", imagePath: "/shop-tiles/nursery.webp", apiSlug: "nursery-furniture"),
        .init(id: "feeding", title: "Feeding & Weaning", path: "/collections/feeding-weaning", imagePath: "/shop-tiles/feeding.webp", apiSlug: "feeding-weaning"),
        .init(id: "car-seats", title: "Car Seats", path: "/collections/car-seats", imagePath: "/shop-tiles/car-seats.webp", apiSlug: "car-seats"),
        .init(id: "bath", title: "Bath & Baby Care", path: "/collections/bath-time-baby-care-essentials", imagePath: "/shop-tiles/bath.webp", apiSlug: "bath-baby-care"),
        .init(id: "clothing", title: "Clothing", path: "/pages/clothing", imagePath: "/shop-tiles/clothing.webp", apiSlug: "clothing"),
        .init(id: "toys", title: "Toys", path: "/pages/toy-shop", imagePath: "/shop-tiles/toys.webp", apiSlug: "toys"),
        .init(id: "gifting", title: "Gifting", path: "/pages/baby-gifting", imagePath: "/shop-tiles/gifting.webp", apiSlug: "gifting"),
        .init(id: "nursery-interiors", title: "Nursery Interiors", path: "/pages/nursery-interiors", imagePath: "/shop-tiles/nursery-interiors.webp", apiSlug: "nursery-interiors"),
    ]
}
