//
//  ConversationListView.swift
//  Lumen
//
//  Home screen: every stored conversation, newest activity first.
//

import SwiftData
import SwiftUI

struct ConversationListView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var modelContext

    @Query(sort: [SortDescriptor(\Conversation.updatedAt, order: .reverse)])
    private var conversations: [Conversation]

    @State private var searchText = ""
    @State private var path: [Conversation] = []
    @State private var showSettings = false
    @State private var pendingDeletion: Conversation?

    private var filtered: [Conversation] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return conversations }
        return conversations.filter {
            $0.displayTitle.lowercased().contains(trimmed)
                || $0.previewText.lowercased().contains(trimmed)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                AmbientBackground(palette: settings.palette)

                if conversations.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Lumen")
            .navigationDestination(for: Conversation.self) { conversation in
                ChatView(conversation: conversation)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("设置")
                }
                ToolbarItem(placement: .bottomBar) {
                    Button {
                        startConversation()
                    } label: {
                        Label("新对话", systemImage: "square.and.pencil")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .confirmationDialog(
                "删除这条对话？",
                isPresented: Binding(
                    get: { pendingDeletion != nil },
                    set: { if !$0 { pendingDeletion = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("删除", role: .destructive) {
                    if let conversation = pendingDeletion { delete(conversation) }
                }
                Button("取消", role: .cancel) { pendingDeletion = nil }
            } message: {
                Text("对话和其中的所有消息都会从设备上删除。")
            }
        }
    }

    // MARK: - List

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(filtered) { conversation in
                    // A plain Button would swallow the nested delete button, so the
                    // row is a tappable surface with the delete action as a child.
                    ConversationRow(
                        conversation: conversation,
                        onDelete: { pendingDeletion = conversation }
                    )
                    .contentShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
                    .onTapGesture { path.append(conversation) }
                    .accessibilityAddTraits(.isButton)
                    .contextMenu {
                        Button(role: .destructive) {
                            pendingDeletion = conversation
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "搜索对话")
        .safeAreaInset(edge: .top, spacing: 0) {
            if !settings.hasAnyKey {
                MissingKeyBanner { showSettings = true }
                    .padding(.horizontal, Theme.screenPadding)
                    .padding(.bottom, 8)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()

            Image(systemName: "sparkles")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(
                    LinearGradient(
                        colors: [settings.palette.glow, settings.palette.secondaryGlow],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: 6) {
                Text("开始一段对话")
                    .font(.lumenTitle)
                Text("选择云端模型，写下第一个问题。记录只保存在这台设备上。")
                    .font(.lumenCallout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
            }

            Button {
                startConversation()
            } label: {
                Label("新对话", systemImage: "plus.bubble")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 13)
            }
            .glassButtonStyle(prominent: true)

            if !settings.hasAnyKey {
                Button("先填写 API Key") { showSettings = true }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            Spacer()
        }
        .padding(Theme.screenPadding)
    }

    // MARK: - Data

    private func startConversation() {
        let conversation = Conversation(
            provider: settings.provider,
            modelID: settings.modelID,
            systemPrompt: settings.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? settings.provider.defaultSystemPrompt
                : settings.systemPrompt,
            temperature: settings.temperature,
            maximumResponseTokens: settings.maximumResponseTokens
        )
        modelContext.insert(conversation)
        try? modelContext.save()
        path.append(conversation)
    }

    private func delete(_ conversation: Conversation) {
        pendingDeletion = nil
        if path.last == conversation { path.removeLast() }
        modelContext.delete(conversation)
        try? modelContext.save()
    }
}

// MARK: - Row

struct ConversationRow: View {
    let conversation: Conversation
    let onDelete: () -> Void

    var body: some View {
        GlassSurface(shape: .rounded(Theme.cardRadius)) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(conversation.provider.accentColor.opacity(0.16))
                        .frame(width: 38, height: 38)
                    Image(systemName: conversation.provider.symbolName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(conversation.provider.accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(conversation.displayTitle)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Text(conversation.updatedAt.lumenRelativeDescription)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    Text(conversation.previewText.isEmpty ? "还没有消息" : conversation.previewText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        Text(ProviderCatalog.displayName(for: conversation.modelID, provider: conversation.provider))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        if conversation.totalTokenCount > 0 {
                            Text("· \(conversation.totalTokenCount) token")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                Button {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("删除对话")
            }
            .padding(14)
        }
    }
}

// MARK: - Banner

struct MissingKeyBanner: View {
    let onConfigure: () -> Void

    var body: some View {
        Button(action: onConfigure) {
            HStack(spacing: 10) {
                Image(systemName: "key.horizontal")
                    .font(.system(size: 14, weight: .semibold))
                VStack(alignment: .leading, spacing: 1) {
                    Text("还没有配置模型服务")
                        .font(.system(.footnote, design: .rounded).weight(.semibold))
                    Text("填入 OpenAI 或 Anthropic 的 API Key 后即可开始对话")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .foregroundStyle(.primary)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.orange.opacity(0.12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(.orange.opacity(0.25), lineWidth: 0.75)
                    }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Date helper

extension Date {
    var lumenRelativeDescription: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}
