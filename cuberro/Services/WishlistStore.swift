//
//  WishlistStore.swift
//  cuberro
//

import Foundation
import Observation

@Observable
final class WishlistStore {
    private let storageKey = "cuberro.localWishlist"

    private(set) var items: [WishlistItem] = []
    private(set) var isCloudSynced = false
    private(set) var isSyncing = false
    private(set) var lastError: String?

    /// Guest-only list kept while signed in so logout can restore it.
    private var localGuestItems: [WishlistItem] = []

    init() {
        loadLocal()
        items = localGuestItems
    }

    func contains(url: String) -> Bool {
        items.contains { $0.productURL == url || urlsMatch($0.productURL, url) }
    }

    func contains(productId: String) -> Bool {
        guard !productId.isEmpty else { return false }
        return items.contains { $0.productId == productId }
    }

    func contains(_ item: WishlistItem) -> Bool {
        if let productId = item.productId, contains(productId: productId) {
            return true
        }
        return contains(url: item.productURL)
    }

    @MainActor
    func handleAuthenticationChange(isLoggedIn: Bool) async {
        if isLoggedIn {
            await syncAfterLogin()
        } else {
            isCloudSynced = false
            items = localGuestItems
            lastError = nil
        }
    }

    @MainActor
    func refreshFromServerIfNeeded() async {
        guard isCloudSynced else { return }
        await refreshFromServer()
    }

    @MainActor
    @discardableResult
    func toggle(
        name: String,
        imageURL: String?,
        productURL: String,
        price: String?,
        preferredProductId: String? = nil
    ) async -> (added: Bool, item: WishlistItem?, message: String?) {
        lastError = nil

        let resolvedId: String?
        if let preferredProductId, !preferredProductId.isEmpty, Self.isMongoObjectId(preferredProductId) {
            resolvedId = preferredProductId
        } else if let existing = items.first(where: {
            $0.productURL == productURL || urlsMatch($0.productURL, productURL)
        })?.productId {
            resolvedId = existing
        } else {
            let slugOrId = preferredProductId?.isEmpty == false
                ? preferredProductId
                : WishlistItem.productSlug(from: productURL)
            if let slugOrId {
                resolvedId = try? await CatalogService.fetchProduct(slugOrId: slugOrId).productId
            } else {
                resolvedId = nil
            }
        }

        let draft = WishlistItem(
            productId: resolvedId,
            name: name,
            imageURL: imageURL,
            productURL: productURL,
            price: price
        )

        if contains(draft) {
            await remove(draft)
            return (false, draft, nil)
        }

        if isCloudSynced {
            guard let productId = resolvedId, !productId.isEmpty else {
                let message = "Sign-in wishlist needs a product id. Try again from the product page."
                lastError = message
                return (false, nil, message)
            }
            do {
                try await WishlistAPI.addItem(productId: productId)
                let item = WishlistItem(
                    productId: productId,
                    name: name,
                    imageURL: imageURL,
                    productURL: productURL,
                    price: price
                )
                upsertLocalDisplay(item)
                // Also drop matching guest entry if it was pending migration.
                localGuestItems.removeAll {
                    $0.productId == productId || urlsMatch($0.productURL, productURL)
                }
                saveLocal()
                return (true, item, nil)
            } catch {
                let message = (error as? LocalizedError)?.errorDescription ?? "Couldn’t save to wishlist."
                lastError = message
                return (false, nil, message)
            }
        } else {
            _ = addLocal(draft)
            return (true, draft, nil)
        }
    }

    @MainActor
    func remove(_ item: WishlistItem) async {
        lastError = nil

        if isCloudSynced, let productId = item.productId, !productId.isEmpty {
            do {
                try await WishlistAPI.removeItem(productId: productId)
            } catch {
                lastError = (error as? LocalizedError)?.errorDescription ?? "Couldn’t remove wishlist item."
                return
            }
        }

        items.removeAll {
            ($0.productId != nil && $0.productId == item.productId)
                || urlsMatch($0.productURL, item.productURL)
        }

        if !isCloudSynced {
            localGuestItems = items
            saveLocal()
        } else {
            localGuestItems.removeAll {
                ($0.productId != nil && $0.productId == item.productId)
                    || urlsMatch($0.productURL, item.productURL)
            }
            saveLocal()
        }
    }

    // MARK: - Private

    @MainActor
    private func syncAfterLogin() async {
        isSyncing = true
        defer { isSyncing = false }

        // Migrate guest saves that we can resolve to product ids.
        for guest in localGuestItems {
            let productId: String?
            if let existing = guest.productId, !existing.isEmpty {
                productId = existing
            } else if let slug = guest.slugOrIdFromURL {
                productId = try? await CatalogService.fetchProduct(slugOrId: slug).productId
            } else {
                productId = nil
            }

            guard let productId, !productId.isEmpty else { continue }
            _ = try? await WishlistAPI.addItem(productId: productId)
        }

        await refreshFromServer()
        isCloudSynced = true
    }

    @MainActor
    private func refreshFromServer() async {
        do {
            let remote = try await WishlistAPI.fetchMine()
            items = remote
            lastError = nil
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? "Couldn’t load wishlist."
        }
    }

    private func addLocal(_ item: WishlistItem) -> Bool {
        guard !contains(item) else { return false }
        items.insert(item, at: 0)
        localGuestItems = items
        saveLocal()
        return true
    }

    private func upsertLocalDisplay(_ item: WishlistItem) {
        items.removeAll {
            ($0.productId != nil && $0.productId == item.productId)
                || urlsMatch($0.productURL, item.productURL)
        }
        items.insert(item, at: 0)
    }

    private func urlsMatch(_ lhs: String, _ rhs: String) -> Bool {
        normalizeURLString(lhs) == normalizeURLString(rhs)
    }

    private func normalizeURLString(_ value: String) -> String {
        guard let url = URL(string: value) else {
            return value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        var normalized = url.absoluteString.lowercased()
        if normalized.hasSuffix("/") {
            normalized.removeLast()
        }
        return normalized
    }

    private func loadLocal() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        if let decoded = try? JSONDecoder().decode([WishlistItem].self, from: data) {
            localGuestItems = decoded
        }
    }

    private func saveLocal() {
        if let data = try? JSONEncoder().encode(localGuestItems) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private static func isMongoObjectId(_ value: String) -> Bool {
        value.count == 24 && value.unicodeScalars.allSatisfy { CharacterSet(charactersIn: "0123456789abcdefABCDEF").contains($0) }
    }
}
