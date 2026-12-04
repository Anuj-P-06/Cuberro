//
//  ShopView.swift
//  cuberro
//

import SwiftUI

struct ShopView: View {
    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    @State private var searchText = ""
    @State private var searchQuery: CatalogQuery?
    @State private var imageRefreshToken = UUID()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Find their everyday essentials")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CuberroTheme.textSecondary)

                    Text("Shop by category")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(CuberroTheme.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 4)

                NavigationLink {
                    ProductGridView(
                        title: "All products",
                        query: CatalogQuery()
                    )
                } label: {
                    HStack {
                        Text("View all products")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(CuberroTheme.accentDeep)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(CuberroTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(CuberroTheme.accent.opacity(0.25), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(ShopCategory.all) { category in
                        NavigationLink(value: category) {
                            CategoryTile(category: category, refreshToken: imageRefreshToken)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Shop")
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
            ZStack {
                CuberroTheme.accent.opacity(0.12)

                AsyncImage(url: category.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        VStack(spacing: 6) {
                            Image(systemName: "photo")
                                .font(.title2)
                            Text(category.title)
                                .font(.caption2)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .padding(8)
                    default:
                        ProgressView()
                    }
                }
                .id(refreshToken)
            }
            .frame(height: 120)
            .clipped()

            Text(category.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CuberroTheme.textPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .background(CuberroTheme.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(category.title)
    }
}

#Preview {
    ShopView()
        .environment(WishlistStore())
}
