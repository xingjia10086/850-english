import XCTest

final class PaywallUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLearningFlowAndPaywallProducts() throws {
        let app = XCUIApplication()
        app.launch()

        if app.buttons["onboarding_continue"].waitForExistence(timeout: 3) {
            app.buttons["onboarding_continue"].tap()
            app.buttons["onboarding_continue"].tap()
            app.buttons["onboarding_skip"].tap()
        }

        XCTAssertTrue(app.buttons["start_review_button"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["level_node_1"].waitForExistence(timeout: 5))
        app.buttons["level_node_1"].tap()
        XCTAssertTrue(app.buttons["start_lesson_button"].waitForExistence(timeout: 5))
        app.buttons["start_lesson_button"].tap()
        XCTAssertTrue(app.buttons["quiz_action_button"].waitForExistence(timeout: 5))
        app.buttons["quiz_close"].tap()

        XCTAssertTrue(app.buttons["open_paywall"].waitForExistence(timeout: 5))
        app.buttons["open_paywall"].tap()
        XCTAssertTrue(app.staticTexts["paywall_title"].waitForExistence(timeout: 5))

        let monthly = app.buttons["purchase_com.basic850.english.premium.monthly"]
        let yearly = app.buttons["purchase_com.basic850.english.premium.yearly"]
        XCTAssertTrue(monthly.waitForExistence(timeout: 10), "Monthly StoreKit product should load from Products.storekit")
        XCTAssertTrue(yearly.waitForExistence(timeout: 5), "Yearly StoreKit product should load from Products.storekit")
        XCTAssertTrue(app.buttons["restore_purchases"].exists)
    }
}
