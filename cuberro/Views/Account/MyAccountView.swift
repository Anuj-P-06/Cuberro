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
                    .buttonStyle(.borderedProminent)
                    .tint(CuberroTheme.accentDeep)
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
                }
            }
        }
        .navigationDestination(for: WebSection.self) { section in
            InAppWebView(url: section.url, allowsWishlistSaving: false, title: section.title)
        }
        .sheet(isPresented: $isEditing) {
            editSheet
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
        List {
            Section {
                HStack(spacing: 14) {
                    Text(initials)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(CuberroTheme.accentDeep, in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(auth.user?.displayName ?? "Cuberro member")
                            .font(.headline)
                            .foregroundStyle(CuberroTheme.textPrimary)
                        if let email = auth.user?.email, !email.isEmpty {
                            Text(email)
                                .font(.subheadline)
                                .foregroundStyle(CuberroTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 6)
            }

            Section("Details") {
                LabeledContent("Name", value: nonEmpty(auth.user?.name) ?? "Not set")
                LabeledContent("Email", value: nonEmpty(auth.user?.email) ?? "Not set")
                LabeledContent("Phone", value: nonEmpty(auth.user?.phone) ?? "Not set")
                Button {
                    startEditing()
                } label: {
                    Label("Edit details", systemImage: "pencil")
                }
                .foregroundStyle(CuberroTheme.accentDeep)
            }

            Section("Shopping") {
                NavigationLink {
                    OrdersView()
                } label: {
                    Label("Orders", systemImage: "shippingbox")
                }
                Button {
                    tabs.selectedTab = .wishlist
                } label: {
                    Label("Wishlist", systemImage: "heart")
                }
                .foregroundStyle(CuberroTheme.textPrimary)
            }

            Section {
                ForEach(webSections) { section in
                    NavigationLink(value: section) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(section.title)
                                Text(section.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(CuberroTheme.textSecondary)
                            }
                        } icon: {
                            Image(systemName: section.systemImage)
                                .foregroundStyle(CuberroTheme.accentDeep)
                        }
                    }
                }
            } header: {
                Text("More")
            } footer: {
                Text("These sections open cuberro.com, already signed in.")
            }

            if let error = auth.profileError {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var editSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Full name", text: $editName)
                        .textContentType(.name)
                    TextField("Phone", text: $editPhone)
                        .textContentType(.telephoneNumber)
                        #if os(iOS)
                        .keyboardType(.phonePad)
                        #endif
                } footer: {
                    Text("Your email is used to sign in and can’t be changed here.")
                }

                if let error = saveError {
                    Section {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Edit details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        saveError = nil
                        isEditing = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button("Save") { save() }
                            .disabled(editName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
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
