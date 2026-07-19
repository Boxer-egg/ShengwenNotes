import XCTest
@testable import ShengwenNotes

final class AudioRecorderTests: XCTestCase {
    func testPermissionDeniedThrowsError() async {
        let recorder = MockAudioRecorder(permissionGranted: false)
        do {
            try await recorder.startRecording()
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .microphoneDenied)
        }
    }

    func testStopWithoutRecordingThrowsError() async {
        let recorder = MockAudioRecorder(permissionGranted: true)
        do {
            _ = try await recorder.stopRecording()
            XCTFail("Expected error")
        } catch {
            XCTAssertEqual(error as? AppError, .recordingFailed("当前没有录音"))
        }
    }
}

final class MockAudioRecorder: AudioRecorderProtocol {
    var isRecording = false
    var currentTime: TimeInterval = 0
    var recordingURL: URL?
    private let permissionGranted: Bool

    init(permissionGranted: Bool) {
        self.permissionGranted = permissionGranted
    }

    func requestPermission() async -> Bool { permissionGranted }

    func startRecording() async throws {
        guard permissionGranted else {
            throw AppError.microphoneDenied
        }
        isRecording = true
        recordingURL = URL(fileURLWithPath: "/tmp/test.m4a")
    }

    func stopRecording() async throws -> URL {
        guard isRecording else {
            throw AppError.recordingFailed("当前没有录音")
        }
        isRecording = false
        return recordingURL ?? URL(fileURLWithPath: "/tmp/test.m4a")
    }
}
