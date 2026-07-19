import Foundation

/// AI 总结服务协议。
protocol AISummaryServiceProtocol {
    /// 对对话文本进行总结。
    /// - Parameters:
    ///   - transcript: 完整对话文本。
    ///   - customPrompt: 自定义提示词，为空时使用默认提示词。
    /// - Returns: 关键词和待办事项总结结果。
    /// - Throws: 缺少 API Key、网络错误、AI 返回异常等情况。
    func summarize(transcript: String, customPrompt: String?) async throws -> SummaryResult
}
