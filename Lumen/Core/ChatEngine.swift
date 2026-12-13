//
//  ChatEngine.swift
//  Lumen
//
//  Bridges the SwiftData conversation to AnyLanguageModel. Everything that
//  touches the network lives behind `ChatEngine.stream(_:)`, which returns a
//  plain async stream of UI friendly events.
//
//  AnyLanguageModel is used exclusively in cloud mode: the app never loads a
//  local model, so no CoreML / MLX backend is linked at runtime.
//

import AnyLanguageModel
import Foundation

// MARK: - Value types

/// One turn of history handed to the engine.
struct ChatTurn: Hashable, Sendable {
    let role: ChatRole
    let text: String
}

/// Everything needed for a single completion request.
struct ChatRequest: Sendable {
    var history: [ChatTurn]
    var prompt: String
    var provider: ProviderKind
    var modelID: String
    var apiKey: String
    var systemPrompt: String
    var temperature: Double
    var maximumResponseTokens: Int
}

/// UI facing events emitted while a response streams in.
enum ChatEvent: Sendable {
    case delta(text: String)
    case usage(input: Int, output: Int)
    case finished(text: String, inputTokens: Int, outputTokens: Int)
}

enum ChatEngineError: LocalizedError {
    case emptyResponse
    case missingAPIKey(provider: String)

    var errorDescription: String? {
        switch self {
        case .emptyResponse:
            "模型这次没有返回任何内容，请重试或换一个模型。"
        case .missingAPIKey(let provider):
            "还没有配置 \(provider) 的 API Key，请先到设置里填写。"
        }
    }
}

// MARK: - Engine

@MainActor
final class ChatEngine {
    /// Starts a streamed completion. Cancelling the consuming task (or finishing
    /// the stream early) also cancels the underlying network request.
    func stream(_ request: ChatRequest) -> AsyncThrowingStream<ChatEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task { @MainActor in
                do {
                    let model = Self.makeModel(
                        provider: request.provider,
                        apiKey: request.apiKey,
                        modelID: request.modelID
                    )
                    let transcript = Self.makeTranscript(
                        history: request.history,
                        systemPrompt: request.systemPrompt
                    )
                    let session = LanguageModelSession(model: model, transcript: transcript)
                    let options = GenerationOptions(
                        temperature: Self.clampedTemperature(request.temperature, for: request.provider),
                        maximumResponseTokens: request.maximumResponseTokens
                    )

                    var accumulated = ""
                    var inputTokens = 0
                    var outputTokens = 0
                    var reportedUsage = (-1, -1)

                    for try await snapshot in session.streamResponse(to: request.prompt, options: options) {
                        try Task.checkCancellation()

                        accumulated = snapshot.content
                        inputTokens = snapshot.usage.input.totalTokenCount
                        outputTokens = snapshot.usage.output.totalTokenCount

                        continuation.yield(.delta(text: accumulated))
                        if (inputTokens, outputTokens) != reportedUsage {
                            reportedUsage = (inputTokens, outputTokens)
                            continuation.yield(.usage(input: inputTokens, output: outputTokens))
                        }
                    }

                    let finalized = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !finalized.isEmpty else { throw ChatEngineError.emptyResponse }

                    continuation.yield(
                        .finished(text: finalized, inputTokens: inputTokens, outputTokens: outputTokens)
                    )
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}

// MARK: - Model construction

extension ChatEngine {
    /// Builds the AnyLanguageModel provider for a cloud endpoint.
    nonisolated static func makeModel(provider: ProviderKind, apiKey: String, modelID: String) -> any LanguageModel {
        switch provider {
        case .openAI:
            OpenAILanguageModel(
                apiKey: apiKey,
                model: modelID,
                apiVariant: .chatCompletions
            )
        case .anthropic:
            AnthropicLanguageModel(
                apiKey: apiKey,
                model: modelID
            )
        }
    }

    /// Anthropic rejects temperatures above 1 while OpenAI allows up to 2, so the
    /// stored preference is clamped per provider instead of failing the request.
    nonisolated static func clampedTemperature(_ value: Double, for provider: ProviderKind) -> Double {
        let upper = provider == .anthropic ? 1.0 : 2.0
        return min(max(value, 0), upper)
    }

    /// Replays the stored conversation as a `Transcript` so the provider sees the
    /// full history without keeping a live session around between app launches.
    nonisolated static func makeTranscript(history: [ChatTurn], systemPrompt: String) -> Transcript {
        var entries: [Transcript.Entry] = []

        let instructions = systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        if !instructions.isEmpty {
            entries.append(
                .instructions(
                    Transcript.Instructions(
                        segments: [.text(Transcript.TextSegment(content: instructions))],
                        toolDefinitions: []
                    )
                )
            )
        }

        for turn in history {
            let segment = Transcript.TextSegment(content: turn.text)
            switch turn.role {
            case .user:
                entries.append(.prompt(Transcript.Prompt(segments: [.text(segment)])))
            case .assistant:
                entries.append(.response(Transcript.Response(assetIDs: [], segments: [.text(segment)])))
            }
        }

        return Transcript(entries: entries)
    }
}
