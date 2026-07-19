import Foundation
import AVFoundation

/// 录音器协议，定义录音的基本操作和状态。
protocol AudioRecorderProtocol: AnyObject {
    /// 是否正在录音。
    var isRecording: Bool { get }
    /// 当前录音时长（秒）。
    var currentTime: TimeInterval { get }
    /// 当前录音文件 URL。
    var recordingURL: URL? { get }

    /// 请求麦克风权限。
    /// - Returns: 用户是否授权。
    func requestPermission() async -> Bool

    /// 开始录音。
    /// - Throws: 麦克风未授权或录音失败时抛出 `AppError`。
    func startRecording() async throws

    /// 停止录音并返回录音文件 URL。
    /// - Returns: 录音文件 URL。
    /// - Throws: 当前未录音时抛出 `AppError`。
    func stopRecording() async throws -> URL
}
