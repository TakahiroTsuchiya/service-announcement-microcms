package com.example.serviceannouncement.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.focusable
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LargeTopAppBar
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.adaptive.ExperimentalMaterial3AdaptiveApi
import androidx.compose.material3.adaptive.layout.AnimatedPane
import androidx.compose.material3.adaptive.layout.ListDetailPaneScaffoldRole
import androidx.compose.material3.adaptive.layout.PaneAdaptedValue
import androidx.compose.material3.adaptive.navigation.NavigableListDetailPaneScaffold
import androidx.compose.material3.adaptive.navigation.rememberListDetailPaneScaffoldNavigator
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.LifecycleStartEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.serviceannouncement.R
import com.example.serviceannouncement.data.Announcement
import com.example.serviceannouncement.data.AnnouncementList
import com.example.serviceannouncement.data.Category
import com.example.serviceannouncement.data.ContentLanguage
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import kotlinx.coroutines.launch

/** Content language follows the app's resolved locale, so it matches the UI strings. */
@Composable
private fun contentLanguage() = ContentLanguage.of(LocalConfiguration.current.locales[0].language)

@OptIn(ExperimentalMaterial3AdaptiveApi::class)
@Composable
fun AnnouncementApp(viewModel: AnnouncementListViewModel) {
    val state by viewModel.uiState.collectAsStateWithLifecycle()
    // Material 3 adaptive list-detail: one pane on a phone, side by side on wide windows (tablets, open
    // foldables, landscape), clear of a hinge. It also keeps the selection and handles Back (#118).
    val navigator = rememberListDetailPaneScaffoldNavigator<String>()
    val scope = rememberCoroutineScope()
    // Here, not in the list pane: when the window narrows with a selection, the list pane leaves composition,
    // and the open sheet must survive that as well as rotation and folding (adaptive quality Config_Changes, #165).
    var showsFilter by rememberSaveable { mutableStateOf(false) }

    // On launch and back in the foreground: pick up CMS changes. A call while one runs is a no-op (#86).
    LifecycleStartEffect(Unit) {
        viewModel.refresh()
        onStopOrDispose { }
    }

    NavigableListDetailPaneScaffold(
        navigator = navigator,
        listPane = {
            AnimatedPane {
                AnnouncementListScreen(state, viewModel, onFilter = { showsFilter = true }, onSelect = {
                    scope.launch { navigator.navigateTo(ListDetailPaneScaffoldRole.Detail, it.id) }
                })
            }
        },
        detailPane = {
            AnimatedPane {
                val selected = state.announcements.firstOrNull { it.id == navigator.currentDestination?.contentKey }
                // Side by side the list is on screen, so the detail has no back arrow.
                val listHidden = navigator.scaffoldValue[ListDetailPaneScaffoldRole.List] == PaneAdaptedValue.Hidden
                if (selected != null) {
                    AnnouncementDetailScreen(selected, onBack = if (listHidden) ({ scope.launch { navigator.navigateBack() } }) else null)
                } else {
                    NoSelection()
                }
            }
        },
    )
    if (showsFilter) {
        CategoryFilterSheet(state.visibleCategories, state.filterIds,
            onCommit = { viewModel.applyFilter(it); showsFilter = false }, onDismiss = { showsFilter = false })
    }
}

