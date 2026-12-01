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
    private(set) var isTranscriptionActive = false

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
        // 麦克风是录音的硬前提；语音识别不可用时降级为「仅录音」，不阻塞录音流程。
        guard await requestMicrophonePermission() else {
            throw AppError.microphoneDenied
        }

        let speechAuthorized = await requestAuthorization()
        let recognizer = SFSpeechRecognizer(locale: locale)
        recognizer?.delegate = self
        isTranscriptionActive = speechAuthorized && (recognizer?.isAvailable ?? false)
        speechRecognizer = isTranscriptionActive ? recognizer : nil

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
            guard self.isTranscriptionActive else {
                // 仅录音模式：流立即结束，录音继续写入文件。
                continuation.finish()
                return
            }
            self.startRecognitionTask(continuation: continuation)
        }
    }

    func transcribeAudioFile(at url: URL, locale: Locale = Locale(identifier: "zh-CN")) async throws -> AsyncThrowingStream<TranscriptionResult, Error> {
        guard await requestAuthorization() else {
            throw AppError.speechRecognitionDenied
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AppError.recordingFailed("音频文件不存在或已被删除")
        }
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable else {
            throw AppError.transcriptionFailed("当前设备不支持该语言的语音识别")
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }

        return AsyncThrowingStream { continuation in
            recognizer.recognitionTask(with: request) { result, error in
                if let result {
                    if result.isFinal {
                        // 最终结果按语句停顿切分为多条，保证对话稿可读、可定位。
                        for chunk in Self.chunkTranscription(result.bestTranscription) {
                            continuation.yield(chunk)
                        }
                        continuation.finish()
                    } else {
                        let words = result.bestTranscription.segments
                        let elapsed = words.last.map { $0.timestamp + $0.duration } ?? 0
                        continuation.yield(TranscriptionResult(
                            text: result.bestTranscription.formattedString,
                            speakerLabel: "说话人 1",
                            startTime: elapsed,
                            endTime: elapsed,
                            isFinal: false
                        ))
                    }
                }
                if let error {
                    continuation.finish(throwing: AppError.transcriptionFailed(error.localizedDescription))
                }
            }
        }
    }

    /// 将整段识别结果按停顿（>1.2s）或长度（>20s）切分为语句级片段。
    static func chunkTranscription(_ transcription: SFTranscription,
                                   maxGap: TimeInterval = 1.2,
                                   maxDuration: TimeInterval = 20) -> [TranscriptionResult] {
        let words = transcription.segments
        guard !words.isEmpty else { return [] }
        var chunks: [TranscriptionResult] = []
        var currentWords: [SFTranscriptionSegment] = []

        func flush() {
            guard let first = currentWords.first, let last = currentWords.last else { return }
            // 中文按字拼接，纯 ASCII（英文）词之间需要空格。
            let isASCIIOnly = currentWords.allSatisfy { segment in
                segment.substring.allSatisfy { $0.isASCII }
            }
            let text = currentWords.map { $0.substring }.joined(separator: isASCIIOnly ? " " : "")
                .trimmingCharacters(in: .whitespaces)
            if !text.isEmpty {
                chunks.append(TranscriptionResult(
                    text: text,
                    speakerLabel: "说话人 1",
                    startTime: first.timestamp,
                    endTime: last.timestamp + last.duration,
                    isFinal: true
                ))
            }
            currentWords = []
        }

        for word in words {
            if let previous = currentWords.last,
               word.timestamp - (previous.timestamp + previous.duration) > maxGap
                || word.timestamp + word.duration - (currentWords.first?.timestamp ?? 0) > maxDuration {
                flush()
            }
            currentWords.append(word)
        }
        flush()
        return chunks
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
        isTranscriptionActive = false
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
