//
//  OnboardingView.swift
//  cuberro
//

import SwiftUI

struct OnboardingView: View {
    var onFinished: () -> Void

    @State private var page = 0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    CuberroTheme.background,
                    Color.white,
                    CuberroTheme.accent.opacity(0.18)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    if page == 0 {
                        Button("Skip") {
                            onFinished()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .padding(.trailing, 20)
                        .padding(.top, 8)
                    }
                }
                .frame(height: 36)

                ScrollView {
                    VStack(spacing: 0) {
                        Text("Cuberro")
                            .font(.system(size: 42, weight: .semibold, design: .serif))
                            .foregroundStyle(CuberroTheme.textPrimary)
                            .padding(.bottom, 8)
                            .padding(.top, 12)

                        TabView(selection: $page) {
                            onboardingPage(
                                title: "Made for every little milestone",
                                subtitle: "Thoughtfully chosen essentials for your baby’s everyday adventures.",
                                systemImage: "heart.text.square"
                            )
                            .tag(0)

                            onboardingPage(
                                title: "Shop, save, come back anytime",
                                subtitle: "Browse categories, keep a local wishlist on this device, and manage your account.",
                                systemImage: "bag"
                            )
                            .tag(1)
                        }
                        .tabViewStyle(.page(indexDisplayMode: .always))
                        .frame(minHeight: 320)
                        .animation(.easeInOut(duration: 0.25), value: page)
                    }
                }

                Button {
                    if page < 1 {
                        withAnimation(.easeInOut(duration: 0.25)) { page = 1 }
                    } else {
                        onFinished()
                    }
                } label: {
                    Text(page < 1 ? "Continue" : "Get started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(CuberroTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 24)

                if page > 0 {
                    Button("Back") {
                        withAnimation(.easeInOut(duration: 0.25)) { page = 0 }
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(CuberroTheme.textSecondary)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                } else {
                    Color.clear.frame(height: 40)
                }
            }
        }
    }

    private func onboardingPage(title: String, subtitle: String, systemImage: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: systemImage)
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(CuberroTheme.accentDeep)
                .frame(width: 104, height: 104)
                .background(CuberroTheme.accent.opacity(0.15), in: Circle())

            Text(title)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(CuberroTheme.textPrimary)
                .padding(.horizontal, 28)

            Text(subtitle)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(CuberroTheme.textSecondary)
                .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

#Preview {
    OnboardingView(onFinished: {})
}
