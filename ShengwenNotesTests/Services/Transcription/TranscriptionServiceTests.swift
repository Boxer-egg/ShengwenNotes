import XCTest
@testable import ShengwenNotes

final class TranscriptionServiceTests: XCTestCase {
    func testMockTranscriptionYieldsResults() async {
        let service = MockTranscriptionService()
        service.results = [
            TranscriptionResult(text: "你好", speakerLabel: "说话人 1", startTime: 0, endTime: 1)
        ]

        let stream = service.startTranscribing(locale: Locale(identifier: "zh-CN"))
        var collected: [TranscriptionResult] = []
        for await result in stream {
            collected.append(result)
        }
        XCTAssertEqual(collected.count, 1)
        XCTAssertEqual(collected.first?.text, "你好")
    }
}

final class MockTranscriptionService: TranscriptionServiceProtocol {
    var results: [TranscriptionResult] = []

    func requestAuthorization() async -> Bool { true }

    func startTranscribing(locale: Locale) -> AsyncStream<TranscriptionResult> {
        AsyncStream { continuation in
            for result in results {
                continuation.yield(result)
            }
            continuation.finish()
        }
    }

    func stopTranscribing() {}
}
