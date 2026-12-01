import Foundation

enum AppError: Error, Equatable {
    case microphoneDenied
    case speechRecognitionDenied
    case recordingFailed(String)
    case transcriptionFailed(String)
    case apiKeyMissing
    case apiKeyInvalid
    case networkError
    case aiResponseInvalid
    case remindersDenied
    case unknown(String)

    var userMessage: String {
        switch self {
        case .microphoneDenied:
            return "需要麦克风权限才能录音，请在系统设置中开启。"
        case .speechRecognitionDenied:
            return "需要语音识别权限才能转写，请在系统设置中开启。"
        case .recordingFailed(let message):
            return "录音失败：\(message)"
        case .transcriptionFailed(let message):
            return "转写失败：\(message)"
        case .apiKeyMissing:
            return "请先设置 AI API Key。"
        case .apiKeyInvalid:
            return "API Key 无效，请检查设置。"
        case .networkError:
            return "网络连接不稳定，请检查网络后重试。"
        case .aiResponseInvalid:
            return "AI 返回结果无法解析，请稍后重试。"
        case .remindersDenied:
            return "无法添加到提醒事项，请在设置中开启权限。"
        case .unknown(let message):
            return "发生错误：\(message)"
        }
    }
}
