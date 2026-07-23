import SwiftUI

/// 转写片段气泡组件，显示说话人、文本与时间戳，点击说话人可触发重命名。
struct TranscriptionBubble: View {
    let speaker: String
    let text: String
    let timeString: String
    let onRename: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Button(action: onRename) {
                    Text(speaker)
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                }
                .accessibilityLabel("说话人：\(speaker)，点击重命名")

                Spacer()

                Text(timeString)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(text)
                .font(.body)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    TranscriptionBubble(speaker: "说话人 1", text: "这是一段测试文本", timeString: "00:12") {}
}
