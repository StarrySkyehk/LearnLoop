import SwiftUI

struct ToolboxView: View {
    @EnvironmentObject private var progressStore: UserProgressStore
    @EnvironmentObject private var aiService: AITutorService

    @State private var showResetConfirm: Bool = false
    @State private var showGeneralAITutor: Bool = false

    var body: some View {
        NavigationStack {
            List {
                Section("AI 智能补习（接入你自己的 API）") {
                    Button {
                        showGeneralAITutor = true
                    } label: {
                        toolRow(
                            title: "AI 数学家教（拍照识图 · 自由追问）",
                            subtitle: "支持拍照/上传题目截图、打字机流式讲解、自动转换公式，对话自动保存",
                            icon: "sparkles",
                            color: AppTheme.indigo
                        )
                    }

                    NavigationLink {
                        AISettingsView()
                    } label: {
                        toolRow(
                            title: "AI API 接口设置",
                            subtitle: aiService.isConfigured
                                ? "已配置：\(aiService.configuration.providerPreset.shortName) (\(aiService.configuration.modelName))"
                                : "未配置 Key：支持 DeepSeek / OpenAI / Gemini / 自定义中转",
                            icon: "key.fill",
                            color: aiService.isConfigured ? AppTheme.emerald : AppTheme.amber
                        )
                    }
                }

                Section("万能工具与急救资料") {
                    NavigationLink {
                        StepSolverView()
                    } label: {
                        toolRow(
                            title: "万能分步算题助手",
                            subtitle: "自己输数字！自动生成一元一次、二次、联立方程、盈亏折扣慢动作全步骤",
                            icon: "wand.and.stars",
                            color: AppTheme.primaryBlue
                        )
                    }

                    NavigationLink {
                        FormulaWallView()
                    } label: {
                        toolRow(
                            title: "DSE 必背公式卡片墙",
                            subtitle: "每条公式都附带「人话翻译 + 记忆口诀」，支持收藏经常忘的公式",
                            icon: "rectangle.stack.fill",
                            color: AppTheme.purple
                        )
                    }

                    NavigationLink {
                        CalculatorGuideView()
                    } label: {
                        toolRow(
                            title: "Casio 计算器保姆按键图解",
                            subtitle: "fx-50FH II / 3650P II 验算、EQN 方程、SD 统计、负号括号防错",
                            icon: "number.square.fill",
                            color: AppTheme.teal
                        )
                    }

                    NavigationLink {
                        ExamStrategyView()
                    } label: {
                        toolRow(
                            title: "DSE 稳 2 冲 3 考场抢分攻略",
                            subtitle: "分数线真相、哪些题必拿、如何靠写一行公式白拿 M 分",
                            icon: "flag.checkered",
                            color: AppTheme.orange
                        )
                    }
                }

                Section("学习设置") {
                    Toggle(isOn: $progressStore.largeTextMode) {
                        Label("大字护眼模式", systemImage: "textformat.size.larger")
                    }

                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label("清空全部学习与刷题记录", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("救命手册")
            .sheet(isPresented: $showGeneralAITutor) {
                AITutorSheetView(context: .general)
            }
            .alert("确定要清空全部进度吗？", isPresented: $showResetConfirm) {
                Button("取消", role: .cancel) {}
                Button("确定清空", role: .destructive) {
                    progressStore.resetAllProgress()
                }
            } message: {
                Text("已看过的课程、练习记录和错题本都会被清空（AI API 设置不会被删除）。")
            }
        }
    }

    private func toolRow(title: String, subtitle: String, icon: String, color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(color))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
}
