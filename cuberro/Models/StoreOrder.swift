//
//  StoreOrder.swift
//  cuberro
//

import Foundation

struct OrderLineItem: Identifiable, Hashable {
    let id: String
    let name: String
    let variant: String?
    let imageURL: URL?
    let quantity: Int
    let unitPrice: Double
    let lineTotal: Double

    var formattedUnitPrice: String {
        StoreOrder.formatGBP(unitPrice)
    }

    var formattedLineTotal: String {
        StoreOrder.formatGBP(lineTotal)
    }
}

struct StoreOrder: Identifiable, Hashable {
    let id: String
    let orderNumber: String
    let status: String
    let paymentStatus: String
    let paymentLabel: String
    let subtotal: Double
    let shippingAmount: Double
    let discountAmount: Double
    let discountCode: String?
    let totalAmount: Double
    let createdAt: Date?
    let itemCount: Int
    let items: [OrderLineItem]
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

    enum StatusTone {
        case success, warning, failure
    }

    var statusTone: StatusTone {
        let lower = status.lowercased()
        if lower.contains("fail") || lower.contains("cancel") || lower.contains("refund") || lower.contains("reject") {
            return .failure
        }
        if lower.contains("deliver") || lower.contains("ship") || lower.contains("fulfil") || lower.contains("complet") || lower.contains("paid") {
            return .success
        }
        return .warning
    }

    var formattedSubtotal: String { Self.formatGBP(subtotal) }
    var formattedShipping: String { shippingAmount <= 0 ? "Free" : Self.formatGBP(shippingAmount) }
    var formattedDiscount: String { "-\(Self.formatGBP(discountAmount))" }
    var formattedTotal: String { Self.formatGBP(totalAmount) }

    var formattedDate: String {
        guard let createdAt else { return "" }
        return Self.dateFormatter.string(from: createdAt)
    }

