//
//  ProductGridView.swift
//  cuberro
//

import SwiftUI

struct ProductGridView: View {
    let title: String
    let query: CatalogQuery

    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var products: [CatalogProduct] = []
    @State private var page = 1
    @State private var totalPages = 1
    @State private var total = 0
    @State private var isLoading = false
    @State private var isLoadingMore = false
    @State private var errorMessage: String?
    @State private var selectedProduct: CatalogProduct?

    private var columns: [GridItem] {
        if sizeClass == .regular {
            return [GridItem(.adaptive(minimum: 190, maximum: 260), spacing: 14, alignment: .top)]
        }
        return [
            GridItem(.flexible(), spacing: 12, alignment: .top),
            GridItem(.flexible(), spacing: 12, alignment: .top),
        ]
    }

    var body: some View {
        Group {
            if isLoading && products.isEmpty {
                ProgressView("Loading products…")
                    .font(CuberroTheme.ui(14))
                    .foregroundStyle(CuberroTheme.textSecondary)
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
                    .buttonStyle(CuberroPrimaryButtonStyle())
                    .frame(maxWidth: 200)
                }
            } else if products.isEmpty {
                ContentUnavailableView {
                    Label("No products found", systemImage: "bag")
                } description: {
                    Text("Try another category or search.")
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, alignment: .center, spacing: 14) {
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
                    .padding(.top, 12)
                    .padding(.bottom, 20)

                    if isLoadingMore {
                        ProgressView()
                            .padding(.bottom, 24)
                    } else if total > 0 {
                        Text("SHOWING \(products.count) OF \(total)")
                            .font(CuberroTheme.ui(11, weight: .medium))
                            .tracking(1.0)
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
            // Strict 3:4 aspect-ratio frame matching cuberro.com (.products-at-cuberro-image-wrap)
            // so AsyncImage never shifts or stretches grid columns on any device size.
            Color.clear
                .aspectRatio(3 / 4, contentMode: .fit)
                .background(CuberroTheme.surfaceSoft)
                .overlay {
                    AsyncImage(url: product.imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            Image(systemName: "photo")
                                .font(.title2)
                                .foregroundStyle(CuberroTheme.textMuted)
                        default:
                            ProgressView()
                        }
                    }
                }
                .clipped()
                .overlay(alignment: .topLeading) {
                    if let badge = product.badge, !badge.isEmpty {
                        Text(badge.uppercased())
                            .font(CuberroTheme.ui(10, weight: .semibold))
                            .tracking(0.8)
                            .foregroundStyle(CuberroTheme.textPrimary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(Color.white)
                            .overlay(
                                Rectangle()
                                    .strokeBorder(CuberroTheme.border, lineWidth: 1)
                            )
                            .padding(8)
                    }
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(product.name)
                    .font(CuberroTheme.ui(13, weight: .medium))
                    .foregroundStyle(CuberroTheme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)

                Text(product.variant?.isEmpty == false ? (product.variant ?? " ") : " ")
                    .font(CuberroTheme.ui(11))
                    .foregroundStyle(CuberroTheme.textSecondary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(product.formattedPrice)
                        .font(CuberroTheme.ui(14, weight: .semibold))
                        .foregroundStyle(CuberroTheme.accentDeep)

                    if let was = product.formattedWasPrice {
                        Text(was)
                            .font(CuberroTheme.ui(12))
                            .foregroundStyle(CuberroTheme.textMuted)
                            .strikethrough()
                    }
                }
                .padding(.top, 2)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CuberroTheme.surface)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .clipShape(RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                .strokeBorder(CuberroTheme.border, lineWidth: 1)
        )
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
