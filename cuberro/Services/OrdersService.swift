//
//  OrdersService.swift
//  cuberro
//

import Foundation

enum OrdersService {
    static func fetchMyOrders() async throws -> [StoreOrder] {
        let payload: OrdersListPayload = try await StorefrontAPI.get(
            "orders/me",
            authenticated: true
        )
        return payload.orders.sorted { lhs, rhs in
            (lhs.createdAt ?? .distantPast) > (rhs.createdAt ?? .distantPast)
        }
    }
}
