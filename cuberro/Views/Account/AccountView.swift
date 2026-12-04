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
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    headerBanner

                    if auth.isAuthenticated {
                        VStack(alignment: .leading, spacing: 8) {
                            CuberroSectionKicker(text: "Account")
                            CuberroCard {
                                VStack(spacing: 0) {
                                    NavigationLink {
                                        OrdersView()
                                    } label: {
                                        editorialRow(title: "Orders", subtitle: nil, systemImage: "shippingbox")
                                    }
                                    .buttonStyle(.plain)

                                    CuberroDivider()

                                    NavigationLink {
                                        MyAccountView()
                                    } label: {
                                        editorialRow(
                                            title: "My account",
                                            subtitle: "Profile, addresses, and more",
                                            systemImage: "person.text.rectangle"
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    CuberroDivider()

                                    Button {
                                        Task { await auth.logout() }
                                    } label: {
                                        editorialRow(
                                            title: "Sign out",
                                            subtitle: nil,
                                            systemImage: "rectangle.portrait.and.arrow.right",
                                            isDestructive: true,
                                            showChevron: false
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        CuberroSectionKicker(text: "Support")
                        CuberroCard {
                            VStack(spacing: 0) {
                                ForEach(Array(supportLinks.enumerated()), id: \.element.id) { index, item in
                                    NavigationLink(value: item) {
                                        editorialRow(
                                            title: item.title,
                                            subtitle: item.subtitle,
                                            systemImage: item.systemImage,
                                            isDestructive: item.path.contains("delete")
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    if index < supportLinks.count - 1 {
                                        CuberroDivider()
                                    }
                                }
                            }
                        }
                    }

                    Text(
                        auth.isAuthenticated
                            ? "Wishlist syncs with your Cuberro account while signed in."
                            : "Wishlist stays on this device until you sign in — then it syncs with cuberro.com."
                    )
                    .font(CuberroTheme.ui(12))
                    .foregroundStyle(CuberroTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 2)

                    VStack(alignment: .leading, spacing: 8) {
                        CuberroSectionKicker(text: "App")
                        CuberroCard {
                            VStack(spacing: 0) {
                                HStack {
                                    Text("Build")
                                        .font(CuberroTheme.ui(14))
                                        .foregroundStyle(CuberroTheme.textPrimary)
                                    Spacer()
                                    Text(CuberroTheme.appVersionString)
                                        .font(CuberroTheme.ui(13))
                                        .foregroundStyle(CuberroTheme.textSecondary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 13)

                                CuberroDivider()

                                Button {
                                    onboarding.reset()
                                } label: {
                                    HStack {
                                        Text("Replay onboarding")
                                            .font(CuberroTheme.ui(14, weight: .medium))
                                            .foregroundStyle(CuberroTheme.accentDeep)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(CuberroTheme.textMuted)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 13)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .frame(maxWidth: CuberroTheme.readableMaxWidth)
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.inline)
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
                                    .foregroundStyle(CuberroTheme.accentDeep)
                            }
                        }
                }
                .preferredColorScheme(.light)
            }
        }
    }

    private var headerBanner: some View {
        CuberroCard(background: CuberroTheme.cream, borderColor: CuberroTheme.creamBorder) {
            if auth.isAuthenticated {
                HStack(spacing: 14) {
                    Text(initials)
                        .font(CuberroTheme.ui(16, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(CuberroTheme.charcoal, in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(auth.user?.displayName ?? "Signed in")
                            .font(CuberroTheme.ui(16, weight: .semibold))
                            .foregroundStyle(CuberroTheme.textPrimary)
                        if let email = auth.user?.email, !email.isEmpty {
                            Text(email)
                                .font(CuberroTheme.ui(13))
                                .foregroundStyle(CuberroTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Cuberro")
                        .font(CuberroTheme.serif(24))
                        .foregroundStyle(CuberroTheme.textPrimary)

                    Text("Sign in to view your orders, wishlist, and account details.")
                        .font(CuberroTheme.ui(13))
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 10) {
                        Button {
                            showLogin = true
                        } label: {
                            Text("Sign in")
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .buttonStyle(CuberroPrimaryButtonStyle(background: CuberroTheme.accentDeep, uppercase: false))

                        NavigationLink {
                            InAppWebView(
                                url: URL(string: "/account/register", relativeTo: CuberroTheme.baseURL)!.absoluteURL,
                                allowsWishlistSaving: false,
                                title: "Create account"
                            )
                        } label: {
                            Text("Create account")
                                .font(CuberroTheme.ui(13, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .foregroundStyle(CuberroTheme.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .padding(.horizontal, 8)
                                .background(Color.white)
                                .overlay(
                                    RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                                        .strokeBorder(CuberroTheme.textPrimary, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
    }

    private func editorialRow(
        title: String,
        subtitle: String?,
        systemImage: String,
        isDestructive: Bool = false,
        showChevron: Bool = true
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(isDestructive ? CuberroTheme.danger : CuberroTheme.accentDeep)
                .frame(width: 22, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(CuberroTheme.ui(14, weight: .regular))
                    .foregroundStyle(isDestructive ? CuberroTheme.danger : CuberroTheme.textPrimary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(CuberroTheme.ui(12))
                        .foregroundStyle(CuberroTheme.textSecondary)
                }
            }

            Spacer(minLength: 8)

            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CuberroTheme.textMuted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }

    private var initials: String {
        let source = auth.user?.name?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? (auth.user?.name ?? "C")
            : (auth.user?.email ?? "C")
        let parts = source.split(whereSeparator: { $0 == " " || $0 == "@" || $0 == "." })
        let letters = parts.prefix(2).compactMap(\.first).map { String($0).uppercased() }
        return letters.isEmpty ? "C" : letters.joined()
    }
}

#Preview {
    AccountView()
        .environment(WishlistStore())
        .environment(OnboardingStore())
        .environment(AuthStore())
        .environment(AppTabRouter())
}
