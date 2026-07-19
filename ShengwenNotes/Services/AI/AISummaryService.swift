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

        guard let url = URL(string: "\(baseURL)/chat/completions") else {
            throw AppError.networkError
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let (data, response) = try await urlSession.data(for: urlRequest)

        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw AppError.apiKeyInvalid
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
