import XCTest

final class ShengwenNotesUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testHomeViewHasStartButton() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["开始实时聆听"].exists)
    }

    func testNavigationTabsExist() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["首页"].exists)
        XCTAssertTrue(app.tabBars.buttons["历史"].exists)
        XCTAssertTrue(app.tabBars.buttons["设置"].exists)
    }
}
