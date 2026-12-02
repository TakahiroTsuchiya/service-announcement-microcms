import XCTest
@testable import ServiceAnnouncement

final class DecodingTests: XCTestCase {
    /// Shape of a microCMS list response (unknown keys such as createdAt are ignored).
    func testDecodesAnnouncementListResponse() throws {
        let json = """
        {
          "contents": [
            {
              "id": "sample-1",
              "createdAt": "2023-05-17T07:00:00.000Z",
              "updatedAt": "2023-05-17T07:14:51.123Z",
              "publishedAt": "2023-05-17T07:14:51.123Z",
              "titleJa": "メンテナンスのお知らせ",
              "descriptionJa": "本文",
              "category": {
                "id": "maintenance",
                "createdAt": "2023-05-01T00:00:00.000Z",
                "updatedAt": "2023-05-01T00:00:00.000Z",
                "nameJa": "メンテナンス"
              }
            }
          ],
          "totalCount": 1,
          "offset": 0,
          "limit": 10
        }
        """.data(using: .utf8)!

        let response = try microCMSJSONDecoder.decode(ResponseContainer<Announcement>.self, from: json)

        XCTAssertEqual(response.totalCount, 1)
        let item = try XCTUnwrap(response.contents.first)
        XCTAssertEqual(item.id, "sample-1")
        XCTAssertEqual(item.titleJa, "メンテナンスのお知らせ")
        XCTAssertEqual(item.category, Category(id: "maintenance", nameJa: "メンテナンス"))
        XCTAssertEqual(item.updatedAt.timeIntervalSince1970, 1684307691.123, accuracy: 0.001)
        XCTAssertEqual(item.displayDate, item.publishedAt)
    }

    func testDisplayDatePrefersPublishedAt() {
        let edited = Date(timeIntervalSince1970: 2_000)
        let published = Date(timeIntervalSince1970: 1_000)
        let category = Category(id: "c", nameJa: "C")
        XCTAssertEqual(Announcement(id: "a", titleJa: "t", descriptionJa: "d", updatedAt: edited,
                                    publishedAt: published, category: category).displayDate, published)
        XCTAssertEqual(Announcement(id: "b", titleJa: "t", descriptionJa: "d", updatedAt: edited,
                                    category: category).displayDate, edited)
    }

    /// Real `categories` shape: optional keys are simply absent; one item carries all of them.
    func testDecodesCategoryListWithMissingOptionalKeys() throws {
        let json = """
        {
          "contents": [
            { "id": "a", "updatedAt": "2026-11-15T08:57:26.301Z", "nameJa": "更新情報" },
            { "id": "b", "nameJa": "イベント", "nameEn": "Events", "color": "#FF8800", "sortOrder": 700, "isVisible": true }
          ],
          "totalCount": 2,
          "offset": 0,
          "limit": 100
        }
        """.data(using: .utf8)!

        let response = try microCMSJSONDecoder.decode(ResponseContainer<ServiceAnnouncement.Category>.self, from: json)

        XCTAssertEqual(response.totalCount, 2)
        XCTAssertEqual(response.contents[0], Category(id: "a", nameJa: "更新情報"))
        XCTAssertEqual(response.contents[1], Category(id: "b", nameJa: "イベント", nameEn: "Events", color: "#FF8800", sortOrder: 700, isVisible: true))
    }

