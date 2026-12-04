//
//  ShopView.swift
//  cuberro
//

import SwiftUI

struct ShopView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var searchText = ""
    @State private var searchQuery: CatalogQuery?
    @State private var imageRefreshToken = UUID()

    private var columns: [GridItem] {
        if sizeClass == .regular {
            return [GridItem(.adaptive(minimum: 200, maximum: 280), spacing: 14)]
        }
        return [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12),
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("FIND THEIR EVERYDAY ESSENTIALS")
                            .font(CuberroTheme.ui(11, weight: .medium))
                            .italic()
                            .tracking(1.3)
                            .foregroundStyle(CuberroTheme.terracotta)

                        Text("Shop by category")
                            .font(CuberroTheme.ui(24, weight: .medium))
                            .foregroundStyle(CuberroTheme.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)

                    NavigationLink {
                        ProductGridView(
                            title: "All products",
                            query: CatalogQuery()
                        )
                    } label: {
                        HStack {
                            Text("VIEW ALL PRODUCTS")
                                .font(CuberroTheme.ui(12, weight: .semibold))
                                .tracking(1.2)
                            Spacer()
                            Image(systemName: "arrow.right")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .background(
                            CuberroTheme.charcoal,
                            in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(ShopCategory.all) { category in
                            NavigationLink(value: category) {
                                CategoryTile(category: category, refreshToken: imageRefreshToken)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 16)
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Shop")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search Cuberro")
            .onSubmit(of: .search, submitSearch)
            .refreshable {
                imageRefreshToken = UUID()
            }
            .navigationDestination(for: ShopCategory.self) { category in
                ProductGridView(
                    title: category.title,
                    query: category.catalogQuery
                )
            }
            .navigationDestination(item: $searchQuery) { query in
                ProductGridView(
                    title: "Search",
                    query: query
                )
            }
        }
    }

    private func submitSearch() {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        searchQuery = CatalogQuery(search: trimmed)
    }
}

private struct CategoryTile: View {
    let category: ShopCategory
    let refreshToken: UUID

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .aspectRatio(4 / 3, contentMode: .fit)
                .background(CuberroTheme.surfaceSoft)
                .overlay {
                    AsyncImage(url: category.imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            VStack(spacing: 6) {
                                Image(systemName: "photo")
                                    .font(.title3)
                                Text(category.title)
                                    .font(CuberroTheme.ui(11))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                            }
                            .foregroundStyle(CuberroTheme.textMuted)
                            .padding(8)
                        default:
                            ProgressView()
                        }
                    }
                    .id(refreshToken)
                }
                .clipped()

            Text(category.title)
                .font(CuberroTheme.ui(13, weight: .medium))
                .foregroundStyle(CuberroTheme.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .padding(.horizontal, 10)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .background(CuberroTheme.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                .strokeBorder(CuberroTheme.border, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(category.title)
    }
}

#Preview {
    ShopView()
        .environment(WishlistStore())
}
