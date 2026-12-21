import SwiftUI
import UIKit
import PhotosUI

struct AITutorSheetView: View {
    let context: AITutorContext

    @EnvironmentObject private var aiService: AITutorService
    @Environment(\.dismiss) private var dismiss

    @State private var messages: [AIChatMessage] = []
    @State private var inputText: String = ""
    @State private var draftImageFileName: String? = nil
    @State private var draftPreviewImage: UIImage? = nil

    @State private var isSending: Bool = false
    @State private var activeRequestTask: Task<Void, Never>? = nil
    @State private var streamingMessageId: UUID? = nil

    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showCameraPicker: Bool = false
    @State private var showCameraUnavailableAlert: Bool = false
    @State private var showClearConfirm: Bool = false
    @State private var showSettingsSheet: Bool = false
    @State private var showContextDetail: Bool = false
    @State private var previewFullImage: FullImageWrapper? = nil
    @State private var hasLoadedSession: Bool = false

    private let quickPrompts: [String] = [
        "🍼 当我是完全零基础，把这题第一步再拆细讲",
        "❓ 为什么这一步要这样变号或移项？",
        "🧮 用 Casio 计算器怎么按？考场怎么拿 M 分？",
        "📝 给我出一道超简单类似题带我做一遍"
    ]

    private var shouldPreventAccidentalDismiss: Bool {
        isSending
            || !messages.isEmpty
            || !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || draftImageFileName != nil
    }

