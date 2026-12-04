//
//  MyAccountView.swift
//  cuberro
//
//  App Review Guideline 2.1(a): "My account" is a native screen backed by
//  `/users/me`, with its own loading, error and retry states, so it always
//  shows content on iPhone and iPad. Website-only sections (addresses,
//  payments, password) open in the in-app web view with the app's session.
//

import SwiftUI

struct MyAccountView: View {
    @Environment(AuthStore.self) private var auth
    @Environment(AppTabRouter.self) private var tabs

    @State private var isEditing = false
    @State private var editName = ""
    @State private var editPhone = ""
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var didInitialLoad = false

    private struct WebSection: Identifiable, Hashable {
        var id: String { path }
        let title: String
        let subtitle: String
        let systemImage: String
        let path: String

        var url: URL {
            URL(string: path, relativeTo: CuberroTheme.baseURL)!.absoluteURL
        }
    }

    private let webSections: [WebSection] = [
        .init(title: "Addresses", subtitle: "Delivery and billing addresses", systemImage: "mappin.and.ellipse", path: "/account/addresses"),
        .init(title: "Payment methods", subtitle: "Saved cards", systemImage: "creditcard", path: "/account/payments"),
        .init(title: "Profile & password", subtitle: "Change your password and preferences", systemImage: "lock", path: "/account/profile"),
        .init(title: "My baby list", subtitle: "Your registry on cuberro.com", systemImage: "gift", path: "/account/my-baby-list"),
    ]

