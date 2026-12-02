import XCTest
@testable import ServiceAnnouncement

@MainActor
final class CategoryDisplayTests: XCTestCase {
    private func category(_ color: String?, id: String = "c") -> ServiceAnnouncement.Category {
        .init(id: id, nameJa: "名前", color: color)
    }

    func testBackgroundRGBParsesHex() {
        XCTAssertEqual(category("#FF0000").backgroundRGB, RGB(red: 1, green: 0, blue: 0))
        let rgb = category("#ff8800").backgroundRGB
        XCTAssertEqual(rgb.red, 1)
        XCTAssertEqual(rgb.green, 136.0 / 255, accuracy: 1e-9)
        XCTAssertEqual(rgb.blue, 0)
    }

    func testBackgroundRGBFallsBackOnMissingOrMalformed() {
        let fallback = RGB(red: 0, green: 0.478, blue: 1)
        for color in [nil, "", "FF8800", "#FF880", "#FF88000", "#GG8800", "#+12345", "#-12345",
                      " #FF8800", "#FF8800\n", "#F80", "#１２３４５６", "red"] {
            XCTAssertEqual(category(color).backgroundRGB, fallback, "\(color ?? "nil")")
        }
    }

    func testUsesWhiteTextFollowsWCAGContrast() {
        XCTAssertTrue(category("#000000").usesWhiteText)
        XCTAssertFalse(category("#FFFFFF").usesWhiteText)
        XCTAssertFalse(category("#FFCC00").usesWhiteText)
        XCTAssertTrue(category("#0000FF").usesWhiteText)
        // Either side of 4.5:1 against white: #767676 is 4.54, #777777 is 4.48.
        XCTAssertTrue(category("#767676").usesWhiteText)
        XCTAssertFalse(category("#777777").usesWhiteText)
        // The fallback blue is about 4.0:1 against white, so it gets black text.
        XCTAssertFalse(category(nil).usesWhiteText)
    }

    func testCategoriesQueryItems() {
        let items = Model.categoriesQueryItems()
        XCTAssertTrue(items.contains(URLQueryItem(name: "orders", value: "sortOrder")))
        XCTAssertTrue(items.contains(URLQueryItem(name: "filters", value: "isVisible[equals]true")))
    }

    func testVisibleAnnouncementsDropsUnmatchedCategoriesAndKeepsOrder() {
        let announcements = ["a", "hidden", "b", "a", "unknown"].enumerated().map { index, categoryID in
            Announcement(id: "\(index)", titleJa: "t", descriptionJa: "d", updatedAt: Date(timeIntervalSince1970: 0),
                         category: category(nil, id: categoryID))
        }
        let visible = Model.visibleAnnouncements(announcements, visibleCategoryIDs: ["a", "b"])
        XCTAssertEqual(visible.map(\.id), ["0", "2", "3"])
        XCTAssertEqual(Model.visibleAnnouncements(announcements, visibleCategoryIDs: []), [])
    }

    func testModelHidesCategoriesThatAreNotVisible() {
        let model = Model()
        model.categoriesResponse = .init(contents: [
            .init(id: "a", nameJa: "A", sortOrder: 1, isVisible: true),
            .init(id: "b", nameJa: "B", sortOrder: 2, isVisible: false),
            .init(id: "c", nameJa: "C", sortOrder: 3),
        ], totalCount: 3)
        XCTAssertEqual(model.visibleCategories.map(\.id), ["a"])
    }

    func testListState() {
        func state(_ fetching: Bool, _ failed: Bool, _ response: Bool, _ visible: Int) -> Model.ListState {
            Model.listState(isFetching: fetching, didFail: failed, hasResponse: response, visibleCount: visible)
        }
        XCTAssertEqual(state(true, false, false, 0), .loading)
        XCTAssertEqual(state(false, false, false, 0), .loading)  // filter changed, response cleared
        XCTAssertEqual(state(false, true, false, 0), .failed)
        XCTAssertEqual(state(true, true, false, 0), .loading)
        XCTAssertEqual(state(false, false, true, 0), .empty)
        XCTAssertEqual(state(false, false, true, 3), .loaded)
        XCTAssertEqual(state(false, true, true, 3), .loaded)     // next page failed: keep rows
        XCTAssertEqual(state(true, false, true, 3), .loaded)     // pull to refresh: keep rows
    }

    private func announcement(_ id: String, _ categoryID: String = "a", pinned: Bool? = nil) -> Announcement {
        Announcement(id: id, titleJa: "t", descriptionJa: "d", updatedAt: Date(timeIntervalSince1970: 0),
                     category: category(nil, id: categoryID), isPinned: pinned)
    }

