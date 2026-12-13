//
//  ComposerBar.swift
//  Lumen
//
//  Floating glass composer: growing text field, model chip and send / stop.
//

import SwiftUI

struct ComposerBar: View {
    @Binding var text: String
    let provider: ProviderKind
    let modelName: String
    let isStreaming: Bool
    let onSend: () -> Void
    let onStop: () -> Void
    let onModelTap: () -> Void

    @FocusState private var isFocused: Bool

    private var canSend: Bool {
        !isStreaming && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        GlassSurface(
            shape: .rounded(Theme.composerRadius),
            tint: nil,
            isInteractive: true
        ) {
            VStack(alignment: .leading, spacing: 6) {
                TextField("给 \(modelName) 发消息…", text: $text, axis: .vertical)
                    .font(.system(.body, design: .rounded))
                    .lineLimit(1...6)
                    .focused($isFocused)
                    .padding(.horizontal, 8)
                    .padding(.top, 10)

                HStack(spacing: 10) {
                    modelChip
                    Spacer(minLength: 8)
                    if isStreaming {
                        stopButton
                    } else {
                        sendButton
                    }
                }
                .padding(.horizontal, 6)
                .padding(.bottom, 6)
            }
        }
        .animation(.snappy(duration: 0.25), value: isStreaming)
        .padding(.horizontal, Theme.screenPadding)
    }

    private var modelChip: some View {
        Button(action: onModelTap) {
            HStack(spacing: 6) {
                Circle()
                    .fill(provider.accentColor)
                    .frame(width: 7, height: 7)
                Text(modelName)
                    .font(.system(.caption, design: .rounded).weight(.medium))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .opacity(0.6)
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background {
                Capsule(style: .continuous).fill(Color.primary.opacity(0.06))
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("切换模型，当前 \(modelName)")
    }

    private var sendButton: some View {
        Button(action: onSend) {
            Image(systemName: "arrow.up")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background {
                    Circle().fill(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!canSend)
        .opacity(canSend ? 1 : 0.4)
        .animation(.snappy(duration: 0.2), value: canSend)
        .accessibilityLabel("发送")
    }

    private var stopButton: some View {
        Button(action: onStop) {
            Image(systemName: "stop.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.primary)
                .frame(width: 36, height: 36)
                .background { Circle().fill(Color.primary.opacity(0.1)) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("停止生成")
    }
}

#Preview {
    VStack {
        Spacer()
        ComposerBar(
            text: .constant(""),
            provider: .openAI,
            modelName: "GPT-5.1",
            isStreaming: false,
            onSend: {},
            onStop: {},
            onModelTap: {}
        )
    }
    .background { AmbientBackground(palette: .aurora) }
}
