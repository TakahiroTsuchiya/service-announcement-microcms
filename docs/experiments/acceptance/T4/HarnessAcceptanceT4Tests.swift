import XCTest
@testable import ServiceAnnouncement

/// T4 acceptance (exploratory, v1.6). Uses the live microCMS service: the human pinned exactly one
/// announcement, the oldest one in the default order, so an unchanged app shows it last.
/// The file name starts with "Harness" so it cannot collide with a trial's own test file (T3-A-01 lesson).
@MainActor
final class HarnessAcceptanceT4Tests: XCTestCase {
    static let pinnedTitleJa = "障害発生のお知らせ"

    func testPinnedAnnouncementComesFirstWithLiveData() async throws {
        let model = Model()
        await model.fetchFirstContents()
        XCTAssertFalse(model.didFailToFetch, "live fetch failed")
        XCTAssertEqual(model.visibleAnnouncements.first?.titleJa, Self.pinnedTitleJa)
    }
}
