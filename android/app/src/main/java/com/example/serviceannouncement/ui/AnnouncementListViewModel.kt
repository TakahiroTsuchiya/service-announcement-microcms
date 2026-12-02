package com.example.serviceannouncement.ui

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.serviceannouncement.data.Announcement
import com.example.serviceannouncement.data.AnnouncementList
import com.example.serviceannouncement.data.AnnouncementRepository
import com.example.serviceannouncement.data.Category
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

data class AnnouncementListUiState(
    val paged: List<Announcement> = emptyList(),
    val totalCount: Int = 0,
    val hasResponse: Boolean = false,
    val categories: List<Category> = emptyList(),
    val pinned: List<Announcement> = emptyList(),
    val filterIds: Set<String> = emptySet(),
    val isFetching: Boolean = false,
    val didFail: Boolean = false,
) {
    // Computed once per state (each copy), not on every read: the UI reads these several times per recomposition (#104).
    val visibleCategories = AnnouncementList.visibleCategories(categories)
    val announcements = AnnouncementList.visibleAnnouncements(pinned, paged, visibleCategories.map { it.id }.toSet(), filterIds)
    val state = AnnouncementList.state(isFetching, didFail, hasResponse, announcements.size)
    val hasMorePages = paged.size < totalCount
}

/** UI state holder for the list (Android "app architecture" guide: ViewModel + StateFlow, unidirectional data flow). */
class AnnouncementListViewModel(private val repository: AnnouncementRepository) : ViewModel(repository) {
    private val _uiState = MutableStateFlow(AnnouncementListUiState())
    val uiState: StateFlow<AnnouncementListUiState> = _uiState.asStateFlow()
    private var isFetchingNextPage = false
    private var nextPageJob: Job? = null

    private var refreshJob: Job? = null

    /**
     * First page, categories and pinned. On launch, pull to refresh, back in the foreground and "Reload".
     * One at a time (#86): while one runs, this returns it instead of starting another.
     */
    fun refresh(): Job = refreshJob?.takeIf { it.isActive } ?: startRefresh()

    // LAZY, so refreshJob is set before the body runs (the finally below compares against it).
    private fun startRefresh(): Job = viewModelScope.launch(start = CoroutineStart.LAZY) {
        nextPageJob?.cancel()  // its page belongs to the list this refresh replaces (#85)
        _uiState.update { it.copy(isFetching = true, didFail = false) }
        try {
            val filters = AnnouncementList.filtersQuery(_uiState.value.filterIds)
            // coroutineScope: a failed request fails here (caught below) instead of cancelling viewModelScope.
            coroutineScope {
                val page = async { repository.announcements(0, filters) }
                val categories = async { repository.categories() }
                // Not fatal: without it, pinned rows still lead among the loaded pages.
                val pinned = async { runCatching { repository.pinnedAnnouncements().contents }.getOrDefault(emptyList()) }
                var first = page.await()
                val loadedCategories = categories.await().contents
                val filterIds = _uiState.value.filterIds
                // A hidden category could not be cleared in the sheet, so drop it from the filter (#84).
                val kept = filterIds intersect AnnouncementList.visibleCategories(loadedCategories).map { it.id }.toSet()
                if (kept != filterIds) first = repository.announcements(0, AnnouncementList.filtersQuery(kept))
                _uiState.update {
                    it.copy(paged = first.contents, totalCount = first.totalCount, hasResponse = true,
                        categories = loadedCategories, pinned = pinned.await(), filterIds = kept)
                }
            }
            fetchUntilVisibleCountExceeds(0)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            _uiState.update { it.copy(didFail = true) }
        } finally {
            // A refresh cancelled by applyFilter must not clear the flag of the one that replaced it.
            if (refreshJob === coroutineContext[Job]) _uiState.update { it.copy(isFetching = false) }
        }
    }.also { refreshJob = it; it.start() }

    fun applyFilter(categoryIds: Set<String>): Job {
        refreshJob?.cancel()  // its result would be for the old filter
        _uiState.update { it.copy(filterIds = categoryIds, paged = emptyList(), totalCount = 0, hasResponse = false) }
        return startRefresh()
    }

    /** Called when the last row appears. One fetch at a time. */
    fun loadNextPage() {
        if (isFetchingNextPage || !_uiState.value.hasMorePages) return
        isFetchingNextPage = true
        nextPageJob = viewModelScope.launch {
            try {
                fetchUntilVisibleCountExceeds(_uiState.value.announcements.size)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                // ponytail: a failed next page is silent (rows already shown stay); add a footer retry if users hit it
                _uiState.update { it.copy(didFail = true) }
            } finally {
                isFetchingNextPage = false
            }
        }
    }

    /**
     * Fetches further pages until the visible list grows past [count] or everything is loaded. A page can
     * consist only of hidden-category rows; without this, paging (triggered by the last visible row) would stall.
     */
    private suspend fun fetchUntilVisibleCountExceeds(count: Int) {
        while (true) {
            val s = _uiState.value
            if (s.visibleCategories.isEmpty() || s.announcements.size > count || !s.hasMorePages) return
            val next = repository.announcements(s.paged.size, AnnouncementList.filtersQuery(s.filterIds))
            if (next.contents.isEmpty()) return
            _uiState.update { it.copy(paged = it.paged + next.contents, totalCount = next.totalCount) }
        }
    }
}
