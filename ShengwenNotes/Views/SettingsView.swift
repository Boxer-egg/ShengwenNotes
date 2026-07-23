import SwiftUI

/// 设置页，用于配置 AI 服务、查看隐私说明与应用信息。
struct SettingsView: View {
    @State private var apiKey = ""
    @State private var baseURL = "https://api.openai.com/v1"
    @State private var model = "gpt-4o-mini"
    @State private var testResult: String?
    @State private var showingAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section("AI 配置") {
                    SecureField("API Key", text: $apiKey)
                        .textContentType(.password)
                        .onChange(of: apiKey) { newValue in
                            Keychain.save(newValue, key: "ai_api_key")
                        }

                    TextField("Base URL", text: $baseURL)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .onChange(of: baseURL) { newValue in
                            Keychain.save(newValue, key: "ai_base_url")
                        }

                    TextField("模型名称", text: $model)
                        .onChange(of: model) { newValue in
                            Keychain.save(newValue, key: "ai_model")
                        }

                    Button("测试连接") {
                        Task {
                            await testConnection()
                        }
                    }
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
        }
    }

    private func testConnection() async {
        guard !apiKey.isEmpty else {
            testResult = "请输入 API Key"
            showingAlert = true
            return
        }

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
