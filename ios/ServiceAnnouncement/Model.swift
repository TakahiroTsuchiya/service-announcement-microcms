import Foundation
import Observation

@MainActor
@Observable
final class Model {
    
    var contentsResponse: ResponseContainer<Announcement>?
    var categoriesResponse: ResponseContainer<Category>?
    var isFetching: Bool = false
    /// Set when the last fetch failed; cleared when the next one starts.
    var didFailToFetch = false
    /// When the last first-page fetch finished. Shown in debug builds for the CMS-change recordings (#10).
    var lastFetchedAt: Date?
    /// Category filter, by content ID (names and colors can change in the CMS; the ID does not).
    var filteredCategoryIDs: Set<String> = []
    /// All pinned announcements, fetched apart from the pages so they lead the list even when
    /// their page is not loaded yet.
    var pinnedAnnouncements: [Announcement] = []
    @ObservationIgnored private var isFetchingNextPage = false
    /// Bumped whenever the list is replaced (refresh, filter). A page fetched for an older list is dropped (#85).
    @ObservationIgnored private var listGeneration = 0
    @ObservationIgnored private let fetch: Fetch

    /// Sends a request; injected so tests can answer without the network.
    typealias Fetch = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    init(fetch: @escaping Fetch = { try await URLSession.shared.data(for: $0) }) {
        self.fetch = fetch
    }
    
    var isFilteredByCategory: Bool { !filteredCategoryIDs.isEmpty }

    enum ListState: Equatable { case loading, failed, empty, loaded }

    var listState: ListState {
        Model.listState(isFetching: isFetching, didFail: didFailToFetch,
                        hasResponse: contentsResponse != nil, visibleCount: visibleAnnouncements.count)
    }

    /// Rows already shown stay visible even if a later page fails.
    static func listState(isFetching: Bool, didFail: Bool, hasResponse: Bool, visibleCount: Int) -> ListState {
        if visibleCount > 0 { return .loaded }  // a refresh keeps the current rows on screen
        if isFetching { return .loading }
        if didFail { return .failed }
        return hasResponse ? .empty : .loading
    }

    /// Categories to show, in API order (`sortOrder` ascending). The query already filters on
    /// `isVisible`; the check here keeps a hidden category out even if the response includes one.
    var visibleCategories: [Category] {
        (categoriesResponse?.contents ?? []).filter { $0.isVisible == true }
    }

    /// Fetched announcements whose category is one of `visibleCategories` (and the category filter),
    /// pinned ones first.
    var visibleAnnouncements: [Announcement] {
        let filteredIDs = filteredCategoryIDs
        let pinned = pinnedAnnouncements.filter { filteredIDs.isEmpty || filteredIDs.contains($0.category.id) }
        let pinnedIDs = Set(pinned.map(\.id))
        let paged = (contentsResponse?.contents ?? []).filter { !pinnedIDs.contains($0.id) }
        return Model.visibleAnnouncements(pinned + paged, visibleCategoryIDs: Set(visibleCategories.map(\.id)))
    }

    /// Items per request when paging announcements and categories (#79).
    static let pageSize = 20

    static func categoriesQueryItems(offset: Int = 0) -> [URLQueryItem] {
        [
            .init(name: "offset", value: String(offset)),
            .init(name: "limit", value: String(pageSize)),
            .init(name: "orders", value: "sortOrder"),
            .init(name: "filters", value: "isVisible[equals]true"),
        ]
    }

    /// Drops announcements whose category is not in `visibleCategoryIDs`, then moves pinned ones to
    /// the top (stable: order within pinned and within unpinned is kept).
    /// Done client-side because microCMS cannot filter on a referenced content's fields.
    static func visibleAnnouncements(_ announcements: [Announcement], visibleCategoryIDs: Set<String>) -> [Announcement] {
        let visible = announcements.filter { visibleCategoryIDs.contains($0.category.id) }
        return visible.filter { $0.isPinned == true } + visible.filter { $0.isPinned != true }
    }

    /// Newest published first. `createdAt` breaks ties (bulk publishing gives many the same `publishedAt`);
    /// it is also what microCMS returns without `orders`, so the list looks the same as before.
    static let announcementOrders = "-publishedAt,-createdAt"

    static let pinnedQueryItems: [URLQueryItem] = [
        .init(name: "limit", value: "100"),
        .init(name: "orders", value: announcementOrders),
        .init(name: "filters", value: "isPinned[equals]true"),
    ]
    
