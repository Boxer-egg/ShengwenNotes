import SwiftUI

/// 展示 AI 总结结果的关键词与待办事项卡片，支持点击条目跳转对话稿出处。
struct SummaryCard: View {
    let summary: SummaryResult
    /// 点击待办的「添加到提醒」。
    let onAddTodo: (ActionItem) -> Void
    /// 点击带出处（refs）的条目，跳转到对话稿对应行。
    let onJumpToRef: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !summary.keywords.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("关键词")
                        .font(.headline)

                    // 关键词较多时自动换行，避免溢出屏幕。
                    FlowLayout(spacing: 8) {
                        ForEach(summary.keywords, id: \.self) { keyword in
                            Button {
                                jump(to: keyword.refs)
                            } label: {
                                Text(keyword.text)
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.blue.opacity(0.1))
                                    .foregroundColor(.blue)
                                    .cornerRadius(12)
                            }
                            .disabled(keyword.refs.isEmpty)
                            .accessibilityHint(keyword.refs.isEmpty ? "" : "点击跳转到对话出处")
                        }
                    }
                }
            }

            if !summary.todos.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("待办事项")
                        .font(.headline)

                    ForEach(summary.todos, id: \.self) { todo in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(todo.task)
                                    .font(.body)
                                if todo.assignee != nil || todo.due != nil {
                                    Text([todo.assignee.map { "负责人：\($0)" }, todo.due.map { "截止：\($0)" }]
                                            .compactMap { $0 }.joined(separator: " · "))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { jump(to: todo.refs) }

                            Spacer()
                            Button(action: { onAddTodo(todo) }) {
                                Image(systemName: "plus.circle")
                                    .foregroundColor(.green)
                            }
                            .accessibilityLabel("将「\(todo.task)」添加到提醒事项")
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

    /// 跳转到条目的第一个出处行。
    private func jump(to refs: [Int]) {
        if let first = refs.first {
            onJumpToRef(first)
        }
    }
}

#Preview {
    SummaryCard(
        summary: SummaryResult(
            keywords: [SummaryKeyword(text: "测试", refs: [1]), SummaryKeyword(text: "会议", refs: [])],
            todos: [ActionItem(task: "完成测试", assignee: "张三", due: "周五", refs: [2])]
        ),
        onAddTodo: { _ in },
        onJumpToRef: { _ in }
    )
}
