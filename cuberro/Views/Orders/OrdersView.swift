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
                ContentUnavailableView {
                    Label("Sign in to see orders", systemImage: "shippingbox")
                } description: {
                    Text("Your order history from cuberro.com appears here after you sign in.")
                } actions: {
                    Button("Sign in") {
                        showLogin = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(CuberroTheme.accentDeep)
                }
            } else if isLoading && orders.isEmpty {
                ProgressView("Loading orders…")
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
                    .buttonStyle(.borderedProminent)
                    .tint(CuberroTheme.accentDeep)
                }
            } else if orders.isEmpty {
                ContentUnavailableView {
                    Label("No orders yet", systemImage: "shippingbox")
                } description: {
                    Text("When you place an order on Cuberro, it will show up here.")
                }
            } else {
                List(orders) { order in
                    NavigationLink {
                        OrderDetailView(order: order)
                    } label: {
                        OrderRow(order: order)
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(CuberroTheme.background.ignoresSafeArea())
        .navigationTitle("Orders")
        .sheet(isPresented: $showLogin) {
            NavigationStack {
                LoginView {
                    showLogin = false
                    Task { await reload() }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { showLogin = false }
                    }
                }
            }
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

private struct OrderRow: View {
    let order: StoreOrder

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(order.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(CuberroTheme.textPrimary)
                Spacer()
                Text(order.formattedTotal)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(CuberroTheme.accentDeep)
            }

            HStack {
                Text(order.statusLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CuberroTheme.accentDeep)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(CuberroTheme.accent.opacity(0.12), in: Capsule())

                if !order.formattedDate.isEmpty {
                    Text(order.formattedDate)
                        .font(.caption)
                        .foregroundStyle(CuberroTheme.textSecondary)
                }

                Spacer()

                if order.itemCount > 0 {
                    Text("\(order.itemCount) item\(order.itemCount == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(CuberroTheme.textSecondary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

private struct OrderDetailView: View {
    let order: StoreOrder

    var body: some View {
        List {
            Section("Order") {
                LabeledContent("Number", value: order.title)
                LabeledContent("Status", value: order.statusLabel)
                if !order.formattedDate.isEmpty {
                    LabeledContent("Placed", value: order.formattedDate)
                }
                LabeledContent("Total", value: order.formattedTotal)
                if !order.paymentStatus.isEmpty {
                    LabeledContent("Payment", value: order.paymentStatus.capitalized)
                }
            }

            Section("Actions") {
                if let trackingURL = order.trackingURL {
                    Link(destination: trackingURL) {
                        Label("Track parcel", systemImage: "location")
                    }
                }

                NavigationLink {
                    InAppWebView(
                        url: order.webURL,
                        allowsWishlistSaving: false,
                        title: "Order on website"
                    )
                } label: {
                    Label("Open in website account", systemImage: "safari")
                }
            }
        }
        .navigationTitle(order.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Signed out") {
    NavigationStack {
        OrdersView()
    }
    .environment(AuthStore())
    .environment(WishlistStore())
}
