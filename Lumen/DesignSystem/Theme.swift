//
//  Theme.swift
//  Lumen
//
//  Shared visual language: metrics, colour palettes and type helpers.
//  The palettes are adaptive so the ambient background looks right in both
//  light and dark mode.
//

import SwiftUI
import UIKit

enum Theme {
    /// Corner radius for message bubbles and cards.
    static let bubbleRadius: CGFloat = 24
    static let cardRadius: CGFloat = 26
    /// Corner radius of the floating composer.
    static let composerRadius: CGFloat = 30
    static let screenPadding: CGFloat = 20
    static let stackSpacing: CGFloat = 14
    /// Comfortable reading measure on iPad and in landscape.
    static let contentWidth: CGFloat = 680
}

// MARK: - Background palettes

struct BackgroundPalette: Identifiable, Hashable {
    let id: String
    let name: String
    let top: Color
    let bottom: Color
    let glow: Color
    let secondaryGlow: Color

    static let defaultID = "aurora"

    static let all: [BackgroundPalette] = [.aurora, .sunset, .forest, .graphite]

    static func palette(withID id: String) -> BackgroundPalette {
        all.first { $0.id == id } ?? .aurora
    }

    static let aurora = BackgroundPalette(
        id: "aurora",
        name: "极光",
        top: .adaptive(light: 0xE9EEFF, dark: 0x0A1020),
        bottom: .adaptive(light: 0xF6E9FF, dark: 0x160E26),
        glow: .adaptive(light: 0x7AA2FF, dark: 0x4F6BFF),
        secondaryGlow: .adaptive(light: 0xC08BFF, dark: 0x8A5BFF)
    )

    static let sunset = BackgroundPalette(
        id: "sunset",
        name: "日落",
        top: .adaptive(light: 0xFFF2E7, dark: 0x1A0F0B),
        bottom: .adaptive(light: 0xFFE3EC, dark: 0x2A1020),
        glow: .adaptive(light: 0xFFA26B, dark: 0xFF7A3D),
        secondaryGlow: .adaptive(light: 0xFF7AA2, dark: 0xE84A7F)
    )

    static let forest = BackgroundPalette(
        id: "forest",
        name: "森林",
        top: .adaptive(light: 0xE7F7F0, dark: 0x07130F),
        bottom: .adaptive(light: 0xEFFAF2, dark: 0x0C1B14),
        glow: .adaptive(light: 0x4FD1A5, dark: 0x2FA57E),
        secondaryGlow: .adaptive(light: 0x8AE2B0, dark: 0x4FBF8B)
    )

    static let graphite = BackgroundPalette(
        id: "graphite",
        name: "石墨",
        top: .adaptive(light: 0xEDEFF5, dark: 0x05060A),
        bottom: .adaptive(light: 0xF8F7FB, dark: 0x0B0D18),
        glow: .adaptive(light: 0x8AA0FF, dark: 0x5A6BFF),
        secondaryGlow: .adaptive(light: 0xB9C0D8, dark: 0x3D4466)
    )

    var gradient: LinearGradient {
        LinearGradient(colors: [top, bottom], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Colour helpers

extension Color {
    /// Builds a colour that flips between a light and a dark hex value.
    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    /// `UIColor(rgb: 0xFFA26B)` — alpha is always opaque.
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Typography

extension Font {
    static var lumenBody: Font { .system(.body, design: .rounded) }
    static var lumenCallout: Font { .system(.callout, design: .rounded) }
    static var lumenCaption: Font { .system(.caption, design: .rounded) }
    static var lumenTitle: Font { .system(.title2, design: .rounded).weight(.semibold) }
}
