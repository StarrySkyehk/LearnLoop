import SwiftUI
import UIKit

struct AITutorSheetView: View {
    let context: AITutorContext

    @EnvironmentObject private var aiService: AITutorService
    @Environment(\.dismiss) private var dismiss

    @State private var messages: [AIChatMessage] = []
    @State private var inputText: String = ""
    @State private var isSending: Bool = false
    @State private var showSettingsSheet: Bool = false
    @State private var showContextDetail: Bool = false

    private let quickPrompts: [String] = [
        "🍼 当我是完全零基础，把这题第一步再拆细讲",
        "❓ 为什么这一步要这样变号或移项？",
        "🧮 用 Casio 计算器怎么按？考场怎么拿 M 分？",
        "📝 给我出一道超简单类似题带我做一遍"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                contextHeaderCard
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 8)

                if !aiService.isConfigured {
                    unconfiguredBanner
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if messages.isEmpty {
                                starterGuideCard
                            }

                            ForEach(messages) { msg in
                                ChatBubbleView(message: msg)
                                    .id(msg.id)
                            }

                            if isSending {
                                HStack(spacing: 8) {
                                    ProgressView()
                                    Text("AI 老师正在用最白话的方式写步骤...")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(AppTheme.cardBackground)
                                )
                                .id("typing-indicator")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    .onChange(of: messages.count) { _ in
                        if let lastId = messages.last?.id {
                            withAnimation {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                }

                Divider()

                quickPromptStrip
                    .padding(.top, 8)

                inputBar
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(AppTheme.cardBackground)
            }
            .background(AppTheme.groupedBackground)
            .navigationTitle("AI 数学老师")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if !messages.isEmpty {
                        Button {
                            messages = []
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                    Button {
                        showSettingsSheet = true
                    } label: {
                        Label("API 设置", systemImage: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                AISettingsView()
            }
        }
    }

    private var contextHeaderCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(context.topicName, systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.indigo)
                Spacer()
                if !context.problemText.isEmpty {
                    Button(showContextDetail ? "收起原题" : "查看已带入题目") {
                        withAnimation { showContextDetail.toggle() }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.primaryBlue)
                }
            }

            Text(context.title)
                .font(.subheadline.weight(.bold))
                .foregroundColor(.primary)

            if showContextDetail && !context.problemText.isEmpty {
                Text(context.problemText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(AppTheme.tertiaryBackground))
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.cardBackground))
    }

    private var unconfiguredBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
                .foregroundColor(AppTheme.amber)
            VStack(alignment: .leading, spacing: 2) {
                Text("还没有配置 AI API Key")
                    .font(.caption.weight(.bold))
                Text("支持 DeepSeek / OpenAI / Gemini / OpenRouter / 自定义中转站")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button("去配置") {
                showSettingsSheet = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .tint(AppTheme.amber)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.amber.opacity(0.12))
        )
    }

    private var starterGuideCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("不知道怎么问？直接点下面的「懒人追问按钮」，或者直接打字问我！")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
            Text("当前题目和软件步骤已经自动发给 AI 老师了，你只要说「第2步为什么变正号了」或「再讲慢一点」就行。")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .learnLoopCard(cornerRadius: 14)
    }

    private var quickPromptStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(quickPrompts, id: \.self) { prompt in
                    Button {
                        sendUserMessage(prompt)
                    } label: {
                        Text(prompt)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.primaryBlue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(AppTheme.primaryBlue.opacity(0.11))
                            )
                    }
                    .disabled(isSending)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("输入你的疑问，例如：为什么这步要除以 -2？", text: $inputText, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)

            Button {
                let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                inputText = ""
                sendUserMessage(text)
            } label: {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Circle().fill(AppTheme.primaryBlue))
            }
            .disabled(isSending || inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func sendUserMessage(_ text: String) {
        let userMessage = AIChatMessage(role: .user, content: text)
        messages.append(userMessage)
        isSending = true

        let snapshot = messages
        Task {
            do {
                let reply = try await aiService.sendChat(history: snapshot, context: context)
                await MainActor.run {
                    messages.append(AIChatMessage(role: .assistant, content: reply))
                    isSending = false
                }
            } catch {
                await MainActor.run {
                    messages.append(
                        AIChatMessage(
                            role: .assistant,
                            content: error.localizedDescription,
                            isError: true
                        )
                    )
                    isSending = false
                }
            }
        }
    }
}

private struct ChatBubbleView: View {
    let message: AIChatMessage
    @State private var copied = false

    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 40)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(message.content)
                    .font(.subheadline)
                    .foregroundColor(textColor)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)

                if message.role == .assistant && !message.isError {
                    HStack {
                        Spacer()
                        Button {
                            UIPasteboard.general.string = message.content
                            copied = true
                        } label: {
                            Label(copied ? "已复制" : "复制讲解", systemImage: copied ? "checkmark" : "doc.on.doc")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(bubbleBackground)
            )

            if message.role == .assistant {
                Spacer(minLength: 28)
            }
        }
    }

    private var bubbleBackground: Color {
        if message.isError {
            return AppTheme.rose.opacity(0.12)
        }
        return message.role == .user ? AppTheme.primaryBlue : AppTheme.cardBackground
    }

    private var textColor: Color {
        if message.isError {
            return AppTheme.rose
        }
        return message.role == .user ? .white : .primary
    }
}
