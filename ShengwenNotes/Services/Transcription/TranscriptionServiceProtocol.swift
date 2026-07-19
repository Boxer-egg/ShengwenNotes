import Foundation

/// 单次转写结果。
struct TranscriptionResult: Equatable {
    /// 识别出的文本。
    let text: String
    /// 说话人标签，MVP 中默认固定为「说话人 1」。
    let speakerLabel: String
    /// 在录音中的开始时间（秒）。
    let startTime: TimeInterval
    /// 在录音中的结束时间（秒）。
    let endTime: TimeInterval
}

/// 转写服务协议。
protocol TranscriptionServiceProtocol: AnyObject {
    /// 请求语音识别权限。
    /// - Returns: 用户是否授权。
    func requestAuthorization() async -> Bool

    /// 开始实时转写。
    /// - Parameter locale: 识别语言，默认中文普通话。
    /// - Returns: 转写结果异步流。
    func startTranscribing(locale: Locale) -> AsyncStream<TranscriptionResult>

    /// 停止转写。
    func stopTranscribing()
}
