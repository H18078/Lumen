//
//  ProviderCatalogTests.swift
//  LumenTests
//
//  Locks down the offline catalogue: default models must stay selectable, live
//  model IDs must be readable, and non-chat endpoints must stay filtered out.
//

import XCTest

@testable import Lumen

final class ProviderCatalogTests: XCTestCase {
    func testDefaultModelIsTheRecommendedChoice() {
        for provider in ProviderKind.allCases {
            let recommended = ProviderCatalog.choices(for: provider).first { $0.isRecommended }
            XCTAssertEqual(
                recommended?.id,
                provider.defaultModelID,
                "\(provider.displayName) 的默认模型应当出现在精选列表里并标为推荐"
            )
        }
    }

    func testCuratedModelIDsAreUnique() {
        for provider in ProviderKind.allCases {
            let ids = ProviderCatalog.choices(for: provider).map(\.id)
            XCTAssertEqual(ids.count, Set(ids).count, "\(provider.displayName) 的模型 ID 不应重复")
        }
    }

    func testDisplayNameUsesCuratedNameWhenKnown() {
        XCTAssertEqual(ProviderCatalog.displayName(for: "gpt-5.1", provider: .openAI), "GPT-5.1")
        XCTAssertEqual(
            ProviderCatalog.displayName(for: "claude-sonnet-4-5-20250929", provider: .anthropic),
            "Claude Sonnet 4.5"
        )
    }

    func testDisplayNamePrettifiesUnknownIDs() {
        XCTAssertEqual(
            ProviderCatalog.displayName(for: "gpt-5.1-chat-latest", provider: .openAI),
            "GPT 5.1 Chat Latest"
        )
        XCTAssertEqual(
            ProviderCatalog.displayName(for: "some-unknown-model", provider: .openAI),
            "Some Unknown Model"
        )
    }

    func testChatCapableFiltersNonChatEndpoints() {
        XCTAssertFalse(ProviderCatalog.isChatCapable("text-embedding-3-small"))
        XCTAssertFalse(ProviderCatalog.isChatCapable("whisper-1"))
        XCTAssertFalse(ProviderCatalog.isChatCapable("gpt-realtime"))
        XCTAssertFalse(ProviderCatalog.isChatCapable("dall-e-3"))
        XCTAssertTrue(ProviderCatalog.isChatCapable("gpt-5.1"))
        XCTAssertTrue(ProviderCatalog.isChatCapable("claude-sonnet-4-5-20250929"))
    }

    func testSortedKeepsCuratedOrderThenNewestFirst() {
        let sorted = ProviderCatalog.sorted(
            models: ["gpt-4.1-mini", "custom-model", "gpt-5.1"],
            provider: .openAI
        )

        XCTAssertEqual(sorted.map(\.id), ["gpt-5.1", "gpt-4.1-mini", "custom-model"])
        XCTAssertEqual(sorted.first?.displayName, "GPT-5.1")
    }

    func testSortedBreaksTiesBetweenUnknownModelsDeterministically() {
        let first = ProviderCatalog.sorted(models: ["b-custom", "a-custom"], provider: .openAI).map(\.id)
        let second = ProviderCatalog.sorted(models: ["a-custom", "b-custom"], provider: .openAI).map(\.id)

        XCTAssertEqual(first, ["b-custom", "a-custom"])
        XCTAssertEqual(first, second, "同样的输入应当得到同样的顺序")
    }

    func testProviderMetadataIsStable() {
        XCTAssertEqual(ProviderKind.openAI.keychainAccount, "openai.api-key")
        XCTAssertEqual(ProviderKind.anthropic.keychainAccount, "anthropic.api-key")
        XCTAssertTrue(ProviderKind(rawValue: "openAI") != nil)
        XCTAssertFalse(ProviderKind.openAI.defaultSystemPrompt.isEmpty)
        XCTAssertFalse(ProviderKind.anthropic.defaultSystemPrompt.isEmpty)
    }
}
