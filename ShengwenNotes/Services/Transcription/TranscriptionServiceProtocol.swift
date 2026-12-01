import Foundation

/// 单次转写结果。
struct TranscriptionResult: Equatable {
    /// 识别出的文本。
    let text: String
    /// 说话人标签，MVP 中默认固定为「说话人 1」。
    let speakerLabel: String
    /// 在录音中的开始时间（秒，相对录音起点）。
    let startTime: TimeInterval
    /// 在录音中的结束时间（秒，相对录音起点）。
    let endTime: TimeInterval
    /// 是否为最终结果。中间结果仅用于界面实时刷新，不应持久化。
    let isFinal: Bool

    init(text: String, speakerLabel: String, startTime: TimeInterval, endTime: TimeInterval, isFinal: Bool = true) {
        self.text = text
        self.speakerLabel = speakerLabel
        self.startTime = startTime
        self.endTime = endTime
        self.isFinal = isFinal
    }
}

/// 转写服务协议。
protocol TranscriptionServiceProtocol: AnyObject {
    /// 当前录音文件 URL，仅当转写过程中写入音频文件时非空。
    var recordingURL: URL? { get }

    /// 当前录音时长（秒）。
    var currentTime: TimeInterval { get }

    /// 实时转写是否可用。为 `false` 时表示本次仅录音（如语音识别未授权），
    /// 音频仍会正常写入文件，可事后补转写。
    var isTranscriptionActive: Bool { get }

    /// 请求语音识别权限。
    /// - Returns: 用户是否授权。
    func requestAuthorization() async -> Bool

    /// 开始实时转写，可同时将原始音频写入本地文件。
    /// - Parameters:
    ///   - locale: 识别语言，默认中文普通话。
    ///   - audioFileURL: 可选的音频输出文件 URL；传入后会在转写同时写入录音。
    /// - Returns: 转写结果异步流，运行期错误通过抛出传递。
    /// - Throws: 权限被拒、音频会话或引擎启动失败时抛出 `AppError`。
    func startTranscribing(locale: Locale, audioFileURL: URL?) async throws -> AsyncThrowingStream<TranscriptionResult, Error>

    /// 停止转写。
    func stopTranscribing()

    /// 转写已有的音频文件（导入的录音或补转写）。
    /// - Parameters:
    ///   - url: 音频文件 URL。
    ///   - locale: 识别语言，默认中文普通话。
    /// - Returns: 转写结果异步流；最终结果按语句切分为多条 `isFinal` 结果。
    /// - Throws: 权限被拒或文件不可读时抛出 `AppError`。
    func transcribeAudioFile(at url: URL, locale: Locale) async throws -> AsyncThrowingStream<TranscriptionResult, Error>
}
