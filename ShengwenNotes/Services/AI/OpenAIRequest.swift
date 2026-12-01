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

/// AI 提取的关键词，可关联到对话稿行号。
struct SummaryKeyword: Equatable, Hashable {
    /// 关键词文本。
    let text: String
    /// 关联的对话稿行号（1 起）。
    let refs: [Int]
}

/// 结构化的待办事项。
struct ActionItem: Equatable, Hashable {
    /// 待办内容。
    let task: String
    /// 负责人，未识别时为 `nil`。
    let assignee: String?
    /// 截止时间描述（如「周五」），未识别时为 `nil`。
    let due: String?
    /// 关联的对话稿行号（1 起）。
    let refs: [Int]
}

/// AI 总结结果。
struct SummaryResult: Equatable {
    /// 关键词列表。
    let keywords: [SummaryKeyword]
    /// 待办事项列表。
    let todos: [ActionItem]
}
