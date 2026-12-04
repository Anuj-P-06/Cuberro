//
//  HomeView.swift
//  cuberro
//

import SwiftUI

struct HomeView: View {
    @Environment(StoreSettingsStore.self) private var storeSettings
    @Environment(AppTabRouter.self) private var tabs
    @Environment(\.horizontalSizeClass) private var sizeClass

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
                VStack(spacing: 0) {
                    heroBlock

                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CURATED FOR YOUR FAMILY")
                                .font(CuberroTheme.ui(11, weight: .medium))
                                .italic()
                                .tracking(1.3)
                                .foregroundStyle(CuberroTheme.terracotta)

                            HStack(alignment: .firstTextBaseline) {
                                Text("Shop by category")
                                    .font(CuberroTheme.ui(22, weight: .medium))
                                    .foregroundStyle(CuberroTheme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)

                                Spacer(minLength: 8)

                                Button {
                                    tabs.selectedTab = .shop
                                } label: {
                                    HStack(spacing: 4) {
                                        Text("View all")
                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 10, weight: .semibold))
                                    }
                                    .font(CuberroTheme.ui(12, weight: .medium))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(CuberroTheme.charcoal, in: Capsule())
                                    .fixedSize(horizontal: true, vertical: false)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 22)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(ShopCategory.all.prefix(6)) { category in
                                NavigationLink(value: category) {
                                    CategoryChip(category: category)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CuberroTheme.creamSoft)
                    .overlay(alignment: .top) { CuberroDivider() }
                    .overlay(alignment: .bottom) { CuberroDivider() }

                    TrustCertificationsSection()
                    CuberroDivider()
                    TrustpilotSection()
                }
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Cuberro")
                        .font(CuberroTheme.serif(21))
                        .foregroundStyle(CuberroTheme.textPrimary)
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
                    .black.opacity(0.12),
                    .black.opacity(0.58),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Made for every")
                        .font(CuberroTheme.ui(21, weight: .medium))
                    Text("little milestone")
                        .font(CuberroTheme.serif(28, italic: true))
                }
                .foregroundStyle(.white)

                Text("Thoughtfully chosen essentials for your baby’s everyday adventures.")
                    .font(CuberroTheme.ui(14))
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    tabs.selectedTab = .shop
                } label: {
                    Text("DISCOVER CUBERRO")
                        .font(CuberroTheme.ui(12, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(CuberroTheme.textPrimary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .background(.white, in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous))
                }
                .padding(.top, 6)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: 360, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
        .frame(height: sizeClass == .regular ? 460 : 380)
        .clipped()
        .background(Color(red: 26 / 255, green: 26 / 255, blue: 26 / 255))
    }
}

private struct CategoryChip: View {
    let category: ShopCategory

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
                        default:
                            Image(systemName: "photo")
                                .foregroundStyle(CuberroTheme.textMuted)
                        }
                    }
                }
                .clipped()

            Text(category.title)
                .font(CuberroTheme.ui(13, weight: .medium))
                .foregroundStyle(CuberroTheme.textPrimary)
                .lineLimit(2)
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                .background(CuberroTheme.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                .strokeBorder(CuberroTheme.border, lineWidth: 1)
        )
    }
}

#Preview {
    HomeView()
        .environment(StoreSettingsStore())
        .environment(AppTabRouter())
        .environment(WishlistStore())
}