@Composable
private fun NoSelection() {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Text(stringResource(R.string.select_announcement), color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AnnouncementListScreen(state: AnnouncementListUiState, viewModel: AnnouncementListViewModel, onFilter: () -> Unit, onSelect: (Announcement) -> Unit) {
    val scrollBehavior = TopAppBarDefaults.exitUntilCollapsedScrollBehavior()
    Scaffold(
        modifier = Modifier.nestedScroll(scrollBehavior.nestedScrollConnection),
        topBar = {
            LargeTopAppBar(
                title = { Text(stringResource(R.string.app_title)) },
                actions = {
                    IconButton(onClick = onFilter) {
                        Icon(painterResource(if (state.filterIds.isEmpty()) R.drawable.ic_filter else R.drawable.ic_filter_on),
                            contentDescription = stringResource(R.string.filter))
                    }
                },
                scrollBehavior = scrollBehavior,
            )
        },
    ) { padding ->
        PullToRefreshBox(
            isRefreshing = state.isFetching && state.announcements.isNotEmpty(),
            onRefresh = { viewModel.refresh() },
            modifier = Modifier.padding(padding).fillMaxSize(),
        ) {
            val rows = state.announcements
            LazyColumn(Modifier.fillMaxSize()) {
                itemsIndexed(rows, key = { _, a -> a.id }) { index, announcement ->
                    AnnouncementRow(announcement, onClick = { onSelect(announcement) })
                    HorizontalDivider()
                    if (index == rows.lastIndex) LaunchedEffect(rows.size) { viewModel.loadNextPage() }
                }
            }
            StatusView(state.state, onReload = { viewModel.refresh() })
        }
    }
}

@Composable
private fun AnnouncementRow(announcement: Announcement, onClick: () -> Unit) {
    val language = contentLanguage()
    // Made from the current locale, so switching the app language also switches the date format (#87).
    val locale = LocalConfiguration.current.locales[0]
    val dateFormat = remember(locale) { DateTimeFormatter.ofLocalizedDateTime(FormatStyle.SHORT).withLocale(locale) }
    ListItem(
        modifier = Modifier.clickable(onClick = onClick),
        overlineContent = {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                CategoryBadge(announcement.category)
                Text(dateFormat.format(announcement.displayDate.atZone(ZoneId.systemDefault())),
                    style = MaterialTheme.typography.labelMedium, fontWeight = FontWeight.Bold)
                if (announcement.isPinned == true) {
                    Icon(painterResource(R.drawable.ic_pin), contentDescription = stringResource(R.string.pinned),
                        tint = MaterialTheme.colorScheme.tertiary, modifier = Modifier.size(16.dp))
                }
            }
        },
        headlineContent = { Text(announcement.title(language), maxLines = 1, overflow = TextOverflow.Ellipsis) },
    )
}


/** Category label used in the list and the detail view. Colors come from the CMS, not the theme. */
@Composable
fun CategoryBadge(category: Category) {
    Surface(color = Color(0xFF000000 or category.backgroundRgb.toLong()), shape = RoundedCornerShape(4.dp)) {
        Text(category.name(contentLanguage()),
            color = if (category.usesWhiteText) Color.White else Color.Black,
            style = MaterialTheme.typography.labelMedium, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center,
            maxLines = 1, overflow = TextOverflow.Ellipsis,  // a long name ends in … instead of being cut (#88)
            modifier = Modifier.width(96.dp).padding(vertical = 4.dp, horizontal = 4.dp))
    }
}

@Composable
private fun StatusView(state: AnnouncementList.State, onReload: () -> Unit) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        when (state) {
            AnnouncementList.State.Loading -> CircularProgressIndicator()
            AnnouncementList.State.Failed -> Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(stringResource(R.string.load_failed), color = MaterialTheme.colorScheme.onSurfaceVariant)
                OutlinedButton(onClick = onReload) { Text(stringResource(R.string.reload)) }
            }
            AnnouncementList.State.Empty -> Text(stringResource(R.string.no_announcements), color = MaterialTheme.colorScheme.onSurfaceVariant)
            AnnouncementList.State.Loaded -> Unit
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CategoryFilterSheet(categories: List<Category>, initial: Set<String>, onCommit: (Set<String>) -> Unit, onDismiss: () -> Unit) {
    var selected by rememberSaveable { mutableStateOf(initial) }  // a Set of String ids, saved as Serializable (#165)
    val focus = remember { FocusRequester() }
    ModalBottomSheet(onDismissRequest = onDismiss) {
        // The sheet is its own window, so the activity never sees its keys: Esc closes it here (Keyboard_Exit, #166).
        // Focus starts on the sheet so Esc works before any Tab; Tab still moves into the checkboxes.
        LaunchedEffect(Unit) { focus.requestFocus() }
        Column(Modifier.focusRequester(focus).focusable().onKeyEvent {
            (it.key == Key.Escape && it.type == KeyEventType.KeyUp).also { esc -> if (esc) onDismiss() }
        }) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp), horizontalArrangement = Arrangement.SpaceBetween) {
                TextButton(onClick = onDismiss) { Text(stringResource(R.string.cancel)) }
                TextButton(onClick = { onCommit(selected) }) { Text(stringResource(R.string.done), fontWeight = FontWeight.Bold) }
            }
            val language = contentLanguage()
            categories.forEach { category ->
                val checked = category.id in selected
                val toggle = { selected = if (checked) selected - category.id else selected + category.id }
                ListItem(
                    modifier = Modifier.clickable(onClick = toggle),
                    leadingContent = { Checkbox(checked = checked, onCheckedChange = { toggle() }) },
                    headlineContent = { Text(category.name(language)) },
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AnnouncementDetailScreen(announcement: Announcement, onBack: (() -> Unit)?) {
    val language = contentLanguage()
    // Ctrl + mouse wheel and pinch (touch or trackpad) zoom the text; it rewraps (adaptive quality Content_Zoom, #166).
    var zoom by rememberSaveable { mutableFloatStateOf(1f) }
    val density = LocalDensity.current
    Scaffold(topBar = {
        TopAppBar(title = {}, navigationIcon = {
            if (onBack != null) {
                IconButton(onClick = onBack) { Icon(painterResource(R.drawable.ic_arrow_back), contentDescription = stringResource(R.string.back)) }
            }
        })
    }) { padding ->
        // Only sp scales; dp (padding, badge width) stays. At 1x the system density is kept as is (non-linear font scaling).
        val zoomed = if (zoom == 1f) density else Density(density.density, density.fontScale * zoom)
        CompositionLocalProvider(LocalDensity provides zoomed) {
            // Selectable, so the text can be copied with the mouse, touch or Ctrl+C (Keyboard_Shortcuts, #166).
            SelectionContainer {
                Column(
                    // transformable takes pinch (touch and trackpad) and Ctrl + mouse wheel; one-finger drags still scroll.
                    Modifier.padding(padding).testTag("detail")
                        .transformable(rememberTransformableState { _, factor, _, _ -> zoom = (zoom * factor).coerceIn(0.5f, 3f) }, canPan = { false })
                        .verticalScroll(rememberScrollState()).padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Text(announcement.title(language), style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                    // The badge keeps its size: its width is fixed in dp, so zoomed text would be cut to "…".
                    CompositionLocalProvider(LocalDensity provides density) { CategoryBadge(announcement.category) }
                    Text(announcement.description(language), style = MaterialTheme.typography.bodyLarge)
                }
            }
        }
    }
}
