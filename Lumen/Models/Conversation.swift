//
//  Conversation.swift
//  Lumen
//
//  A persisted chat thread. Every conversation owns its model configuration so
//  that switching models in one thread never changes another one.
//

import Foundation
import SwiftData

@Model
final class Conversation {
    /// Stable identity used by navigation and `Identifiable`.
    var id: UUID = UUID()

    /// User editable title. Empty until the first message arrives.
    var title: String = ""

    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now

    /// Raw value of `ProviderKind`. Stored as a string so SwiftData can migrate freely.
    var providerID: String = ProviderKind.openAI.rawValue

    /// Provider specific model identifier, for example `gpt-5.1`.
    var modelID: String = ""

    /// System prompt used when replaying the transcript for this thread.
    var systemPrompt: String = ""

    var temperature: Double = 0.7
    var maximumResponseTokens: Int = 2048

    @Relationship(deleteRule: .cascade, inverse: \ChatMessage.conversation)
    var messages: [ChatMessage] = []

    init(
        title: String = "",
        provider: ProviderKind,
        modelID: String,
        systemPrompt: String,
        temperature: Double,
        maximumResponseTokens: Int
    ) {
        self.id = UUID()
        self.title = title
        self.createdAt = .now
        self.updatedAt = .now
        self.providerID = provider.rawValue
        self.modelID = modelID
        self.systemPrompt = systemPrompt
        self.temperature = temperature
        self.maximumResponseTokens = maximumResponseTokens
        self.messages = []
    }
}

// MARK: - Derived values

extension Conversation {
    var provider: ProviderKind {
        get { ProviderKind(rawValue: providerID) ?? .openAI }
        set { providerID = newValue.rawValue }
    }

    var displayTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "新的对话" : title
    }

    /// Messages ordered by creation time. `createdAt` can collide when two
    /// entries are written in the same run loop, so `id` breaks the tie.
    var orderedMessages: [ChatMessage] {
        messages.sorted { lhs, rhs in
            if lhs.createdAt == rhs.createdAt {
                return lhs.id.uuidString < rhs.id.uuidString
            }
            return lhs.createdAt < rhs.createdAt
        }
    }

    var isEmpty: Bool { messages.isEmpty }

    /// Flattened text of the most recent message, used by the row preview.
    var previewText: String {
        guard let last = orderedMessages.last else { return "开始一段新的对话" }
        let flattened = last.text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return flattened.isEmpty ? "…" : flattened
    }

    /// Conversation history in the value type the chat engine expects.
    var turns: [ChatTurn] {
        orderedMessages.map { ChatTurn(role: $0.role, text: $0.text) }
    }

    var totalTokenCount: Int {
        orderedMessages.reduce(0) { $0 + $1.inputTokens + $1.outputTokens }
    }

    func touch() {
        updatedAt = .now
    }

    /// Seeds the title from the first user message, matching the behaviour of
    /// system assistants: keep it short and on one line.
    func adoptTitleIfNeeded(from text: String) {
        guard title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let firstLine = text
            .split(separator: "\n", omittingEmptySubsequences: true)
            .first
            .map(String.init) ?? text
        let cleaned = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        title = String(cleaned.prefix(28))
    }
}
