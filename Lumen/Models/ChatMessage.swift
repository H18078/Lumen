//
//  ChatMessage.swift
//  Lumen
//
//  One persisted message inside a `Conversation`.
//

import Foundation
import SwiftData

/// Who produced a message. Stored as a raw string on `ChatMessage`.
enum ChatRole: String, Codable, Sendable, CaseIterable {
    case user
    case assistant

    var isUser: Bool { self == .user }
}

@Model
final class ChatMessage {
    var id: UUID = UUID()

    /// Raw value of `ChatRole`.
    var roleRawValue: String = ChatRole.assistant.rawValue

    var text: String = ""
    var createdAt: Date = Date.now

    /// Provider reported token usage. Zero when the provider stayed silent.
    var inputTokens: Int = 0
    var outputTokens: Int = 0

    /// True when the user interrupted generation and only part of the answer was kept.
    var wasStopped: Bool = false

    var conversation: Conversation?

    init(
        role: ChatRole,
        text: String,
        createdAt: Date = .now,
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        wasStopped: Bool = false
    ) {
        self.id = UUID()
        self.roleRawValue = role.rawValue
        self.text = text
        self.createdAt = createdAt
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.wasStopped = wasStopped
    }

    var role: ChatRole {
        get { ChatRole(rawValue: roleRawValue) ?? .assistant }
        set { roleRawValue = newValue.rawValue }
    }

    var hasUsage: Bool { inputTokens > 0 || outputTokens > 0 }

    /// Usage line shown under an answer, e.g. "输入 132 · 输出 480".
    var usageDescription: String? {
        guard hasUsage else { return nil }
        return "输入 \(inputTokens) · 输出 \(outputTokens)"
    }
}

extension Conversation {
    /// Appends a message and refreshes the sort key used by the list screen.
    @discardableResult
    func append(_ message: ChatMessage) -> ChatMessage {
        message.conversation = self
        messages.append(message)
        touch()
        return message
    }
}
