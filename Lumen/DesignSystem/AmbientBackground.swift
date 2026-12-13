//
//  AmbientBackground.swift
//  Lumen
//
//  The living backdrop behind every screen: a soft vertical gradient with two
//  slowly drifting light blooms. Honours Reduce Motion.
//

import SwiftUI

struct AmbientBackground: View {
    let palette: BackgroundPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            palette.gradient

            if reduceMotion {
                field(time: 0)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { context in
                    field(time: context.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func field(time: TimeInterval) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let driftX = CGFloat(sin(time / 12)) * width * 0.05
            let driftY = CGFloat(cos(time / 15)) * height * 0.015

            ZStack {
                bloom(diameter: width * 1.15, color: palette.glow)
                    .offset(x: driftX - width * 0.2, y: -height * 0.34 + driftY)

                bloom(diameter: width * 0.85, color: palette.secondaryGlow)
                    .offset(x: width * 0.34 - driftX, y: height * 0.3 - driftY)
            }
            .frame(width: width, height: height)
        }
    }

    private func bloom(diameter: CGFloat, color: Color) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        color.opacity(0.55),
                        color.opacity(0.22),
                        color.opacity(0),
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: diameter / 2
                )
            )
            .frame(width: diameter, height: diameter)
            .blendMode(.normal)
    }
}

#Preview {
    AmbientBackground(palette: .aurora)
}
