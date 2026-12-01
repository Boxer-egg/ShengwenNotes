import SwiftUI

/// 重命名说话人 sheet 的标识项。
struct RenameSheetItem: Identifiable {
    let id = UUID()
    let originalName: String
}

/// 实时转写全屏页，开始录音后实时展示对话流并支持说话人重命名。
struct LiveTranscriptionView: View {
    @StateObject private var viewModel = LiveTranscriptionViewModel(
        transcriptionService: TranscriptionService(),
        speakerService: SpeakerLabelingService(),
        repository: RecordingSessionRepository()
    )
    @Environment(\.dismiss) private var dismiss
    @State private var renameTarget: RenameSheetItem?
    @State private var newSpeakerName = ""
    @State private var showingError = false

    var body: some View {
        NavigationStack {
            mainContent
        }
        .task {
            await viewModel.startRecording()
        }
        .sheet(item: $renameTarget) { target in
            renameSheet(target: target)
        }
        // 录音中禁止下滑手势关闭，防止录音泄漏、数据丢失。
        .interactiveDismissDisabled(viewModel.isRecording)
        .onDisappear {
            // 兜底：无论何种方式离开页面，都要停止录音并保存会话。
            if viewModel.isRecording {
                Task { await viewModel.stopRecording() }
            }
        }
    }

    private var mainContent: some View {
        VStack(spacing: 16) {
            durationHeader
            segmentList
            controlBar
        }
        .navigationTitle("实时转写")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("取消", action: stopAndDismiss)
            }
        }
        .alert("提示", isPresented: $showingError) {
            Button("确定", role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onChange(of: viewModel.errorMessage) { newValue in
            showingError = newValue != nil
        }
    }

    private var durationHeader: some View {
        Text(viewModel.durationText)
            .font(.largeTitle.monospacedDigit())
            .accessibilityLabel("录音时长：\(viewModel.durationText)")
            .padding(.top)
    }

    private var segmentList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.segments) { segment in
                        segmentRow(for: segment)
                    }
                    if let partial = viewModel.partialSegment {
                        TranscriptionBubble(
                            speaker: partial.speaker,
                            text: partial.text,
                            timeString: partial.timeString,
                            onRename: {}
                        )
                        .opacity(0.6)
                        .accessibilityLabel("正在识别：\(partial.text)")
                        .id(partial.id)
                    }
                }
                .padding()
            }
            // 新片段或识别文本更新时自动滚动到底部。
            .onChange(of: viewModel.segments.last?.id) { newID in
                if let newID {
                    proxy.scrollTo(newID, anchor: .bottom)
                }
            }
            .onChange(of: viewModel.partialSegment) { newPartial in
                if let newPartial {
                    proxy.scrollTo(newPartial.id, anchor: .bottom)
                }
            }
        }
    }

    private var controlBar: some View {
        HStack(spacing: 24) {
            Button(viewModel.isRecording ? "暂停" : "继续") {
                // MVP 简化：暂停/继续复杂逻辑后续版本实现。
            }
            .disabled(true)
            .accessibilityLabel("暂停/继续功能即将推出")

            Button("结束录音", action: stopAndDismiss)
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("结束录音")
        }
        .padding()
    }

    private func segmentRow(for segment: TranscriptionSegmentViewModel) -> some View {
        TranscriptionBubble(
            speaker: segment.speaker,
            text: segment.text,
            timeString: segment.timeString,
            onRename: {
                renameTarget = RenameSheetItem(originalName: segment.speaker)
                newSpeakerName = segment.speaker
            }
        )
    }

    private func renameSheet(target: RenameSheetItem) -> some View {
        NavigationStack {
            Form {
                TextField("说话人名称", text: $newSpeakerName)
            }
            .navigationTitle("重命名说话人")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { renameTarget = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        viewModel.renameSpeaker(target.originalName, to: newSpeakerName)
                        renameTarget = nil
                    }
                }
            }
        }
    }

    private func stopAndDismiss() {
        Task {
            await viewModel.stopRecording()
            dismiss()
        }
    }
}

#Preview {
    LiveTranscriptionView()
}
