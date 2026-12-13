//
//  MessageBubbleView.swift
//  Lumen
//
//  One message bubble. Reused for persisted messages and for the live streaming
//  reply, so the in-flight state and the stored state look identical.
//

import SwiftUI
import UIKit

struct MessageBubbleView: View {
    let role: ChatRole
    let text: String
    var isStreaming: Bool = false
    var wasStopped: Bool = false
    var usage: (input: Int, output: Int)?
    var timestamp: Date?

    @State private var didCopy = false

    var body: some View {
        switch role {
        case .user:
            userBubble
        case .assistant:
            assistantBubble
        }
    }

    // MARK: - User

    private var userBubble: some View {
        HStack(alignment: .top, spacing: 0) {
            Spacer(minLength: 56)

            Text(text)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 22,
                        bottomLeadingRadius: 22,
                        bottomTrailingRadius: 6,
                        topTrailingRadius: 22,
                        style: .continuous
                    )
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor, Color.accentColor.opacity(0.68)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
                .textSelection(.enabled)
                .contextMenu {
                    copyMenu
                }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Assistant

    private var assistantBubble: some View {
        GlassSurface(shape: .rounded(Theme.bubbleRadius)) {
            VStack(alignment: .leading, spacing: 10) {
                if text.isEmpty, isStreaming {
                    TypingIndicator()
                } else {
                    MarkdownText(text: text)
                    if isStreaming {
                        BlinkingCursor()
                    }
                }

                footer
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var footer: some View {
        if !text.isEmpty || timestamp != nil {
            HStack(spacing: 10) {
                if let usage, usage.input + usage.output > 0 {
                    Text("\(usage.input) 入 · \(usage.output) 出")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                if wasStopped {
                    Text("已停止")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                }

                if let timestamp {
                    Text(timestamp.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Spacer(minLength: 0)

                if !text.isEmpty {
                    Button {
                        didCopy = true
                        UIPasteboard.general.string = text
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(1.6))
                            didCopy = false
                        }
                    } label: {
                        Image(systemName: didCopy ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.tertiary)
                            .frame(width: 28, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(didCopy ? "已复制" : "复制回答")
                }
            }
        }
    }

    @ViewBuilder
    private var copyMenu: some View {
        Button {
            UIPasteboard.general.string = text
        } label: {
            Label("复制", systemImage: "doc.on.doc")
        }
    }
}

// MARK: - Streaming affordances

struct TypingIndicator: View {
    @State private var animating = false

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(Color.secondary.opacity(0.75))
                    .frame(width: 7, height: 7)
                    .scaleEffect(animating ? 1 : 0.6)
                    .opacity(animating ? 1 : 0.45)
                    .animation(
                        .easeInOut(duration: 0.6)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.15),
                        value: animating
                    )
            }
        }
        .onAppear { animating = true }
        .padding(.vertical, 4)
        .accessibilityLabel("正在生成回答")
    }
}

struct BlinkingCursor: View {
    @State private var visible = true

    var body: some View {
        Text("▍")
            .font(.body)
            .foregroundStyle(Color.accentColor)
            .opacity(visible ? 0.9 : 0.15)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                    visible = false
                }
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 16) {
        MessageBubbleView(role: .user, text: "帮我写一段 SwiftUI 的玻璃拟态卡片。")
        MessageBubbleView(
            role: .assistant,
            text: "可以这样写：\n\n```swift\nText(\"Hi\")\n    .glassEffect()\n```\n\n- 支持 **加粗** 与 `行内代码`\n- 也支持链接 [Apple](https://www.apple.com)",
            usage: (input: 120, output: 480),
            timestamp: .now
        )
    }
    .padding()
    .background { AmbientBackground(palette: .aurora) }
}
