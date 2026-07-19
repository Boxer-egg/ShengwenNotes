import SwiftUI

/// 大按钮组件，用于首页「开始实时聆听」。
struct RecordingButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(Color.blue)
                .cornerRadius(16)
        }
        .accessibilityLabel(title)
    }
}

#Preview {
    RecordingButton(title: "开始实时聆听", action: {})
}
