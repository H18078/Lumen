//
//  AppSettingsTests.swift
//  LumenTests
//
//  Preferences are validated, clamped and persisted. Every test gets its own
//  UserDefaults suite so the simulator's real preferences are never touched.
//

import XCTest

@testable import Lumen

@MainActor
final class AppSettingsTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "LumenTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func testFreshInstallUsesProviderDefaults() {
        let settings = AppSettings(defaults: defaults)

        XCTAssertEqual(settings.provider, .openAI)
        XCTAssertEqual(settings.modelID, ProviderKind.openAI.defaultModelID)
        XCTAssertEqual(settings.systemPrompt, ProviderKind.openAI.defaultSystemPrompt)
        XCTAssertEqual(settings.temperature, 0.7, accuracy: 0.0001)
        XCTAssertEqual(settings.maximumResponseTokens, 2_048)
        XCTAssertEqual(settings.paletteID, BackgroundPalette.defaultID)
        XCTAssertFalse(settings.isConfigured(.openAI))
        XCTAssertFalse(settings.hasAnyKey)
    }

    func testTemperatureAndTokenLimitsAreClampedAndPersisted() {
        let settings = AppSettings(defaults: defaults)

        settings.setTemperature(9)
        XCTAssertEqual(settings.temperature, 2.0, accuracy: 0.0001)
        settings.setTemperature(-3)
        XCTAssertEqual(settings.temperature, 0.0, accuracy: 0.0001)
        settings.setMaximumResponseTokens(100)
        XCTAssertEqual(settings.maximumResponseTokens, 256)
        settings.setMaximumResponseTokens(99_999)
        XCTAssertEqual(settings.maximumResponseTokens, 8_192)

        let reloaded = AppSettings(defaults: defaults)
        XCTAssertEqual(reloaded.temperature, 0.0, accuracy: 0.0001)
        XCTAssertEqual(reloaded.maximumResponseTokens, 8_192)
    }

    func testSwitchingProviderResetsModelAndPrompt() {
        let settings = AppSettings(defaults: defaults)

        settings.setProvider(.anthropic)

        XCTAssertEqual(settings.provider, .anthropic)
        XCTAssertEqual(settings.modelID, ProviderKind.anthropic.defaultModelID)
        XCTAssertEqual(settings.systemPrompt, ProviderKind.anthropic.defaultSystemPrompt)

        let reloaded = AppSettings(defaults: defaults)
        XCTAssertEqual(reloaded.provider, .anthropic)
        XCTAssertEqual(reloaded.modelID, ProviderKind.anthropic.defaultModelID)
    }

    func testSetModelOnlyAppliesToTheActiveProvider() {
        let settings = AppSettings(defaults: defaults)

        settings.setModel("custom-model", for: .anthropic)
        XCTAssertEqual(settings.modelID, ProviderKind.openAI.defaultModelID)

        settings.setModel("custom-model", for: .openAI)
        XCTAssertEqual(settings.modelID, "custom-model")
        XCTAssertEqual(settings.currentModelDisplayName, "Custom Model")
    }

    func testModelIDFallsBackForOtherProviders() {
        let settings = AppSettings(defaults: defaults)
        XCTAssertEqual(settings.modelID(for: .openAI), ProviderKind.openAI.defaultModelID)
        XCTAssertEqual(settings.modelID(for: .anthropic), ProviderKind.anthropic.defaultModelID)
    }

    func testSystemPromptCanBeEditedAndReset() {
        let settings = AppSettings(defaults: defaults)

        settings.setSystemPrompt("只回答一个字")
        XCTAssertEqual(settings.systemPrompt, "只回答一个字")

        settings.resetSystemPrompt()
        XCTAssertEqual(settings.systemPrompt, ProviderKind.openAI.defaultSystemPrompt)
    }

    func testPaletteSelectionPersists() {
        let settings = AppSettings(defaults: defaults)
        let target = BackgroundPalette.all.first { $0.id != settings.paletteID } ?? BackgroundPalette.all[0]

        settings.setPalette(target.id)

        XCTAssertEqual(settings.palette.id, target.id)
        XCTAssertEqual(AppSettings(defaults: defaults).paletteID, target.id)
    }
}
