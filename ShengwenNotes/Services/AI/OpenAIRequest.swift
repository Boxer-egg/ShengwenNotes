import Foundation

/// OpenAI 兼容 API 聊天消息。
struct OpenAIChatMessage: Codable {
    let role: String
    let content: String
}

/// OpenAI 兼容 API 聊天请求。
struct OpenAIChatRequest: Codable {
    let model: String
    let messages: [OpenAIChatMessage]
    let temperature: Double
}

/// OpenAI 兼容 API 聊天响应。
struct OpenAIChatResponse: Codable {
    struct Choice: Codable {
        struct Message: Codable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}

/// AI 总结结果。
struct SummaryResult: Equatable {
    /// 关键词列表。
    let keywords: [String]
    /// 待办事项列表。
    let todos: [String]
}
