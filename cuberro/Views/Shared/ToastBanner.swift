//
//  ToastBanner.swift
//  cuberro
//

import SwiftUI

struct AppToast: Equatable {
    enum Style {
        case success
        case warning
        case error
        case info
    }

    let title: String
    var subtitle: String? = nil
    var style: Style = .success
}

struct ToastBanner: View {
    let toast: AppToast

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: iconName)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if let subtitle = toast.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
        .accessibilityElement(children: .combine)
    }

    private var iconName: String {
        switch toast.style {
        case .success: return "checkmark.circle.fill"
        case .warning: return "heart.slash.fill"
        case .error: return "exclamationmark.triangle.fill"
        case .info: return "info.circle.fill"
        }
    }

    private var backgroundColor: Color {
        switch toast.style {
        case .success: return Color(red: 46 / 255, green: 125 / 255, blue: 50 / 255) // site “Added to Bag” green
        case .warning: return CuberroTheme.accentDeep
        case .error: return Color(red: 180 / 255, green: 50 / 255, blue: 50 / 255)
        case .info: return CuberroTheme.accentDeep
        }
    }
}
