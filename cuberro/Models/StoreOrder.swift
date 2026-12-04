//
//  StoreOrder.swift
//  cuberro
//

import Foundation

struct StoreOrder: Identifiable, Hashable {
    let id: String
    let orderNumber: String
    let status: String
    let paymentStatus: String
    let totalAmount: Double
    let createdAt: Date?
    let itemCount: Int
    let trackingURL: URL?
    let webURL: URL

    var title: String {
        orderNumber.isEmpty ? "Order" : orderNumber
    }

    var statusLabel: String {
        let value = status.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return "Pending" }
        return value.replacingOccurrences(of: "_", with: " ").capitalized
    }

    var formattedTotal: String {
        Self.gbpFormatter.string(from: NSNumber(value: totalAmount))
            ?? String(format: "£%.2f", totalAmount)
    }

    var formattedDate: String {
        guard let createdAt else { return "" }
        return Self.dateFormatter.string(from: createdAt)
    }

    private static let gbpFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "GBP"
        formatter.locale = Locale(identifier: "en_GB")
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()
}

struct StoreOrderDTO: Decodable {
    let id: String?
    let _id: String?
    let orderNumber: String?
    let status: String?
    let paymentStatus: String?
    let totalAmount: Double?
    let createdAt: String?
    let lineItems: [LineItemDTO]?
    let items: [LineItemDTO]?
    let trackingNumber: String?
    let trackingUrl: String?
    let dpd: TrackingBlockDTO?
    let clickAndDrop: TrackingBlockDTO?
    let shippingAddress: ShippingAddressDTO?

    struct LineItemDTO: Decodable {
        let quantity: Int?

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if let value = try container.decodeIfPresent(Int.self, forKey: .quantity) {
                quantity = value
            } else if let value = try container.decodeIfPresent(Double.self, forKey: .quantity) {
                quantity = Int(value)
            } else {
                quantity = nil
            }
        }

        private enum CodingKeys: String, CodingKey { case quantity }
    }

    struct TrackingBlockDTO: Decodable {
        let trackingNumber: String?
        let consignmentNumber: String?
        let trackingUrl: String?
    }

    struct ShippingAddressDTO: Decodable {
        let postcode: String?
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        _id = try container.decodeIfPresent(String.self, forKey: ._id)
        orderNumber = try container.decodeIfPresent(String.self, forKey: .orderNumber)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        paymentStatus = try container.decodeIfPresent(String.self, forKey: .paymentStatus)
        totalAmount = try Self.decodeFlexibleDouble(container, forKey: .totalAmount)
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        lineItems = try container.decodeIfPresent([LineItemDTO].self, forKey: .lineItems)
        items = try container.decodeIfPresent([LineItemDTO].self, forKey: .items)
        trackingNumber = try container.decodeIfPresent(String.self, forKey: .trackingNumber)
        trackingUrl = try container.decodeIfPresent(String.self, forKey: .trackingUrl)
        dpd = try container.decodeIfPresent(TrackingBlockDTO.self, forKey: .dpd)
        clickAndDrop = try container.decodeIfPresent(TrackingBlockDTO.self, forKey: .clickAndDrop)
        shippingAddress = try container.decodeIfPresent(ShippingAddressDTO.self, forKey: .shippingAddress)
    }

    private enum CodingKeys: String, CodingKey {
        case id, _id, orderNumber, status, paymentStatus, totalAmount, createdAt
        case lineItems, items, trackingNumber, trackingUrl, dpd, clickAndDrop, shippingAddress
    }

    private static func decodeFlexibleDouble(
        _ container: KeyedDecodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) throws -> Double? {
        if let value = try container.decodeIfPresent(Double.self, forKey: key) { return value }
        if let value = try container.decodeIfPresent(Int.self, forKey: key) { return Double(value) }
        if let value = try container.decodeIfPresent(String.self, forKey: key) { return Double(value) }
        return nil
    }

    func normalized() -> StoreOrder? {
        let resolvedID = (_id ?? id ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !resolvedID.isEmpty else { return nil }

        let lines = lineItems ?? items ?? []
        let count = lines.reduce(0) { partial, line in
            partial + max(line.quantity ?? 1, 1)
        }

        let trackingNumber =
            dpd?.trackingNumber
            ?? dpd?.consignmentNumber
            ?? clickAndDrop?.trackingNumber
            ?? trackingNumber
            ?? ""

        let trackingURL: URL? = {
            if let raw = dpd?.trackingUrl ?? clickAndDrop?.trackingUrl ?? trackingUrl,
               let url = URL(string: raw) {
                return url
            }
            let trimmed = trackingNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            var components = URLComponents(string: "https://track.dpdlocal.co.uk/")
            var items = [
                URLQueryItem(
                    name: "parcelNumber",
                    value: trimmed.replacingOccurrences(of: " ", with: "")
                ),
            ]
            if let postcode = shippingAddress?.postcode?
                .replacingOccurrences(of: " ", with: "")
                .uppercased(),
               !postcode.isEmpty {
                items.append(URLQueryItem(name: "postcode", value: postcode))
            }
            components?.queryItems = items
            return components?.url
        }()

        let created = Self.parseDate(createdAt)

        return StoreOrder(
            id: resolvedID,
            orderNumber: orderNumber ?? "",
            status: status ?? "pending",
            paymentStatus: paymentStatus ?? "",
            totalAmount: totalAmount ?? 0,
            createdAt: created,
            itemCount: count,
            trackingURL: trackingURL,
            webURL: URL(string: "/account/orders", relativeTo: CuberroTheme.baseURL)!.absoluteURL
        )
    }

    private static func parseDate(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: raw) { return date }
        iso.formatOptions = [.withInternetDateTime]
        return iso.date(from: raw)
    }
}

/// `/orders/me` may return a bare array or an object with `items` / `orders`.
struct OrdersListPayload: Decodable {
    let orders: [StoreOrder]

    init(from decoder: Decoder) throws {
        if let array = try? decoder.singleValueContainer().decode([StoreOrderDTO].self) {
            orders = array.compactMap { $0.normalized() }
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let items = try container.decodeIfPresent([StoreOrderDTO].self, forKey: .items) {
            orders = items.compactMap { $0.normalized() }
        } else if let orders = try container.decodeIfPresent([StoreOrderDTO].self, forKey: .orders) {
            self.orders = orders.compactMap { $0.normalized() }
        } else {
            orders = []
        }
    }

    private enum CodingKeys: String, CodingKey {
        case items, orders
    }
}
