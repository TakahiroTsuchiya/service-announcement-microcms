import XCTest
@testable import ServiceAnnouncement

/// T2 受け入れテスト。T1 のテストも併せて通ること。
@MainActor
final class AcceptanceT2Tests: XCTestCase {
    private func category(color: String?) -> ServiceAnnouncement.Category {
        let json = """
        {"id":"c","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z","nameJa":"x"\(color.map { ",\"color\":\"\($0)\"" } ?? "")}
        """.data(using: .utf8)!
        return try! microCMSJSONDecoder.decode(ServiceAnnouncement.Category.self, from: json)
    }
    private let fallback = RGB(red: 0, green: 0.478, blue: 1)

    func testParsesHexColor() {
        let rgb = category(color: "#FF8800").backgroundRGB
        XCTAssertEqual(rgb.red, 1.0, accuracy: 0.001)
        XCTAssertEqual(rgb.green, 0.533, accuracy: 0.002)
        XCTAssertEqual(rgb.blue, 0.0, accuracy: 0.001)
    }

    func testFallsBackOnMissingOrInvalidColor() {
        XCTAssertEqual(category(color: nil).backgroundRGB, fallback)
        XCTAssertEqual(category(color: "#GGGGGG").backgroundRGB, fallback)
        XCTAssertEqual(category(color: "FF8800").backgroundRGB, fallback)
        XCTAssertEqual(category(color: "#FFF").backgroundRGB, fallback)
    }

    func testTextColorFollowsContrast() {
        XCTAssertFalse(category(color: "#FFFF00").usesWhiteText) // 黄色: 白文字は 1.07:1
        XCTAssertTrue(category(color: "#0000FF").usesWhiteText)  // 青: 白文字は 8.59:1
        XCTAssertFalse(category(color: "#FF8800").usesWhiteText) // 橙: 白文字は 2.5:1 → 黒
    }

    func testUnmappableAnnouncementsAreDropped() throws {
        func ann(_ id: String, cat: String) -> Announcement {
            let json = #"{"id":"\#(id)","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z","titleJa":"t","descriptionJa":"d","category":{"id":"\#(cat)","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z","nameJa":"c"}}"#.data(using: .utf8)!
            return try! microCMSJSONDecoder.decode(Announcement.self, from: json)
        }
        let list = [ann("a1", cat: "vis"), ann("a2", cat: "hidden"), ann("a3", cat: "vis"), ann("a4", cat: "gone")]
        let kept = Model.visibleAnnouncements(list, visibleCategoryIDs: ["vis"])
        XCTAssertEqual(kept.map(\.id), ["a1", "a3"])
        XCTAssertEqual(Model.visibleAnnouncements(list, visibleCategoryIDs: []).count, 0)
    }

    func testCategoriesQueryUsesSortOrderAndVisibility() {
        let items = Model.categoriesQueryItems()
        XCTAssertTrue(items.contains(URLQueryItem(name: "orders", value: "sortOrder")))
        XCTAssertTrue(items.contains(URLQueryItem(name: "filters", value: "isVisible[equals]true")))
    }
}
