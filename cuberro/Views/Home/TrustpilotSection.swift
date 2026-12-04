//
//  TrustpilotSection.swift
//  cuberro
//

import SwiftUI

/// Mirrors website `TrustpilotSection` strip (opens Trustpilot profile).
struct TrustpilotSection: View {
    private let profileURL = URL(string: "https://uk.trustpilot.com/review/cuberro.com")!
    private let trustGreen = Color(red: 0, green: 182 / 255, blue: 122 / 255)

    var body: some View {
        VStack(spacing: 0) {
            Link(destination: profileURL) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 2) {
                            ForEach(0..<5, id: \.self) { _ in
                                TrustpilotStarBox(size: 18)
                            }
                        }

                        HStack(spacing: 5) {
                            TrustpilotStarBox(size: 14)
                            Text("Trustpilot")
                                .font(CuberroTheme.ui(14, weight: .medium))
                                .foregroundStyle(CuberroTheme.textPrimary)
                                .lineLimit(1)
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("See our reviews")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(CuberroTheme.textPrimary)
                        Text("What parents say about Cuberro")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(CuberroTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(trustGreen, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .strokeBorder(Color(red: 231 / 255, green: 231 / 255, blue: 231 / 255), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("See our Trustpilot reviews")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(Color.white)
    }
}

private struct TrustpilotStarBox: View {
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color(red: 0, green: 182 / 255, blue: 122 / 255))
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.45, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    TrustpilotSection()
        .padding()
        .background(CuberroTheme.background)
}
