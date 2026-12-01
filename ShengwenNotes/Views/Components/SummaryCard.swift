import SwiftUI

/// 展示 AI 总结结果的关键词与待办事项卡片。
struct SummaryCard: View {
    let summary: SummaryResult
    let onAddTodo: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !summary.keywords.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("关键词")
                        .font(.headline)

                    // 关键词较多时自动换行，避免溢出屏幕。
                    FlowLayout(spacing: 8) {
                        ForEach(summary.keywords, id: \.self) { keyword in
                            Text(keyword)
                                .font(.caption)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(12)
                        }
                    }
                }
            }

            if !summary.todos.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("待办事项")
                        .font(.headline)

                    ForEach(summary.todos, id: \.self) { todo in
                        HStack {
                            Text(todo)
                                .font(.body)
                            Spacer()
                            Button(action: { onAddTodo(todo) }) {
                                Image(systemName: "plus.circle")
                                    .foregroundColor(.green)
                            }
                            .accessibilityLabel("将「\(todo)」添加到提醒事项")
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

#Preview {
    SummaryCard(summary: SummaryResult(keywords: ["测试", "会议"], todos: ["完成测试"])) { _ in }
}
