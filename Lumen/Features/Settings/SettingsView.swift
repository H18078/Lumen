//
//  SettingsView.swift
//  Lumen
//
//  Global defaults for new conversations, API key vault and appearance.
//

import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(ModelDirectory.self) private var directory
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    SectionHeader(title: "模型服务", subtitle: "新对话默认使用下面的配置")
                    GlassCard {
                        providerSection
                    }

                    SectionHeader(title: "API Key", subtitle: "只保存在本机钥匙串，不会上传")
                    VStack(spacing: 12) {
                        ForEach(ProviderKind.allCases) { provider in
                            APIKeyCard(provider: provider)
                        }
                    }

                    SectionHeader(title: "生成默认值", subtitle: "temperature 与输出上限")
                    GlassCard {
                        tuningSection
                    }

                    SectionHeader(title: "系统提示词", subtitle: "重新开始对话时使用")
                    GlassCard {
                        promptSection
                    }

                    SectionHeader(title: "外观")
                    GlassCard {
                        paletteSection
                    }

                    aboutSection
                }
                .padding(Theme.screenPadding)
            }
            .background { AmbientBackground(palette: settings.palette) }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - Model

    private var providerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ForEach(ProviderKind.allCases) { provider in
                    ProviderChip(provider: provider, isSelected: settings.provider == provider) {
                        select(provider)
                    }
                }
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("默认模型")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if directory.isLoading(settings.provider) {
                        ProgressView().controlSize(.mini)
                    } else {
                        Button {
                            Task { await refreshModels(for: settings.provider) }
                        } label: {
                            Label("刷新", systemImage: "arrow.clockwise")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Color.accentColor)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Picker("默认模型", selection: modelBinding) {
                    ForEach(directory.options(for: settings.provider)) { choice in
                        Text(choice.displayName).tag(choice.id)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)

                if let error = directory.lastErrorMessage {
                    Text(error).font(.caption2).foregroundStyle(.red)
                }
            }

            Text(settings.provider.billingNote)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private var modelBinding: Binding<String> {
        Binding(
            get: { settings.modelID },
            set: { settings.setModel($0, for: settings.provider) }
        )
    }

    // MARK: - Tuning

    private var tuningSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Temperature")
                        .font(.system(.subheadline, design: .rounded))
                    Spacer()
                    Text(String(format: "%.2f", settings.temperature))
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Slider(
                    value: Binding(get: { settings.temperature }, set: { settings.setTemperature($0) }),
                    in: 0...2,
                    step: 0.05
                )
                .tint(settings.provider.accentColor)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("最大输出 token")
                        .font(.system(.subheadline, design: .rounded))
                    Spacer()
                    Text("\(settings.maximumResponseTokens)")
                        .font(.system(.subheadline, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Slider(
                    value: Binding(
                        get: { Double(settings.maximumResponseTokens) },
                        set: { settings.setMaximumResponseTokens(Int($0)) }
                    ),
                    in: 256...8192,
                    step: 256
                )
                .tint(settings.provider.accentColor)
            }

            Text("设得更高更快耗尽上下文与额度；4096 是通用的稳妥值。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private var promptSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextEditor(
                text: Binding(get: { settings.systemPrompt }, set: { settings.setSystemPrompt($0) })
            )
            .font(.system(.callout, design: .rounded))
            .scrollContentBackground(.hidden)
            .frame(minHeight: 96)
            .padding(10)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            }

            Button("恢复默认提示词") {
                settings.resetSystemPrompt()
            }
            .font(.caption)
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Appearance

    private var paletteSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(BackgroundPalette.all) { palette in
                    Button {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            settings.setPalette(palette.id)
                        }
                    } label: {
                        VStack(spacing: 7) {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(palette.gradient)
                                .frame(width: 70, height: 92)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(.white.opacity(0.18), lineWidth: 0.75)
                                }
                                .overlay(alignment: .topTrailing) {
                                    if settings.palette.id == palette.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .shadow(radius: 3)
                                            .padding(6)
                                    }
                                }
                            Text(palette.name)
                                .font(.caption2)
                                .foregroundStyle(settings.palette.id == palette.id ? .primary : .secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("配色 \(palette.name)")
                    .accessibilityAddTraits(settings.palette.id == palette.id ? [.isSelected] : [])
                }
            }
            .padding(.vertical, 2)
        }
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "关于")
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    IconRow(
                        systemName: "sparkles",
                        title: "Lumen for iOS",
                        detail: "版本 \(Bundle.main.lumenVersion) · 使用 AnyLanguageModel"
                    )
                    Divider()
                    Link(destination: URL(string: "https://github.com/huggingface/AnyLanguageModel")!) {
                        IconRow(
                            systemName: "chevron.left.forwardslash.chevron.right",
                            title: "AnyLanguageModel",
                            detail: "Hugging Face 开源推理层",
                            tint: .orange
                        )
                    }
                    Link(destination: ProviderKind.openAI.consoleURL) {
                        IconRow(
                            systemName: "key.horizontal",
                            title: "OpenAI API Keys",
                            detail: "platform.openai.com",
                            tint: ProviderKind.openAI.accentColor
                        )
                    }
                    Link(destination: ProviderKind.anthropic.consoleURL) {
                        IconRow(
                            systemName: "key.horizontal",
                            title: "Anthropic API Keys",
                            detail: "console.anthropic.com",
                            tint: ProviderKind.anthropic.accentColor
                        )
                    }
                    Divider()
                    Text("所有对话都保存在本机的 SwiftData 存储里；只有请求正文会通过网络发给你所选的服务商。")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    // MARK: - Actions

    private func select(_ provider: ProviderKind) {
        guard settings.provider != provider else { return }
        settings.setProvider(provider)
        if settings.isConfigured(provider) {
            Task { await refreshModels(for: provider) }
        }
    }

    private func refreshModels(for provider: ProviderKind) async {
        guard let apiKey = settings.apiKey(for: provider) else { return }
        await directory.refresh(provider: provider, apiKey: apiKey)
    }
}

