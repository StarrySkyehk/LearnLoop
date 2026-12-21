import SwiftUI

struct AISettingsView: View {
    @EnvironmentObject private var aiService: AITutorService
    @Environment(\.dismiss) private var dismiss

    @State private var preset: AIProviderPreset = .deepSeek
    @State private var baseURL: String = ""
    @State private var apiKey: String = ""
    @State private var modelName: String = ""
    @State private var extraInstruction: String = ""
    @State private var enableStreaming: Bool = true
    @State private var showAPIKey: Bool = false

    @State private var isTesting: Bool = false
    @State private var testStatusMessage: String? = nil
    @State private var testSucceeded: Bool = false
    @State private var savedToast: Bool = false

    var body: some View {
        Form {
            Section {
                Picker("服务商预设", selection: $preset) {
                    ForEach(AIProviderPreset.allCases) { item in
                        Text(item.displayName).tag(item)
                    }
                }
                .onChange(of: preset) { newPreset in
                    if newPreset != .custom {
                        baseURL = newPreset.defaultBaseURL
                        modelName = newPreset.defaultModel
                    }
                }

                Text(preset.setupHint)
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("第 1 步：选择你要接入的 AI 服务")
            }

            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Base URL（接口地址）")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                    TextField("https://api.deepseek.com/v1", text: $baseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.URL)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("API Key（安全保存在手机钥匙串 Keychain）")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(showAPIKey ? "隐藏" : "显示") {
                            showAPIKey.toggle()
                        }
                        .font(.caption)
                    }
                    if showAPIKey {
                        TextField("sk-...", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                    } else {
                        SecureField("sk-...", text: $apiKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("模型名称 (Model)")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                    TextField("例如 deepseek-chat / gpt-4o-mini", text: $modelName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(preset.suggestedModels, id: \.self) { suggested in
                                Button(suggested) {
                                    modelName = suggested
                                }
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(AppTheme.primaryBlue.opacity(0.12)))
                                .foregroundColor(AppTheme.primaryBlue)
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            } header: {
                Text("第 2 步：填写 Key 与模型")
            } footer: {
                Text("你的 API Key 只会保存在你自己的 iPhone 本地钥匙串中，直接请求你设置的接口地址。若需使用「拍照/上传题目图片」，请选择支持识图 (Vision) 的模型（如 gpt-4o-mini / gpt-4o / gemini-2.5-flash）。")
            }

            Section("第 3 步：显示与补习偏好（可选）") {
                Toggle(isOn: $enableStreaming) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("打字机流式输出")
                        Text("边生成边显示文字，阅读等待感更低（推荐开启）")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                TextField("例如：请多用粤语习惯词汇 / 我经常搞错负号", text: $extraInstruction, axis: .vertical)
                    .lineLimit(2...4)
            }

            Section {
                Button {
                    saveCurrentSettings()
                } label: {
                    HStack {
                        Spacer()
                        Label(savedToast ? "已保存配置" : "保存配置", systemImage: savedToast ? "checkmark.circle.fill" : "square.and.arrow.down")
                            .font(.headline)
                        Spacer()
                    }
                }
                .tint(AppTheme.primaryBlue)

                Button {
                    runConnectionTest()
                } label: {
                    HStack {
                        Spacer()
                        if isTesting {
                            ProgressView()
                                .padding(.trailing, 6)
                            Text("正在连接 AI 接口...")
                        } else {
                            Label("保存并测试连接", systemImage: "bolt.horizontal.circle.fill")
                        }
                        Spacer()
                    }
                }
                .disabled(isTesting)

                if let status = testStatusMessage {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: testSucceeded ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundColor(testSucceeded ? AppTheme.emerald : AppTheme.rose)
                        Text(status)
                            .font(.footnote)
                            .foregroundColor(testSucceeded ? AppTheme.emerald : AppTheme.rose)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if !aiService.apiKey.isEmpty {
                Section {
                    Button("清除本地保存的 API Key", role: .destructive) {
                        apiKey = ""
                        aiService.clearAPIKey()
                        testStatusMessage = "已从手机钥匙串删除 API Key。"
                        testSucceeded = false
                    }
                }
            }
        }
        .navigationTitle("AI API 设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("完成") {
                    saveCurrentSettings()
                    dismiss()
                }
            }
        }
        .onAppear {
            let cfg = aiService.configuration
            preset = cfg.providerPreset
            baseURL = cfg.baseURL
            modelName = cfg.modelName
            extraInstruction = cfg.extraInstruction
            enableStreaming = cfg.enableStreaming
            apiKey = aiService.apiKey
        }
    }

    private func saveCurrentSettings() {
        let updated = AIConfiguration(
            providerPreset: preset,
            baseURL: baseURL.trimmingCharacters(in: .whitespacesAndNewlines),
            modelName: modelName.trimmingCharacters(in: .whitespacesAndNewlines),
            temperature: 0.3,
            extraInstruction: extraInstruction.trimmingCharacters(in: .whitespacesAndNewlines),
            enableStreaming: enableStreaming
        )
        aiService.saveConfiguration(config: updated, newAPIKey: apiKey)
        withAnimation {
            savedToast = true
        }
    }

    private func runConnectionTest() {
        saveCurrentSettings()
        isTesting = true
        testStatusMessage = nil

        Task {
            do {
                let reply = try await aiService.testConnection()
                await MainActor.run {
                    testSucceeded = true
                    testStatusMessage = "测试成功！AI 回复：\(reply)"
                    isTesting = false
                }
            } catch {
                await MainActor.run {
                    testSucceeded = false
                    testStatusMessage = error.localizedDescription
                    isTesting = false
                }
            }
        }
    }
}
