import SwiftUI

/// 设置页，用于配置 AI 服务、查看隐私说明与应用信息。
struct SettingsView: View {
    @State private var apiKey = ""
    @State private var baseURL = "https://api.openai.com/v1"
    @State private var model = "gpt-4o-mini"
    @State private var testResult: String?
    @State private var showingAlert = false
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            Form {
                Section("AI 配置") {
                    // 提交或离开页面时统一写入钥匙串，避免每次按键都执行一次删除+写入。
                    SecureField("API Key", text: $apiKey)
                        .textContentType(.password)
                        .onSubmit(saveConfig)

                    TextField("Base URL", text: $baseURL)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .onSubmit(saveConfig)

                    TextField("模型名称", text: $model)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .onSubmit(saveConfig)

                    Button {
                        Task {
                            await testConnection()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isTesting {
                                ProgressView()
                            }
                            Text(isTesting ? "测试中…" : "测试连接")
                        }
                    }
                    .disabled(isTesting)
                    .accessibilityLabel("测试 AI 连接")
                }

                Section("隐私说明") {
                    Text("AI 总结时，仅脱敏后的对话文本会加密发送到您指定的服务商。音频文件不会离开您的设备。API Key 存储在系统钥匙串中。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Section("关于") {
                    Text("声文笔记 v1.0")
                    Text("您的实时录音转写助手")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("设置")
            .alert("测试结果", isPresented: $showingAlert) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(testResult ?? "")
            }
            .onAppear {
                apiKey = Keychain.load(key: "ai_api_key") ?? ""
                baseURL = Keychain.load(key: "ai_base_url") ?? "https://api.openai.com/v1"
                model = Keychain.load(key: "ai_model") ?? "gpt-4o-mini"
            }
            .onDisappear(perform: saveConfig)
        }
    }

    /// 将当前配置写入系统钥匙串。
    private func saveConfig() {
        Keychain.save(apiKey, key: "ai_api_key")
        Keychain.save(baseURL, key: "ai_base_url")
        Keychain.save(model, key: "ai_model")
    }

    private func testConnection() async {
        guard !apiKey.isEmpty else {
            testResult = "请输入 API Key"
            showingAlert = true
            return
        }

        isTesting = true
        defer { isTesting = false }
        saveConfig()

        let service = AISummaryService(apiKey: apiKey, baseURL: baseURL, model: model)
        do {
            _ = try await service.summarize(transcript: "你好")
            testResult = "连接成功"
        } catch {
            testResult = (error as? AppError)?.userMessage ?? "连接失败：\(error.localizedDescription)"
        }
        showingAlert = true
    }
}

#Preview {
    SettingsView()
}
