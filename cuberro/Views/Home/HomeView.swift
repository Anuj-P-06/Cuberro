//
//  HomeView.swift
//  cuberro
//

import SwiftUI

struct HomeView: View {
    @Environment(StoreSettingsStore.self) private var storeSettings
    @Environment(AppTabRouter.self) private var tabs

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    heroBlock

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Shop by category")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(CuberroTheme.textPrimary)
                            .padding(.horizontal, 20)
                            .padding(.top, 22)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(ShopCategory.all.prefix(6)) { category in
                                NavigationLink(value: category) {
                                    CategoryChip(category: category)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)

                        Button {
                            tabs.selectedTab = .shop
                        } label: {
                            HStack {
                                Text("View all categories")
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
                        .padding(.bottom, 20)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CuberroTheme.background)

                    TrustCertificationsSection()
                    TrustpilotSection()
                }
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Cuberro")
                        .font(.system(.headline, design: .serif).weight(.semibold))
                }
            }
            .navigationDestination(for: ShopCategory.self) { category in
                ProductGridView(
                    title: category.title,
                    query: category.catalogQuery
                )
            }
            .refreshable {
                await storeSettings.refresh()
            }
            .task {
                await storeSettings.loadIfNeeded()
            }
        }
    }

    private var heroBlock: some View {
        ZStack(alignment: .bottomLeading) {
            LoopingHeroVideo(url: storeSettings.heroVideoURL)

            LinearGradient(
                colors: [
                    .black.opacity(0.15),
                    .black.opacity(0.55),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Made for every")
                        .font(.title2.weight(.semibold))
                    Text("little milestone")
                        .font(.system(size: 28, weight: .medium, design: .serif).italic())
                }
                .foregroundStyle(.white)

                Text("Thoughtfully chosen essentials for your baby’s everyday adventures.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    tabs.selectedTab = .shop
                } label: {
                    Text("Discover Cuberro")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CuberroTheme.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(.white, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 22)
            .frame(maxWidth: 320, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 360, idealHeight: 420)
        .frame(height: 420)
        .clipped()
        .background(Color(red: 26 / 255, green: 26 / 255, blue: 26 / 255))
    }
}

private struct CategoryChip: View {
    let category: ShopCategory

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                CuberroTheme.accent.opacity(0.12)
                AsyncImage(url: category.imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Image(systemName: "photo")
                            .foregroundStyle(CuberroTheme.textSecondary)
                    }
                }
            }
            .frame(height: 88)
            .clipped()

            Text(category.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(CuberroTheme.textPrimary)
                .lineLimit(2)
                .padding(10)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .background(CuberroTheme.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
}

#Preview {
    HomeView()
        .environment(StoreSettingsStore())
        .environment(AppTabRouter())
        .environment(WishlistStore())
}
