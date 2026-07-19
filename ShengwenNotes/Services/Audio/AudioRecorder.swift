import AVFoundation

/// 基于 `AVAudioRecorder` 的录音实现。
final class AudioRecorder: NSObject, AudioRecorderProtocol {
    private var audioRecorder: AVAudioRecorder?
    private(set) var isRecording = false
    private(set) var recordingURL: URL?

    var currentTime: TimeInterval {
        audioRecorder?.currentTime ?? 0
    }

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    func startRecording() async throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)

        let permissionGranted = await requestPermission()
        guard permissionGranted else {
            throw AppError.microphoneDenied
        }

        let url = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("\(UUID().uuidString).m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        guard recorder.prepareToRecord() else {
            throw AppError.recordingFailed("无法准备录音")
        }
        guard recorder.record() else {
            throw AppError.recordingFailed("无法开始录音")
        }

        audioRecorder = recorder
        recordingURL = url
        isRecording = true
    }

    func stopRecording() async throws -> URL {
        guard let recorder = audioRecorder, isRecording else {
            throw AppError.recordingFailed("当前没有录音")
        }
        recorder.stop()
        isRecording = false
        try AVAudioSession.sharedInstance().setActive(false)
        return recorder.url
    }
}
