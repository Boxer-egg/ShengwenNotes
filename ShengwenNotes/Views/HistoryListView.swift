import SwiftUI

/// 历史录音列表页。
struct HistoryListView: View {
    @StateObject private var viewModel = HistoryListViewModel()

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.sessions) { session in
                    NavigationLink(destination: HistoryDetailView(session: session)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.title ?? "未命名录音")
                                .font(.headline)
                            Text("\(session.createdAt?.formatted() ?? "") · \(formatTime(session.duration))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(session.title ?? "未命名录音")，时长 \(formatTime(session.duration))")
                }
                .onDelete(perform: viewModel.deleteSession)
            }
            .navigationTitle("历史")
            .onAppear {
                viewModel.loadSessions()
            }
        }
    }
}

/// 历史列表视图模型。
@MainActor
final class HistoryListViewModel: ObservableObject {
    @Published var sessions: [RecordingSession] = []
    private let repository: RecordingSessionRepositoryProtocol

    init(repository: RecordingSessionRepositoryProtocol = RecordingSessionRepository()) {
        self.repository = repository
    }

    func loadSessions() {
        do {
            sessions = try repository.fetchAllSessions()
        } catch {
            sessions = []
        }
    }

    func deleteSession(at offsets: IndexSet) {
        // 倒序删除，避免删除靠前元素后后续索引前移导致越界。
        for index in offsets.sorted(by: >) {
            let session = sessions[index]
            do {
                try repository.deleteSession(session)
                sessions.remove(at: index)
            } catch {
                // 错误处理：当前仅静默忽略，后续可加入提示。
            }
        }
    }
}

#Preview {
    HistoryListView()
}
