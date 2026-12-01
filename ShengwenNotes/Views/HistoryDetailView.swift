import SwiftUI
import CoreData
@preconcurrency import EventKit

/// 历史录音详情页，展示完整对话稿与 AI 总结。
struct HistoryDetailView: View {
    let session: RecordingSession
    @StateObject private var viewModel = HistoryDetailViewModel()
    @State private var showingAPIKeyAlert = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(session.title ?? "未命名录音")
                    .font(.title2.bold())

                if let summary = viewModel.summary {
                    SummaryCard(summary: summary) { todo in
                        viewModel.addReminder(todo: todo)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("完整对话稿")
                        .font(.headline)

                    ForEach(viewModel.segments) { segment in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("[\(segment.timeString)] \(segment.speaker)：")
                                .font(.caption.bold())
                            Text(segment.text)
                                .font(.body)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("录音详情")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("一键总结") {
                    Task {
                        await viewModel.summarize(session: session)
                    }
                }
                .accessibilityLabel("一键总结")
            }
        }
        .onAppear {
            viewModel.loadSegments(from: session)
        }
        .alert("提示", isPresented: $showingAPIKeyAlert) {
            Button("确定", role: .cancel) {
                // 清空错误，否则相同错误再次出现时 onChange 不触发，alert 无法弹出。
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onChange(of: viewModel.errorMessage) { newValue in
            showingAPIKeyAlert = newValue != nil
        }
    }
}

/// 历史详情视图模型。
@MainActor
final class HistoryDetailViewModel: ObservableObject {
    @Published var segments: [TranscriptionSegmentViewModel] = []
    @Published var summary: SummaryResult?
    @Published var errorMessage: String?

    private let repository: RecordingSessionRepositoryProtocol
    private var aiService: AISummaryService?

    init(repository: RecordingSessionRepositoryProtocol = RecordingSessionRepository()) {
        self.repository = repository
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

    func summarize(session: RecordingSession) async {
        guard let apiKey = Keychain.load(key: "ai_api_key"), !apiKey.isEmpty else {
            errorMessage = AppError.apiKeyMissing.userMessage
            return
        }

        let baseURL = Keychain.load(key: "ai_base_url") ?? "https://api.openai.com/v1"
        let model = Keychain.load(key: "ai_model") ?? "gpt-4o-mini"

        aiService = AISummaryService(apiKey: apiKey, baseURL: baseURL, model: model)

        let transcript = segments.map { "[\($0.timeString)] \($0.speaker)：\($0.text)" }.joined(separator: "\n")

        do {
            summary = try await aiService?.summarize(transcript: transcript)
        } catch {
            errorMessage = (error as? AppError)?.userMessage ?? error.localizedDescription
        }
    }

    func addReminder(todo: String) {
        let eventStore = EKEventStore()

        Task { @MainActor [weak self] in
            let granted = await Self.requestReminderAccess(eventStore: eventStore)
            guard granted else {
                self?.errorMessage = AppError.remindersDenied.userMessage
                return
            }
            let reminder = EKReminder(eventStore: eventStore)
            reminder.title = todo
            reminder.calendar = eventStore.defaultCalendarForNewReminders()
            do {
                try eventStore.save(reminder, commit: true)
            } catch {
                self?.errorMessage = AppError.unknown("添加提醒失败").userMessage
            }
        }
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
