//
//  AppSettings.swift
//  Lumen
//
//  User preferences and API key lifecycle. Values that should survive a relaunch
//  live in UserDefaults; secrets live in the Keychain.
//

import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class AppSettings {
    private enum DefaultsKey {
        static let provider = "lumen.settings.provider"
        static let model = "lumen.settings.model"
        static let temperature = "lumen.settings.temperature"
        static let maximumTokens = "lumen.settings.maximumTokens"
        static let systemPrompt = "lumen.settings.systemPrompt"
        static let palette = "lumen.settings.palette"
    }

    private let defaults: UserDefaults

    private(set) var provider: ProviderKind
    private(set) var modelID: String
    private(set) var temperature: Double
    private(set) var maximumResponseTokens: Int
    private(set) var systemPrompt: String
    private(set) var paletteID: String

    /// Keychain presence per provider, refreshed on launch and after edits.
    private(set) var keyAvailability: [ProviderKind: Bool] = [:]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedProvider = defaults.string(forKey: DefaultsKey.provider)
            .flatMap(ProviderKind.init(rawValue:)) ?? .openAI
        provider = storedProvider

        let storedModel = defaults.string(forKey: DefaultsKey.model)
        if let storedModel, !storedModel.isEmpty {
            modelID = storedModel
        } else {
            modelID = storedProvider.defaultModelID
        }

        let storedTemperature = defaults.object(forKey: DefaultsKey.temperature) as? Double
        temperature = (storedTemperature ?? 0.7).clamped(to: 0...2)

        let storedTokens = defaults.object(forKey: DefaultsKey.maximumTokens) as? Int
        maximumResponseTokens = (storedTokens ?? 2048).clamped(to: 256...8192)

        let storedPrompt = defaults.string(forKey: DefaultsKey.systemPrompt)
        if let storedPrompt, !storedPrompt.isEmpty {
            systemPrompt = storedPrompt
        } else {
            systemPrompt = storedProvider.defaultSystemPrompt
        }

        paletteID = defaults.string(forKey: DefaultsKey.palette) ?? BackgroundPalette.defaultID

        refreshKeyAvailability()
    }

    // MARK: - Model selection

    var palette: BackgroundPalette {
        BackgroundPalette.palette(withID: paletteID)
    }

    func setPalette(_ id: String) {
        paletteID = id
        defaults.set(id, forKey: DefaultsKey.palette)
    }

    func setProvider(_ provider: ProviderKind) {
        guard provider != self.provider else { return }
        self.provider = provider
        modelID = provider.defaultModelID
        systemPrompt = provider.defaultSystemPrompt
        defaults.set(provider.rawValue, forKey: DefaultsKey.provider)
        defaults.set(modelID, forKey: DefaultsKey.model)
        defaults.set(systemPrompt, forKey: DefaultsKey.systemPrompt)
    }

    func setModel(_ id: String, for provider: ProviderKind) {
        guard provider == self.provider, id != modelID else { return }
        modelID = id
        defaults.set(id, forKey: DefaultsKey.model)
    }

    /// Model identifier to use with an arbitrary provider, falling back to its default.
    func modelID(for provider: ProviderKind) -> String {
        provider == self.provider && !modelID.isEmpty ? modelID : provider.defaultModelID
    }

    var currentModelDisplayName: String {
        ProviderCatalog.displayName(for: modelID, provider: provider)
    }

    // MARK: - Generation parameters

    func setTemperature(_ value: Double) {
        let clamped = value.clamped(to: 0...2)
        guard clamped != temperature else { return }
        temperature = clamped
        defaults.set(clamped, forKey: DefaultsKey.temperature)
    }

    func setMaximumResponseTokens(_ value: Int) {
        let clamped = value.clamped(to: 256...8192)
        guard clamped != maximumResponseTokens else { return }
        maximumResponseTokens = clamped
        defaults.set(clamped, forKey: DefaultsKey.maximumTokens)
    }

    func setSystemPrompt(_ text: String) {
        guard text != systemPrompt else { return }
        systemPrompt = text
        defaults.set(text, forKey: DefaultsKey.systemPrompt)
    }

    func resetSystemPrompt() {
        setSystemPrompt(provider.defaultSystemPrompt)
    }

    // MARK: - API keys

    var hasAnyKey: Bool {
        ProviderKind.allCases.contains { isConfigured($0) }
    }

    func isConfigured(_ provider: ProviderKind) -> Bool {
        keyAvailability[provider] ?? false
    }

    func apiKey(for provider: ProviderKind) -> String? {
        let value = Keychain.read(account: provider.keychainAccount)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value, !value.isEmpty else { return nil }
        return value
    }

    /// Masked version of the stored key for display, e.g. `sk-proj…a1b2`.
    func maskedKey(for provider: ProviderKind) -> String? {
        guard let key = apiKey(for: provider) else { return nil }
        guard key.count > 10 else { return String(repeating: "•", count: key.count) }
        return "\(key.prefix(7))…\(key.suffix(4))"
    }

    func storeAPIKey(_ raw: String, for provider: ProviderKind) throws {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            try removeAPIKey(for: provider)
            return
        }
        try Keychain.write(trimmed, account: provider.keychainAccount)
        refreshKeyAvailability()
    }

    func removeAPIKey(for provider: ProviderKind) throws {
        try Keychain.delete(account: provider.keychainAccount)
        refreshKeyAvailability()
    }

    func refreshKeyAvailability() {
        var availability: [ProviderKind: Bool] = [:]
        for provider in ProviderKind.allCases {
            availability[provider] = Keychain.exists(account: provider.keychainAccount)
        }
        keyAvailability = availability
    }
}

// MARK: - Helpers

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
