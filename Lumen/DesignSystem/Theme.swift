//
//  Theme.swift
//  Lumen
//
//  Shared visual language: metrics and type helpers.
//

import SwiftUI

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

// MARK: - Typography

extension Font {
    static var lumenBody: Font { .body }
    static var lumenCallout: Font { .callout }
    static var lumenCaption: Font { .caption }
    static var lumenTitle: Font { .title2.weight(.semibold) }
}
