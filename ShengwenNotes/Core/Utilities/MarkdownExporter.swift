import Foundation

/// 将会话导出为带 YAML frontmatter 的 Markdown 文档，
/// 兼容 Obsidian、备忘录及各类笔记工具。
enum MarkdownExporter {
    /// 生成会话的 Markdown 文本。
    /// - Parameters:
    ///   - title: 会话标题。
    ///   - createdAt: 创建时间。
    ///   - duration: 录音时长（秒）。
    ///   - segments: 对话稿片段。
    ///   - summary: AI 总结，可为 `nil`（未生成时不输出该章节）。
    /// - Returns: Markdown 文本。
    static func markdown(title: String,
                         createdAt: Date?,
                         duration: TimeInterval,
                         segments: [TranscriptionSegmentViewModel],
                         summary: SummaryResult?) -> String {
        var lines: [String] = []

        // YAML frontmatter
        lines.append("---")
        lines.append("title: \"\(escapeYAML(title))\"")
        if let createdAt {
            lines.append("date: \(ISO8601DateFormatter().string(from: createdAt))")
        }
        lines.append("duration: \(formatTime(duration))")
        if let summary, !summary.todos.isEmpty {
            lines.append("action_items:")
            for todo in summary.todos {
                lines.append("  - task: \"\(escapeYAML(todo.task))\"")
                if let assignee = todo.assignee {
                    lines.append("    assignee: \"\(escapeYAML(assignee))\"")
                }
                if let due = todo.due {
                    lines.append("    due: \"\(escapeYAML(due))\"")
                }
                lines.append("    status: open")
            }
        }
        lines.append("---")
        lines.append("")
        lines.append("# \(title)")
        lines.append("")

        if let summary {
            if !summary.keywords.isEmpty {
                lines.append("## 关键词")
                lines.append(summary.keywords.map { "**\($0.text)**" }.joined(separator: " · "))
                lines.append("")
            }
            if !summary.todos.isEmpty {
                lines.append("## 待办事项")
                for todo in summary.todos {
                    var line = "- [ ] \(todo.task)"
                    var extras: [String] = []
                    if let assignee = todo.assignee { extras.append("负责人：\(assignee)") }
                    if let due = todo.due { extras.append("截止：\(due)") }
                    if !extras.isEmpty {
                        line += "（\(extras.joined(separator: "，"))）"
                    }
                    lines.append(line)
                }
                lines.append("")
            }
        }

        lines.append("## 完整对话稿")
        lines.append("")
        for segment in segments {
            lines.append("- `[\(segment.timeString)]` **\(segment.speaker)**：\(segment.text)")
        }
        lines.append("")

        return lines.joined(separator: "\n")
    }

    /// 将 Markdown 写入临时目录并返回文件 URL，用于系统分享面板。
    /// - Parameters:
    ///   - markdown: Markdown 文本。
    ///   - title: 用作文件名的会话标题（非法字符会被替换）。
    /// - Throws: 写入失败时抛出底层文件错误。
    static func writeToTemporaryFile(markdown: String, title: String) throws -> URL {
        let sanitized = title
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let filename = (sanitized.isEmpty ? "录音笔记" : sanitized) + ".md"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try markdown.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// 转义 YAML 双引号字符串中的特殊字符。
    private static func escapeYAML(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
