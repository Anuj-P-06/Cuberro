//
//  CatalogService.swift
//  cuberro
//

import Foundation

struct CatalogQuery: Hashable, Identifiable {
    var categorySlug: String? = nil
    var search: String? = nil
    var page: Int = 1
    var limit: Int = 24
    var sort: String = "popular"

    var id: String {
        [
            categorySlug ?? "",
            search ?? "",
            String(limit),
            sort,
        ].joined(separator: "|")
    }

    var title: String {
        if let search, !search.isEmpty { return "Search" }
        if let categorySlug, !categorySlug.isEmpty { return categorySlug }
        return "All products"
    }
}

enum CatalogService {
    struct Page {
        let products: [CatalogProduct]
        let page: Int
        let totalPages: Int
        let total: Int

        var canLoadMore: Bool { page < totalPages }
    }

    static func fetchProduct(slugOrId: String) async throws -> CatalogProduct {
        let trimmed = slugOrId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw URLError(.badURL) }
        let dto: CatalogProductDTO = try await StorefrontAPI.get("products/\(trimmed)")
        guard let product = dto.normalized() else {
            throw URLError(.cannotDecodeContentData)
        }
        return product
    }

    static func fetchProducts(_ query: CatalogQuery) async throws -> Page {
        var items: [URLQueryItem] = [
            URLQueryItem(name: "page", value: String(query.page)),
            URLQueryItem(name: "limit", value: String(query.limit)),
            URLQueryItem(name: "sort", value: query.sort),
        ]
        if let categorySlug = query.categorySlug?.trimmingCharacters(in: .whitespacesAndNewlines),
           !categorySlug.isEmpty {
            items.append(URLQueryItem(name: "category", value: categorySlug))
        }
        if let search = query.search?.trimmingCharacters(in: .whitespacesAndNewlines),
           !search.isEmpty {
            items.append(URLQueryItem(name: "search", value: search))
        }

        let payload: CatalogProductsPage = try await StorefrontAPI.get("products", query: items)
        var seen = Set<String>()
        let products = payload.items.compactMap { $0.normalized() }.filter { seen.insert($0.id).inserted }
        let page = payload.pagination?.page ?? query.page
        let totalPages = max(payload.pagination?.totalPages ?? 1, 1)
        let total = payload.pagination?.total ?? products.count
        return Page(products: products, page: page, totalPages: totalPages, total: total)
    }
}
