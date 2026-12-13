//
//  ChatEngineTests.swift
//  LumenTests
//
//  Covers the pure parts of `ChatEngine`: how the stored conversation becomes a
//  `Transcript`, and how generation options are clamped per provider.
//

import AnyLanguageModel
import XCTest

@testable import Lumen

final class ChatEngineTests: XCTestCase {
    func testTranscriptReplaysInstructionsAndTurnsInOrder() {
        let transcript = ChatEngine.makeTranscript(
            history: [
                ChatTurn(role: .user, text: "第一行\n第二行"),
                ChatTurn(role: .assistant, text: "好的"),
            ],
            systemPrompt: "  你是 Lumen  "
        )

        XCTAssertEqual(transcript.count, 3)

        guard case .instructions(let instructions) = transcript[0] else {
            XCTFail("第一条应该是 instructions")
            return
        }
        XCTAssertEqual(texts(in: instructions.segments), ["你是 Lumen"])

        guard case .prompt(let prompt) = transcript[1] else {
            XCTFail("第二条应该是 prompt")
            return
        }
        XCTAssertEqual(texts(in: prompt.segments), ["第一行\n第二行"])

        guard case .response(let response) = transcript[2] else {
            XCTFail("第三条应该是 response")
            return
        }
        XCTAssertEqual(texts(in: response.segments), ["好的"])
    }

    func testTranscriptSkipsBlankSystemPrompt() {
        let transcript = ChatEngine.makeTranscript(
            history: [ChatTurn(role: .user, text: "hi")],
            systemPrompt: " \n "
        )

        XCTAssertEqual(transcript.count, 1)
        guard case .prompt = transcript[0] else {
            XCTFail("没有系统提示词时第一条应该是 prompt")
            return
        }
    }

    func testTranscriptWithoutHistoryIsEmpty() {
        let transcript = ChatEngine.makeTranscript(history: [], systemPrompt: "")
        XCTAssertTrue(transcript.isEmpty)
    }

    func testTemperatureIsClampedForAnthropic() {
        // Anthropic rejects anything above 1, so the stored preference (which can
        // be up to 2 for OpenAI) is clamped before it reaches the provider.
        XCTAssertEqual(ChatEngine.clampedTemperature(1.8, for: .anthropic), 1.0, accuracy: 0.0001)
        XCTAssertEqual(ChatEngine.clampedTemperature(0.7, for: .anthropic), 0.7, accuracy: 0.0001)
        XCTAssertEqual(ChatEngine.clampedTemperature(-0.5, for: .anthropic), 0.0, accuracy: 0.0001)
        XCTAssertEqual(ChatEngine.clampedTemperature(3, for: .anthropic), 1.0, accuracy: 0.0001)
    }

    func testTemperatureIsOnlyClampedToTwoForOpenAI() {
        XCTAssertEqual(ChatEngine.clampedTemperature(1.8, for: .openAI), 1.8, accuracy: 0.0001)
        XCTAssertEqual(ChatEngine.clampedTemperature(2.4, for: .openAI), 2.0, accuracy: 0.0001)
        XCTAssertEqual(ChatEngine.clampedTemperature(0, for: .openAI), 0.0, accuracy: 0.0001)
    }

    // MARK: - Helpers

    private func texts(in segments: [Transcript.Segment]) -> [String] {
        segments.compactMap { segment in
            guard case .text(let text) = segment else { return nil }
            return text.content
        }
    }
}
