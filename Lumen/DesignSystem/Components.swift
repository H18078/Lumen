//
//  Components.swift
//  Lumen
//
//  Small reusable building blocks shared by settings and the chat sheets.
//

import SwiftUI

/// A padded glass card used to group settings.
struct GlassCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        GlassSurface(shape: .rounded(Theme.cardRadius)) {
            content
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Title with an optional subtitle, used above grouped settings.
struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            if let subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 6)
    }
}

/// Tiny status chip, e.g. "已配置" next to a provider name.
struct StatusPill: View {
    let text: String
    var tint: Color = .green

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background {
                Capsule(style: .continuous).fill(tint.opacity(0.14))
            }
    }
}

/// Row with an SF Symbol, a title and optional detail text.
struct IconRow: View {
    let systemName: String
    let title: String
    var detail: String?
    var tint: Color = .accentColor

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(tint.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)
        }
    }
}
