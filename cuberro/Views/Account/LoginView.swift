//
//  LoginView.swift
//  cuberro
//
//  Matches https://cuberro.com/account/login:
//  Email/Mobile teal toggle, bordered inputs with Show password toggle,
//  Forgotten password link, and "Want to join the family" create-account box.
//

import SwiftUI

struct LoginView: View {
    var onSuccess: (() -> Void)? = nil

    @Environment(AuthStore.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var isMobileMode = false
    @State private var identifier = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var joinMobile = ""

    private let benefits: [String] = [
        "View & manage your orders",
        "Track your current orders in real-time",
        "Make payments and manage your balances 24/7",
        "Customise your profile for a more personal experience",
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Sign in to your Account")
                    .font(CuberroTheme.ui(20, weight: .regular))
                    .foregroundStyle(CuberroTheme.textPrimary)

                // Email | Mobile segmented toggle (matches cuberro.com)
                HStack(spacing: 0) {
                    modeTab(title: "Email", selected: !isMobileMode) {
                        if isMobileMode {
                            isMobileMode = false
                            identifier = ""
                        }
                    }
                    modeTab(title: "Mobile", selected: isMobileMode) {
                        if !isMobileMode {
                            isMobileMode = true
                            identifier = ""
                        }
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                        .strokeBorder(CuberroTheme.border, lineWidth: 1)
                )

                // Email / Mobile input
                TextField(
                    isMobileMode ? "Mobile number (e.g. 07123 456789)" : "Email address",
                    text: $identifier
                )
                .font(CuberroTheme.ui(15))
                .foregroundStyle(CuberroTheme.textPrimary)
                .textContentType(isMobileMode ? .telephoneNumber : .username)
                #if os(iOS)
                .keyboardType(isMobileMode ? .phonePad : .emailAddress)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .padding(.vertical, 13)
                .background(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                        .strokeBorder(CuberroTheme.border, lineWidth: 1)
                )

                // Password input with inline Show / Hide toggle
                HStack(spacing: 8) {
                    Group {
                        if showPassword {
                            TextField("Password", text: $password)
                        } else {
                            SecureField("Password", text: $password)
                        }
                    }
                    .font(CuberroTheme.ui(15))
                    .foregroundStyle(CuberroTheme.textPrimary)
                    .textContentType(.password)
                    .autocorrectionDisabled()

                    Button(showPassword ? "Hide" : "Show") {
                        showPassword.toggle()
                    }
                    .font(CuberroTheme.ui(13, weight: .medium))
                    .foregroundStyle(CuberroTheme.accentDeep)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 13)
                .background(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                        .strokeBorder(CuberroTheme.border, lineWidth: 1)
                )

                // Forgotten password?
                HStack {
                    Spacer()
                    NavigationLink {
                        InAppWebView(
                            url: URL(string: "/account/forgot-password", relativeTo: CuberroTheme.baseURL)!.absoluteURL,
                            allowsWishlistSaving: false,
                            title: "Reset password"
                        )
                    } label: {
                        Text("Forgotten password?")
                            .font(CuberroTheme.ui(13))
                            .foregroundStyle(CuberroTheme.textSecondary)
                    }
                }
                .padding(.top, -6)

                if let errorMessage = auth.errorMessage {
                    Text(errorMessage)
                        .font(CuberroTheme.ui(13))
                        .foregroundStyle(CuberroTheme.danger)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(CuberroTheme.dangerSoft)
                }

                // Sign In CTA (deep teal #00666B)
                Button {
                    Task {
                        let ok = await auth.login(
                            identifier: identifier,
                            isMobile: isMobileMode,
                            password: password
                        )
                        if ok {
                            onSuccess?()
                            dismiss()
                        }
                    }
                } label: {
                    if auth.isLoading {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Sign In")
                    }
                }
                .buttonStyle(CuberroPrimaryButtonStyle(background: CuberroTheme.accentDeep, uppercase: false))
                .disabled(auth.isLoading || identifier.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)
                .opacity(auth.isLoading || identifier.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty ? 0.6 : 1)

                // Want to join the family & create your account?
                VStack(alignment: .leading, spacing: 12) {
                    Text("Want to join the family & create your account?")
                        .font(CuberroTheme.ui(14))
                        .foregroundStyle(CuberroTheme.textPrimary)

                    TextField("Mobile number (e.g. 07123 456789)", text: $joinMobile)
                        .font(CuberroTheme.ui(14))
                        .foregroundStyle(CuberroTheme.textPrimary)
                        .textContentType(.telephoneNumber)
                        #if os(iOS)
                        .keyboardType(.phonePad)
                        #endif
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                                .strokeBorder(CuberroTheme.border, lineWidth: 1)
                        )

                    NavigationLink {
                        InAppWebView(
                            url: URL(string: "/account/register", relativeTo: CuberroTheme.baseURL)!.absoluteURL,
                            allowsWishlistSaving: false,
                            title: "Create account"
                        )
                    } label: {
                        Text("Create your account")
                            .font(CuberroTheme.ui(14, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                CuberroTheme.accentDeep,
                                in: RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(benefits, id: \.self) { line in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(CuberroTheme.accentDeep)
                                    .padding(.top, 2)
                                Text(line)
                                    .font(CuberroTheme.ui(13))
                                    .foregroundStyle(CuberroTheme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(16)
                .background(Color(red: 247 / 255, green: 247 / 255, blue: 247 / 255))
                .overlay(
                    RoundedRectangle(cornerRadius: CuberroTheme.radius, style: .continuous)
                        .strokeBorder(CuberroTheme.border, lineWidth: 1)
                )
                .padding(.top, 8)
            }
            .frame(maxWidth: 480)
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .background(CuberroTheme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Cuberro")
                    .font(CuberroTheme.serif(20))
                    .foregroundStyle(CuberroTheme.textPrimary)
            }
        }
    }

    private func modeTab(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(CuberroTheme.ui(14, weight: .medium))
                .foregroundStyle(selected ? .white : CuberroTheme.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(selected ? CuberroTheme.accentDeep : Color.white)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        LoginView()
    }
    .environment(AuthStore())
}
