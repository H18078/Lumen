//
//  ConversationStoreTests.swift
//  LumenTests
//
//  SwiftData round trips for the conversation model: ordering, derived values,
//  title adoption and cascade deletion.
//

import SwiftData
import XCTest

@testable import Lumen

final class ConversationStoreTests: XCTestCase {
    func testMessagesPersistAndDerivedValuesUpdate() throws {
        let (container, context) = makeStore()

        let conversation = makeConversation()
        context.insert(conversation)

        let user = ChatMessage(role: .user, text: "你好", createdAt: Date(timeIntervalSince1970: 1_000))
        let answer = ChatMessage(
            role: .assistant,
            text: "你好！\n有什么可以帮你？",
            createdAt: Date(timeIntervalSince1970: 2_000),
            inputTokens: 12,
            outputTokens: 34
        )
        context.insert(user)
        context.insert(answer)
        conversation.append(user)
        conversation.append(answer)
        try context.save()

        XCTAssertEqual(conversation.orderedMessages.map(\.text), ["你好", "你好！\n有什么可以帮你？"])
        XCTAssertEqual(conversation.totalTokenCount, 46)
        XCTAssertEqual(conversation.previewText, "你好！ 有什么可以帮你？")
        XCTAssertEqual(conversation.turns, [
            ChatTurn(role: .user, text: "你好"),
            ChatTurn(role: .assistant, text: "你好！\n有什么可以帮你？"),
        ])

        // A second context reading the same container proves the messages were
        // actually saved instead of only living in the object graph.
        let secondContext = ModelContext(container)
        let stored = try secondContext.fetch(FetchDescriptor<Conversation>())
        XCTAssertEqual(stored.count, 1)
        XCTAssertEqual(stored.first?.messages.count, 2)
        XCTAssertEqual(stored.first?.orderedMessages.map(\.text), ["你好", "你好！\n有什么可以帮你？"])
    }

    func testDeletingConversationCascadesToMessages() throws {
        let (container, context) = makeStore()

        let conversation = makeConversation()
        context.insert(conversation)
        let message = ChatMessage(role: .user, text: "将被级联删除")
        context.insert(message)
        conversation.append(message)
        try context.save()

        context.delete(conversation)
        try context.save()

        let messages = try context.fetch(FetchDescriptor<ChatMessage>())
        XCTAssertTrue(messages.isEmpty, "删除对话时应该级联删除消息")
        let conversations = try context.fetch(FetchDescriptor<Conversation>())
        XCTAssertTrue(conversations.isEmpty)
        _ = container
    }

    func testAdoptTitleKeepsFirstLineShortAndOnlySetsOnce() {
        let conversation = makeConversation()

        conversation.adoptTitleIfNeeded(
            from: "\n  \n帮我把这段 Swift 代码改得更快，同时保持可读性，并且解释每个改动\n第二行"
        )
        let firstLine = "帮我把这段 Swift 代码改得更快，同时保持可读性，并且解释每个改动"
        XCTAssertEqual(conversation.title, String(firstLine.prefix(28)))
        XCTAssertFalse(conversation.title.contains("\n"))

        conversation.adoptTitleIfNeeded(from: "第二个标题")
        XCTAssertEqual(conversation.title, String(firstLine.prefix(28)), "已有标题不应被覆盖")
    }

    func testEmptyConversationUsesPlaceholders() {
        let conversation = makeConversation()

        XCTAssertTrue(conversation.isEmpty)
        XCTAssertEqual(conversation.displayTitle, "新的对话")
        XCTAssertEqual(conversation.previewText, "开始一段新的对话")
        XCTAssertEqual(conversation.totalTokenCount, 0)
    }

    func testProviderRoundTripsThroughRawValue() {
        let conversation = makeConversation(provider: .anthropic)
        XCTAssertEqual(conversation.providerID, ProviderKind.anthropic.rawValue)
        XCTAssertEqual(conversation.provider, .anthropic)

        conversation.provider = .openAI
        XCTAssertEqual(conversation.providerID, ProviderKind.openAI.rawValue)
    }

    func testMessageUsageHelpers() {
        let silent = ChatMessage(role: .assistant, text: "没有用量")
        XCTAssertFalse(silent.hasUsage)
        XCTAssertNil(silent.usageDescription)

        let measured = ChatMessage(role: .assistant, text: "有用量", inputTokens: 10, outputTokens: 20)
        XCTAssertTrue(measured.hasUsage)
        XCTAssertEqual(measured.usageDescription, "输入 10 · 输出 20")
    }

    // MARK: - Helpers

    private func makeStore() -> (ModelContainer, ModelContext) {
        let schema = Schema([Conversation.self, ChatMessage.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(for: schema, configurations: configuration)
            return (container, ModelContext(container))
        } catch {
            XCTFail("无法创建内存 SwiftData 容器：\(error)")
            fatalError("unreachable")
        }
    }

    private func makeConversation(provider: ProviderKind = .openAI) -> Conversation {
        Conversation(
            provider: provider,
            modelID: provider.defaultModelID,
            systemPrompt: provider.defaultSystemPrompt,
            temperature: 0.7,
            maximumResponseTokens: 2_048
        )
    }
}
