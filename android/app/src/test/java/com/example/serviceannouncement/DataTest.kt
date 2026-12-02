package com.example.serviceannouncement

import com.example.serviceannouncement.data.Announcement
import com.example.serviceannouncement.data.AnnouncementList
import com.example.serviceannouncement.data.AnnouncementList.State
import com.example.serviceannouncement.data.Category
import com.example.serviceannouncement.data.ContentLanguage
import com.example.serviceannouncement.data.ListResponse
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant

class DataTest {
    private val json = Json { ignoreUnknownKeys = true }

    @Test fun decodesMicroCmsResponse() {
        // Shape of a real response: trimmed fraction, optional fields absent, extra system fields.
        val body = """{"contents":[{"id":"a1","createdAt":"2026-11-15T02:08:44.822Z","updatedAt":"2026-11-17T15:20:41.95Z",
            "publishedAt":"2026-11-15T04:07:00Z","revisedAt":"2026-11-17T15:20:41.95Z","titleJa":"障害発生のお知らせ",
            "descriptionJa":"本文","isPinned":true,"category":{"id":"incident","nameJa":"障害情報","color":"#FF8800",
            "sortOrder":1,"isVisible":true}}],"totalCount":1,"offset":0,"limit":10}"""
        val a = json.decodeFromString<ListResponse<Announcement>>(body).contents.single()
        assertEquals("障害発生のお知らせ", a.titleJa)
        assertNull(a.titleEn)
        assertEquals(Instant.parse("2026-11-15T04:07:00Z"), a.displayDate)
        assertEquals(true, a.isPinned)
        assertEquals("incident", a.category.id)
    }

    @Test fun englishFallsBackToJapanese() {
        val a = announcement("a", titleEn = "")
        assertEquals("件名a", a.title(ContentLanguage.EN))
        assertEquals("Title", announcement("b", titleEn = "Title").title(ContentLanguage.EN))
        assertEquals("件名b", announcement("b", titleEn = "Title").title(ContentLanguage.JA))
        assertEquals(ContentLanguage.EN, ContentLanguage.of("en"))
        assertEquals(ContentLanguage.JA, ContentLanguage.of("ja"))
        assertEquals(ContentLanguage.JA, ContentLanguage.of("fr"))
    }

    @Test fun spanishFallsBackToEnglishThenJapanese() {
        val body = """{"id":"a","updatedAt":"2026-11-15T04:07:41.95Z","titleJa":"題","titleEn":"Title","titleEs":"Título",
            "descriptionJa":"本文","descriptionEn":"Body","descriptionEs":"",
            "category":{"id":"c","nameJa":"名前","nameEs":"Nombre"}}"""
        val a = json.decodeFromString<Announcement>(body)
        assertEquals("Título", a.title(ContentLanguage.ES))
        assertEquals("Body", a.description(ContentLanguage.ES)) // empty Spanish → English
        assertEquals("Nombre", a.category.name(ContentLanguage.ES))
        assertEquals("名前", a.category.name(ContentLanguage.EN)) // Spanish is not used for English
        assertEquals("Name", Category("c", "名前", nameEn = "Name").name(ContentLanguage.ES)) // no Spanish → English
        assertEquals("名前", Category("c", "名前", nameEn = "").name(ContentLanguage.ES)) // neither → Japanese
        assertEquals(ContentLanguage.ES, ContentLanguage.of("es"))
    }

    @Test fun colorAndContrast() {
        assertEquals(0x008800, Category("c", "c", color = "#008800").backgroundRgb)
        assertEquals(Category.FALLBACK_RGB, Category("c", "c", color = "red").backgroundRgb)
        assertEquals(Category.FALLBACK_RGB, Category("c", "c", color = "#00880").backgroundRgb)
        assertEquals(Category.FALLBACK_RGB, Category("c", "c").backgroundRgb)
        assertTrue(Category("c", "c", color = "#008000").usesWhiteText)   // green: white text
        assertTrue(Category("c", "c", color = "#008800").usesWhiteText)   // the sample "更新情報" (ratio 4.64)
        assertFalse(Category("c", "c", color = "#5AC8FA").usesWhiteText)  // light blue: black text
        assertFalse(Category("c", "c", color = "#FFFF00").usesWhiteText)
    }

    @Test fun visibleAnnouncementsPinnedFirstAndHiddenCategoriesDropped() {
        val pinned = announcement("p", category = "news", isPinned = true)
        val paged = listOf(announcement("1"), announcement("p", category = "news", isPinned = true), announcement("2", category = "hidden"), announcement("3"))
        val result = AnnouncementList.visibleAnnouncements(listOf(pinned), paged, setOf("event", "news"), emptySet())
        assertEquals(listOf("p", "1", "3"), result.map { it.id })
        // With a filter the server returns only matching pages; a pinned row outside the filter is not shown.
        val filtered = AnnouncementList.visibleAnnouncements(listOf(pinned), paged.filter { it.category.id == "event" }, setOf("event", "news"), setOf("event"))
        assertEquals(listOf("1", "3"), filtered.map { it.id })
    }

    @Test fun filtersQuery() {
        assertNull(AnnouncementList.filtersQuery(emptySet()))
        assertEquals("category[equals]a[or]category[equals]b", AnnouncementList.filtersQuery(listOf("a", "b")))
    }

    @Test fun listState() {
        assertEquals(State.Loaded, AnnouncementList.state(isFetching = true, didFail = true, hasResponse = true, visibleCount = 1))
        assertEquals(State.Loading, AnnouncementList.state(isFetching = true, didFail = false, hasResponse = false, visibleCount = 0))
        assertEquals(State.Failed, AnnouncementList.state(isFetching = false, didFail = true, hasResponse = true, visibleCount = 0))
        assertEquals(State.Empty, AnnouncementList.state(isFetching = false, didFail = false, hasResponse = true, visibleCount = 0))
    }
}

fun announcement(id: String, category: String = "event", isPinned: Boolean? = null, titleEn: String? = null) = Announcement(
    id = id, titleJa = "件名$id", titleEn = titleEn, descriptionJa = "本文$id", updatedAt = Instant.EPOCH,
    category = Category(category, category, isVisible = true), isPinned = isPinned,
)
