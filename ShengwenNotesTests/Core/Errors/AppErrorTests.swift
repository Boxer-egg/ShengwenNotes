import XCTest
@testable import ShengwenNotes

final class AppErrorTests: XCTestCase {
    func testMicrophoneDeniedUserMessage() {
        let error = AppError.microphoneDenied
        XCTAssertEqual(error.userMessage, "需要麦克风权限才能录音，请在系统设置中开启。")
    }
}