    /// Launch, pull to refresh, back in the foreground and "Reload" all come here. One at a time (#86):
    /// a second call while one runs returns at once, so they cannot interleave or end the spinner early.
    func fetchFirstContents() async {
        guard !isFetching else { return }
        isFetching = true
        didFailToFetch = false
        defer { isFetching = false }
        listGeneration += 1
        let generation = listGeneration

        do {
            async let fetchContentsTask = fetchAnnouncements(offset: 0)
            async let fetchCategoriesTask = fetchCategories()
            async let fetchPinnedTask = fetchPinned()

            let contents = try await fetchContentsTask
            let categories = try await fetchCategoriesTask
            let pinned = await fetchPinnedTask
            guard generation == listGeneration else { return }  // the filter changed meanwhile
            contentsResponse = contents
            categoriesResponse = categories
            pinnedAnnouncements = pinned
            // A filtered category may have been hidden in the CMS; it is no longer in the sheet, so the
            // user could not clear it. Drop it, and refetch the first page if the filter changed (#84).
            let kept = filteredCategoryIDs.intersection(visibleCategories.map(\.id))
            if kept != filteredCategoryIDs {
                filteredCategoryIDs = kept
                let unfiltered = try await fetchAnnouncements(offset: 0)
                guard generation == listGeneration else { return }
                contentsResponse = unfiltered
            }
            try await fetchUntilVisibleCountExceeds(0)
            lastFetchedAt = Date()
        } catch {
            didFailToFetch = true
        }
    }
    
    private func fetchAnnouncements(offset: Int) async throws -> ResponseContainer<Announcement> {
        var components = endpoint("announcements")
        components.queryItems = [
            .init(name: "offset", value: String(offset)),
            .init(name: "limit", value: String(Model.pageSize)),
            .init(name: "orders", value: Model.announcementOrders),
        ]
        
        if isFilteredByCategory {
            components.queryItems?.append(URLQueryItem(name: "filters", value: Model.filtersQuery(filteredCategoryIDs)))
        }
        
        return try await get(components)
    }
    
    /// All pages (`pageSize` per request), so no category is dropped however many there are.
    private func fetchCategories() async throws -> ResponseContainer<Category> {
        var contents: [Category] = []
        var totalCount = 0
        repeat {
            var components = endpoint("categories")
            components.queryItems = Model.categoriesQueryItems(offset: contents.count)
            let page: ResponseContainer<Category> = try await get(components)
            totalCount = page.totalCount
            if page.contents.isEmpty { break }
            contents += page.contents
        } while contents.count < totalCount
        return ResponseContainer(contents: contents, totalCount: totalCount)
    }

    /// Not fatal: without it, pinned rows still lead among the loaded pages.
    private func fetchPinned() async -> [Announcement] {
        var components = endpoint("announcements")
        components.queryItems = Model.pinnedQueryItems
        let response: ResponseContainer<Announcement>? = try? await get(components)
        return response?.contents ?? []
    }

    private func endpoint(_ api: String) -> URLComponents {
        URLComponents(string: "https://\(microCMSServiceDomain).microcms.io/api/v1/\(api)")!
    }

    private func get<T: Decodable>(_ components: URLComponents) async throws -> T {
        var request = URLRequest(url: components.url!)
        request.addValue(microCMSAPIKey.value, forHTTPHeaderField: microCMSAPIKey.key)

        let (data, response) = try await fetch(request)
        guard let status = (response as? HTTPURLResponse)?.statusCode, (200..<300).contains(status) else {
            throw AppError.invalidStatusCode
        }
        return try microCMSJSONDecoder.decode(T.self, from: data)
    }
    
    func fetchFilteredNews() async {
        didFailToFetch = false
        listGeneration += 1
        let generation = listGeneration
        do {
            contentsResponse = nil
            let first = try await fetchAnnouncements(offset: 0)
            guard generation == listGeneration else { return }  // the filter changed again meanwhile
            contentsResponse = first
            try await fetchUntilVisibleCountExceeds(0)
        } catch {
            didFailToFetch = true
        }
    }
    
    func fetchNextNews() async {
        // The last row's onAppear can fire again while a page is loading; one fetch at a time.
        guard !isFetchingNextPage else { return }
        isFetchingNextPage = true
        defer { isFetchingNextPage = false }
        do {
            try await fetchUntilVisibleCountExceeds(visibleAnnouncements.count)
        } catch {
            // ponytail: a failed next page is silent (rows already shown stay); add a footer retry if users hit it
            didFailToFetch = true
        }
    }

    /// Fetches further pages until the visible list grows past `count` or everything is loaded.
    /// A page can consist only of hidden-category rows; without this, paging (triggered by the
    /// last visible row appearing) would stall there.
    private func fetchUntilVisibleCountExceeds(_ count: Int) async throws {
        while let current = contentsResponse,
              !visibleCategories.isEmpty,
              visibleAnnouncements.count <= count,
              current.contents.count < current.totalCount {
            let generation = listGeneration
            let response = try await fetchAnnouncements(offset: current.contents.count)
            guard generation == listGeneration else { return }  // fetched for a list that has been replaced
            if response.contents.isEmpty { break }
            contentsResponse?.contents.append(contentsOf: response.contents)
        }
    }
    
    /// `category[equals]a[or]category[equals]b` (sorted, so the same filter gives the same query).
    static func filtersQuery(_ categoryIDs: Set<String>) -> String {
        categoryIDs.sorted().map { "category[equals]\($0)" }.joined(separator: "[or]")
    }
}
