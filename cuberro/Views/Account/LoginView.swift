//
//  LoginView.swift
//  cuberro
//

import SwiftUI

struct LoginView: View {
    var onSuccess: (() -> Void)? = nil

    @Environment(AuthStore.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var email = ""
    @State private var password = ""

    var body: some View {
        Form {
            Section {
                TextField("Email", text: $email)
                    .textContentType(.username)
                    #if os(iOS)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()

                SecureField("Password", text: $password)
                    .textContentType(.password)
            } footer: {
                Text("Use the same email and password as cuberro.com.")
            }

            if let errorMessage = auth.errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            Section {
                Button {
                    Task {
                        let ok = await auth.login(email: email, password: password)
                        if ok {
                            onSuccess?()
                            dismiss()
                        }
                    }
                } label: {
                    if auth.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Sign in")
                            .frame(maxWidth: .infinity)
                            .font(.headline)
                    }
                }
                .disabled(auth.isLoading || email.isEmpty || password.isEmpty)
                .tint(CuberroTheme.accentDeep)
            }
        }
        .navigationTitle("Sign in")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        LoginView()
    }
    .environment(AuthStore())
}
