//
//  ChatView.swift
//  Lumen
//
//  The conversation screen: transcript, live streaming reply and the floating
//  glass composer. All generation state lives here so the view can be torn down
//  without leaking a task.
//

import SwiftData
import SwiftUI

struct ChatView: View {
    let conversation: Conversation

    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var draft = ""
    @State private var liveText = ""
    @State private var isStreaming = false
    @State private var liveUsage: (input: Int, output: Int) = (0, 0)
    @State private var errorMessage: String?
    @State private var streamTask: Task<Void, Never>?
    @State private var showSettings = false
    @State private var showModelPicker = false
    @State private var showAppSettings = false

    private static let bottomAnchor = "lumen.bottom.anchor"

    private var liveUsageValue: (input: Int, output: Int)? {
        liveUsage.input + liveUsage.output > 0 ? liveUsage : nil
    }

    private var modelName: String {
        ProviderCatalog.displayName(for: conversation.modelID, provider: conversation.provider)
    }

    var body: some View {
        VStack(spacing: 0) {
            transcript

            ComposerBar(
                text: $draft,
                provider: conversation.provider,
                modelName: modelName,
                isStreaming: isStreaming,
                onSend: { send(draft) },
                onStop: stop,
                onModelTap: { showModelPicker = true }
            )
            .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .systemBackground))
        .navigationTitle(conversation.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("对话设置")
            }
        }
        .sheet(isPresented: $showSettings) {
            ChatSettingsSheet(conversation: conversation)
        }
        .sheet(isPresented: $showModelPicker) {
            ModelPickerSheet(conversation: conversation)
        }
        .sheet(isPresented: $showAppSettings) {
            SettingsView()
        }
        .alert("出错了", isPresented: errorBinding) {
            Button("去设置") {
                errorMessage = nil
                showAppSettings = true
            }
            Button("好", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .onDisappear {
            streamTask?.cancel()
        }
    }

    // MARK: - Transcript

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.stackSpacing) {
                    if conversation.messages.isEmpty, !isStreaming {
                        ChatWelcomeView(
                            provider: conversation.provider,
                            modelName: modelName,
                            hasKey: settings.isConfigured(conversation.provider),
                            onConfigure: { showSettings = true },
                            onSuggestion: { send($0) }
                        )
                        .padding(.top, 28)
                    }

                    ForEach(conversation.orderedMessages) { message in
                        MessageBubbleView(
                            role: message.role,
                            text: message.text,
                            wasStopped: message.wasStopped,
                            usage: message.hasUsage ? (input: message.inputTokens, output: message.outputTokens) : nil,
                            timestamp: message.createdAt
                        )
                        .id(message.id)
                    }

                    if isStreaming {
                        MessageBubbleView(
                            role: .assistant,
                            text: liveText,
                            isStreaming: true,
                            usage: liveUsageValue
                        )
                        .id("live-reply")
                    }

                    Color.clear
                        .frame(height: 1)
                        .id(Self.bottomAnchor)
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, 16)
                .padding(.bottom, 12)
                .frame(maxWidth: Theme.contentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: liveText) { _, _ in scrollToBottom(proxy) }
            .onChange(of: conversation.messages.count) { _, _ in scrollToBottom(proxy) }
            .onChange(of: isStreaming) { _, streaming in
                if streaming { scrollToBottom(proxy) }
            }
            .onAppear { scrollToBottom(proxy, animated: false) }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy, animated: Bool = true) {
        if animated, !reduceMotion {
            withAnimation(.easeOut(duration: 0.22)) {
                proxy.scrollTo(Self.bottomAnchor, anchor: .bottom)
            }
        } else {
            proxy.scrollTo(Self.bottomAnchor, anchor: .bottom)
        }
    }

    // MARK: - Actions

    private func send(_ raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isStreaming else { return }

        let provider = conversation.provider
        guard let apiKey = settings.apiKey(for: provider) else {
            errorMessage = ChatEngineError.missingAPIKey(provider: provider.displayName).errorDescription
            return
        }

        draft = ""
        conversation.adoptTitleIfNeeded(from: text)
        conversation.append(ChatMessage(role: .user, text: text))

        let request = ChatRequest(
            history: Array(conversation.turns.dropLast()),
            prompt: text,
            provider: provider,
            modelID: conversation.modelID,
            apiKey: apiKey,
            systemPrompt: conversation.systemPrompt,
            temperature: conversation.temperature,
            maximumResponseTokens: conversation.maximumResponseTokens
        )

        liveText = ""
        liveUsage = (0, 0)
        isStreaming = true
        errorMessage = nil

        let engine = ChatEngine()
        streamTask = Task { @MainActor in
            do {
                for try await event in engine.stream(request) {
                    switch event {
                    case .delta(let partial):
                        liveText = partial
                    case .usage(let input, let output):
                        liveUsage = (input, output)
                    case .finished(let finalText, let input, let output):
                        commitAssistant(finalText, input: input, output: output, stopped: false)
                    }
                }
            } catch {
                if !ErrorPresenter.isCancellation(error) {
                    errorMessage = ErrorPresenter.describe(error)
                }
                let partial = liveText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !partial.isEmpty {
                    commitAssistant(
                        partial,
                        input: liveUsage.input,
                        output: liveUsage.output,
                        stopped: true
                    )
                }
            }

            liveText = ""
            isStreaming = false
            streamTask = nil
        }
    }

    private func stop() {
        streamTask?.cancel()
    }

    private func commitAssistant(_ text: String, input: Int, output: Int, stopped: Bool) {
        conversation.append(
            ChatMessage(
                role: .assistant,
                text: text,
                inputTokens: input,
                outputTokens: output,
                wasStopped: stopped
            )
        )
        try? modelContext.save()
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { presented in
                if !presented { errorMessage = nil }
            }
        )
    }
}

#Preview {
    NavigationStack {
        ChatView(conversation: Conversation(
            provider: .openAI,
            modelID: "gpt-5.1",
            systemPrompt: ProviderKind.openAI.defaultSystemPrompt,
            temperature: 0.7,
            maximumResponseTokens: 2048
        ))
        .environment(AppSettings())
        .environment(ModelDirectory())
    }
    .modelContainer(for: [Conversation.self, ChatMessage.self], inMemory: true)
}