    var body: some View {
        Group {
            if !auth.isAuthenticated {
                ContentUnavailableView {
                    Label("You’re signed out", systemImage: "person.crop.circle.badge.questionmark")
                } description: {
                    Text("Sign in from the Account tab to see your details.")
                }
            } else if auth.user == nil && auth.isRefreshingProfile {
                ProgressView("Loading your account…")
                    .font(CuberroTheme.ui(14))
                    .foregroundStyle(CuberroTheme.textSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if auth.user == nil, let error = auth.profileError {
                ContentUnavailableView {
                    Label("Couldn’t load your account", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error)
                } actions: {
                    Button("Retry") {
                        Task { await auth.refreshProfile() }
                    }
                    .buttonStyle(CuberroPrimaryButtonStyle())
                    .frame(maxWidth: 200)
                }
            } else {
                content
            }
        }
        .background(CuberroTheme.background.ignoresSafeArea())
        .navigationTitle("My account")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if auth.isAuthenticated, auth.user != nil {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { startEditing() }
                        .foregroundStyle(CuberroTheme.accentDeep)
                }
            }
        }
        .navigationDestination(for: WebSection.self) { section in
            InAppWebView(url: section.url, allowsWishlistSaving: false, title: section.title)
        }
        .sheet(isPresented: $isEditing) {
            editSheet
                .preferredColorScheme(.light)
        }
        .refreshable {
            await auth.refreshProfile()
        }
        .task {
            guard !didInitialLoad else { return }
            didInitialLoad = true
            await auth.refreshProfile()
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // Warm cream profile header
                CuberroCard(background: CuberroTheme.cream, borderColor: CuberroTheme.creamBorder) {
                    HStack(spacing: 14) {
                        Text(initials)
                            .font(CuberroTheme.ui(16, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: 50, height: 50)
                            .background(CuberroTheme.charcoal, in: Circle())
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(auth.user?.displayName ?? "Cuberro member")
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
                }

                // Details
                VStack(alignment: .leading, spacing: 8) {
                    CuberroSectionKicker(text: "Details")
                    CuberroCard {
                        VStack(spacing: 0) {
                            detailRow("Name", value: nonEmpty(auth.user?.name) ?? "Not set")
                            CuberroDivider()
                            detailRow("Email", value: nonEmpty(auth.user?.email) ?? "Not set")
                            CuberroDivider()
                            detailRow("Phone", value: nonEmpty(auth.user?.phone) ?? "Not set")
                            CuberroDivider()
                            Button {
                                startEditing()
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 14))
                                        .foregroundStyle(CuberroTheme.accentDeep)
                                    Text("Edit details")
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

                // Shopping
                VStack(alignment: .leading, spacing: 8) {
                    CuberroSectionKicker(text: "Shopping")
                    CuberroCard {
                        VStack(spacing: 0) {
                            NavigationLink {
                                OrdersView()
                            } label: {
                                linkRow(title: "Orders", subtitle: nil, systemImage: "shippingbox")
                            }
                            .buttonStyle(.plain)

                            CuberroDivider()

                            Button {
                                tabs.selectedTab = .wishlist
                            } label: {
                                linkRow(title: "Wishlist", subtitle: nil, systemImage: "heart")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // More (cuberro.com authenticated sections)
                VStack(alignment: .leading, spacing: 8) {
                    CuberroSectionKicker(text: "More")
                    CuberroCard {
                        VStack(spacing: 0) {
                            ForEach(Array(webSections.enumerated()), id: \.element.id) { index, section in
                                NavigationLink(value: section) {
                                    linkRow(
                                        title: section.title,
                                        subtitle: section.subtitle,
                                        systemImage: section.systemImage
                                    )
                                }
                                .buttonStyle(.plain)

                                if index < webSections.count - 1 {
                                    CuberroDivider()
                                }
                            }
                        }
                    }

                    Text("These sections open cuberro.com, already signed in.")
                        .font(CuberroTheme.ui(12))
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .padding(.horizontal, 2)
                }

                if let error = auth.profileError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                        Text(error)
                            .font(CuberroTheme.ui(12))
                    }
                    .foregroundStyle(CuberroTheme.warning)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CuberroTheme.warningSoft)
                }
            }
            .frame(maxWidth: CuberroTheme.readableMaxWidth)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
    }

    private func detailRow(_ label: String, value: String) -> some View {
        HStack(spacing: 12) {
            Text(label)
                .font(CuberroTheme.ui(14))
                .foregroundStyle(CuberroTheme.textPrimary)
            Spacer(minLength: 8)
            Text(value)
                .font(CuberroTheme.ui(14))
                .foregroundStyle(CuberroTheme.textSecondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
    }

    private func linkRow(title: String, subtitle: String?, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 15))
                .foregroundStyle(CuberroTheme.accentDeep)
                .frame(width: 22, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(CuberroTheme.ui(14))
                    .foregroundStyle(CuberroTheme.textPrimary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(CuberroTheme.ui(12))
                        .foregroundStyle(CuberroTheme.textSecondary)
                }
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(CuberroTheme.textMuted)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }

    private var editSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        CuberroSectionKicker(text: "Full name")
                        TextField("Full name", text: $editName)
                            .font(CuberroTheme.ui(15))
                            .foregroundStyle(CuberroTheme.textPrimary)
                            .textContentType(.name)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .background(Color.white)
                            .overlay(Rectangle().strokeBorder(CuberroTheme.border, lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        CuberroSectionKicker(text: "Phone")
                        TextField("Phone", text: $editPhone)
                            .font(CuberroTheme.ui(15))
                            .foregroundStyle(CuberroTheme.textPrimary)
                            .textContentType(.telephoneNumber)
                            #if os(iOS)
                            .keyboardType(.phonePad)
                            #endif
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .background(Color.white)
                            .overlay(Rectangle().strokeBorder(CuberroTheme.border, lineWidth: 1))
                    }

                    Text("Your email is used to sign in and can’t be changed here.")
                        .font(CuberroTheme.ui(12))
                        .foregroundStyle(CuberroTheme.textSecondary)

                    if let error = saveError {
                        Text(error)
                            .font(CuberroTheme.ui(13))
                            .foregroundStyle(CuberroTheme.danger)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CuberroTheme.dangerSoft)
                    }

                    Button {
                        save()
                    } label: {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                                .frame(maxWidth: .infinity)
                        } else {
                            Text("Save changes")
                        }
                    }
                    .buttonStyle(CuberroPrimaryButtonStyle())
                    .disabled(isSaving || editName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(isSaving || editName.trimmingCharacters(in: .whitespaces).isEmpty ? 0.6 : 1)
                    .padding(.top, 4)
                }
                .frame(maxWidth: 480)
                .padding(.horizontal, 18)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
            }
            .background(CuberroTheme.background.ignoresSafeArea())
            .navigationTitle("Edit details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        saveError = nil
                        isEditing = false
                    }
                    .foregroundStyle(CuberroTheme.accentDeep)
                }
            }
        }
    }

    private var initials: String {
        let source = nonEmpty(auth.user?.name) ?? nonEmpty(auth.user?.email) ?? "C"
        let parts = source.split(whereSeparator: { $0 == " " || $0 == "@" || $0 == "." })
        let letters = parts.prefix(2).compactMap(\.first).map { String($0).uppercased() }
        return letters.isEmpty ? "C" : letters.joined()
    }

    private func nonEmpty(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        return value
    }

    private func startEditing() {
        editName = auth.user?.name ?? ""
        editPhone = auth.user?.phone ?? ""
        saveError = nil
        isEditing = true
    }

    private func save() {
        isSaving = true
        saveError = nil
        Task {
            let error = await auth.updateProfile(name: editName, phone: editPhone)
            isSaving = false
            if let error {
                saveError = error
            } else {
                isEditing = false
            }
        }
    }
}

#Preview {
    NavigationStack {
        MyAccountView()
    }
    .environment(AuthStore())
    .environment(AppTabRouter())
    .environment(WishlistStore())
}
