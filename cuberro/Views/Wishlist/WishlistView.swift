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
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if wishlist.items.isEmpty {
                    ContentUnavailableView {
                        Label("No saved items", systemImage: "heart")
                    } description: {
                        Text(
                            auth.isAuthenticated
                                ? "Open a product page, then tap the heart to sync it with your Cuberro account."
                                : "Open a product page, then tap the heart to save it on this device. Sign in to sync with the website."
                        )
                    } actions: {
                        Button("Browse Shop") {
                            tabs.selectedTab = .shop
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(CuberroTheme.accentDeep)

                        if !auth.isAuthenticated {
                            Button("Sign in to sync") {
                                showLogin = true
                            }
                        }
                    }
                } else {
                    List {
                        Section {
                            Text(wishlist.isCloudSynced
                                  ? "Synced with your Cuberro account"
                                  : "Saved on this device only — sign in to sync")
                                .font(.caption)
                                .foregroundStyle(CuberroTheme.textSecondary)
                        }

                        ForEach(sortedItems) { item in
                            NavigationLink {
                                if let url = URL(string: item.productURL) {
                                    InAppWebView(url: url, title: item.name)
                                }
                            } label: {
                                WishlistRow(
                                    item: item,
                                    synced: wishlist.isCloudSynced && item.productId != nil
                                )
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    itemPendingDelete = item
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Wishlist")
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
                        }
                    }
                }
            }
        }
    }
}

private enum WishlistSort: String, CaseIterable, Identifiable {
    case newest
    case name
    var id: String { rawValue }
}

private struct WishlistRow: View {
    let item: WishlistItem
    let synced: Bool

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                CuberroTheme.accent.opacity(0.12)
                if let imageURL = item.imageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        case .failure:
                            Image(systemName: "photo")
                                .foregroundStyle(CuberroTheme.textSecondary)
                        default:
                            ProgressView()
                        }
                    }
                } else {
                    Image(systemName: "bag")
                        .foregroundStyle(CuberroTheme.textSecondary)
                }
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(CuberroTheme.textPrimary)
                    .lineLimit(2)

                if let price = item.price, !price.isEmpty {
                    Text(price)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CuberroTheme.accentDeep)
                } else {
                    Text("Price unavailable")
                        .font(.caption)
                        .foregroundStyle(CuberroTheme.textSecondary)
                }

                Text(
                    synced
                        ? "Saved \(Self.dateFormatter.string(from: item.savedAt)) · synced"
                        : "Saved \(Self.dateFormatter.string(from: item.savedAt)) · on this device"
                )
                    .font(.caption)
                    .foregroundStyle(CuberroTheme.textSecondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    WishlistView()
        .environment(WishlistStore())
        .environment(AppTabRouter())
        .environment(AuthStore())
}