    private var canSend: Bool {
        !isSending
            && (!inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draftImageFileName != nil)
    }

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
                                ChatBubbleView(
                                    message: msg,
                                    isStreaming: isSending && streamingMessageId == msg.id,
                                    onTapImage: { image in
                                        previewFullImage = FullImageWrapper(image: image)
                                    }
                                )
                                .id(msg.id)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    .onChange(of: messages.count) { _ in
                        scrollToBottom(proxy: proxy, animated: true)
                    }
                    .onChange(of: messages.last?.content.count ?? 0) { _ in
                        if isSending {
                            scrollToBottom(proxy: proxy, animated: false)
                        }
                    }
                }

                Divider()

                quickPromptStrip
                    .padding(.top, 8)

                if let preview = draftPreviewImage {
                    draftImageBar(preview: preview)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                }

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
                    Button("关闭") {
                        persistCurrentSession()
                        dismiss()
                    }
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    if !messages.isEmpty || draftImageFileName != nil {
                        Button {
                            showClearConfirm = true
                        } label: {
                            Image(systemName: "trash")
                        }
                        .disabled(isSending)
                    }
                    Button {
                        showSettingsSheet = true
                    } label: {
                        Label("API 设置", systemImage: "gearshape.fill")
                    }
                }
            }
            .interactiveDismissDisabled(shouldPreventAccidentalDismiss)
            .onAppear {
                restoreSessionIfNeeded()
            }
            .onDisappear {
                persistCurrentSession()
            }
            .onChange(of: inputText) { _ in
                if hasLoadedSession {
                    persistCurrentSession()
                }
            }
            .onChange(of: selectedPhotoItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        await MainActor.run {
                            attachDraftImage(image)
                        }
                    }
                    await MainActor.run {
                        selectedPhotoItem = nil
                    }
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                AISettingsView()
            }
            .sheet(isPresented: $showCameraPicker) {
                CameraPickerView { image in
                    attachDraftImage(image)
                }
            }
            .sheet(item: $previewFullImage) { wrapper in
                FullScreenImagePreview(image: wrapper.image)
            }
            .alert("无法打开相机", isPresented: $showCameraUnavailableAlert) {
                Button("好的", role: .cancel) {}
            } message: {
                Text("当前设备没有可用相机，请点击旁边的相册图标选择题目图片。")
            }
            .confirmationDialog("清空这段对话？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空对话记录", role: .destructive) {
                    clearCurrentSession()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("清空后将删除本题的聊天记录与已上传图片，此操作不可撤销。")
            }
        }
    }

    // MARK: - Subviews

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

            HStack(spacing: 6) {
                Text(context.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                if !messages.isEmpty {
                    Text("· 已自动保存")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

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
            Text("不知道怎么问？可以直接拍照/上传题目截图，或者点下面的「懒人追问按钮」！")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
            Text("对话与输入草稿会自动保存，不怕误触关闭丢失内容。如需拍照搜题，请在 API 设置里选择支持识图的模型（如 gpt-4o-mini / gemini-2.5-flash）。")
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
                        sendUserMessage(text: prompt, imageFileName: nil)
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

    private func draftImageBar(preview: UIImage) -> some View {
        HStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(AppTheme.primaryBlue.opacity(0.3), lineWidth: 1)
                    )

                Button {
                    removeDraftImage(deleteFile: true)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.white)
                        .background(Circle().fill(Color.black.opacity(0.6)))
                }
                .offset(x: 6, y: -6)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("已添加题目图片")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.primary)
                Text("可以直接点发送，或补充你想问哪一步")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    showCameraPicker = true
                } else {
                    showCameraUnavailableAlert = true
                }
            } label: {
                Image(systemName: "camera.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(AppTheme.primaryBlue)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(AppTheme.primaryBlue.opacity(0.11)))
            }
            .disabled(isSending)

            PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.primaryBlue)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(AppTheme.primaryBlue.opacity(0.11)))
            }
            .disabled(isSending)

            TextField("输入疑问，或发图让 AI 看题...", text: $inputText, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)

            if isSending {
                Button {
                    stopStreaming()
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(AppTheme.rose))
                }
            } else {
                Button {
                    let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
                    let attachedFile = draftImageFileName
                    guard !text.isEmpty || attachedFile != nil else { return }
                    inputText = ""
                    removeDraftImage(deleteFile: false)
                    sendUserMessage(text: text, imageFileName: attachedFile)
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(canSend ? AppTheme.primaryBlue : Color.gray.opacity(0.4)))
                }
                .disabled(!canSend)
            }
        }
    }

    // MARK: - Actions & Persistence

    private func restoreSessionIfNeeded() {
        guard !hasLoadedSession else { return }
        hasLoadedSession = true
        let saved = aiService.loadSession(for: context.storageKey)
        messages = saved.messages
        inputText = saved.draftText
        if let fileName = saved.draftImageFileName,
           let img = AITutorMediaStore.loadImage(fileName: fileName) {
            draftImageFileName = fileName
            draftPreviewImage = img
        }
    }

    private func persistCurrentSession() {
        let session = AITutorChatSession(
            messages: messages,
            draftText: inputText,
            draftImageFileName: draftImageFileName,
            updatedAt: Date()
        )
        aiService.saveSession(session, for: context.storageKey)
    }

    private func clearCurrentSession() {
        activeRequestTask?.cancel()
        activeRequestTask = nil
        isSending = false
        streamingMessageId = nil
        messages = []
        inputText = ""
        draftImageFileName = nil
        draftPreviewImage = nil
        aiService.clearSession(for: context.storageKey)
    }

    private func attachDraftImage(_ image: UIImage) {
        if let old = draftImageFileName {
            AITutorMediaStore.deleteImage(fileName: old)
        }
        guard let fileName = AITutorMediaStore.saveImage(image) else { return }
        draftImageFileName = fileName
        draftPreviewImage = AITutorMediaStore.loadImage(fileName: fileName) ?? image
        persistCurrentSession()
    }

    private func removeDraftImage(deleteFile: Bool) {
        if deleteFile, let old = draftImageFileName {
            AITutorMediaStore.deleteImage(fileName: old)
        }
        draftImageFileName = nil
        draftPreviewImage = nil
        if hasLoadedSession {
            persistCurrentSession()
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy, animated: Bool) {
        guard let lastId = messages.last?.id else { return }
        if animated {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(lastId, anchor: .bottom)
            }
        } else {
            proxy.scrollTo(lastId, anchor: .bottom)
        }
    }

    private func stopStreaming() {
        activeRequestTask?.cancel()
        activeRequestTask = nil
        isSending = false
        streamingMessageId = nil
        persistCurrentSession()
    }

    private func sendUserMessage(text: String, imageFileName: String?) {
        let displayText = text.isEmpty && imageFileName != nil
            ? "请帮我看看这道题目图片，用零基础慢动作一步步讲。"
            : text
        let userMessage = AIChatMessage(
            role: .user,
            content: displayText,
            imageFileName: imageFileName
        )
        messages.append(userMessage)
        persistCurrentSession()

        let historySnapshot = messages
        let assistantPlaceholder = AIChatMessage(role: .assistant, content: "")
        let placeholderId = assistantPlaceholder.id
        messages.append(assistantPlaceholder)
        streamingMessageId = placeholderId
        isSending = true

        let useStreaming = aiService.configuration.enableStreaming
        activeRequestTask = Task {
            do {
                if useStreaming {
                    let finalReply = try await aiService.sendChatStream(
                        history: historySnapshot,
                        context: context,
                        onChunk: { chunk in
                            if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                                messages[idx].content.append(chunk)
                            }
                        }
                    )
                    await MainActor.run {
                        if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                            messages[idx].content = finalReply
                        }
                        finishRequest()
                    }
                } else {
                    let reply = try await aiService.sendChat(history: historySnapshot, context: context)
                    await MainActor.run {
                        if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                            messages[idx].content = reply
                        }
                        finishRequest()
                    }
                }
            } catch is CancellationError {
                await MainActor.run {
                    if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                        if messages[idx].content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            messages.remove(at: idx)
                        } else {
                            messages[idx].content += "\n（已停止生成）"
                        }
                    }
                    finishRequest()
                }
            } catch {
                await MainActor.run {
                    if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                        messages[idx] = AIChatMessage(
                            id: placeholderId,
                            role: .assistant,
                            content: error.localizedDescription,
                            isError: true
                        )
                    } else {
                        messages.append(
                            AIChatMessage(
                                role: .assistant,
                                content: error.localizedDescription,
                                isError: true
                            )
                        )
                    }
                    finishRequest()
                }
            }
        }
    }

    private func finishRequest() {
        isSending = false
        streamingMessageId = nil
        activeRequestTask = nil
        persistCurrentSession()
    }
}