    func testPinnedFirstStableAndHiddenCategoryStillDropped() {
        let list = [announcement("0"), announcement("1", pinned: true), announcement("2", pinned: false),
                    announcement("3", "hidden", pinned: true), announcement("4", pinned: true)]
        XCTAssertEqual(Model.visibleAnnouncements(list, visibleCategoryIDs: ["a"]).map(\.id), ["1", "4", "0", "2"])
    }

    func testIsPinnedDecodesMissingNullAndValue() throws {
        func decode(_ extra: String) throws -> Announcement {
            let json = """
            {"id":"x","updatedAt":"2026-11-15T00:00:00.000Z","titleJa":"t","descriptionJa":"d",
             "category":{"id":"c","nameJa":"n"}\(extra)}
            """
            return try microCMSJSONDecoder.decode(Announcement.self, from: Data(json.utf8))
        }
        XCTAssertNil(try decode("").isPinned)
        XCTAssertNil(try decode(",\"isPinned\":null").isPinned)
        XCTAssertEqual(try decode(",\"isPinned\":true").isPinned, true)
    }

    func testModelPutsSeparatelyFetchedPinnedFirstRespectingFilters() {
        let model = Model()
        model.categoriesResponse = .init(contents: [.init(id: "a", nameJa: "A", isVisible: true),
                                                    .init(id: "b", nameJa: "B", isVisible: true)], totalCount: 2)
        // "p" is pinned but on a page not loaded yet; "q" is pinned and also in the loaded page.
        model.pinnedAnnouncements = [announcement("q", pinned: true), announcement("p", "b", pinned: true)]
        model.contentsResponse = .init(contents: [announcement("0"), announcement("q", pinned: true), announcement("1")],
                                       totalCount: 20)
        XCTAssertEqual(model.visibleAnnouncements.map(\.id), ["q", "p", "0", "1"])
        model.filteredCategoryIDs = ["a"]
        XCTAssertEqual(model.visibleAnnouncements.map(\.id), ["q", "0", "1"])
        XCTAssertEqual(Model.pinnedQueryItems.first { $0.name == "filters" }?.value, "isPinned[equals]true")
    }

    // MARK: - Fetching with a stubbed network (#44)

