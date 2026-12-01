import Speech
import AVFoundation

/// 基于 iOS `Speech` 框架的端侧实时转写实现。
///
/// 通过单一 `AVAudioEngine` 捕获麦克风数据，同时喂给 `SFSpeechAudioBufferRecognitionRequest`
/// 与写入本地 `AVAudioFile`，从而避免与 `AVAudioRecorder` 争抢音频输入。
/// 识别任务到达系统时长上限后会自动重启，保证长录音持续转写。
final class TranscriptionService: NSObject, TranscriptionServiceProtocol {
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    /// 待写入的音频文件 URL，等 tap 拿到首个 buffer 后再用其格式创建文件。
    private var pendingAudioFileURL: URL?
    private var recordingStartTime: Date?
    private var isRecording = false
    /// 无任何识别结果时识别任务连续失败的次数，超过上限后放弃重启并抛出错误。
    private var consecutiveFailures = 0
    private static let maxConsecutiveFailures = 3

    private(set) var recordingURL: URL?

    var currentTime: TimeInterval {
        guard let start = recordingStartTime else { return 0 }
        return Date().timeIntervalSince(start)
    }

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    /// 请求麦克风录音权限。
    /// - Returns: 用户是否授权。
    private func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startTranscribing(locale: Locale = Locale(identifier: "zh-CN"),
                           audioFileURL: URL? = nil) async throws -> AsyncThrowingStream<TranscriptionResult, Error> {
        guard await requestAuthorization() else {
            throw AppError.speechRecognitionDenied
        }
        guard await requestMicrophonePermission() else {
            throw AppError.microphoneDenied
        }

        let recognizer = SFSpeechRecognizer(locale: locale)
        recognizer?.delegate = self
        guard let recognizer, recognizer.isAvailable else {
            throw AppError.transcriptionFailed("当前设备不支持该语言的语音识别")
        }
        speechRecognizer = recognizer

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            throw AppError.recordingFailed("音频会话配置失败：\(error.localizedDescription)")
        }

        // 音频文件延迟到 tap 回调拿到首个 buffer 后创建：
        // 引擎启动前 inputNode 的 outputFormat 无效（采样率为 0），直接用它创建文件会失败。
        if let url = audioFileURL {
            recordingURL = url
            pendingAudioFileURL = url
        }

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            guard let self else { return }
            self.recognitionRequest?.append(buffer)
            self.writeBufferToFile(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            inputNode.removeTap(onBus: 0)
            throw AppError.recordingFailed("音频引擎启动失败：\(error.localizedDescription)")
        }

        recordingStartTime = Date()
        isRecording = true
        consecutiveFailures = 0

        return AsyncThrowingStream { continuation in
            self.startRecognitionTask(continuation: continuation)
        }
    }

    /// 启动一次识别任务；任务到期或出错且仍在录音时自动重启，实现长时间持续转写。
    private func startRecognitionTask(continuation: AsyncThrowingStream<TranscriptionResult, Error>.Continuation) {
        guard let speechRecognizer else {
            continuation.finish(throwing: AppError.transcriptionFailed("识别器不可用"))
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // 仅在设备支持端侧识别时强制端侧，否则回退系统默认可用方案，避免直接失败。
        if speechRecognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        recognitionRequest = request

        recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }

            if let result {
                self.consecutiveFailures = 0
                let elapsed = self.recordingStartTime.map { Date().timeIntervalSince($0) } ?? 0
                continuation.yield(TranscriptionResult(
                    text: result.bestTranscription.formattedString,
                    speakerLabel: "说话人 1",
                    startTime: elapsed,
                    endTime: elapsed,
                    isFinal: result.isFinal
                ))
            }

            guard self.isRecording else {
                // 已主动停止录音，结束流。
                continuation.finish()
                return
            }

            if let error {
                // 有语音产出时的失败多为任务到期，直接重启；连续无任何结果则视为识别不可用。
                self.consecutiveFailures += 1
                if self.consecutiveFailures >= Self.maxConsecutiveFailures {
                    self.stopTranscribing()
                    continuation.finish(throwing: AppError.transcriptionFailed(error.localizedDescription))
                    return
                }
            }

            let taskFinished = error != nil || result?.isFinal == true
            if taskFinished {
                self.recognitionTask?.cancel()
                self.startRecognitionTask(continuation: continuation)
            }
        }
    }

    /// 用首个音频 buffer 的真实格式创建输出文件并写入后续数据。
    private func writeBufferToFile(_ buffer: AVAudioPCMBuffer) {
        if audioFile == nil, let url = pendingAudioFileURL {
            do {
                audioFile = try AVAudioFile(forWriting: url, settings: buffer.format.settings)
            } catch {
                // 写文件失败不影响转写，仅放弃录音文件。
                recordingURL = nil
            }
            pendingAudioFileURL = nil
        }
        if let audioFile {
            try? audioFile.write(from: buffer)
        }
    }

    func stopTranscribing() {
        isRecording = false
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        audioFile = nil
        pendingAudioFileURL = nil
        recordingStartTime = nil
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            // 忽略清理阶段的音频会话错误。
        }
    }
}

extension TranscriptionService: SFSpeechRecognizerDelegate {
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        // 可用性变化时的占位处理。
    }
}
