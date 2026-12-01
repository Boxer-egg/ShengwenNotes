import SwiftUI
import AVFoundation

/// 历史录音列表页，支持全文搜索与导入外部音频文件。
struct HistoryListView: View {
    @StateObject private var viewModel = HistoryListViewModel()
    @State private var showingImporter = false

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
            .searchable(text: $viewModel.searchText, prompt: "搜索标题或对话内容")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingImporter = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .accessibilityLabel("导入音频文件")
                }
            }
            .fileImporter(isPresented: $showingImporter,
                          allowedContentTypes: [.audio],
                          allowsMultipleSelection: false) { result in
                viewModel.importAudio(result: result)
            }
            .alert("提示", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("确定", role: .cancel) {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .onAppear {
                viewModel.loadSessions()
            }
            .onChange(of: viewModel.searchText) { _ in
                viewModel.loadSessions()
            }
        }
    }
}

/// 历史列表视图模型。
@MainActor
final class HistoryListViewModel: ObservableObject {
    @Published var sessions: [RecordingSession] = []
    @Published var searchText = ""
    @Published var errorMessage: String?
    private let repository: RecordingSessionRepositoryProtocol

    init(repository: RecordingSessionRepositoryProtocol = RecordingSessionRepository()) {
        self.repository = repository
    }

    /// 按当前搜索词加载会话；搜索词为空时返回全部。
    func loadSessions() {
        do {
            sessions = try repository.searchSessions(matching: searchText)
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

    /// 导入外部音频文件：复制到应用文档目录并创建会话，之后可在详情页转写。
    func importAudio(result: Result<[URL], Error>) {
        do {
            guard let sourceURL = try result.get().first else { return }
            let accessing = sourceURL.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    sourceURL.stopAccessingSecurityScopedResource()
                }
            }

            let destination = FileManager.default
                .urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("\(UUID().uuidString).\(sourceURL.pathExtension)")
            try FileManager.default.copyItem(at: sourceURL, to: destination)

            let asset = AVURLAsset(url: destination)
            let duration = CMTimeGetSeconds(asset.duration)
            let title = sourceURL.deletingPathExtension().lastPathComponent

            _ = try repository.createSession(
                title: title.isEmpty ? "导入的录音" : title,
                audioFileURL: destination.path,
                duration: duration.isFinite ? duration : 0
            )
            loadSessions()
        } catch {
            errorMessage = AppError.unknown("导入失败：\(error.localizedDescription)").userMessage
        }
    }
}

#Preview {
    HistoryListView()
}