    static func formatGBP(_ value: Double) -> String {
        gbpFormatter.string(from: NSNumber(value: value))
            ?? String(format: "£%.2f", value)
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
    let payment: String?
    let paymentMethodLabel: String?
    let subtotal: Double?
    let shippingAmount: Double?
    let discountAmount: Double?
    let discountCode: String?
    let totalAmount: Double?
    let createdAt: String?
    let lineItems: [LineItemDTO]?
    let items: [LineItemDTO]?
    let trackingNumber: String?
    let trackingUrl: String?
    let dpd: TrackingBlockDTO?
    let clickAndDrop: TrackingBlockDTO?
    let shippingAddress: ShippingAddressDTO?

    struct ProductRefDTO: Decodable {
        let id: String?
        let _id: String?
        let name: String?
        let title: String?
        let imageUrl: String?
        let image: String?
        let thumbnail: String?
    }

    struct LineItemDTO: Decodable {
        let id: String?
        let _id: String?
        let name: String?
        let title: String?
        let variant: String?
        let color: String?
        let imageUrl: String?
        let image: String?
        let thumbnail: String?
        let quantity: Int?
        let price: Double?
        let unitPrice: Double?
        let total: Double?
        let lineTotal: Double?
        let productRef: ProductRefDTO?

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try? c.decodeIfPresent(String.self, forKey: .id)
            _id = try? c.decodeIfPresent(String.self, forKey: ._id)
            name = try? c.decodeIfPresent(String.self, forKey: .name)
            title = try? c.decodeIfPresent(String.self, forKey: .title)
            variant = try? c.decodeIfPresent(String.self, forKey: .variant)
            color = try? c.decodeIfPresent(String.self, forKey: .color)
            imageUrl = try? c.decodeIfPresent(String.self, forKey: .imageUrl)
            image = try? c.decodeIfPresent(String.self, forKey: .image)
            thumbnail = try? c.decodeIfPresent(String.self, forKey: .thumbnail)
            productRef = try? c.decodeIfPresent(ProductRefDTO.self, forKey: .productId)

            if let value = try? c.decodeIfPresent(Int.self, forKey: .quantity) {
                quantity = value
            } else if let value = try? c.decodeIfPresent(Double.self, forKey: .quantity) {
                quantity = Int(value)
            } else {
                quantity = nil
            }

            func dbl(_ key: CodingKeys) -> Double? {
                if let v = try? c.decodeIfPresent(Double.self, forKey: key) { return v }
                if let v = try? c.decodeIfPresent(Int.self, forKey: key) { return Double(v) }
                if let v = try? c.decodeIfPresent(String.self, forKey: key) { return Double(v) }
                return nil
            }
            price = dbl(.price)
            unitPrice = dbl(.unitPrice)
            total = dbl(.total)
            lineTotal = dbl(.lineTotal)
        }

        private enum CodingKeys: String, CodingKey {
            case id, _id, name, title, variant, color, imageUrl, image, thumbnail
            case quantity, price, unitPrice, total, lineTotal, productId
        }

        func normalized(index: Int) -> OrderLineItem {
            let qty = max(quantity ?? 1, 1)
            let resolvedName = (name ?? title ?? productRef?.name ?? productRef?.title ?? "Cuberro item")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let resolvedVariant = (variant ?? color)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let rawImg = imageUrl ?? image ?? thumbnail ?? productRef?.imageUrl ?? productRef?.image ?? productRef?.thumbnail
            let resolvedURL: URL? = {
                guard let rawImg, !rawImg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
                return StoreSettings.resolveMediaURL(rawImg, siteBase: CuberroTheme.baseURL)
            }()
            let unit = unitPrice ?? price ?? ((lineTotal ?? total).map { $0 / Double(qty) } ?? 0)
            let sum = lineTotal ?? total ?? (unit * Double(qty))
            let itemId = _id ?? id ?? productRef?._id ?? productRef?.id ?? "\(index)-\(resolvedName)"

            return OrderLineItem(
                id: itemId,
                name: resolvedName.isEmpty ? "Cuberro item" : resolvedName,
                variant: resolvedVariant?.isEmpty == true ? nil : resolvedVariant,
                imageURL: resolvedURL,
                quantity: qty,
                unitPrice: unit,
                lineTotal: sum
            )
        }
    }

    struct TrackingBlockDTO: Decodable {
        let trackingNumber: String?
        let consignmentNumber: String?
        let trackingUrl: String?
    }

    struct ShippingAddressDTO: Decodable {
        let postcode: String?
    }

    struct PaymentMethodDTO: Decodable {
        let label: String?
        let type: String?
    }

    struct CouponDTO: Decodable {
        let code: String?
        let discountAmount: Double?
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try? container.decodeIfPresent(String.self, forKey: .id)
        _id = try? container.decodeIfPresent(String.self, forKey: ._id)
        orderNumber = try? container.decodeIfPresent(String.self, forKey: .orderNumber)
        status = try? container.decodeIfPresent(String.self, forKey: .status)
        paymentStatus = try? container.decodeIfPresent(String.self, forKey: .paymentStatus)
        payment = try? container.decodeIfPresent(String.self, forKey: .payment)
        let pm = try? container.decodeIfPresent(PaymentMethodDTO.self, forKey: .paymentMethod)
        paymentMethodLabel = pm?.label ?? pm?.type

        subtotal = Self.decodeFlexibleDouble(container, forKey: .subtotal)
            ?? Self.decodeFlexibleDouble(container, forKey: .subTotal)
        shippingAmount = Self.decodeFlexibleDouble(container, forKey: .shippingAmount)
            ?? Self.decodeFlexibleDouble(container, forKey: .shippingCost)
            ?? Self.decodeFlexibleDouble(container, forKey: .deliveryFee)
        let couponObj = try? container.decodeIfPresent(CouponDTO.self, forKey: .coupon)
        discountAmount = Self.decodeFlexibleDouble(container, forKey: .discountAmount)
            ?? Self.decodeFlexibleDouble(container, forKey: .discount)
            ?? couponObj?.discountAmount
        discountCode = (try? container.decodeIfPresent(String.self, forKey: .discountCode))
            ?? (try? container.decodeIfPresent(String.self, forKey: .couponCode))
            ?? (try? container.decodeIfPresent(String.self, forKey: .promoCode))
            ?? couponObj?.code

