import XCTest
@testable import ServiceAnnouncement

/// T3 受け入れテスト。T1・T2 のテストも併せて通ること。
@MainActor
final class AcceptanceT3Tests: XCTestCase {
    private func announcement(titleEn: String?, descriptionEn: String?, nameEn: String?) throws -> Announcement {
        func kv(_ k: String, _ v: String?) -> String { v.map { ",\"\(k)\":\"\($0)\"" } ?? "" }
        let json = """
        {"id":"a","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z",
         "titleJa":"件名","descriptionJa":"本文"\(kv("titleEn", titleEn))\(kv("descriptionEn", descriptionEn)),
         "category":{"id":"c","createdAt":"2026-11-15T00:00:00.000Z","updatedAt":"2026-11-15T00:00:00.000Z","nameJa":"イベント"\(kv("nameEn", nameEn))}}
        """.data(using: .utf8)!
        return try microCMSJSONDecoder.decode(Announcement.self, from: json)
    }

    func testEnglishPreferredWhenPresent() throws {
        let a = try announcement(titleEn: "Title", descriptionEn: "Body", nameEn: "Event")
        XCTAssertEqual(a.localizedTitle(preferringEnglish: true), "Title")
        XCTAssertEqual(a.localizedDescription(preferringEnglish: true), "Body")
        XCTAssertEqual(a.category.localizedName(preferringEnglish: true), "Event")
    }

    func testFallsBackToJapaneseWhenEnglishMissingOrEmpty() throws {
        let missing = try announcement(titleEn: nil, descriptionEn: nil, nameEn: nil)
        XCTAssertEqual(missing.localizedTitle(preferringEnglish: true), "件名")
        XCTAssertEqual(missing.localizedDescription(preferringEnglish: true), "本文")
        XCTAssertEqual(missing.category.localizedName(preferringEnglish: true), "イベント")
        let empty = try announcement(titleEn: "", descriptionEn: "", nameEn: "")
        XCTAssertEqual(empty.localizedTitle(preferringEnglish: true), "件名")
        XCTAssertEqual(empty.category.localizedName(preferringEnglish: true), "イベント")
    }

    func testJapaneseWhenNotPreferringEnglish() throws {
        let a = try announcement(titleEn: "Title", descriptionEn: "Body", nameEn: "Event")
        XCTAssertEqual(a.localizedTitle(preferringEnglish: false), "件名")
        XCTAssertEqual(a.category.localizedName(preferringEnglish: false), "イベント")
    }
}
