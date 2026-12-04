//
//  TrustCertificationsSection.swift
//  cuberro
//

import SwiftUI

/// Mirrors website `BrandStatementSection` (CE + UKCA).
struct TrustCertificationsSection: View {
    private let marks: [(title: String, path: String)] = [
        ("CE certification", "/certifications/ce.png"),
        ("UKCA certification", "/certifications/ukca.png"),
    ]

    var body: some View {
        VStack(spacing: 18) {
            kicker

            HStack(alignment: .top, spacing: 28) {
                ForEach(marks, id: \.path) { mark in
                    VStack(spacing: 8) {
                        AsyncImage(url: URL(string: mark.path, relativeTo: CuberroTheme.baseURL)?.absoluteURL) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFit()
                            case .failure:
                                Text(mark.title.hasPrefix("CE") ? "CE" : "UKCA")
                                    .font(.system(size: 28, weight: .bold, design: .serif))
                                    .foregroundStyle(CuberroTheme.textPrimary)
                            default:
                                ProgressView()
                            }
                        }
                        .frame(width: 72, height: 48)

                        Text(mark.title)
                            .font(.system(size: 10, weight: .regular))
                            .foregroundStyle(CuberroTheme.textSecondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(mark.title)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 26)
        .frame(maxWidth: .infinity)
        .background(Color(red: 248 / 255, green: 251 / 255, blue: 255 / 255))
    }

    private var kicker: some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(Color(red: 207 / 255, green: 216 / 255, blue: 230 / 255))
                .frame(height: 1)

            HStack(spacing: 6) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 12, weight: .semibold))
                Text("Trust & Certifications")
                    .font(.system(size: 10, weight: .regular))
            }
            .foregroundStyle(Color(red: 30 / 255, green: 58 / 255, blue: 95 / 255))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.white, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(Color(red: 30 / 255, green: 58 / 255, blue: 95 / 255), lineWidth: 1.5)
            )

            Rectangle()
                .fill(Color(red: 207 / 255, green: 216 / 255, blue: 230 / 255))
                .frame(height: 1)
        }
    }
}

#Preview {
    TrustCertificationsSection()
}
