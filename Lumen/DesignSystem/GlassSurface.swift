//
//  GlassSurface.swift
//  Lumen
//
//  Liquid Glass on iOS 26, graceful material fallback back to iOS 17.
//  Everything visual in the app funnels through these two helpers so the look
//  stays consistent and the availability checks live in exactly one place.
//

import SwiftUI

/// Shape used by `GlassSurface`.
enum GlassSurfaceShape {
    case rounded(CGFloat)
    case capsule
}

/// A rounded or capsule surface that renders as Liquid Glass on iOS 26 and as
/// ultra thin material on earlier versions.
struct GlassSurface<Content: View>: View {
    private let shape: GlassSurfaceShape
    private let tint: Color?
    private let isInteractive: Bool
    private let content: Content

    init(
        shape: GlassSurfaceShape = .rounded(Theme.cardRadius),
        tint: Color? = nil,
        isInteractive: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.shape = shape
        self.tint = tint
        self.isInteractive = isInteractive
        self.content = content()
    }

    var body: some View {
        content
            .modifier(
                GlassSurfaceModifier(
                    shape: shape,
                    tint: tint,
                    isInteractive: isInteractive
                )
            )
    }
}

private struct GlassSurfaceModifier: ViewModifier {
    let shape: GlassSurfaceShape
    let tint: Color?
    let isInteractive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(glass, in: anyShape)
        } else {
            content
                .background {
                    ZStack {
                        anyShape.fill(.ultraThinMaterial)
                        if let tint {
                            anyShape.fill(tint.opacity(0.14))
                        }
                    }
                }
                .clipShape(anyShape)
                .overlay {
                    anyShape.stroke(borderColor, lineWidth: 0.8)
                }
        }
    }

    @available(iOS 26.0, *)
    private var glass: Glass {
        var style = Glass.regular
        if let tint {
            style = style.tint(tint)
        }
        if isInteractive {
            style = style.interactive()
        }
        return style
    }

    private var anyShape: AnyShape {
        switch shape {
        case .rounded(let radius):
            AnyShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        case .capsule:
            AnyShape(Capsule(style: .continuous))
        }
    }

    private var borderColor: Color {
        Color.primary.opacity(0.08)
    }
}

// MARK: - Buttons

extension View {
    /// Applies Liquid Glass button styling on iOS 26 and a bordered style
    /// elsewhere. Keeps every call site free of availability checks.
    @ViewBuilder
    func glassButtonStyle(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent {
                buttonStyle(.glassProminent)
            } else {
                buttonStyle(.glass)
            }
        } else {
            if prominent {
                buttonStyle(.borderedProminent)
            } else {
                buttonStyle(.bordered)
            }
        }
    }
}

/// A circular glass icon button with a proper 44pt touch target.
struct GlassIconButton: View {
    let systemName: String
    let accessibilityLabel: String
    var isProminent: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .modifier(CircularGlassChrome(isProminent: isProminent))
        .accessibilityLabel(accessibilityLabel)
    }
}

private struct CircularGlassChrome: ViewModifier {
    let isProminent: Bool

    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .foregroundStyle(isProminent ? Color.white : Color.primary)
                .glassEffect(
                    isProminent
                        ? Glass.regular.tint(.accentColor).interactive()
                        : Glass.regular.interactive(),
                    in: Circle()
                )
                .opacity(isEnabled ? 1 : 0.45)
        } else {
            content
                .foregroundStyle(isProminent ? Color.white : Color.primary)
                .background {
                    Circle()
                        .fill(isProminent ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.ultraThinMaterial))
                }
                .clipShape(Circle())
                .overlay {
                    Circle().stroke(Color.primary.opacity(0.08), lineWidth: 0.8)
                }
                .opacity(isEnabled ? 1 : 0.45)
        }
    }
}
