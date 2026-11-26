import Speech
import AVFoundation

/// 基于 iOS `Speech` 框架的端侧实时转写实现。
///
/// 通过单一 `AVAudioEngine` 捕获麦克风数据，可同时 feeding `SFSpeechAudioBufferRecognitionRequest`
/// 与写入本地 `AVAudioFile`，从而避免与 `AVAudioRecorder` 争抢音频输入。
final class TranscriptionService: NSObject, TranscriptionServiceProtocol {
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    private var recordingStartTime: Date?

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

    func startTranscribing(locale: Locale = Locale(identifier: "zh-CN"), audioFileURL: URL? = nil) -> AsyncStream<TranscriptionResult> {
        AsyncStream { continuation in
            Task {
                let authorized = await self.requestAuthorization()
                guard authorized else {
                    continuation.finish()
                    return
                }

                do {
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                    try session.setActive(true)
                } catch {
                    continuation.finish()
                    return
                }

                self.speechRecognizer = SFSpeechRecognizer(locale: locale)
                self.speechRecognizer?.delegate = self

                let request = SFSpeechAudioBufferRecognitionRequest()
                request.shouldReportPartialResults = true
                if #available(iOS 13.0, *) {
                    request.requiresOnDeviceRecognition = true
                }
                self.recognitionRequest = request

                if let url = audioFileURL {
                    self.recordingURL = url
                    do {
                        self.audioFile = try AVAudioFile(forWriting: url, settings: self.audioEngine.inputNode.outputFormat(forBus: 0).settings)
                    } catch {
                        // 写入文件失败不影响转写，仅记录放弃录音。
                        self.recordingURL = nil
                    }
                }

                let inputNode = self.audioEngine.inputNode
                let recordingFormat = inputNode.outputFormat(forBus: 0)
                inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                    request.append(buffer)

                    if let audioFile = self?.audioFile {
                        try? audioFile.write(from: buffer)
                    }
                }

                self.audioEngine.prepare()
                do {
                    try self.audioEngine.start()
                } catch {
                    continuation.finish()
                    return
                }

                let start = Date()
                self.recordingStartTime = start
                self.recognitionTask = self.speechRecognizer?.recognitionTask(with: request) { result, error in
                    if let result = result {
                        // 存相对录音起点的偏移量（秒），UI 才能正确格式化为 mm:ss。
                        let elapsed = Date().timeIntervalSince(start)
                        let segment = TranscriptionResult(
                            text: result.bestTranscription.formattedString,
                            speakerLabel: "说话人 1",
                            startTime: elapsed,
                            endTime: elapsed,
                            isFinal: result.isFinal
                        )
                        continuation.yield(segment)
                    }
                    if error != nil || result?.isFinal == true {
                        continuation.finish()
                    }
                }
            }
        }
    }

    func stopTranscribing() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        audioFile = nil
        recordingStartTime = nil
        do {
            try AVAudioSession.sharedInstance().setActive(false)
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
