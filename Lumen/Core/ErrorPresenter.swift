//
//  ErrorPresenter.swift
//  Lumen
//
//  Turns SDK errors into short, actionable Chinese messages. The SDK surfaces
//  transport failures with codes embedded in the description, so the fallback
//  also inspects the message text.
//

import AnyLanguageModel
import Foundation

enum ErrorPresenter {
    static func isCancellation(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let urlError = error as? URLError, urlError.code == .cancelled { return true }
        return false
    }

    static func describe(_ error: Error) -> String {
        if let engineError = error as? ChatEngineError {
            return engineError.errorDescription ?? "生成失败。"
        }

        if let keyError = error as? KeychainError {
            return keyError.errorDescription ?? "钥匙串读写失败。"
        }

        if let directoryError = error as? ModelDirectoryError {
            return directoryError.errorDescription ?? "模型列表获取失败。"
        }

        if isCancellation(error) {
            return "已取消。"
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "网络已断开，请检查连接后重试。"
            case .timedOut:
                return "请求超时了，稍后再试一次。"
            case .cannotFindHost, .cannotConnectToHost:
                return "无法连接到服务端，请检查网络或代理设置。"
            case .secureConnectionFailed, .serverCertificateUntrusted:
                return "安全连接失败，请检查网络环境。"
            default:
                return "网络请求失败（\(urlError.localizedDescription)）。"
            }
        }

        if let generationError = error as? LanguageModelSession.GenerationError {
            switch generationError {
            case .exceededContextWindowSize:
                return "这段对话太长了，超出了模型的上下文窗口。请开启新对话，或在对话设置中调低最大输出长度。"
            case .rateLimited:
                return "请求太频繁或额度已用完，请稍后再试。"
            case .concurrentRequests:
                return "上一个回答还没结束，请等它完成后再发送。"
            case .guardrailViolation, .refusal:
                return "模型拒绝了这次请求，请调整措辞后重试。"
            case .decodingFailure:
                return "模型返回的内容无法解析，请重试。"
            case .assetsUnavailable:
                return "这个模型需要额外的资源，目前不可用。"
            default:
                break
            }
        }

        return describeMessage(error.localizedDescription)
    }

    /// Heuristic mapping for transport errors that only expose HTTP details as text.
    static func describeMessage(_ message: String) -> String {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let lowered = trimmed.lowercased()

        if lowered.contains("401") || lowered.contains("unauthorized") || lowered.contains("invalid api key")
            || lowered.contains("authentication") || lowered.contains("invalid x-api-key") {
            return "API Key 无效或已过期，请在设置中重新填写。"
        }
        if lowered.contains("403") || lowered.contains("permission") || lowered.contains("forbidden") {
            return "当前 API Key 没有访问该模型的权限。"
        }
        if lowered.contains("429") || lowered.contains("rate limit") || lowered.contains("quota")
            || lowered.contains("overloaded") {
            return "触发了频率限制或额度不足，请稍后重试，或检查账户余额。"
        }
        if lowered.contains("404") || lowered.contains("not found") || lowered.contains("does not exist") {
            return "模型不存在或账户无权使用，请在对话设置里换一个模型。"
        }
        if lowered.contains("context") && (lowered.contains("length") || lowered.contains("window")) {
            return "这段对话太长，超出了模型的上下文窗口。请开启新对话。"
        }
        if lowered.contains("credit") || lowered.contains("billing") || lowered.contains("insufficient") {
            return "账户额度不足，请到服务商控制台充值后再试。"
        }
        if lowered.contains("500") || lowered.contains("502") || lowered.contains("503") || lowered.contains("504")
            || lowered.contains("overloaded_error") {
            return "服务端暂时不可用，请稍后重试。"
        }
        if lowered.contains("ssl") || lowered.contains("tls") {
            return "安全连接失败，请检查网络环境。"
        }
        return trimmed.isEmpty ? "发生了未知错误，请重试。" : trimmed
    }
}