    /// Answers each request from `respond(path, query)`; records the URLs it saw.
    private final class StubNetwork: @unchecked Sendable {
        private let lock = NSLock()
        private var seen: [URL] = []
        let respond: @Sendable (String, [String: String]) -> (Int, String)
        init(_ respond: @escaping @Sendable (String, [String: String]) -> (Int, String)) { self.respond = respond }
        var urls: [URL] { lock.withLock { seen } }
        var fetch: Model.Fetch {
            { [self] request in
                let url = request.url!
                lock.withLock { seen.append(url) }
                let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
                let query = Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { a, _ in a })
                let (status, body) = respond(url.lastPathComponent, query)
                return (Data(body.utf8), HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!)
            }
        }
    }

    nonisolated private static func row(_ id: String, _ category: String) -> String {
        #"{"id":"\#(id)","updatedAt":"2026-11-15T00:00:00Z","titleJa":"t","descriptionJa":"d","category":{"id":"\#(category)","nameJa":"n","isVisible":true}}"#
    }

    func testFetchPagesCategoriesAndOrdersAnnouncements() async {
        let network = StubNetwork { path, query in
            switch path {
            case "categories":  // one category per page, two in total
                let offset = Int(query["offset"] ?? "0") ?? 0
                let id = offset == 0 ? "a" : "b"
                return (200, #"{"contents":[{"id":"\#(id)","nameJa":"\#(id)","isVisible":true}],"totalCount":2}"#)
            default:
                if query["filters"] == "isPinned[equals]true" { return (200, #"{"contents":[],"totalCount":0}"#) }
                return (200, #"{"contents":[\#(Self.row("1", "b"))],"totalCount":1}"#)
            }
        }
        let model = Model(fetch: network.fetch)
        await model.fetchFirstContents()
        XCTAssertEqual(model.visibleCategories.map(\.id), ["a", "b"])  // the second page was fetched
        XCTAssertEqual(model.visibleAnnouncements.map(\.id), ["1"])    // its category is on page 2
        XCTAssertEqual(model.listState, .loaded)
        let announcementQueries = network.urls.filter { $0.lastPathComponent == "announcements" }.map(\.query)
        XCTAssertTrue(announcementQueries.allSatisfy { $0?.contains("orders=-publishedAt,-createdAt") == true }, "\(announcementQueries)")
        // 20 per page for the list and the categories (#79); the one-shot pinned fetch keeps 100.
        let pagedQueries = network.urls.map(\.query).filter { $0?.contains("isPinned") != true }
        XCTAssertTrue(pagedQueries.allSatisfy { $0?.contains("limit=20") == true }, "\(pagedQueries)")
    }

    func testFetchFailureShowsFailedState() async {
        let model = Model(fetch: StubNetwork { _, _ in (401, #"{"message":"Unauthorized"}"#) }.fetch)
        await model.fetchFirstContents()
        XCTAssertEqual(model.listState, .failed)
    }

    // MARK: - Filter on categories that change in the CMS (#84)

    func testRefreshClearsFilterOnHiddenCategoryAndRefetchesUnfiltered() async {
        let network = StubNetwork { path, query in
            if path == "categories" { return (200, #"{"contents":[{"id":"a","nameJa":"a","isVisible":true}],"totalCount":1}"#) }
            if query["filters"] == "isPinned[equals]true" { return (200, #"{"contents":[],"totalCount":0}"#) }
            // Filtered by the now-hidden "h": nothing visible. Unfiltered: one row in "a".
            if query["filters"] == "category[equals]h" { return (200, #"{"contents":[],"totalCount":0}"#) }
            return (200, #"{"contents":[\#(Self.row("1", "a"))],"totalCount":1}"#)
        }
        let model = Model(fetch: network.fetch)
        model.filteredCategoryIDs = ["h"]
        await model.fetchFirstContents()
        XCTAssertEqual(model.filteredCategoryIDs, [])
        XCTAssertEqual(model.visibleAnnouncements.map(\.id), ["1"])
    }

    func testFilterSheetComparesByIDSoARenamedCategoryStaysChecked() {
        let renamed = ServiceAnnouncement.Category(id: "a", nameJa: "新しい名前", color: "#000000", isVisible: true)
        let sheet = CategoryFilterView(categories: [renamed], selectedIDs: ["a"], onCommit: { _ in })
        XCTAssertTrue(sheet.selectedIDs.contains(renamed.id))
    }

    // MARK: - One refresh at a time (#86)

    func testOverlappingRefreshesFetchOnce() async {
        let network = StubNetwork { path, query in
            if path == "categories" { return (200, #"{"contents":[{"id":"a","nameJa":"a","isVisible":true}],"totalCount":1}"#) }
            if query["filters"] == "isPinned[equals]true" { return (200, #"{"contents":[],"totalCount":0}"#) }
            return (200, #"{"contents":[\#(Self.row("1", "a"))],"totalCount":1}"#)
        }
        let model = Model(fetch: network.fetch)
        async let first: Void = model.fetchFirstContents()
        async let second: Void = model.fetchFirstContents()  // e.g. back in the foreground during launch
        _ = await (first, second)
        XCTAssertEqual(network.urls.filter { $0.lastPathComponent == "categories" }.count, 1)
        XCTAssertFalse(model.isFetching)
        XCTAssertEqual(model.visibleAnnouncements.map(\.id), ["1"])
    }

    // MARK: - A page for a replaced list is dropped (#85)

    func testNextPageFromTheOldFilterIsNotMixedIn() async throws {
        let firstPage = (0..<20).map { Self.row("a\($0)", "a") }.joined(separator: ",")
        let model = Model(fetch: { request in
            let url = request.url!
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let value = { (name: String) in query.first { $0.name == name }?.value }
            let body: String
            if url.lastPathComponent == "categories" {
                body = #"{"contents":[{"id":"a","nameJa":"a","isVisible":true},{"id":"b","nameJa":"b","isVisible":true}],"totalCount":2}"#
            } else if value("filters") == "isPinned[equals]true" {
                body = #"{"contents":[],"totalCount":0}"#
            } else if value("filters") == "category[equals]b" {
                body = #"{"contents":[\#(Self.row("b1", "b"))],"totalCount":1}"#
            } else if value("offset") == "20" {
                try await Task.sleep(for: .milliseconds(300))  // still loading when the filter changes
                body = #"{"contents":[\#(Self.row("old", "a"))],"totalCount":21}"#
            } else {
                body = #"{"contents":[\#(firstPage)],"totalCount":21}"#
            }
            return (Data(body.utf8), HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        })
        await model.fetchFirstContents()
        async let nextPage: Void = model.fetchNextNews()
        try await Task.sleep(for: .milliseconds(50))
        model.filteredCategoryIDs = ["b"]
        await model.fetchFilteredNews()
        await nextPage
        XCTAssertEqual(model.visibleAnnouncements.map(\.id), ["b1"])
    }

    func testFiltersQuery() {
        XCTAssertEqual(Model.filtersQuery(["b", "a"]), "category[equals]a[or]category[equals]b")
        XCTAssertEqual(Model.filtersQuery(["a"]), "category[equals]a")
    }
}
