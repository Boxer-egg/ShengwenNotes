import Foundation

/// 基于 OpenAI 兼容 API 的 AI 总结服务实现。
final class AISummaryService: AISummaryServiceProtocol {
    private let apiKey: String
    private let baseURL: String
    private let model: String
    private let urlSession: URLSession

    /// 初始化服务。
    /// - Parameters:
    ///   - apiKey: API Key。
    ///   - baseURL: API Base URL。
    ///   - model: 模型名称。
    ///   - urlSession: 用于请求的 URLSession，默认 `URLSession.shared`。
    init(apiKey: String, baseURL: String, model: String, urlSession: URLSession = .shared) {
        self.apiKey = apiKey
        self.baseURL = baseURL
        self.model = model
        self.urlSession = urlSession
    }

    func summarize(transcript: String, customPrompt: String? = nil) async throws -> SummaryResult {
        guard !apiKey.isEmpty else {
            throw AppError.apiKeyMissing
        }

        let prompt = customPrompt ?? defaultPrompt(transcript: transcript)
        let request = OpenAIChatRequest(
            model: model,
            messages: [
                OpenAIChatMessage(role: "system", content: "你是一个会议纪要助手。请从对话中提取关键词和待办事项，使用 JSON 格式返回：{\"keywords\": [\"...\"], \"todos\": [\"...\"]}。只返回 JSON，不要其他内容。"),
                OpenAIChatMessage(role: "user", content: prompt)
            ],
            temperature: 0.3
        )

        // 去掉末尾斜杠，避免拼出双斜杠路径。
        var trimmedBaseURL = baseURL
        while trimmedBaseURL.hasSuffix("/") {
            trimmedBaseURL.removeLast()
        }
        guard let url = URL(string: "\(trimmedBaseURL)/chat/completions") else {
            throw AppError.networkError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await urlSession.data(for: urlRequest)
        } catch {
            // 网络层失败（断网、超时等）统一映射为网络错误，避免向用户展示英文系统错误。
            throw AppError.networkError
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AppError.networkError
        }
        // 按状态码给出准确提示，避免所有失败都误报为「API Key 无效」。
        switch httpResponse.statusCode {
        case 200...299:
            break
        case 401, 403:
            throw AppError.apiKeyInvalid
        case 404:
            throw AppError.unknown("接口地址不存在，请检查 Base URL 配置")
        case 429:
            throw AppError.unknown("请求过于频繁或额度不足，请稍后重试")
        case 500...599:
            throw AppError.unknown("AI 服务暂时不可用，请稍后重试")
        default:
            throw AppError.unknown("请求失败（HTTP \(httpResponse.statusCode)）")
        }

        let chatResponse = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        guard let content = chatResponse.choices.first?.message.content else {
            throw AppError.aiResponseInvalid
        }

        return try parseSummary(content)
    }

    private func defaultPrompt(transcript: String) -> String {
        "请从以下对话中提取关键词和待办事项：\n\n\(transcript)"
    }

    private func parseSummary(_ content: String) throws -> SummaryResult {
        var trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("```json") {
            trimmed = String(trimmed.dropFirst(7))
        }
        if trimmed.hasPrefix("```") {
            trimmed = String(trimmed.dropFirst(3))
        }
        if trimmed.hasSuffix("```") {
            trimmed = String(trimmed.dropLast(3))
        }
        trimmed = trimmed.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = trimmed.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: [String]] else {
            throw AppError.aiResponseInvalid
        }

        return SummaryResult(
            keywords: json["keywords"] ?? [],
            todos: json["todos"] ?? []
        )
    }
}
