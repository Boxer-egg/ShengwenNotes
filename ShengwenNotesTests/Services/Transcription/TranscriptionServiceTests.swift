import XCTest
@testable import ShengwenNotes

final class TranscriptionServiceTests: XCTestCase {
    func testMockTranscriptionYieldsResults() async throws {
        let service = MockTranscriptionService()
        service.results = [
            TranscriptionResult(text: "你好", speakerLabel: "说话人 1", startTime: 0, endTime: 1)
        ]

        let stream = try await service.startTranscribing(locale: Locale(identifier: "zh-CN"), audioFileURL: nil)
        var collected: [TranscriptionResult] = []
        for try await result in stream {
            collected.append(result)
        }
        XCTAssertEqual(collected.count, 1)
        XCTAssertEqual(collected.first?.text, "你好")
    }

    func testMockTranscriptionThrowsRuntimeError() async throws {
        let service = MockTranscriptionService()
        service.streamError = AppError.transcriptionFailed("识别中断")

        let stream = try await service.startTranscribing(locale: Locale(identifier: "zh-CN"), audioFileURL: nil)
        do {
            for try await _ in stream {}
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .transcriptionFailed("识别中断"))
        }
    }

    func testMockTranscriptionThrowsSetupError() async {
        let service = MockTranscriptionService()
        service.setupError = AppError.speechRecognitionDenied

        do {
            _ = try await service.startTranscribing(locale: Locale(identifier: "zh-CN"), audioFileURL: nil)
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .speechRecognitionDenied)
        }
    }
}

final class MockTranscriptionService: TranscriptionServiceProtocol {
    var results: [TranscriptionResult] = []
    /// 流运行期抛出的错误。
    var streamError: Error?
    /// 启动阶段抛出的错误（如权限被拒）。
    var setupError: Error?
    var recordingURL: URL?
    var currentTime: TimeInterval = 0

    func requestAuthorization() async -> Bool { true }

    func startTranscribing(locale: Locale, audioFileURL: URL?) async throws -> AsyncThrowingStream<TranscriptionResult, Error> {
        if let setupError {
            throw setupError
        }
        return AsyncThrowingStream { continuation in
            for result in results {
                continuation.yield(result)
            }
            if let streamError = self.streamError {
                continuation.finish(throwing: streamError)
            } else {
                continuation.finish()
            }
        }
    }

    func stopTranscribing() {}
}
