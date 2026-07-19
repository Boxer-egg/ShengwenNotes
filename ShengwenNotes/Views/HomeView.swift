import SwiftUI

/// 首页视图。
struct HomeView: View {
    @State private var isRecording = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Text("声文笔记")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)

                Text("实时录音转写，让沟通无障碍")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                RecordingButton(title: "开始实时聆听") {
                    isRecording = true
                }
                .padding(.horizontal, 32)

                Spacer()
            }
            .padding()
            .navigationTitle("首页")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $isRecording) {
                LiveTranscriptionView()
            }
        }
    }
}

#Preview {
    HomeView()
}
