//
//  ProductGridView.swift
//  cuberro
//

import SwiftUI

struct ProductGridView: View {
    let title: String
    let query: CatalogQuery

    @State private var products: [CatalogProduct] = []
    @State private var page = 1
    @State private var totalPages = 1
    @State private var total = 0
    @State private var isLoading = false
    @State private var isLoadingMore = false
    @State private var errorMessage: String?
    @State private var selectedProduct: CatalogProduct?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        Group {
            if isLoading && products.isEmpty {
                ProgressView("Loading products…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage, products.isEmpty {
                ContentUnavailableView {
                    Label("Couldn’t load products", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Retry") {
                        Task { await reload() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(CuberroTheme.accentDeep)
                }
            } else if products.isEmpty {
                ContentUnavailableView {
                    Label("No products found", systemImage: "bag")
                } description: {
                    Text("Try another category or search.")
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(products) { product in
                            Button {
                                selectedProduct = product
                            } label: {
                                ProductCard(product: product)
                            }
                            .buttonStyle(.plain)
                            .onAppear {
                                if product.id == products.last?.id {
                                    Task { await loadMoreIfNeeded() }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 20)

                    if isLoadingMore {
                        ProgressView()
                            .padding(.bottom, 24)
                    } else if total > 0 {
                        Text("Showing \(products.count) of \(total)")
                            .font(.caption)
                            .foregroundStyle(CuberroTheme.textSecondary)
                            .padding(.bottom, 24)
                    }
                }
            }
        }
        .background(CuberroTheme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $selectedProduct) { product in
            InAppWebView(url: product.webURL, title: product.name)
        }
        .refreshable {
            await reload()
        }
        .task(id: query) {
            await reload()
        }
    }

    @MainActor
    private func reload() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            var first = query
            first.page = 1
            let result = try await CatalogService.fetchProducts(first)
            products = result.products
            page = result.page
            totalPages = result.totalPages
            total = result.total
        } catch {
            errorMessage = "Check your connection and try again."
            products = []
        }
    }

    @MainActor
    private func loadMoreIfNeeded() async {
        guard !isLoading, !isLoadingMore, page < totalPages else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            var next = query
            next.page = page + 1
            let result = try await CatalogService.fetchProducts(next)
            let existing = Set(products.map(\.id))
            products.append(contentsOf: result.products.filter { !existing.contains($0.id) })
            page = result.page
            totalPages = result.totalPages
            total = result.total
        } catch {
            // Keep current list; user can pull to refresh.
        }
    }
}

private struct ProductCard: View {
    let product: CatalogProduct

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                CuberroTheme.accent.opacity(0.08)

                AsyncImage(url: product.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        Image(systemName: "photo")
                            .font(.title)
                            .foregroundStyle(CuberroTheme.textSecondary)
                    default:
                        ProgressView()
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 150)
                .clipped()

                if let badge = product.badge, !badge.isEmpty {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(red: 200 / 255, green: 162 / 255, blue: 61 / 255), in: Capsule())
                        .padding(8)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CuberroTheme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)

                if let variant = product.variant, !variant.isEmpty {
                    Text(variant)
                        .font(.caption)
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: 6) {
                    Text(product.formattedPrice)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(CuberroTheme.accentDeep)

                    if let was = product.formattedWasPrice {
                        Text(was)
                            .font(.caption)
                            .foregroundStyle(CuberroTheme.textSecondary)
                            .strikethrough()
                    }
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CuberroTheme.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(product.name), \(product.formattedPrice)")
    }
}

#Preview {
    NavigationStack {
        ProductGridView(
            title: "Toys",
            query: CatalogQuery(categorySlug: "toys")
        )
    }
    .environment(WishlistStore())
}
