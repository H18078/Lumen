//
//  ModelPickerSheet.swift
//  Lumen
//
//  Quick switch of provider + model for the current conversation.
//  The list merges what the provider's /models endpoint returned with the
//  curated fallback catalogue, so it works even before a key is saved.
//

import SwiftUI

struct ModelPickerSheet: View {
    let conversation: Conversation

    @Environment(AppSettings.self) private var settings
    @Environment(ModelDirectory.self) private var directory
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProvider: ProviderKind
    @State private var query = ""
    @State private var isRefreshing = false
    @State private var isEditingCustomModel = false
    @State private var customModelID = ""

    init(conversation: Conversation) {
        self.conversation = conversation
        _selectedProvider = State(initialValue: conversation.provider)
    }

    private var choices: [ModelChoice] {
        let all = directory.options(for: selectedProvider)
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return all }
        return all.filter {
            $0.id.lowercased().contains(trimmed) || $0.displayName.lowercased().contains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    providerPicker
                    searchField
                    modelList
                    customModelField
                    footer
                }
                .padding(Theme.screenPadding)
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("选择模型")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await refresh() }
                    } label: {
                        if isRefreshing {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(isRefreshing)
                    .accessibilityLabel("刷新模型列表")
                }
            }
        }
    }

    // MARK: - Pieces

    private var providerPicker: some View {
        HStack(spacing: 10) {
            ForEach(ProviderKind.allCases) { provider in
                ProviderChip(provider: provider, isSelected: selectedProvider == provider) {
                    guard selectedProvider != provider else { return }
                    selectedProvider = provider
                    query = ""
                    isEditingCustomModel = false
                    if settings.isConfigured(provider) {
                        Task { await refresh() }
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("搜索模型", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(.subheadline))
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清除搜索")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background {
            Capsule(style: .continuous).fill(Color.primary.opacity(0.06))
        }
    }

    private var modelList: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(
                title: selectedProvider.displayName,
                subtitle: directory.models[selectedProvider] == nil
                    ? "内置推荐（点右上角可从服务端拉取完整列表）"
                    : "来自 /models 接口"
            )

            if choices.isEmpty {
                GlassCard {
                    Text("没有匹配的模型。换个关键词，或在下方手动输入模型 ID。")
                        .font(.system(.footnote))
                        .foregroundStyle(.secondary)
                }
            } else {
                GlassCard(padding: 6) {
                    VStack(spacing: 0) {
                        ForEach(Array(choices.enumerated()), id: \.element.id) { index, choice in
                            modelRow(choice)
                            if index < choices.count - 1 {
                                Divider().padding(.leading, 16)
                            }
                        }
                    }
                }
            }
        }
    }

    private func modelRow(_ choice: ModelChoice) -> some View {
        let isSelected = conversation.modelID == choice.id && conversation.provider == selectedProvider
        return Button {
            conversation.provider = selectedProvider
            conversation.modelID = choice.id
            conversation.touch()
            dismiss()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(choice.displayName)
                            .font(.system(.subheadline).weight(.medium))
                            .foregroundStyle(.primary)
                        if choice.isRecommended {
                            StatusPill(text: "推荐", tint: selectedProvider.accentColor)
                        }
                    }
                    if !choice.detail.isEmpty {
                        Text(choice.detail)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 8)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(selectedProvider.accentColor)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var customModelField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.snappy(duration: 0.2)) {
                    isEditingCustomModel.toggle()
                }
                if isEditingCustomModel, customModelID.isEmpty {
                    customModelID = conversation.provider == selectedProvider ? conversation.modelID : ""
                }
            } label: {
                Label("手动输入模型 ID", systemImage: isEditingCustomModel ? "chevron.up" : "square.and.pencil")
                    .font(.system(.footnote).weight(.medium))
                    .foregroundStyle(Color.accentColor)
                    .padding(.vertical, 12)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isEditingCustomModel ? "收起手动输入" : "手动输入模型 ID")

            if isEditingCustomModel {
                GlassCard(padding: 12) {
                    HStack(spacing: 10) {
                        TextField(selectedProvider.defaultModelID, text: $customModelID)
                            .font(.system(.footnote, design: .monospaced))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button("使用") {
                            let trimmed = customModelID.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            conversation.provider = selectedProvider
                            conversation.modelID = trimmed
                            conversation.touch()
                            dismiss()
                        }
                        .font(.system(.footnote).weight(.semibold))
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                    }
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            if settings.isConfigured(selectedProvider) {
                Text("名单由 \(selectedProvider.displayName) 实时返回，只展示可用于对话的模型。")
            } else {
                Text("还没填写 \(selectedProvider.displayName) 的 API Key，当前显示内置推荐；填好之后可以拉取完整列表。")
            }
            if let error = directory.lastErrorMessage {
                Text(error).foregroundStyle(.red)
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
    }

    // MARK: - Actions

    private func refresh() async {
        guard let apiKey = settings.apiKey(for: selectedProvider) else {
            directory.report("先在设置里填好 \(selectedProvider.displayName) 的 API Key，才能拉取模型列表。")
            return
        }
        isRefreshing = true
        defer { isRefreshing = false }
        await directory.refresh(provider: selectedProvider, apiKey: apiKey)
    }
}