        totalAmount = Self.decodeFlexibleDouble(container, forKey: .totalAmount)
        createdAt = try? container.decodeIfPresent(String.self, forKey: .createdAt)
        lineItems = try? container.decodeIfPresent([LineItemDTO].self, forKey: .lineItems)
        items = try? container.decodeIfPresent([LineItemDTO].self, forKey: .items)
        trackingNumber = try? container.decodeIfPresent(String.self, forKey: .trackingNumber)
        trackingUrl = try? container.decodeIfPresent(String.self, forKey: .trackingUrl)
        dpd = try? container.decodeIfPresent(TrackingBlockDTO.self, forKey: .dpd)
        clickAndDrop = try? container.decodeIfPresent(TrackingBlockDTO.self, forKey: .clickAndDrop)
        shippingAddress = try? container.decodeIfPresent(ShippingAddressDTO.self, forKey: .shippingAddress)
    }

    private enum CodingKeys: String, CodingKey {
        case id, _id, orderNumber, status, paymentStatus, payment, paymentMethod
        case subtotal, subTotal, shippingAmount, shippingCost, deliveryFee
        case discountAmount, discount, discountCode, couponCode, promoCode, coupon
        case totalAmount, createdAt
        case lineItems, items, trackingNumber, trackingUrl, dpd, clickAndDrop, shippingAddress
    }

    private static func decodeFlexibleDouble(
        _ container: KeyedDecodingContainer<CodingKeys>,
        forKey key: CodingKeys
    ) -> Double? {
        if let value = try? container.decodeIfPresent(Double.self, forKey: key) { return value }
        if let value = try? container.decodeIfPresent(Int.self, forKey: key) { return Double(value) }
        if let value = try? container.decodeIfPresent(String.self, forKey: key) { return Double(value) }
        return nil
    }

    func normalized() -> StoreOrder? {
        let resolvedID = (_id ?? id ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !resolvedID.isEmpty else { return nil }

        let rawLines = (lineItems?.isEmpty == false ? lineItems : items) ?? []
        let normalizedItems = rawLines.enumerated().map { idx, dto in dto.normalized(index: idx) }
        let count = normalizedItems.reduce(0) { $0 + $1.quantity }

        let total = totalAmount ?? 0
        let computedLinesSum = normalizedItems.reduce(0.0) { $0 + $1.lineTotal }
        let resolvedSubtotal = subtotal ?? (computedLinesSum > 0 ? computedLinesSum : total)
        let resolvedDiscount = max(discountAmount ?? 0, 0)
        let resolvedShipping = max(shippingAmount ?? max(total - resolvedSubtotal + resolvedDiscount, 0), 0)
        let trimmedCode = discountCode?.trimmingCharacters(in: .whitespacesAndNewlines)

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

        let resolvedPayment = (paymentMethodLabel ?? payment ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return StoreOrder(
            id: resolvedID,
            orderNumber: orderNumber ?? "",
            status: status ?? "pending",
            paymentStatus: paymentStatus ?? "",
            paymentLabel: resolvedPayment.isEmpty ? "Card" : resolvedPayment.capitalized,
            subtotal: resolvedSubtotal,
            shippingAmount: resolvedShipping,
            discountAmount: resolvedDiscount,
            discountCode: trimmedCode?.isEmpty == true ? nil : trimmedCode,
            totalAmount: total,
            createdAt: Self.parseDate(createdAt),
            itemCount: count,
            items: normalizedItems,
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
