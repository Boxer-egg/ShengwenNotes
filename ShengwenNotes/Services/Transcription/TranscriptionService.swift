import Speech
import AVFoundation

/// 基于 iOS `Speech` 框架的端侧实时转写实现。
final class TranscriptionService: NSObject, TranscriptionServiceProtocol {
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    func startTranscribing(locale: Locale = Locale(identifier: "zh-CN")) -> AsyncStream<TranscriptionResult> {
        AsyncStream { continuation in
            Task {
                let authorized = await self.requestAuthorization()
                guard authorized else {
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

                let inputNode = self.audioEngine.inputNode
                let recordingFormat = inputNode.outputFormat(forBus: 0)
                inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
                    request.append(buffer)
                }

                self.audioEngine.prepare()
                try? self.audioEngine.start()

                let startTime = Date().timeIntervalSince1970
                self.recognitionTask = self.speechRecognizer?.recognitionTask(with: request) { result, error in
                    if let result = result {
                        let segment = TranscriptionResult(
                            text: result.bestTranscription.formattedString,
                            speakerLabel: "说话人 1",
                            startTime: startTime,
                            endTime: Date().timeIntervalSince1970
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
    }
}

extension TranscriptionService: SFSpeechRecognizerDelegate {
    func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {
        // 可用性变化时的占位处理。
    }
}