private struct ChatBubbleView: View {
    let message: AIChatMessage
    let isStreaming: Bool
    let onTapImage: (UIImage) -> Void

    @State private var copied = false

    var body: some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 40)
            }

            VStack(alignment: .leading, spacing: 8) {
                if let fileName = message.imageFileName,
                   let image = AITutorMediaStore.loadImage(fileName: fileName) {
                    Button {
                        onTapImage(image)
                    } label: {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: 220, maxHeight: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if message.role == .assistant && !message.isError {
                    AIMessageContentView(
                        rawContent: message.content,
                        textColor: textColor,
                        isStreaming: isStreaming
                    )
                } else {
                    Text(message.content)
                        .font(.subheadline)
                        .foregroundColor(textColor)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if message.role == .assistant && !message.isError && !isStreaming && !message.content.isEmpty {
                    HStack {
                        Spacer()
                        Button {
                            let clean = AIMathTextFormatter.format(message.content)
                                .replacingOccurrences(of: "[[", with: "(")
                                .replacingOccurrences(of: "|", with: " / ")
                                .replacingOccurrences(of: "]]", with: ")")
                            UIPasteboard.general.string = clean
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
                Spacer(minLength: 24)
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

private struct FullImageWrapper: Identifiable {
    let id = UUID()
    let image: UIImage
}

private struct FullScreenImagePreview: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding()
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(.white)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(Color.black.opacity(0.8), for: .navigationBar)
        }
    }
}
