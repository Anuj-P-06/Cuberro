//
//  MainTabView.swift
//  cuberro
//

import SwiftUI

struct MainTabView: View {
    @Environment(WishlistStore.self) private var wishlist
    @Environment(AuthStore.self) private var auth
    @Environment(AppTabRouter.self) private var tabs

    var body: some View {
        @Bindable var tabs = tabs

        TabView(selection: $tabs.selectedTab) {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house")
                }
                .tag(AppTab.home)

            ShopView()
                .tabItem {
                    Label("Shop", systemImage: "bag")
                }
                .tag(AppTab.shop)

            WishlistView()
                .tabItem {
                    Label("Wishlist", systemImage: "heart")
                }
                .badge(wishlist.items.isEmpty ? 0 : wishlist.items.count)
                .tag(AppTab.wishlist)

            NavigationStack {
                OrdersView()
            }
            .tabItem {
                Label("Orders", systemImage: "shippingbox")
            }
            .tag(AppTab.orders)

            AccountView()
                .tabItem {
                    Label("Account", systemImage: "person")
                }
                .tag(AppTab.account)
        }
        .tint(CuberroTheme.accentDeep)
        .task(id: auth.isAuthenticated) {
            await wishlist.handleAuthenticationChange(isLoggedIn: auth.isAuthenticated)
        }
    }
}

#Preview {
    MainTabView()
        .environment(WishlistStore())
        .environment(AppTabRouter())
        .environment(OnboardingStore())
        .environment(StoreSettingsStore())
        .environment(AuthStore())
}
