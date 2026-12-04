//
//  OnboardingStore.swift
//  cuberro
//

import Foundation
import Observation

@Observable
final class OnboardingStore {
    private let key = "cuberro.hasCompletedOnboarding"

    var hasCompletedOnboarding: Bool {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: key) }
    }

    init() {
        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: key)
    }

    func complete() {
        hasCompletedOnboarding = true
    }

    func reset() {
        hasCompletedOnboarding = false
    }
}
