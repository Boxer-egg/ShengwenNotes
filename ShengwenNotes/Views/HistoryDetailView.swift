import SwiftUI
import CoreData
@preconcurrency import EventKit

/// 历史录音详情页，展示完整对话稿与 AI 总结，支持导出、补转写与说话人重命名。
struct HistoryDetailView: View {
    let session: RecordingSession
    @StateObject private var viewModel = HistoryDetailViewModel()
    @State private var showingErrorAlert = false
    @State private var renameTarget: String?
    @State private var shareURL: URL?
    @State private var scrollTarget: UUID?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(session.title ?? "未命名录音")
                        .font(.title2.bold())

                    if let summary = viewModel.summary {
                        SummaryCard(summary: summary, onAddTodo: { todo in
                            viewModel.addReminder(todo: todo)
                        }, onJumpToRef: { ref in
                            jumpToRef(ref, proxy: proxy)
                        })
                    }

                    transcriptSection
                }
                .padding()
            }
            .onChange(of: scrollTarget) { newTarget in
                if let newTarget {
                    withAnimation {
                        proxy.scrollTo(newTarget, anchor: .top)
                    }
                }
            }
        }
        .navigationTitle("录音详情")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("一键总结") {
                        Task {
                            await viewModel.summarize(session: session)
                        }
                    }
                    Button("导出 Markdown") {
                        shareURL = viewModel.exportMarkdown(session: session)
                    }
                    if viewModel.segments.isEmpty {
                        Button("转写此录音") {
                            Task {
                                await viewModel.transcribeAudio(session: session)
                            }
                        }
                        .disabled(viewModel.isTranscribing)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("更多操作")
            }
        }
        .onAppear {
            viewModel.loadSegments(from: session)
        }
        .sheet(item: Binding<RenameItem?>(
            get: { renameTarget.map { RenameItem(name: $0) } },
            set: { renameTarget = $0?.name }
        )) { item in
            SpeakerRenameSheet(
                originalName: item.name,
                existingNames: viewModel.speakerNames
            ) { newName in
                viewModel.renameSpeaker(from: item.name, to: newName, in: session)
            }
        }
        .sheet(isPresented: Binding(
            get: { shareURL != nil },
            set: { if !$0 { shareURL = nil } }
        )) {
            if let shareURL {
                ShareSheet(items: [shareURL])
            }
        }
        .alert("提示", isPresented: $showingErrorAlert) {
            Button("确定", role: .cancel) {
                // 清空错误，否则相同错误再次出现时 onChange 不触发，alert 无法弹出。
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onChange(of: viewModel.errorMessage) { newValue in
            showingErrorAlert = newValue != nil
        }
    }

    private var transcriptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("完整对话稿")
                .font(.headline)

            if viewModel.isTranscribing {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("转写中…")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            } else if viewModel.segments.isEmpty {
                Text("暂无对话内容。可从右上角菜单选择「转写此录音」。")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            ForEach(Array(viewModel.segments.enumerated()), id: \.element.id) { _, segment in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Text("[\(segment.timeString)]")
                            .font(.caption.bold())
                        Button(segment.speaker) {
                            renameTarget = segment.speaker
                        }
                        .font(.caption.bold())
                        .accessibilityLabel("说话人：\(segment.speaker)，点击重命名或合并")
                    }
                    Text(segment.text)
                        .font(.body)
                }
                .padding(.vertical, 4)
                .id(segment.id)
            }
        }
    }

    /// 根据 AI 返回的行号（1 起）滚动到对应对话行。
    private func jumpToRef(_ ref: Int, proxy: ScrollViewProxy) {
        guard viewModel.segments.indices.contains(ref - 1) else { return }
        scrollTarget = viewModel.segments[ref - 1].id
    }
}

/// sheet(item:) 需要 Identifiable，为说话人名称包一层。
private struct RenameItem: Identifiable {
    let name: String
    var id: String { name }
}

/// 历史详情视图模型。
@MainActor
final class HistoryDetailViewModel: ObservableObject {
    @Published var segments: [TranscriptionSegmentViewModel] = []
    @Published var summary: SummaryResult?
    @Published var errorMessage: String?
    @Published var isTranscribing = false

    private let repository: RecordingSessionRepositoryProtocol
    private let speakerService: SpeakerLabelingServiceProtocol
    private let transcriptionService: TranscriptionServiceProtocol
    private var aiService: AISummaryService?

    init(repository: RecordingSessionRepositoryProtocol = RecordingSessionRepository(),
         speakerService: SpeakerLabelingServiceProtocol = SpeakerLabelingService(),
         transcriptionService: TranscriptionServiceProtocol = TranscriptionService()) {
        self.repository = repository
        self.speakerService = speakerService
        self.transcriptionService = transcriptionService
    }

    /// 会话中出现过的所有说话人名称（去重、按出现顺序）。
    var speakerNames: [String] {
        var seen = Set<String>()
        return segments.map { $0.speaker }.filter { seen.insert($0).inserted }
    }

    func loadSegments(from session: RecordingSession) {
        guard let set = session.segments as? Set<TranscriptionSegment> else { return }
        segments = set.sorted { $0.startTime < $1.startTime }.map {
            TranscriptionSegmentViewModel(
                id: $0.id ?? UUID(),
                speaker: $0.speakerLabel ?? "未知",
                text: $0.text ?? "",
                timeString: formatTime($0.startTime)
            )
        }
    }

