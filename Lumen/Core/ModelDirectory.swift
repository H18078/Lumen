//
//  ModelDirectory.swift
//  Lumen
//
//  Fetches the live model list for a provider so the picker is not limited to
//  the curated catalogue. Failures fall back to `ProviderCatalog`.
//

import Foundation
import Observation

@MainActor
@Observable
final class ModelDirectory {
    private(set) var models: [ProviderKind: [ModelChoice]] = [:]
    private(set) var loadingProvider: ProviderKind?
    private(set) var lastErrorMessage: String?
    private(set) var lastUpdated: [ProviderKind: Date] = [:]

    func options(for provider: ProviderKind) -> [ModelChoice] {
        if let live = models[provider], !live.isEmpty {
            return live
        }
        return ProviderCatalog.choices(for: provider)
    }

    func isLoading(_ provider: ProviderKind) -> Bool {
        loadingProvider == provider
    }

    func refresh(provider: ProviderKind, apiKey: String) async {
        guard !apiKey.isEmpty else {
            lastErrorMessage = "请先在设置中填写 \(provider.displayName) 的 API Key。"
            return
        }
        loadingProvider = provider
        lastErrorMessage = nil

        do {
            let identifiers: [String]
            switch provider {
            case .openAI:
                identifiers = try await Self.fetchOpenAIModels(apiKey: apiKey)
            case .anthropic:
                identifiers = try await Self.fetchAnthropicModels(apiKey: apiKey)
            }

            let filtered = identifiers.filter { ProviderCatalog.isChatCapable($0) }
            guard !filtered.isEmpty else {
                throw ModelDirectoryError.emptyList
            }
            models[provider] = ProviderCatalog.sorted(models: filtered, provider: provider)
            lastUpdated[provider] = .now
        } catch {
            lastErrorMessage = ErrorPresenter.describe(error)
        }

        if loadingProvider == provider {
            loadingProvider = nil
        }
    }

    /// Lets the UI surface a local precondition (for example a missing key)
    /// using the same banner the networking failures use.
    func report(_ message: String) {
        lastErrorMessage = message
    }

    func clear(_ provider: ProviderKind) {
        models[provider] = nil
        lastUpdated[provider] = nil
    }
}

// MARK: - Networking

enum ModelDirectoryError: LocalizedError {
    case emptyList
    case invalidResponse
    case httpStatus(code: Int, message: String?)

    var errorDescription: String? {
        switch self {
        case .emptyList:
            "服务端没有返回可用的聊天模型。"
        case .invalidResponse:
            "模型列表响应无法识别。"
        case .httpStatus(let code, let message):
            message.map { "\(code)：\($0)" } ?? "请求失败，HTTP \(code)。"
        }
    }
}

private extension ModelDirectory {
    nonisolated static func fetchOpenAIModels(apiKey: String) async throws -> [String] {
        let data = try await get(
            url: URL(string: "https://api.openai.com/v1/models")!,
            headers: ["Authorization": "Bearer \(apiKey)"]
        )
        guard let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let entries = payload["data"] as? [[String: Any]] else {
            throw ModelDirectoryError.invalidResponse
        }
        let identifiers = entries.compactMap { $0["id"] as? String }
        // Chat capable endpoints only: the raw list also contains embeddings and audio models.
        let chatLike = identifiers.filter { id in
            let lowered = id.lowercased()
            return lowered.hasPrefix("gpt") || lowered.hasPrefix("o1") || lowered.hasPrefix("o3")
                || lowered.hasPrefix("o4") || lowered.hasPrefix("chatgpt")
        }
        return chatLike.isEmpty ? identifiers : chatLike
    }

    nonisolated static func fetchAnthropicModels(apiKey: String) async throws -> [String] {
        let data = try await get(
            url: URL(string: "https://api.anthropic.com/v1/models?limit=100")!,
            headers: [
                "x-api-key": apiKey,
                "anthropic-version": "2023-06-01",
            ]
        )
        guard let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let entries = payload["data"] as? [[String: Any]] else {
            throw ModelDirectoryError.invalidResponse
        }
        return entries.compactMap { $0["id"] as? String }
    }

    nonisolated static func get(url: URL, headers: [String: String]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        headers.forEach { key, value in
            request.setValue(value, forHTTPHeaderField: key)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ModelDirectoryError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ModelDirectoryError.httpStatus(
                code: http.statusCode,
                message: Self.serverMessage(from: data)
            )
        }
        return data
    }

    /// Pulls `error.message` out of an OpenAI or Anthropic error body.
    nonisolated static func serverMessage(from data: Data) -> String? {
        guard let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let error = payload["error"] as? [String: Any], let message = error["message"] as? String {
            return message
        }
        return payload["message"] as? String
    }
}
