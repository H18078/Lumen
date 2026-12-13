//
//  LumenApp.swift
//  Lumen
//
//  App entry point: builds the SwiftData container, injects the observable
//  settings / model list and shows the conversation list.
//

import SwiftData
import SwiftUI

@main
struct LumenApp: App {
    @Environment(\.scenePhase) private var scenePhase

    @State private var settings: AppSettings
    @State private var directory = ModelDirectory()

    private let container: ModelContainer

    init() {
        _settings = State(initialValue: AppSettings())

        let schema = Schema([Conversation.self, ChatMessage.self])
        do {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: configuration)
        } catch {
            // A corrupt or unmigratable store should never brick the app: fall
            // back to an in-memory store so the user can still chat this session.
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            container = try! ModelContainer(for: schema, configurations: fallback)
            assertionFailure("Falling back to in-memory store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ConversationListView()
                .environment(settings)
                .environment(directory)
                .modelContainer(container)
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        settings.refreshKeyAvailability()
                    }
                }
        }
    }
}
