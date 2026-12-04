//
//  OrdersView.swift
//  cuberro
//

import SwiftUI

struct OrdersView: View {
    @Environment(AuthStore.self) private var auth

    @State private var orders: [StoreOrder] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showLogin = false

    var body: some View {
        Group {
            if !auth.isAuthenticated {
                VStack(spacing: 14) {
                    Image(systemName: "shippingbox")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(CuberroTheme.accentDeep)

                    Text("Sign in to see orders")
                        .font(CuberroTheme.ui(18, weight: .medium))
                        .foregroundStyle(CuberroTheme.textPrimary)

                    Text("Your order history from cuberro.com appears here after you sign in.")
                        .font(CuberroTheme.ui(14))
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)

                    Button("Sign in") {
                        showLogin = true
                    }
                    .buttonStyle(CuberroPrimaryButtonStyle(background: CuberroTheme.accentDeep, uppercase: false))
                    .frame(maxWidth: 220)
                    .padding(.top, 4)
                }
                .frame(maxWidth: 360)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isLoading && orders.isEmpty {
                ProgressView("Loading orders…")
                    .font(CuberroTheme.ui(14))
                    .foregroundStyle(CuberroTheme.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage, orders.isEmpty {
                ContentUnavailableView {
                    Label("Couldn’t load orders", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Retry") {
                        Task { await reload() }
                    }
                    .buttonStyle(CuberroPrimaryButtonStyle())
                    .frame(maxWidth: 200)
                }
            } else if orders.isEmpty {
                ContentUnavailableView {
                    Label("No orders yet", systemImage: "shippingbox")
                } description: {
                    Text("When you place an order on Cuberro, it will show up here.")
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(orders) { order in
                            NavigationLink {
                                OrderDetailView(order: order)
                            } label: {
                                OrderRowCard(order: order)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .frame(maxWidth: CuberroTheme.readableMaxWidth)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(CuberroTheme.background.ignoresSafeArea())
        .navigationTitle("Orders")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showLogin) {
            NavigationStack {
                LoginView {
                    showLogin = false
                    Task { await reload() }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { showLogin = false }
                            .foregroundStyle(CuberroTheme.accentDeep)
                    }
                }
            }
            .preferredColorScheme(.light)
        }
        .refreshable {
            await reload()
        }
        .task(id: auth.isAuthenticated) {
            if auth.isAuthenticated {
                await reload()
            } else {
                orders = []
                errorMessage = nil
            }
        }
    }

    @MainActor
    private func reload() async {
        guard auth.isAuthenticated else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            orders = try await OrdersService.fetchMyOrders()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Check your connection and try again."
            orders = []
        }
    }
}

private struct OrderStatusBadge: View {
    let label: String
    let tone: StoreOrder.StatusTone

    var body: some View {
        Text(label.uppercased())
            .font(CuberroTheme.ui(10, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous))
    }

    private var foregroundColor: Color {
        switch tone {
        case .success: return CuberroTheme.accentDeep
        case .warning: return CuberroTheme.warning
        case .failure: return CuberroTheme.danger
        }
    }

    private var backgroundColor: Color {
        switch tone {
        case .success: return CuberroTheme.successSoft
        case .warning: return CuberroTheme.warningSoft
        case .failure: return CuberroTheme.dangerSoft
        }
    }
}

private struct OrderProductThumbnail: View {
    let url: URL?
    let size: CGFloat

    var body: some View {
        ZStack {
            Color.white
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Image(systemName: "bag")
                            .font(.body)
                            .foregroundStyle(CuberroTheme.textMuted)
                    }
                }
            } else {
                Image(systemName: "bag")
                    .font(.body)
                    .foregroundStyle(CuberroTheme.textMuted)
            }
        }
        .frame(width: size, height: size)
        .clipped()
        .padding(3)
        .background(Color.white)
        .overlay(Rectangle().strokeBorder(CuberroTheme.border, lineWidth: 1))
    }
}

private struct OrderRowCard: View {
    let order: StoreOrder

