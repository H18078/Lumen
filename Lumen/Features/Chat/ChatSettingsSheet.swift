//
//  ChatSettingsSheet.swift
//  Lumen
//
//  Per conversation overrides: provider, model, sampling parameters, system
//  prompt and the danger zone. Everything writes straight through to SwiftData.
//

import SwiftData
import SwiftUI

struct ChatSettingsSheet: View {
    let conversation: Conversation

    @Environment(AppSettings.self) private var settings
    @Environment(ModelDirectory.self) private var directory
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var showClearConfirmation = false

    private var provider: ProviderKind { conversation.provider }

    private var models: [ModelChoice] {
        directory.options(for: conversation.provider)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    SectionHeader(title: "模型", subtitle: "只影响当前这段对话")
                    GlassCard {
                        modelSection
                    }

                    SectionHeader(title: "生成参数", subtitle: "temperature 越低越稳定，越高越有想象力")
                    GlassCard {
                        tuningSection
                    }

                    SectionHeader(title: "系统提示词", subtitle: "每次请求都会作为 instructions 发送")
                    GlassCard {
                        promptSection
                    }

                    SectionHeader(title: "其它")
                    GlassCard {
                        otherSection
                    }
                }
                .padding(Theme.screenPadding)
            }
            .background { AmbientBackground(palette: settings.palette) }
            .navigationTitle("对话设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { close() }
                }
            }
            .confirmationDialog("清空这段对话？", isPresented: $showClearConfirmation) {
                Button("清空消息", role: .destructive) { clearMessages() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("所有消息会被立即删除，无法恢复。")
            }
            .onDisappear {
                try? modelContext.save()
            }
        }
    }

    // MARK: - Sections

    private var modelSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ProviderChip(provider: .openAI, isSelected: provider == .openAI) {
                    select(provider: .openAI)
                }
                ProviderChip(provider: .anthropic, isSelected: provider == .anthropic) {
                    select(provider: .anthropic)
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("当前模型")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if directory.isLoading(provider) {
                        ProgressView().controlSize(.mini)
                    } else {
                        Button {
                            Task { await refreshModels() }
                        } label: {
                            Label("刷新列表", systemImage: "arrow.clockwise")
                                .font(.caption2.weight(.medium))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.accentColor)
                    }
                }

                Picker("模型", selection: modelBinding) {
                    ForEach(models) { choice in
                        Text(choice.displayName).tag(choice.id)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)

                if let detail = models.first(where: { $0.id == conversation.modelID })?.detail,
                   !detail.isEmpty {
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                if let error = directory.lastErrorMessage {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private var tuningSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Temperature")
                        .font(.system(.subheadline, design: .rounded))
                    Spacer()
                    Text(String(format: "%.2f", conversation.temperature))
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Slider(value: temperatureBinding, in: 0...2, step: 0.05)
                    .tint(provider.accentColor)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("最大输出 token")
                        .font(.system(.subheadline, design: .rounded))
                    Spacer()
                    Text("\(conversation.maximumResponseTokens)")
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Slider(value: maximumTokensBinding, in: 256...8192, step: 256)
                    .tint(provider.accentColor)
            }

            Text("这些参数会随每条消息一起发给模型，可在不同对话里使用不同配置。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private var promptSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextEditor(text: systemPromptBinding)
                .font(.system(.callout, design: .rounded))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 110)
                .padding(10)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(0.05))
                }

            HStack {
                Button("恢复默认") {
                    conversation.systemPrompt = provider.defaultSystemPrompt
                    conversation.touch()
                }
                .font(.caption)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)

                Spacer()

                Text("\(conversation.systemPrompt.count) 字")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var otherSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("标题")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("对话标题", text: titleBinding)
                    .font(.system(.subheadline, design: .rounded))
                    .textInputAutocapitalization(.never)
                    .padding(10)
                    .background {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.primary.opacity(0.05))
                    }
            }

            HStack {
                Text("\(conversation.messages.count) 条消息 · 约 \(conversation.totalTokenCount) token 已记账")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Spacer()
            }

            Button(role: .destructive) {
                showClearConfirmation = true
            } label: {
                Label("清空这段对话", systemImage: "trash")
                    .font(.system(.subheadline, design: .rounded))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.red)
        }
    }

    // MARK: - Bindings

    private var modelBinding: Binding<String> {
        Binding(
            get: { conversation.modelID },
            set: { newValue in
                conversation.modelID = newValue
                conversation.touch()
            }
        )
    }

    private var temperatureBinding: Binding<Double> {
        Binding(
            get: { conversation.temperature },
            set: { newValue in
                conversation.temperature = newValue
                conversation.touch()
            }
        )
    }

    private var maximumTokensBinding: Binding<Double> {
        Binding(
            get: { Double(conversation.maximumResponseTokens) },
            set: { newValue in
                conversation.maximumResponseTokens = Int(newValue)
                conversation.touch()
            }
        )
    }

    private var systemPromptBinding: Binding<String> {
        Binding(
            get: { conversation.systemPrompt },
            set: { newValue in
                conversation.systemPrompt = newValue
                conversation.touch()
            }
        )
    }

    private var titleBinding: Binding<String> {
        Binding(
            get: { conversation.title },
            set: { newValue in
                conversation.title = newValue
                conversation.touch()
            }
        )
    }

    // MARK: - Actions

    private func select(provider newProvider: ProviderKind) {
        guard newProvider != conversation.provider else { return }
        conversation.provider = newProvider
        conversation.modelID = newProvider.defaultModelID
        conversation.systemPrompt = newProvider.defaultSystemPrompt
        conversation.touch()
        if settings.isConfigured(newProvider) {
            Task { await refreshModels() }
        }
    }

    private func refreshModels() async {
        guard let apiKey = settings.apiKey(for: conversation.provider) else {
            directory.report("请先在设置中填写 \(conversation.provider.displayName) 的 API Key。")
            return
        }
        await directory.refresh(provider: conversation.provider, apiKey: apiKey)
    }

    private func clearMessages() {
        let doomed = conversation.messages
        conversation.messages.removeAll()
        for message in doomed {
            modelContext.delete(message)
        }
        conversation.title = ""
        conversation.touch()
        try? modelContext.save()
    }

    private func close() {
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Provider chip

struct ProviderChip: View {
    let provider: ProviderKind
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: provider.symbolName)
                    .font(.system(size: 12, weight: .semibold))
                Text(provider.displayName)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                Capsule(style: .continuous)
                    .fill(isSelected ? provider.accentColor : Color.primary.opacity(0.06))
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
