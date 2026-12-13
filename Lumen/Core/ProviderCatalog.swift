//
//  ProviderCatalog.swift
//  Lumen
//
//  Static description of the supported cloud providers and their models.
//  Nothing here talks to the network: this is the curated fallback that keeps
//  the app usable offline and before the live model list is fetched.
//

import SwiftUI

enum ProviderKind: String, CaseIterable, Identifiable, Sendable {
    case openAI
    case anthropic

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .openAI: "OpenAI"
        case .anthropic: "Anthropic"
        }
    }

    var modelNoun: String {
        switch self {
        case .openAI: "GPT"
        case .anthropic: "Claude"
        }
    }

    var defaultModelID: String {
        switch self {
        case .openAI: "gpt-5.1"
        case .anthropic: "claude-sonnet-4-5-20250929"
        }
    }

    var defaultSystemPrompt: String {
        switch self {
        case .openAI:
            "你是一位乐于助人、表达清晰的 AI 助手。除非用户要求其他语言，否则用中文回答。"
        case .anthropic:
            "你是一位乐于助人、表达清晰的 AI 助手。回答先给结论，再给必要的解释；代码或表格只在真正有帮助时使用。除非用户要求其他语言，否则用中文回答。"
        }
    }

    /// Keychain account used to store the API key for this provider.
    var keychainAccount: String {
        switch self {
        case .openAI: "openai.api-key"
        case .anthropic: "anthropic.api-key"
        }
    }

    /// Where to create a key, shown in Settings and in the setup sheet.
    var consoleName: String {
        switch self {
        case .openAI: "platform.openai.com"
        case .anthropic: "console.anthropic.com"
        }
    }

    var consoleURL: URL {
        switch self {
        case .openAI: URL(string: "https://platform.openai.com/api-keys")!
        case .anthropic: URL(string: "https://console.anthropic.com/settings/keys")!
        }
    }

    var keyPrefixHint: String {
        switch self {
        case .openAI: "通常以 sk- 或 sk-proj- 开头"
        case .anthropic: "通常以 sk-ant- 开头"
        }
    }

    var symbolName: String {
        switch self {
        case .openAI: "sparkles"
        case .anthropic: "text.book.closed"
        }
    }

    /// Brand tint used for accents, chips and the model picker.
    var accentColor: Color {
        switch self {
        case .openAI: Color(red: 0.06, green: 0.64, blue: 0.50)
        case .anthropic: Color(red: 0.85, green: 0.47, blue: 0.34)
        }
    }

    var billingNote: String {
        switch self {
        case .openAI: "请求直接发往 OpenAI，费用按你的 OpenAI 账户结算。"
        case .anthropic: "请求直接发往 Anthropic，费用按你的 Anthropic 账户结算。"
        }
    }
}

// MARK: - Models

/// A selectable model with a human friendly name.
struct ModelChoice: Identifiable, Hashable, Sendable {
    let id: String
    let displayName: String
    let detail: String
    var isRecommended: Bool = false

    /// Picker label: name plus a short qualifier.
    var pickerTitle: String {
        isRecommended ? "\(displayName) · 推荐" : displayName
    }
}

enum ProviderCatalog {
    static func choices(for provider: ProviderKind) -> [ModelChoice] {
        switch provider {
        case .openAI:
            [
                .init(id: "gpt-5.1", displayName: "GPT-5.1", detail: "均衡的旗舰模型，适合日常对话与写作", isRecommended: true),
                .init(id: "gpt-5", displayName: "GPT-5", detail: "上一代旗舰，推理扎实"),
                .init(id: "gpt-5-mini", displayName: "GPT-5 mini", detail: "更快更省，适合轻量问答"),
                .init(id: "gpt-4.1", displayName: "GPT-4.1", detail: "长上下文与代码能力强"),
                .init(id: "gpt-4.1-mini", displayName: "GPT-4.1 mini", detail: "低价位通用模型"),
                .init(id: "o4-mini", displayName: "o4-mini", detail: "推理模型，速度较快"),
            ]
        case .anthropic:
            [
                .init(id: "claude-sonnet-4-5-20250929", displayName: "Claude Sonnet 4.5", detail: "速度与质量的平衡点，推荐日常使用", isRecommended: true),
                .init(id: "claude-opus-4-1-20250805", displayName: "Claude Opus 4.1", detail: "最强的写作与复杂推理"),
                .init(id: "claude-3-7-sonnet-20250219", displayName: "Claude 3.7 Sonnet", detail: "经典款，兼容性最好"),
                .init(id: "claude-3-5-haiku-20241022", displayName: "Claude 3.5 Haiku", detail: "反馈最快，适合短问答"),
            ]
        }
    }

    /// Human readable name for an arbitrary model identifier returned by the API.
    static func displayName(for modelID: String, provider: ProviderKind) -> String {
        if let known = choices(for: provider).first(where: { $0.id == modelID }) {
            return known.displayName
        }
        return prettify(modelID)
    }

    /// Turns `gpt-5.1-chat-latest` into `GPT 5.1 Chat Latest`.
    static func prettify(_ modelID: String) -> String {
        let upperWords: Set<String> = ["gpt", "o1", "o3", "o4", "claude", "mini", "nano", "haiku", "sonnet", "opus", "tts", "whisper"]
        let parts = modelID.split(separator: "-").map { part -> String in
            let piece = String(part)
            let base = piece.split(separator: ".").first.map(String.init) ?? piece
            if upperWords.contains(base.lowercased()), piece == base {
                return base.uppercased()
            }
            return piece.prefix(1).uppercased() + piece.dropFirst()
        }
        return parts.joined(separator: " ")
    }

    /// Keeps the live model list readable: drops embeddings, audio and image
    /// endpoints that cannot answer a chat prompt.
    static func isChatCapable(_ modelID: String) -> Bool {
        let lowered = modelID.lowercased()
        let blocked = [
            "embedding", "whisper", "tts", "dall-e", "moderation", "audio",
            "transcribe", "image", "realtime", "search", "codex", "computer-use",
            "sora", "veo", "text-embedding",
        ]
        return !blocked.contains { lowered.contains($0) }
    }

    static func sorted(models: [String], provider: ProviderKind) -> [ModelChoice] {
        let curated = choices(for: provider)
        let curatedOrder = Dictionary(uniqueKeysWithValues: curated.enumerated().map { ($1.id, $0) })
        return models
            .map { ModelChoice(id: $0, displayName: displayName(for: $0, provider: provider), detail: "") }
            .sorted { lhs, rhs in
                let left = curatedOrder[lhs.id] ?? Int.max
                let right = curatedOrder[rhs.id] ?? Int.max
                if left != right { return left < right }
                return lhs.id > rhs.id
            }
    }
}
