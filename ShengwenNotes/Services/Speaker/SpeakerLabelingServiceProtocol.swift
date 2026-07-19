import CoreData

/// 说话人标记服务协议。
protocol SpeakerLabelingServiceProtocol {
    /// 重命名某次录音中的说话人，同一次录音内所有相同标签同步更新。
    /// - Parameters:
    ///   - oldLabel: 原标签，如「说话人 1」。
    ///   - newName: 新名称，如「张三」。
    ///   - session: 目标录音会话。
    /// - Throws: Core Data 保存错误。
    func renameSpeaker(from oldLabel: String, to newName: String, in session: RecordingSession) throws

    /// 为某次录音生成下一个说话人标签。
    /// - Parameter session: 目标录音会话。
    /// - Returns: 新说话人标签，如「说话人 2」。
    func nextSpeakerLabel(in session: RecordingSession) -> String
}