// MARK: - API key card

struct APIKeyCard: View {
    let provider: ProviderKind

    @Environment(AppSettings.self) private var settings
    @Environment(ModelDirectory.self) private var directory

    @State private var draft = ""
    @State private var isEditing = false
    @State private var statusMessage: String?
    @State private var showsError = false
    @FocusState private var focused: Bool

    private var isConfigured: Bool { settings.isConfigured(provider) }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: provider.symbolName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(provider.accentColor)
                        .frame(width: 28, height: 28)
                        .background {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(provider.accentColor.opacity(0.14))
                        }

                    VStack(alignment: .leading, spacing: 1) {
                        Text(provider.displayName)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        Text(isConfigured ? "已保存在钥匙串" : "未配置")
                            .font(.caption2)
                            .foregroundStyle(isConfigured ? .green : .secondary)
                    }

                    Spacer(minLength: 0)

                    if isConfigured {
                        StatusPill(text: "已配置", tint: .green)
                    }
                }

                if isConfigured, !isEditing {
                    HStack(spacing: 8) {
                        Text(settings.maskedKey(for: provider) ?? "")
                            .font(.system(.footnote, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer(minLength: 0)
                        Button("更换") {
                            isEditing = true
                            draft = ""
                            statusMessage = nil
                        }
                        .font(.caption.weight(.medium))
                        Button("清除", role: .destructive) {
                            removeKey()
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.red)
                    }
                } else {
                    SecureField(provider.keyPrefixHint + "…", text: $draft)
                        .font(.system(.footnote, design: .monospaced))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focused)
                        .submitLabel(.done)
                        .onSubmit { saveKey() }
                        .padding(10)
                        .background {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.primary.opacity(0.05))
                        }

                    HStack(spacing: 10) {
                        Button(isConfigured ? "更新" : "保存") {
                            saveKey()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .tint(provider.accentColor)
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        if isEditing || draft.isEmpty {
                            Button("取消") {
                                isEditing = false
                                draft = ""
                                statusMessage = nil
                                focused = false
                            }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 0)

                        Link("去获取", destination: provider.consoleURL)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                if let statusMessage {
                    Label(statusMessage, systemImage: showsError ? "exclamationmark.triangle" : "checkmark.circle")
                        .font(.caption2)
                        .foregroundStyle(showsError ? .red : .green)
                }

                Text(provider.keyPrefixHint)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func saveKey() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            try settings.storeAPIKey(trimmed, for: provider)
            draft = ""
            isEditing = false
            focused = false
            showsError = false
            statusMessage = "已保存，正在拉取模型列表…"
            Task {
                guard let key = settings.apiKey(for: provider) else { return }
                await directory.refresh(provider: provider, apiKey: key)
                statusMessage = "已保存"
            }
        } catch {
            showsError = true
            statusMessage = "保存失败：\(error.localizedDescription)"
        }
    }

    private func removeKey() {
        do {
            try settings.removeAPIKey(for: provider)
            draft = ""
            isEditing = false
            showsError = false
            statusMessage = "已从钥匙串删除"
            directory.clear(provider)
        } catch {
            showsError = true
            statusMessage = "删除失败：\(error.localizedDescription)"
        }
    }
}

// MARK: - Bundle helper

extension Bundle {
    var lumenVersion: String {
        let short = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }
}
