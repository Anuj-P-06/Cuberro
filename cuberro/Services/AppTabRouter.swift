//
//  AppTabRouter.swift
//  cuberro
//

import Foundation
import Observation

enum AppTab: Hashable {
    case home
    case shop
    case wishlist
    case orders
    case account
}

@Observable
final class AppTabRouter {
    var selectedTab: AppTab = .home
}
