import SwiftUI

/// 说话人重命名 / 合并 sheet：支持输入新名称，或选择现有说话人进行合并。
struct SpeakerRenameSheet: View {
    /// 原说话人标签。
    let originalName: String
    /// 会话中已存在的其他说话人名称，选中即合并。
    let existingNames: [String]
    /// 保存回调，参数为新名称（已保证非空白）。
    let onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var newName: String

    init(originalName: String, existingNames: [String], onSave: @escaping (String) -> Void) {
        self.originalName = originalName
        self.existingNames = existingNames.filter { $0 != originalName }
        self.onSave = onSave
        _newName = State(initialValue: originalName)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("新名称") {
                    TextField("说话人名称", text: $newName)
                }

                if !existingNames.isEmpty {
                    Section("合并到现有说话人") {
                        ForEach(existingNames, id: \.self) { name in
                            Button {
                                save(name)
                            } label: {
                                Label(name, systemImage: "person.2")
                            }
                        }
                    }
                }
            }
            .navigationTitle("重命名说话人")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save(newName) }
                        .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed)
        dismiss()
    }
}

#Preview {
    SpeakerRenameSheet(originalName: "说话人 1", existingNames: ["说话人 2", "张三"]) { _ in }
}
