//
//  ChatWelcomeView.swift
//  Lumen
//
//  Shown for an empty thread: what model is active, whether a key is missing,
//  and a few starter prompts to reduce blank-page friction.
//

import SwiftUI

struct ChatWelcomeView: View {
    let provider: ProviderKind
    let modelName: String
    let hasKey: Bool
    let onConfigure: () -> Void
    let onSuggestion: (String) -> Void

    private let suggestions: [String] = [
        "用一句话解释 Liquid Glass 的设计原则",
        "帮我把这段话改得更自然：我们明天上午十点开会",
        "写一个 SwiftUI 圆角玻璃卡片的示例代码",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            header

            VStack(alignment: .leading, spacing: 6) {
                Text("今天想聊点什么？")
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                    .foregroundStyle(.primary)
                Text("消息只会发送给你选择的云服务商。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if !hasKey {
                Button(action: onConfigure) {
                    Label("配置 \(provider.displayName) API Key", systemImage: "key.fill")
                        .font(.system(.callout, design: .rounded).weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .glassButtonStyle(prominent: true)
            }

            VStack(spacing: 10) {
                ForEach(suggestions, id: \.self) { suggestion in
                    suggestionButton(suggestion)
                }
            }

            if directoryHintNeeded {
                Text("提示：这个模型来自内置清单。填写 Key 后可在设置里从服务端刷新完整列表。")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var directoryHintNeeded: Bool { !hasKey }

    private var header: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [provider.accentColor.opacity(0.9), provider.accentColor.opacity(0.45)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Lumen")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                Text("\(provider.displayName) · \(modelName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
    }

    private func suggestionButton(_ suggestion: String) -> some View {
        Button {
            onSuggestion(suggestion)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "sparkle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(provider.accentColor)
                Text(suggestion)
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .modifier(SuggestionChip())
    }
}

private struct SuggestionChip: ViewModifier {
    func body(content: Content) -> some View {
        GlassSurface(shape: .rounded(18)) {
            content
        }
    }
}
