package com.example.serviceannouncement.data

/** Pure list rules shared by the ViewModel and its tests (same rules as the iOS `Model`). */
object AnnouncementList {

    /** Categories to show: the query already filters on `isVisible`; this keeps a hidden one out anyway. */
    fun visibleCategories(categories: List<Category>) = categories.filter { it.isVisible == true }

    /**
     * Pinned first (all of them, fetched apart from the pages), then the loaded pages; only announcements
     * whose category is visible and, if a filter is set, selected. microCMS cannot filter on a referenced
     * content's fields, so this is done here.
     */
    fun visibleAnnouncements(
        pinned: List<Announcement>,
        paged: List<Announcement>,
        visibleCategoryIds: Set<String>,
        filterIds: Set<String>,
    ): List<Announcement> {
        val pinnedShown = pinned.filter { filterIds.isEmpty() || it.category.id in filterIds }
        val pinnedIds = pinnedShown.map { it.id }.toSet()
        val visible = (pinnedShown + paged.filter { it.id !in pinnedIds })
            .filter { it.category.id in visibleCategoryIds }
        return visible.filter { it.isPinned == true } + visible.filter { it.isPinned != true }
    }

    /** `category[equals]a[or]category[equals]b`, or null when no filter is set. */
    fun filtersQuery(filterIds: Collection<String>): String? =
        filterIds.takeIf { it.isNotEmpty() }?.joinToString("[or]") { "category[equals]$it" }

    enum class State { Loading, Failed, Empty, Loaded }

    /** Rows already shown stay visible even if a refresh or a later page fails. */
    fun state(isFetching: Boolean, didFail: Boolean, hasResponse: Boolean, visibleCount: Int): State = when {
        visibleCount > 0 -> State.Loaded
        isFetching -> State.Loading
        didFail -> State.Failed
        hasResponse -> State.Empty
        else -> State.Loading
    }
}
