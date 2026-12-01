import SwiftUI

/// 首页视图。
struct HomeView: View {
    @State private var isRecording = false
    @State private var showingConsentAlert = false
    /// 是否已确认过录音知情提示（仅首次录音时弹出）。
    @AppStorage("hasAcknowledgedRecordingConsent") private var hasAcknowledgedConsent = false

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
                    if hasAcknowledgedConsent {
                        isRecording = true
                    } else {
                        showingConsentAlert = true
                    }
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
            .alert("录音提示", isPresented: $showingConsentAlert) {
                Button("我已知晓，开始录音") {
                    hasAcknowledgedConsent = true
                    isRecording = true
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("录音前请确保已获得对话参与者的同意。录音与转写内容仅保存在您的设备上。")
            }
        }
    }
}

#Preview {
    HomeView()
}
