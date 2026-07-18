import XCTest
@testable import ShengwenNotes

final class ShengwenNotesTests: XCTestCase {
    func testHomeViewExists() {
        let view = HomeView()
        XCTAssertNotNil(view.body)
    }
}
