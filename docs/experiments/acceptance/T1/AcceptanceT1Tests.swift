import XCTest
@testable import ServiceAnnouncement

/// T1 受け入れテスト。試行終了後に ServiceAnnouncementTests/ に追加して実行する。
final class AcceptanceT1Tests: XCTestCase {
    private let fullJSON = """
    {"contents":[{"id":"a1","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T01:02:03.456Z",
      "publishedAt":"2026-11-15T01:02:03.456Z","revisedAt":"2026-11-15T01:02:03.456Z",
      "titleJa":"件名","descriptionJa":"本文",
      "category":{"id":"c1","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z",
        "nameJa":"イベント","nameEn":"Event","color":"#FF8800","sortOrder":2,"isVisible":true}}],
     "totalCount":1,"offset":0,"limit":10}
    """.data(using: .utf8)!

    private let minimalJSON = """
    {"contents":[{"id":"a2","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T01:02:03.456Z",
      "titleJa":"件名2","descriptionJa":"本文2",
      "category":{"id":"c2","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z","nameJa":"障害情報"}}],
     "totalCount":1,"offset":0,"limit":10}
    """.data(using: .utf8)!

    func testDecodesAllFields() throws {
        let r = try microCMSJSONDecoder.decode(ResponseContainer<Announcement>.self, from: fullJSON)
        let a = try XCTUnwrap(r.contents.first)
        XCTAssertEqual(r.totalCount, 1)
        XCTAssertEqual(a.id, "a1")
        XCTAssertEqual(a.titleJa, "件名")
        XCTAssertEqual(a.descriptionJa, "本文")
        XCTAssertEqual(a.updatedAt.timeIntervalSince1970, 1_794_704_523.456, accuracy: 0.001)
        XCTAssertEqual(a.category.id, "c1")
        XCTAssertEqual(a.category.nameJa, "イベント")
        XCTAssertEqual(a.category.nameEn, "Event")
        XCTAssertEqual(a.category.color, "#FF8800")
        XCTAssertEqual(a.category.sortOrder, 2)
        XCTAssertEqual(a.category.isVisible, true)
    }

    func testDecodesWhenOptionalKeysAreOmitted() throws {
        let r = try microCMSJSONDecoder.decode(ResponseContainer<Announcement>.self, from: minimalJSON)
        let c = try XCTUnwrap(r.contents.first).category
        XCTAssertEqual(c.nameJa, "障害情報")
        XCTAssertNil(c.nameEn)
        XCTAssertNil(c.color)
        XCTAssertNil(c.sortOrder)
        XCTAssertNil(c.isVisible)
    }

    func testCategoryListDecodes() throws {
        let json = #"{"contents":[{"id":"c1","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z","nameJa":"A","isVisible":false}],"totalCount":1,"offset":0,"limit":100}"#.data(using: .utf8)!
        let r = try microCMSJSONDecoder.decode(ResponseContainer<ServiceAnnouncement.Category>.self, from: json)
        XCTAssertEqual(r.contents.first?.isVisible, false)
    }
}
