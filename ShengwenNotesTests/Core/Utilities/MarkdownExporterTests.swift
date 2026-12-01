import XCTest
@testable import ShengwenNotes

final class MarkdownExporterTests: XCTestCase {
    private func makeSegments() -> [TranscriptionSegmentViewModel] {
        [
            TranscriptionSegmentViewModel(id: UUID(), speaker: "张三", text: "我们周五前完成测试。", timeString: "00:05"),
            TranscriptionSegmentViewModel(id: UUID(), speaker: "李四", text: "好的，我来跟进。", timeString: "00:12")
        ]
    }

    func testMarkdownContainsFrontmatterAndTranscript() {
        let summary = SummaryResult(
            keywords: [SummaryKeyword(text: "测试", refs: [1])],
            todos: [ActionItem(task: "完成测试", assignee: "张三", due: "周五", refs: [1])]
        )
        let date = Date(timeIntervalSince1970: 1_700_000_000)

        let markdown = MarkdownExporter.markdown(
            title: "周会纪要",
            createdAt: date,
            duration: 75,
            segments: makeSegments(),
            summary: summary
        )

        XCTAssertTrue(markdown.contains("title: \"周会纪要\""))
        XCTAssertTrue(markdown.contains("duration: 01:15"))
        XCTAssertTrue(markdown.contains("action_items:"))
        XCTAssertTrue(markdown.contains("assignee: \"张三\""))
        XCTAssertTrue(markdown.contains("## 待办事项"))
        XCTAssertTrue(markdown.contains("- [ ] 完成测试（负责人：张三，截止：周五）"))
        XCTAssertTrue(markdown.contains("- `[00:05]` **张三**：我们周五前完成测试。"))
    }

    func testMarkdownWithoutSummaryOmitsSummarySections() {
        let markdown = MarkdownExporter.markdown(
            title: "无总结",
            createdAt: nil,
            duration: 10,
            segments: makeSegments(),
            summary: nil
        )

        XCTAssertFalse(markdown.contains("action_items:"))
        XCTAssertFalse(markdown.contains("## 待办事项"))
        XCTAssertFalse(markdown.contains("## 关键词"))
        XCTAssertTrue(markdown.contains("## 完整对话稿"))
    }

    func testWriteToTemporaryFileSanitizesFilename() throws {
        let url = try MarkdownExporter.writeToTemporaryFile(markdown: "# 测试", title: "a/b:c 会议")
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertEqual(url.lastPathComponent, "a-b-c 会议.md")
        let content = try String(contentsOf: url, encoding: .utf8)
        XCTAssertEqual(content, "# 测试")
    }
}
