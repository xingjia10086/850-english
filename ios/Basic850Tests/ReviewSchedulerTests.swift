import XCTest
@testable import Basic850

final class ReviewSchedulerTests: XCTestCase {
    func testAgainBringsWordBackSoon() {
        let now = Date()
        let next = ReviewScheduler.apply(.again, to: .fresh, now: now)
        XCTAssertEqual(next.lapses, 1)
        XCTAssertEqual(next.masteryState, 1)
        XCTAssertNotNil(next.dueAt)
        XCTAssertLessThan(next.dueAt!.timeIntervalSince(now), 11 * 60)
        XCTAssertTrue(ReviewScheduler.isDue(next, now: now.addingTimeInterval(11 * 60)))
    }

    func testGoodSchedulesLaterReview() {
        let now = Date()
        let next = ReviewScheduler.apply(.good, to: .fresh, now: now)
        XCTAssertEqual(next.reps, 1)
        XCTAssertEqual(next.intervalDays, 1)
        XCTAssertFalse(ReviewScheduler.isDue(next, now: now))
        XCTAssertTrue(ReviewScheduler.isDue(next, now: now.addingTimeInterval(2 * 24 * 3600)))
    }

    func testUnseenWordIsNotDue() {
        XCTAssertFalse(ReviewScheduler.isDue(.fresh))
    }
}
