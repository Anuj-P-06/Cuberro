//
//  ContentView.swift
//  cuberro
//
//  Created by Navneet Mac on 18/9/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(OnboardingStore.self) private var onboarding

    var body: some View {
        Group {
            if onboarding.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView {
                    onboarding.complete()
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: onboarding.hasCompletedOnboarding)
    }
}

#Preview("Main") {
    ContentView()
        .environment(OnboardingStore())
        .environment(WishlistStore())
        .environment(AppTabRouter())
        .environment(StoreSettingsStore())
        .environment(AuthStore())
}
