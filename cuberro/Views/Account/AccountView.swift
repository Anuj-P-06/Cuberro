//
//  AccountView.swift
//  cuberro
//

import SwiftUI

struct AccountView: View {
    @Environment(OnboardingStore.self) private var onboarding
    @Environment(AuthStore.self) private var auth

    @State private var showLogin = false

    private struct LinkItem: Identifiable, Hashable {
        var id: String { path + "|" + title }
        let title: String
        let subtitle: String?
        let systemImage: String
        let path: String
        let allowsWishlistSaving: Bool

        var url: URL {
            URL(string: path, relativeTo: CuberroTheme.baseURL)!.absoluteURL
        }
    }

    private let supportLinks: [LinkItem] = [
        .init(title: "Contact support", subtitle: nil, systemImage: "envelope", path: "/pages/contact", allowsWishlistSaving: false),
        .init(title: "Help & FAQ", subtitle: nil, systemImage: "questionmark.circle", path: "/pages/help", allowsWishlistSaving: false),
        .init(title: "Delivery & returns", subtitle: nil, systemImage: "shippingbox", path: "/policies/shipping", allowsWishlistSaving: false),
        .init(title: "Book nursery styling", subtitle: "Virtual 1:1 advisory", systemImage: "calendar", path: "/pages/contact", allowsWishlistSaving: false),
        .init(title: "Delete account", subtitle: "Request removal of your Cuberro account", systemImage: "trash", path: "/pages/delete-account", allowsWishlistSaving: false),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cuberro")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(CuberroTheme.textPrimary)

                        if auth.isAuthenticated {
                            Text(auth.user?.displayName ?? "Signed in")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CuberroTheme.accentDeep)
                            if let email = auth.user?.email, !email.isEmpty {
                                Text(email)
                                    .font(.caption)
                                    .foregroundStyle(CuberroTheme.textSecondary)
                            }
                        } else {
                            Text("Sign in to view your orders and account details.")
                                .font(.subheadline)
                                .foregroundStyle(CuberroTheme.textSecondary)
                        }
                    }
                    .padding(.vertical, 6)
                    .listRowBackground(CuberroTheme.background)
                }

                Section("Account") {
                    if auth.isAuthenticated {
                        NavigationLink {
                            OrdersView()
                        } label: {
                            Label("Orders", systemImage: "shippingbox")
                        }

                        NavigationLink {
                            MyAccountView()
                        } label: {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("My account")
                                    Text("Profile, addresses, and more")
                                        .font(.caption)
                                        .foregroundStyle(CuberroTheme.textSecondary)
                                }
                            } icon: {
                                Image(systemName: "person.text.rectangle")
                                    .foregroundStyle(CuberroTheme.accentDeep)
                            }
                        }

                        Button("Sign out", role: .destructive) {
                            Task { await auth.logout() }
                        }
                    } else {
                        Button {
                            showLogin = true
                        } label: {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Sign in")
                                    Text("Use your cuberro.com email and password")
                                        .font(.caption)
                                        .foregroundStyle(CuberroTheme.textSecondary)
                                }
                            } icon: {
                                Image(systemName: "person.crop.circle")
                                    .foregroundStyle(CuberroTheme.accentDeep)
                            }
                        }

                        NavigationLink {
                            InAppWebView(
                                url: URL(string: "/account/register", relativeTo: CuberroTheme.baseURL)!.absoluteURL,
                                allowsWishlistSaving: false,
                                title: "Create account"
                            )
                        } label: {
                            Label("Create account", systemImage: "person.badge.plus")
                        }
                    }
                }

                Section("Support") {
                    ForEach(supportLinks) { item in
                        NavigationLink(value: item) {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                    if let subtitle = item.subtitle {
                                        Text(subtitle)
                                            .font(.caption)
                                            .foregroundStyle(CuberroTheme.textSecondary)
                                    }
                                }
                            } icon: {
                                Image(systemName: item.systemImage)
                                    .foregroundStyle(item.path.contains("delete") ? Color.red : CuberroTheme.accentDeep)
                            }
                        }
                        .foregroundStyle(item.path.contains("delete") ? Color.red : CuberroTheme.textPrimary)
                    }
                }

                Section {
                    Text(
                        auth.isAuthenticated
                            ? "Wishlist syncs with your Cuberro account while signed in."
                            : "Wishlist stays on this device until you sign in — then it syncs with the website."
                    )
                        .font(.footnote)
                        .foregroundStyle(CuberroTheme.textSecondary)
                }

                Section("App") {
                    LabeledContent("Build", value: CuberroTheme.appVersionString)

                    Button("Replay onboarding") {
                        onboarding.reset()
                    }
                    .foregroundStyle(CuberroTheme.accentDeep)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Account")
            .navigationDestination(for: LinkItem.self) { item in
                InAppWebView(
                    url: item.url,
                    allowsWishlistSaving: item.allowsWishlistSaving,
                    title: item.title
                )
            }
            .sheet(isPresented: $showLogin) {
                NavigationStack {
                    LoginView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Close") { showLogin = false }
                            }
                        }
                }
            }
        }
    }
}

#Preview {
    AccountView()
        .environment(WishlistStore())
        .environment(OnboardingStore())
        .environment(AuthStore())
        .environment(AppTabRouter())
}