    /// 重命名说话人（改名或合并到已有说话人）并刷新列表。
    func renameSpeaker(from oldName: String, to newName: String, in session: RecordingSession) {
        do {
            try speakerService.renameSpeaker(from: oldName, to: newName, in: session)
            loadSegments(from: session)
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    /// 对已有音频文件补做转写（导入的录音或仅录音会话）。
    func transcribeAudio(session: RecordingSession) async {
        guard let path = session.audioFileURL, !path.isEmpty,
              FileManager.default.fileExists(atPath: path) else {
            errorMessage = AppError.recordingFailed("音频文件不存在或已被删除").userMessage
            return
        }

        isTranscribing = true
        defer { isTranscribing = false }

        do {
            let stream = try await transcriptionService.transcribeAudioFile(
                at: URL(fileURLWithPath: path),
                locale: Locale(identifier: "zh-CN")
            )
            var lastEndTime: TimeInterval = 0
            for try await result in stream where result.isFinal {
                persistSegment(result, in: session)
                lastEndTime = max(lastEndTime, result.endTime)
            }
            // 仅录音会话可能缺少时长，用最后一句的结束时间补齐。
            if session.duration == 0, lastEndTime > 0 {
                session.duration = lastEndTime
            }
            try repository.saveContext()
            loadSegments(from: session)
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    /// 生成 Markdown 并写入临时文件，返回可分享的 URL；失败时返回 `nil` 并设置错误信息。
    func exportMarkdown(session: RecordingSession) -> URL? {
        let markdown = MarkdownExporter.markdown(
            title: session.title ?? "未命名录音",
            createdAt: session.createdAt,
            duration: session.duration,
            segments: segments,
            summary: summary
        )
        do {
            return try MarkdownExporter.writeToTemporaryFile(markdown: markdown, title: session.title ?? "录音笔记")
        } catch {
            errorMessage = AppError.unknown("导出失败：\(error.localizedDescription)").userMessage
            return nil
        }
    }

    func summarize(session: RecordingSession) async {
        guard let apiKey = Keychain.load(key: "ai_api_key"), !apiKey.isEmpty else {
            errorMessage = AppError.apiKeyMissing.userMessage
            return
        }
        guard !segments.isEmpty else {
            errorMessage = AppError.unknown("暂无对话内容，请先转写").userMessage
            return
        }

        let baseURL = Keychain.load(key: "ai_base_url") ?? "https://api.openai.com/v1"
        let model = Keychain.load(key: "ai_model") ?? "gpt-4o-mini"

        aiService = AISummaryService(apiKey: apiKey, baseURL: baseURL, model: model)

        // 带行号发送，AI 返回的 refs 可定位回对话稿。
        let transcript = segments.enumerated()
            .map { "\($0.offset + 1). [\($0.element.timeString)] \($0.element.speaker)：\($0.element.text)" }
            .joined(separator: "\n")

        do {
            summary = try await aiService?.summarize(transcript: transcript)
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    func addReminder(todo: ActionItem) {
        let eventStore = EKEventStore()

        Task { @MainActor [weak self] in
            let granted = await Self.requestReminderAccess(eventStore: eventStore)
            guard granted else {
                self?.errorMessage = AppError.remindersDenied.userMessage
                return
            }
            let reminder = EKReminder(eventStore: eventStore)
            reminder.title = todo.task
            var notes: [String] = []
            if let assignee = todo.assignee { notes.append("负责人：\(assignee)") }
            if let due = todo.due { notes.append("截止：\(due)") }
            reminder.notes = notes.isEmpty ? nil : notes.joined(separator: "\n")
            reminder.calendar = eventStore.defaultCalendarForNewReminders()
            do {
                try eventStore.save(reminder, commit: true)
            } catch {
                self?.errorMessage = AppError.unknown("添加提醒失败").userMessage
            }
        }
    }

    private func persistSegment(_ result: TranscriptionResult, in session: RecordingSession) {
        guard let context = session.managedObjectContext else { return }
        let segment = TranscriptionSegment(context: context)
        segment.id = UUID()
        segment.text = result.text
        segment.speakerLabel = result.speakerLabel
        segment.startTime = result.startTime
        segment.endTime = result.endTime
        segment.session = session
    }

    private static func requestReminderAccess(eventStore: EKEventStore) async -> Bool {
        if #available(iOS 17.0, *) {
            do {
                return try await eventStore.requestFullAccessToReminders()
            } catch {
                return false
            }
        } else {
            return await withCheckedContinuation { continuation in
                eventStore.requestAccess(to: .reminder) { granted, _ in
                    continuation.resume(returning: granted)
                }
            }
        }
    }
}

#Preview {
    // 使用内存容器构造预览数据，直接调用 NSManagedObject 的无参 init 会崩溃。
    let container = NSPersistentContainer(name: "ShengwenNotesModel")
    let description = NSPersistentStoreDescription()
    description.type = NSInMemoryStoreType
    container.persistentStoreDescriptions = [description]
    container.loadPersistentStores { _, _ in }

    let context = container.viewContext
    let session = RecordingSession(context: context)
    session.id = UUID()
    session.title = "示例录音"
    session.createdAt = Date()

    let segment = TranscriptionSegment(context: context)
    segment.id = UUID()
    segment.text = "你好，这是一段示例对话。"
    segment.speakerLabel = "说话人 1"
    segment.startTime = 0
    segment.endTime = 2
    segment.session = session

    return NavigationStack {
        HistoryDetailView(session: session)
    }
}
