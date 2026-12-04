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
                    CuberroTheme.cream,
                    Color.white,
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    if page == 0 {
                        Button("Skip") {
                            onFinished()
                        }
                        .font(CuberroTheme.ui(12, weight: .medium))
                        .tracking(1.0)
                        .textCase(.uppercase)
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .padding(.trailing, 20)
                        .padding(.top, 8)
                    }
                }
                .frame(height: 36)

                ScrollView {
                    VStack(spacing: 0) {
                        Text("Cuberro")
                            .font(CuberroTheme.serif(38))
                            .foregroundStyle(CuberroTheme.textPrimary)
                            .padding(.top, 16)
                            .padding(.bottom, 6)

                        Text("SMART PARENTING, BETTER LIVING")
                            .font(CuberroTheme.ui(11, weight: .medium))
                            .italic()
                            .tracking(1.4)
                            .foregroundStyle(CuberroTheme.terracotta)
                            .padding(.bottom, 8)

                        TabView(selection: $page) {
                            onboardingPage(
                                title: "Made for every little milestone",
                                subtitle: "Thoughtfully chosen essentials for your baby’s everyday adventures.",
                                systemImage: "heart"
                            )
                            .tag(0)

                            onboardingPage(
                                title: "Shop, save, come back anytime",
                                subtitle: "Browse categories, sync your wishlist with cuberro.com, and track your orders.",
                                systemImage: "bag"
                            )
                            .tag(1)
                        }
                        #if os(iOS)
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        #endif
                        .frame(minHeight: 300)
                        .animation(.easeInOut(duration: 0.25), value: page)

                        HStack(spacing: 6) {
                            ForEach(0..<2, id: \.self) { index in
                                Capsule()
                                    .fill(page == index ? CuberroTheme.charcoal : CuberroTheme.creamBorder)
                                    .frame(width: page == index ? 20 : 6, height: 6)
                            }
                        }
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: 460)
                    .frame(maxWidth: .infinity)
                }

                VStack(spacing: 10) {
                    Button {
                        if page < 1 {
                            withAnimation(.easeInOut(duration: 0.25)) { page = 1 }
                        } else {
                            onFinished()
                        }
                    } label: {
                        Text(page < 1 ? "Continue" : "Get started")
                    }
                    .buttonStyle(CuberroPrimaryButtonStyle())

                    if page > 0 {
                        Button("Back") {
                            withAnimation(.easeInOut(duration: 0.25)) { page = 0 }
                        }
                        .font(CuberroTheme.ui(13, weight: .medium))
                        .foregroundStyle(CuberroTheme.textSecondary)
                        .padding(.top, 2)
                    } else {
                        Color.clear.frame(height: 22)
                    }
                }
                .frame(maxWidth: 460)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }

    private func onboardingPage(title: String, subtitle: String, systemImage: String) -> some View {
        VStack(spacing: 18) {
            Image(systemName: systemImage)
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(CuberroTheme.accentDeep)
                .frame(width: 88, height: 88)
                .background(Color.white, in: Circle())
                .overlay(Circle().strokeBorder(CuberroTheme.creamBorder, lineWidth: 1))

            Text(title)
                .font(CuberroTheme.serif(24, italic: true))
                .multilineTextAlignment(.center)
                .foregroundStyle(CuberroTheme.textPrimary)
                .padding(.horizontal, 24)

            Text(subtitle)
                .font(CuberroTheme.ui(15))
                .multilineTextAlignment(.center)
                .foregroundStyle(CuberroTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 30)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
    }
}

#Preview {
    OnboardingView(onFinished: {})
}