    /// microCMS trims trailing zeros of the fraction, e.g. ".95Z"; whole seconds have no fraction at all.
    func testDecodesDatesWithShortOrNoFraction() throws {
        let dates = try microCMSJSONDecoder.decode([Date].self, from: Data(#"["2026-11-15T04:07:41.95Z","2026-11-15T04:07:41Z"]"#.utf8))
        XCTAssertEqual(dates[0].timeIntervalSince(dates[1]), 0.95, accuracy: 0.001)
    }

    func testDecodesOptionalEnglishFields() throws {
        let json = Data(#"""
        [{ "id": "1", "updatedAt": "2026-11-15T04:07:41.95Z", "titleJa": "題", "titleEn": "Title", "descriptionJa": "本文",
           "category": { "id": "c", "nameJa": "名前" } },
         { "id": "2", "updatedAt": "2026-11-15T04:07:41.95Z", "titleJa": "題", "descriptionJa": "本文", "descriptionEn": "",
           "category": { "id": "c", "nameJa": "名前" } }]
        """#.utf8)
        let items = try microCMSJSONDecoder.decode([Announcement].self, from: json)
        XCTAssertEqual(items[0].titleEn, "Title")
        XCTAssertNil(items[0].descriptionEn)
        XCTAssertNil(items[1].titleEn)
        XCTAssertEqual(items[1].descriptionEn, "")
    }

    func testLocalizedTextFallsBackToJapanese() {
        let category = ServiceAnnouncement.Category(id: "c", nameJa: "名前", nameEn: "Name")
        let a = Announcement(id: "1", titleJa: "題", titleEn: "Title", descriptionJa: "本文", descriptionEn: "",
                             updatedAt: Date(), category: category)
        XCTAssertEqual(a.localizedTitle(in: .en), "Title")
        XCTAssertEqual(a.localizedTitle(in: .ja), "題")
        XCTAssertEqual(a.localizedDescription(in: .en), "本文") // empty English
        XCTAssertEqual(category.localizedName(in: .en), "Name")
        XCTAssertEqual(category.localizedName(in: .ja), "名前")
        XCTAssertEqual(ServiceAnnouncement.Category(id: "c", nameJa: "名前").localizedName(in: .en), "名前") // nil English
        XCTAssertEqual(Locale(identifier: "en_JP").contentLanguage, .en)
        XCTAssertEqual(Locale(identifier: "ja_JP").contentLanguage, .ja)
    }

    func testSpanishFieldsDecodeAndFallBackToEnglishThenJapanese() throws {
        let json = Data(#"""
        { "id": "1", "updatedAt": "2026-11-15T04:07:41.95Z", "titleJa": "題", "titleEn": "Title", "titleEs": "Título",
          "descriptionJa": "本文", "descriptionEn": "Body", "descriptionEs": "",
          "category": { "id": "c", "nameJa": "名前", "nameEs": "Nombre" } }
        """#.utf8)
        let a = try microCMSJSONDecoder.decode(Announcement.self, from: json)
        XCTAssertEqual(a.localizedTitle(in: .es), "Título")
        XCTAssertEqual(a.localizedDescription(in: .es), "Body") // empty Spanish → English
        XCTAssertEqual(a.category.localizedName(in: .es), "Nombre")
        XCTAssertEqual(a.category.localizedName(in: .en), "名前") // Spanish is not used for English
        XCTAssertEqual(ServiceAnnouncement.Category(id: "c", nameJa: "名前", nameEn: "Name").localizedName(in: .es), "Name") // no Spanish → English
        XCTAssertEqual(ServiceAnnouncement.Category(id: "c", nameJa: "名前", nameEn: "").localizedName(in: .es), "名前") // neither → Japanese
        XCTAssertEqual(Locale(identifier: "es_ES").contentLanguage, .es)
        XCTAssertEqual(Locale(identifier: "es_MX").contentLanguage, .es)
        XCTAssertEqual(Locale(identifier: "fr_FR").contentLanguage, .ja)
    }

    func testUIStringsExistInEveryLanguage() throws {
        let bundle = Bundle(for: Model.self)
        for lang in ["en", "ja", "es"] {
            let path = try XCTUnwrap(bundle.path(forResource: "Localizable", ofType: "strings", inDirectory: nil, forLocalization: lang))
            let table = try XCTUnwrap(NSDictionary(contentsOfFile: path) as? [String: String])
            XCTAssertEqual(Set(table.keys), ["キャンセル", "完了", "フィルター", "microCMS for お知らせ",
                                           "お知らせを取得できませんでした", "再読み込み", "お知らせはありません", "固定", "お知らせを選んでください"], lang)
        }
    }
}
