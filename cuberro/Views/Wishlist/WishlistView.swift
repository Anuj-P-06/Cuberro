//
//  WishlistView.swift
//  cuberro
//

import SwiftUI

struct WishlistView: View {
    @Environment(WishlistStore.self) private var wishlist
    @Environment(AuthStore.self) private var auth
    @Environment(AppTabRouter.self) private var tabs

    @State private var sort: WishlistSort = .newest
    @State private var itemPendingDelete: WishlistItem?
    @State private var showLogin = false

    private var sortedItems: [WishlistItem] {
        switch sort {
        case .newest:
            return wishlist.items.sorted { $0.savedAt > $1.savedAt }
        case .name:
            return wishlist.items.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if wishlist.isSyncing && wishlist.items.isEmpty {
                    ProgressView("Syncing wishlist…")
                        .font(CuberroTheme.ui(14))
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if wishlist.items.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 6) {
                                Image(systemName: wishlist.isCloudSynced ? "checkmark.circle" : "iphone")
                                    .font(.caption.weight(.semibold))
                                Text(
                                    wishlist.isCloudSynced
                                        ? "Synced with your Cuberro account"
                                        : "Saved on this device — sign in to sync"
                                )
                                .font(CuberroTheme.ui(12, weight: .medium))
                            }
                            .foregroundStyle(CuberroTheme.accentDeep)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(CuberroTheme.cream)
                            .overlay(
                                RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                                    .strokeBorder(CuberroTheme.creamBorder, lineWidth: 1)
                            )

                            LazyVStack(spacing: 10) {
                                ForEach(sortedItems) { item in
                                    WishlistCard(
                                        item: item,
                                        synced: wishlist.isCloudSynced && item.productId != nil,
                                        onDelete: { itemPendingDelete = item }
                                    )
                                }
                            }
                        }
                        .frame(maxWidth: CuberroTheme.readableMaxWidth)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Wishlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !wishlist.items.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Picker("Sort", selection: $sort) {
                                Text("Newest").tag(WishlistSort.newest)
                                Text("Name").tag(WishlistSort.name)
                            }
                        } label: {
                            Image(systemName: "arrow.up.arrow.down")
                                .foregroundStyle(CuberroTheme.accentDeep)
                        }
                        .accessibilityLabel("Sort wishlist")
                    }
                }
            }
            .confirmationDialog(
                "Remove from wishlist?",
                isPresented: Binding(
                    get: { itemPendingDelete != nil },
                    set: { if !$0 { itemPendingDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Remove", role: .destructive) {
                    if let itemPendingDelete {
                        Task { await wishlist.remove(itemPendingDelete) }
                    }
                    itemPendingDelete = nil
                }
                Button("Cancel", role: .cancel) {
                    itemPendingDelete = nil
                }
            } message: {
                if let itemPendingDelete {
                    Text(itemPendingDelete.name)
                }
            }
            .refreshable {
                await wishlist.refreshFromServerIfNeeded()
            }
            .sheet(isPresented: $showLogin) {
                NavigationStack {
                    LoginView {
                        showLogin = false
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { showLogin = false }
                                .foregroundStyle(CuberroTheme.accentDeep)
                        }
                    }
                }
                .preferredColorScheme(.light)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "heart")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(CuberroTheme.accentDeep)

            Text("Your wishlist is empty")
                .font(CuberroTheme.ui(18, weight: .medium))
                .foregroundStyle(CuberroTheme.textPrimary)

            Text(
                auth.isAuthenticated
                    ? "Open any product page and tap the heart to sync it with your Cuberro account."
                    : "Open any product page and tap the heart to save it here. Sign in to sync with cuberro.com."
            )
            .font(CuberroTheme.ui(14))
            .foregroundStyle(CuberroTheme.textSecondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)

            Button("Browse Shop") {
                tabs.selectedTab = .shop
            }
            .buttonStyle(CuberroPrimaryButtonStyle())
            .frame(maxWidth: 240)
            .padding(.top, 4)

            if !auth.isAuthenticated {
                Button {
                    showLogin = true
                } label: {
                    Text("SIGN IN TO SYNC")
                        .font(CuberroTheme.ui(12, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(CuberroTheme.accentDeep)
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: 360)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private enum WishlistSort: String, CaseIterable, Identifiable {
    case newest
    case name
    var id: String { rawValue }
}

private struct WishlistCard: View {
    let item: WishlistItem
    let synced: Bool
    let onDelete: () -> Void

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    var body: some View {
        CuberroCard {
            HStack(spacing: 12) {
                NavigationLink {
                    if let url = URL(string: item.productURL) {
                        InAppWebView(url: url, title: item.name)
                    }
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            CuberroTheme.surfaceSoft
                            if let imageURL = item.imageURL, let url = URL(string: imageURL) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image.resizable().scaledToFill()
                                    case .failure:
                                        Image(systemName: "photo")
                                            .foregroundStyle(CuberroTheme.textMuted)
                                    default:
                                        ProgressView()
                                    }
                                }
                            } else {
                                Image(systemName: "bag")
                                    .foregroundStyle(CuberroTheme.textMuted)
                            }
                        }
                        .frame(width: 64, height: 80)
                        .clipped()
                        .overlay(Rectangle().strokeBorder(CuberroTheme.border, lineWidth: 1))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                                .font(CuberroTheme.ui(14, weight: .medium))
                                .foregroundStyle(CuberroTheme.textPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)

                            if let price = item.price, !price.isEmpty {
                                Text(price)
                                    .font(CuberroTheme.ui(14, weight: .semibold))
                                    .foregroundStyle(CuberroTheme.accentDeep)
                            } else {
                                Text("Price unavailable")
                                    .font(CuberroTheme.ui(12))
                                    .foregroundStyle(CuberroTheme.textSecondary)
                            }

                            Text(
                                synced
                                    ? "Saved \(Self.dateFormatter.string(from: item.savedAt)) · synced"
                                    : "Saved \(Self.dateFormatter.string(from: item.savedAt)) · on this device"
                            )
                            .font(CuberroTheme.ui(11))
                            .foregroundStyle(CuberroTheme.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)

                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(CuberroTheme.textMuted)
                        .padding(8)
                }
                .accessibilityLabel("Remove \(item.name)")
            }
            .padding(10)
        }
    }
}

#Preview {
    WishlistView()
        .environment(WishlistStore())
        .environment(AppTabRouter())
        .environment(AuthStore())
}
