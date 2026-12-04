//
//  cuberroApp.swift
//  cuberro
//
//  Created by Navneet Mac on 18/9/26.
//

import SwiftUI

@main
struct cuberroApp: App {
    @State private var onboarding = OnboardingStore()
    @State private var wishlist = WishlistStore()
    @State private var tabs = AppTabRouter()
    @State private var storeSettings = StoreSettingsStore()
    @State private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(onboarding)
                .environment(wishlist)
                .environment(tabs)
                .environment(storeSettings)
                .environment(auth)
                .tint(CuberroTheme.accentDeep)
                .preferredColorScheme(.light)
                .task {
                    await storeSettings.loadIfNeeded()
                    await auth.bootstrap()
                }
        }
    }
}
