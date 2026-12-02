package com.example.serviceannouncement.data

import io.ktor.client.HttpClient
import io.ktor.client.call.body
import io.ktor.client.engine.HttpClientEngine
import io.ktor.client.plugins.contentnegotiation.ContentNegotiation
import io.ktor.client.plugins.defaultRequest
import io.ktor.client.request.get
import io.ktor.client.request.header
import io.ktor.client.request.parameter
import io.ktor.serialization.kotlinx.json.json
import kotlinx.serialization.json.Json

/**
 * Data layer: microCMS content API (GET only). The key ships inside the app and is extractable, so it must be GET-only.
 * ponytail: repository and remote data source in one class; split them when a local cache is added.
 */
class AnnouncementRepository(private val engine: HttpClientEngine, serviceDomain: String, apiKey: String) : AutoCloseable {
    private val client = HttpClient(engine) {
        expectSuccess = true
        install(ContentNegotiation) { json(Json { ignoreUnknownKeys = true }) }
        defaultRequest {
            url("https://$serviceDomain.microcms.io/api/v1/")
            header("X-MICROCMS-API-KEY", apiKey)
        }
    }

    suspend fun announcements(offset: Int, filters: String?): ListResponse<Announcement> =
        client.get("announcements") {
            parameter("offset", offset)
            parameter("limit", PAGE_SIZE)
            parameter("orders", ORDERS)
            filters?.let { parameter("filters", it) }
        }.body()

    suspend fun pinnedAnnouncements(): ListResponse<Announcement> =
        client.get("announcements") {
            parameter("limit", 100)
            parameter("orders", ORDERS)
            parameter("filters", "isPinned[equals]true")
        }.body()

    /** Visible categories in `sortOrder` order. All pages ([PAGE_SIZE] per request), so none are dropped however many there are. */
    suspend fun categories(): ListResponse<Category> {
        val contents = mutableListOf<Category>()
        var totalCount: Int
        do {
            val page: ListResponse<Category> = client.get("categories") {
                parameter("offset", contents.size)
                parameter("limit", PAGE_SIZE)
                parameter("orders", "sortOrder")
                parameter("filters", "isVisible[equals]true")
            }.body()
            totalCount = page.totalCount
            if (page.contents.isEmpty()) break
            contents += page.contents
        } while (contents.size < totalCount)
        return ListResponse(contents, totalCount)
    }

    /** The client does not own an engine passed in, so both are closed here. */
    override fun close() {
        client.close()
        engine.close()
    }

    companion object {
        /** Items per request when paging announcements and categories (#79). */
        const val PAGE_SIZE = 20
        /**
         * Newest published first. `createdAt` breaks ties (bulk publishing gives many the same `publishedAt`);
         * it is also what microCMS returns without `orders`, so the list looks the same as before.
         */
        const val ORDERS = "-publishedAt,-createdAt"
    }
}
