import Foundation
import Combine

/// 实时转写页展示用片段模型。
struct TranscriptionSegmentViewModel: Identifiable, Equatable {
    let id: UUID
    let speaker: String
    let text: String
    let timeString: String
}

/// 实时转写页视图模型，负责协调录音、转写、说话人标记与持久化。
@MainActor
final class LiveTranscriptionViewModel: ObservableObject {
    @Published var segments: [TranscriptionSegmentViewModel] = []
    /// 当前句子的中间识别结果，仅用于界面实时刷新，不入库。
    @Published var partialSegment: TranscriptionSegmentViewModel?
    @Published var isRecording = false
    @Published var durationText = "00:00"
    @Published var errorMessage: String?

    private let transcriptionService: TranscriptionServiceProtocol
    private let speakerService: SpeakerLabelingServiceProtocol
    private let repository: RecordingSessionRepositoryProtocol
    private var recordingSession: RecordingSession?
    private var timer: Timer?
    /// 最近一条中间识别结果，停止录音时用于兜底落库。
    private var lastPartialResult: TranscriptionResult?

    /// 初始化视图模型。
    /// - Parameters:
    ///   - transcriptionService: 转写服务，同时负责音频采集。
    ///   - speakerService: 说话人标记服务。
    ///   - repository: 录音会话仓库。
    init(transcriptionService: TranscriptionServiceProtocol,
         speakerService: SpeakerLabelingServiceProtocol,
         repository: RecordingSessionRepositoryProtocol) {
        self.transcriptionService = transcriptionService
        self.speakerService = speakerService
        self.repository = repository
    }

    /// 开始录音并启动实时转写。
    func startRecording() async {
        do {
            let audioURL = FileManager.default
                .urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("\(UUID().uuidString).m4a")

            let session = try repository.createSession(
                title: "录音 \(formattedDate())",
                audioFileURL: audioURL.path,
                duration: 0
            )
            recordingSession = session

            let stream = try await transcriptionService.startTranscribing(
                locale: Locale(identifier: "zh-CN"),
                audioFileURL: audioURL
            )
            isRecording = true
            startTimer()

            if !transcriptionService.isTranscriptionActive {
                // 录音与转写解耦：识别不可用时仍保存录音，可事后在详情页补转写。
                errorMessage = AppError.transcriptionFailed("语音识别不可用，本次将仅保存录音，可稍后在详情页补转写").userMessage
            }

            Task { @MainActor [weak self] in
                do {
                    for try await result in stream {
                        self?.addSegment(result)
                    }
                } catch {
                    // 运行期转写失败：提示用户并停止录音，避免“计时在走但没有文字”的假录音状态。
                    guard let self else { return }
                    self.errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
                    await self.stopRecording()
                }
            }
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
            cleanupSessionIfEmpty()
        }
    }

    /// 停止录音并保存会话最终信息。
    func stopRecording() async {
        // 先取时长：stopTranscribing 会重置内部计时起点。
        let finalDuration = transcriptionService.currentTime
        transcriptionService.stopTranscribing()
        stopTimer()
        isRecording = false

        // 停止时最后一句可能只有中间结果，需落库避免丢失。
        if let partial = lastPartialResult, !partial.text.isEmpty {
            persistSegment(partial)
            partialSegment = nil
            lastPartialResult = nil
        }

        if let session = recordingSession {
            session.duration = finalDuration
            if cleanupSessionIfEmpty() {
                return
            }
            do {
                try repository.saveContext()
            } catch {
                errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
            }
        }
    }

    /// 清理无效会话：仅当无转写片段且没有可用音频（误触）时删除记录与文件。
    /// 有音频文件的「仅录音」会话保留，可事后补转写。
    /// - Returns: 是否已删除会话。
    @discardableResult
    private func cleanupSessionIfEmpty() -> Bool {
        guard let session = recordingSession,
              session.segments?.count ?? 0 == 0 else { return false }
        let path = session.audioFileURL ?? ""
        let hasAudioFile = !path.isEmpty && FileManager.default.fileExists(atPath: path)
        guard !hasAudioFile || session.duration < 2 else { return false }
        if hasAudioFile {
            try? FileManager.default.removeItem(atPath: path)
        }
        try? repository.deleteSession(session)
        recordingSession = nil
        return true
    }

    /// 将指定说话人标签重命名为新名称。
    /// - Parameters:
    ///   - oldName: 原标签，如「说话人 1」。
    ///   - newName: 新名称，如「张三」。空白或未变化时忽略。
    func renameSpeaker(_ oldName: String, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != oldName, let session = recordingSession else { return }
        do {
            try speakerService.renameSpeaker(from: oldName, to: trimmed, in: session)
            updateSegmentsFromSession()
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    private func addSegment(_ result: TranscriptionResult) {
        guard !result.text.isEmpty else { return }
        if result.isFinal {
            persistSegment(result)
            partialSegment = nil
            lastPartialResult = nil
        } else {
            // 中间结果只刷新界面，避免同一句话被重复入库。
            lastPartialResult = result
            partialSegment = TranscriptionSegmentViewModel(
                id: UUID(),
                speaker: result.speakerLabel,
                text: result.text,
                timeString: formatTime(result.startTime)
            )
        }
    }

    /// 将一条最终识别结果写入 Core Data 并刷新列表。
    private func persistSegment(_ result: TranscriptionResult) {
        guard let session = recordingSession,
              let context = session.managedObjectContext else { return }
        let segment = TranscriptionSegment(context: context)
        segment.id = UUID()
        segment.text = result.text
        segment.speakerLabel = result.speakerLabel
        segment.startTime = result.startTime
        segment.endTime = result.endTime
        segment.session = session
        try? context.save()
        updateSegmentsFromSession()
    }

    private func updateSegmentsFromSession() {
        guard let session = recordingSession,
              let set = session.segments as? Set<TranscriptionSegment> else { return }
        segments = set.sorted { $0.startTime < $1.startTime }.map {
            TranscriptionSegmentViewModel(
                id: $0.id ?? UUID(),
                speaker: $0.speakerLabel ?? "未知",
                text: $0.text ?? "",
                timeString: formatTime($0.startTime)
            )
        }
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.durationText = formatTime(self?.transcriptionService.currentTime ?? 0)
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func formattedDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: Date())
    }
}
