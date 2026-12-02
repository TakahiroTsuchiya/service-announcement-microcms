package com.example.serviceannouncement

import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.client.engine.mock.respondError
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.headersOf
import com.example.serviceannouncement.data.AnnouncementList.State
import com.example.serviceannouncement.data.AnnouncementRepository
import com.example.serviceannouncement.ui.AnnouncementListViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import androidx.lifecycle.viewmodel.initializer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class ViewModelTest {
    @Before fun setUp() = Dispatchers.setMain(UnconfinedTestDispatcher())
    @After fun tearDown() = Dispatchers.resetMain()

    private fun row(id: String, category: String) =
        """{"id":"$id","updatedAt":"2026-11-15T04:07:00Z","titleJa":"t$id","descriptionJa":"d","category":{"id":"$category","nameJa":"$category","isVisible":true}}"""

    @Test fun skipsPagesWithOnlyHiddenCategoriesAndSendsTheKey() = runTest {
        val keys = mutableListOf<String?>()
        val engine = MockEngine { request ->
            keys += request.headers["X-MICROCMS-API-KEY"]
            val offset = request.url.parameters["offset"]
            val body = when {
                request.url.encodedPath.endsWith("categories") -> """{"contents":[{"id":"event","nameJa":"イベント","isVisible":true}],"totalCount":1}"""
                request.url.parameters["filters"] == "isPinned[equals]true" -> """{"contents":[],"totalCount":0}"""
                offset == "0" -> """{"contents":[${row("h1", "hidden")}],"totalCount":2}"""  // page 1: only a hidden category
                else -> """{"contents":[${row("e1", "event")}],"totalCount":2}"""
            }
            respond(body, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        }
        val vm = AnnouncementListViewModel(AnnouncementRepository(engine, "example", "test-key"))
        vm.refresh().join()
        assertEquals(listOf("e1"), vm.uiState.value.announcements.map { it.id })
        assertEquals(State.Loaded, vm.uiState.value.state)
        assertEquals(setOf("test-key"), keys.toSet())
    }

    @Test fun pagesCategoriesAndOrdersAnnouncements() = runTest {
        val urls = mutableListOf<io.ktor.http.Url>()
        val engine = MockEngine { request ->
            urls += request.url
            val p = request.url.parameters
            val body = when {
                request.url.encodedPath.endsWith("categories") -> {  // one category per page, two in total
                    val id = if (p["offset"] == "0") "a" else "b"
                    """{"contents":[{"id":"$id","nameJa":"$id","isVisible":true}],"totalCount":2}"""
                }
                p["filters"] == "isPinned[equals]true" -> """{"contents":[],"totalCount":0}"""
                else -> """{"contents":[${row("1", "b")}],"totalCount":1}"""
            }
            respond(body, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        }
        val vm = AnnouncementListViewModel(AnnouncementRepository(engine, "example", "k"))
        vm.refresh().join()
        assertEquals(listOf("a", "b"), vm.uiState.value.visibleCategories.map { it.id })  // page 2 fetched
        assertEquals(listOf("1"), vm.uiState.value.announcements.map { it.id })             // its category is on page 2
        val orders = urls.filter { it.encodedPath.endsWith("announcements") }.map { it.parameters["orders"] }
        assertEquals(listOf("-publishedAt,-createdAt"), orders.distinct())
        // 20 per page for the list and the categories (#79); the one-shot pinned fetch keeps 100.
        val paged = urls.filter { it.parameters["filters"] != "isPinned[equals]true" }.map { it.parameters["limit"] }
        assertEquals(listOf("20"), paged.distinct())
    }

    @Test fun refreshClearsFilterOnHiddenCategoryAndRefetchesUnfiltered() = runTest {
        val engine = MockEngine { request ->
            val p = request.url.parameters
            val body = when {
                request.url.encodedPath.endsWith("categories") -> """{"contents":[{"id":"a","nameJa":"a","isVisible":true}],"totalCount":1}"""
                p["filters"] == "isPinned[equals]true" -> """{"contents":[],"totalCount":0}"""
                p["filters"] == "category[equals]h" -> """{"contents":[],"totalCount":0}"""  // filtered by the now-hidden "h"
                else -> """{"contents":[${row("1", "a")}],"totalCount":1}"""
            }
            respond(body, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        }
        val vm = AnnouncementListViewModel(AnnouncementRepository(engine, "example", "k"))
        vm.applyFilter(setOf("h")).join()
        assertEquals(emptySet<String>(), vm.uiState.value.filterIds)
        assertEquals(listOf("1"), vm.uiState.value.announcements.map { it.id })
    }

    @Test fun overlappingRefreshesFetchOnce() = runTest {
        var categoryRequests = 0
        val engine = MockEngine { request ->
            val body = when {
                request.url.encodedPath.endsWith("categories") -> { categoryRequests++; """{"contents":[{"id":"a","nameJa":"a","isVisible":true}],"totalCount":1}""" }
                request.url.parameters["filters"] == "isPinned[equals]true" -> """{"contents":[],"totalCount":0}"""
                else -> """{"contents":[${row("1", "a")}],"totalCount":1}"""
            }
            respond(body, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        }
        val vm = AnnouncementListViewModel(AnnouncementRepository(engine, "example", "k"))
        val first = vm.refresh()
        val second = vm.refresh()  // e.g. back in the foreground during launch
        second.join(); first.join()
        assertEquals(1, categoryRequests)
        assertEquals(false, vm.uiState.value.isFetching)
        assertEquals(listOf("1"), vm.uiState.value.announcements.map { it.id })
    }

    @Test fun nextPageFromTheOldFilterIsNotMixedIn() = runTest {
        val firstPage = (0 until 20).joinToString(",") { row("a$it", "a") }
        val engine = MockEngine { request ->
            val p = request.url.parameters
            val body = when {
                request.url.encodedPath.endsWith("categories") ->
                    """{"contents":[{"id":"a","nameJa":"a","isVisible":true},{"id":"b","nameJa":"b","isVisible":true}],"totalCount":2}"""
                p["filters"] == "isPinned[equals]true" -> """{"contents":[],"totalCount":0}"""
                p["filters"] == "category[equals]b" -> """{"contents":[${row("b1", "b")}],"totalCount":1}"""
                p["offset"] == "20" -> { kotlinx.coroutines.delay(300); """{"contents":[${row("old", "a")}],"totalCount":21}""" }
                else -> """{"contents":[$firstPage],"totalCount":21}"""
            }
            respond(body, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        }
        val vm = AnnouncementListViewModel(AnnouncementRepository(engine, "example", "k"))
        vm.refresh().join()
        vm.loadNextPage()  // still loading when the filter changes
        vm.applyFilter(setOf("b")).join()
        kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.Default) { kotlinx.coroutines.delay(500) }
        assertEquals(listOf("b1"), vm.uiState.value.announcements.map { it.id })
    }

    @Test fun clearingTheViewModelClosesTheHttpEngine() {
        val engine = MockEngine { respond("{}", HttpStatusCode.OK) }
        val store = androidx.lifecycle.ViewModelStore()
        val factory = androidx.lifecycle.viewmodel.viewModelFactory {
            initializer { AnnouncementListViewModel(AnnouncementRepository(engine, "example", "k")) }
        }
        androidx.lifecycle.ViewModelProvider.create(store, factory)[AnnouncementListViewModel::class]
        assertEquals(true, engine.coroutineContext[kotlinx.coroutines.Job]?.isActive)
        store.clear()  // what happens when the screen is finished for good
        kotlinx.coroutines.runBlocking { engine.coroutineContext[kotlinx.coroutines.Job]?.join() }
        assertEquals(false, engine.coroutineContext[kotlinx.coroutines.Job]?.isActive)
    }

    @Test fun failureShowsFailedState() = runTest {
        val vm = AnnouncementListViewModel(AnnouncementRepository(MockEngine { respondError(HttpStatusCode.Unauthorized) }, "example", "k"))
        vm.refresh().join()
        assertEquals(State.Failed, vm.uiState.value.state)
    }
}