    var body: some View {
        CuberroCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(order.title)
                            .font(CuberroTheme.ui(14, weight: .semibold))
                            .foregroundStyle(CuberroTheme.textPrimary)
                        if !order.formattedDate.isEmpty {
                            Text(order.formattedDate)
                                .font(CuberroTheme.ui(12))
                                .foregroundStyle(CuberroTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 8)
                    OrderStatusBadge(label: order.statusLabel, tone: order.statusTone)
                }

                if let first = order.items.first {
                    CuberroDivider()

                    HStack(spacing: 12) {
                        OrderProductThumbnail(url: first.imageURL, size: 52)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(first.name)
                                .font(CuberroTheme.ui(13, weight: .medium))
                                .foregroundStyle(CuberroTheme.textPrimary)
                                .lineLimit(2)

                            HStack(spacing: 6) {
                                if let variant = first.variant {
                                    Text(variant)
                                }
                                Text("Qty \(first.quantity)")
                                if order.items.count > 1 {
                                    Text("· +\(order.items.count - 1) more")
                                }
                            }
                            .font(CuberroTheme.ui(12))
                            .foregroundStyle(CuberroTheme.textSecondary)
                            .lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        Text(first.formattedLineTotal)
                            .font(CuberroTheme.ui(13, weight: .medium))
                            .foregroundStyle(CuberroTheme.textPrimary)
                    }
                }

                CuberroDivider()

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sub-total: \(order.formattedSubtotal)")
                            .font(CuberroTheme.ui(12))
                            .foregroundStyle(CuberroTheme.textSecondary)
                        if let code = order.discountCode {
                            Text("Discount code: \(code)")
                                .font(CuberroTheme.ui(11, weight: .medium))
                                .foregroundStyle(CuberroTheme.accentDeep)
                        }
                    }
                    Spacer(minLength: 8)
                    HStack(spacing: 4) {
                        Text(order.formattedTotal)
                            .font(CuberroTheme.ui(15, weight: .semibold))
                            .foregroundStyle(CuberroTheme.textPrimary)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(CuberroTheme.textMuted)
                    }
                }
            }
            .padding(14)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct OrderDetailView: View {
    let order: StoreOrder

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Order Details")
                            .font(CuberroTheme.ui(20, weight: .medium))
                            .foregroundStyle(CuberroTheme.textPrimary)
                        Text(headerSubtitle)
                            .font(CuberroTheme.ui(12))
                            .foregroundStyle(CuberroTheme.textSecondary)
                    }
                    Spacer(minLength: 8)
                    OrderStatusBadge(label: order.statusLabel, tone: order.statusTone)
                }
                .padding(.bottom, 10)
                .overlay(alignment: .bottom) { CuberroDivider() }

                // Product Line Items (matches cuberro.com In My Bag layout)
                if !order.items.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Array(order.items.enumerated()), id: \.element.id) { index, item in
                            HStack(alignment: .top, spacing: 14) {
                                OrderProductThumbnail(url: item.imageURL, size: 68)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.name)
                                        .font(CuberroTheme.ui(14, weight: .regular))
                                        .foregroundStyle(CuberroTheme.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)

                                    if let variant = item.variant {
                                        Text(variant)
                                            .font(CuberroTheme.ui(12))
                                            .foregroundStyle(CuberroTheme.textSecondary)
                                    }

                                    Text(item.formattedUnitPrice)
                                        .font(CuberroTheme.ui(13))
                                        .foregroundStyle(CuberroTheme.textPrimary)
                                        .padding(.top, 2)

                                    HStack {
                                        Text("Qty: \(item.quantity)")
                                            .font(CuberroTheme.ui(12))
                                            .foregroundStyle(CuberroTheme.textPrimary)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .overlay(
                                                Rectangle().strokeBorder(CuberroTheme.border, lineWidth: 1)
                                            )

                                        Spacer()

                                        Text(item.formattedLineTotal)
                                            .font(CuberroTheme.ui(14, weight: .medium))
                                            .foregroundStyle(CuberroTheme.textPrimary)
                                    }
                                    .padding(.top, 6)
                                }
                            }
                            .padding(.vertical, 12)

                            if index < order.items.count - 1 {
                                CuberroDivider()
                            }
                        }
                    }
                    .overlay(alignment: .bottom) { CuberroDivider() }
                }

                // Discount code section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Discount code")
                        .font(CuberroTheme.ui(13, weight: .medium))
                        .foregroundStyle(CuberroTheme.textPrimary)

                    HStack(spacing: 8) {
                        HStack {
                            Text(order.discountCode ?? "No discount code applied")
                                .font(CuberroTheme.ui(13))
                                .tracking(order.discountCode == nil ? 0 : 0.8)
                                .foregroundStyle(
                                    order.discountCode == nil ? CuberroTheme.textMuted : CuberroTheme.textPrimary
                                )
                            Spacer()
                            if order.discountAmount > 0 {
                                Text(order.formattedDiscount)
                                    .font(CuberroTheme.ui(13, weight: .medium))
                                    .foregroundStyle(CuberroTheme.accentDeep)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Color.white)
                        .overlay(Rectangle().strokeBorder(CuberroTheme.border, lineWidth: 1))

                        if order.discountCode != nil {
                            Text("Applied")
                                .font(CuberroTheme.ui(13, weight: .medium))
                                .foregroundStyle(CuberroTheme.accentDeep)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(Color.white)
                                .overlay(Rectangle().strokeBorder(CuberroTheme.textPrimary, lineWidth: 1))
                        }
                    }
                }

                // Bordered Summary Box (matches cuberro.com In My Bag summary)
                CuberroCard {
                    VStack(alignment: .leading, spacing: 10) {
                        summaryLine("Sub-total:", value: order.formattedSubtotal)
                        summaryLine("Delivery:", value: order.formattedShipping)

                        if order.discountAmount > 0 {
                            let label = order.discountCode.map { "Discount (\($0)):" } ?? "Discount:"
                            HStack {
                                Text(label)
                                Spacer()
                                Text(order.formattedDiscount)
                            }
                            .font(CuberroTheme.ui(14))
                            .foregroundStyle(CuberroTheme.accentDeep)
                        }

                        CuberroDivider()
                            .padding(.vertical, 2)

                        HStack {
                            Text("Total:")
                                .font(CuberroTheme.ui(17, weight: .medium))
                                .foregroundStyle(CuberroTheme.textPrimary)
                            Spacer()
                            Text(order.formattedTotal)
                                .font(CuberroTheme.ui(17, weight: .semibold))
                                .foregroundStyle(CuberroTheme.textPrimary)
                        }

                        if !order.paymentStatus.isEmpty {
                            Text("Payment status: \(order.paymentStatus.capitalized) · Free delivery over £60 on eligible orders.")
                                .font(CuberroTheme.ui(12))
                                .foregroundStyle(CuberroTheme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 2)
                        }

                        NavigationLink {
                            InAppWebView(
                                url: order.webURL,
                                allowsWishlistSaving: false,
                                title: "Order on website"
                            )
                        } label: {
                            Text("Open in website account")
                                .font(CuberroTheme.ui(14, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    CuberroTheme.charcoal,
                                    in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 6)

                        if let trackingURL = order.trackingURL {
                            Link(destination: trackingURL) {
                                Text("Track parcel")
                                    .font(CuberroTheme.ui(14, weight: .medium))
                                    .foregroundStyle(CuberroTheme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                            }
                        }
                    }
                    .padding(16)
                }
            }
            .frame(maxWidth: CuberroTheme.readableMaxWidth)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .background(CuberroTheme.background.ignoresSafeArea())
        .navigationTitle(order.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSubtitle: String {
        var parts: [String] = []
        if !order.formattedDate.isEmpty { parts.append("Placed \(order.formattedDate)") }
        if !order.paymentLabel.isEmpty { parts.append(order.paymentLabel) }
        return parts.joined(separator: " · ")
    }

    private func summaryLine(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
        }
        .font(CuberroTheme.ui(14))
        .foregroundStyle(CuberroTheme.textSecondary)
    }
}

#Preview("Signed out") {
    NavigationStack {
        OrdersView()
    }
    .environment(AuthStore())
    .environment(WishlistStore())
}
