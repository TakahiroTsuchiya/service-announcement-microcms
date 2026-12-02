package com.example.serviceannouncement

import android.content.ClipboardManager
import android.graphics.Bitmap
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.captureToImage
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.isFocused
import androidx.compose.ui.test.isToggleable
import androidx.compose.ui.test.junit4.StateRestorationTester
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performKeyInput
import androidx.compose.ui.test.performMouseInput
import androidx.compose.ui.test.performMultiModalInput
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.pinch
import androidx.compose.ui.test.pressKey
import androidx.compose.ui.test.withKeyDown
import androidx.compose.ui.unit.dp
import androidx.test.platform.app.InstrumentationRegistry
import com.example.serviceannouncement.data.AnnouncementRepository
import com.example.serviceannouncement.ui.AnnouncementApp
import com.example.serviceannouncement.ui.AnnouncementListViewModel
import io.ktor.client.engine.mock.MockEngine
import io.ktor.client.engine.mock.respond
import io.ktor.http.HttpHeaders
import io.ktor.http.HttpStatusCode
import io.ktor.http.headersOf
import java.io.File
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

/**
 * Android adaptive app quality guidelines (Tier 3 #165, Tier 2 #166), one test per requirement that can be
 * automated. The rest is checked on emulators: docs/evidence/screenshots/android-adaptive-tier/.
 * Runs in the emulator's current window, so on a phone the list and the detail are one pane each.
 */
@OptIn(ExperimentalTestApi::class)
class AdaptiveQualityTest {
    @get:Rule val rule = createComposeRule()
    private val context = InstrumentationRegistry.getInstrumentation().targetContext

    private fun title(i: Int) = "お知らせ $i"
    private fun row(i: Int) = """{"id":"n$i","updatedAt":"2026-11-15T04:07:00Z","titleJa":"${title(i)}",""" +
        """"descriptionJa":"本文 $i。メンテナンスのため、サービスを一時停止します。","category":{"id":"m","nameJa":"メンテナンス","isVisible":true}}"""

    private fun viewModel(): AnnouncementListViewModel {
        val engine = MockEngine { request ->
            val body = when {
                request.url.encodedPath.endsWith("categories") -> """{"contents":[{"id":"m","nameJa":"メンテナンス","isVisible":true}],"totalCount":1}"""
                request.url.parameters["filters"] == "isPinned[equals]true" -> """{"contents":[],"totalCount":0}"""
                else -> """{"contents":[${(1..20).joinToString(",") { row(it) }}],"totalCount":20}"""
            }
            respond(body, HttpStatusCode.OK, headersOf(HttpHeaders.ContentType, "application/json"))
        }
        return AnnouncementListViewModel(AnnouncementRepository(engine, "example", "k"))
    }

    /** Kept for the evidence (pulled with adb); not removed by `am instrument`, unlike `connectedDebugAndroidTest`. */
    private fun save(name: String, image: ImageBitmap) {
        val dir = File(context.getExternalFilesDir(null), "evidence").apply { mkdirs() }
        File(dir, "$name.png").outputStream().use { image.asAndroidBitmap().compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun waitForList() = rule.waitUntil(5_000) { rule.onAllNodes(hasText(title(1))).fetchSemanticsNodes().isNotEmpty() }
    private fun openDetail(i: Int) { rule.onNodeWithText(title(i)).performClick(); rule.onNodeWithTag("detail").assertIsDisplayed() }

    // T-Config_State: the filter sheet and what is ticked in it survive recreation (rotation, folding, resizing).
    @Test fun filterSheetSurvivesRecreation() {
        val tester = StateRestorationTester(rule)
        val vm = viewModel()
        tester.setContent { AnnouncementApp(vm) }
        waitForList()
        rule.onNodeWithContentDescription(context.getString(R.string.filter)).performClick()
        rule.onNode(isToggleable()).performClick()
        tester.emulateSavedInstanceStateRestore()
        rule.onNodeWithText(context.getString(R.string.done)).assertIsDisplayed()
        rule.onNode(isToggleable()).assertIsOn()
    }

    // T-Config_State: the list scroll position survives recreation and a round trip to the detail on a phone.
    @Test fun listScrollPositionSurvivesRecreationAndDetail() {
        val tester = StateRestorationTester(rule)
        val vm = viewModel()
        tester.setContent { AnnouncementApp(vm) }
        waitForList()
        rule.onNode(hasScrollToIndexAction()).performScrollToIndex(15)
        rule.onNodeWithText(title(16)).assertIsDisplayed()
        tester.emulateSavedInstanceStateRestore()
        rule.onNodeWithText(title(16)).assertIsDisplayed()
        openDetail(16)
        val back = rule.onAllNodesWithContentDescription(context.getString(R.string.back))
        if (back.fetchSemanticsNodes().isNotEmpty()) {  // phone: one pane, go back to the list
            back[0].performClick()
            rule.onNodeWithText(title(16)).assertIsDisplayed()
        }
    }

    // T-Touch_Targets: everything clickable has a touch target of at least 48dp.
    @Test fun touchTargetsAreAtLeast48dp() {
        rule.setContent { AnnouncementApp(viewModel()) }
        waitForList()
        rule.onNodeWithContentDescription(context.getString(R.string.filter)).performClick()
        rule.waitForIdle()
        val min = with(rule.density) { 48.dp.toPx() } - 0.5f
        val nodes = rule.onAllNodes(hasClickAction()).fetchSemanticsNodes()
        assertTrue(nodes.isNotEmpty())
        nodes.forEach { node ->
            val bounds = node.touchBoundsInRoot
            assertTrue("${node.config} is ${bounds.height}px high", bounds.height >= min)
        }
    }

    // T-Keyboard_Navigation: Tab reaches a row, the arrow keys move between rows, Enter opens it.
    @Test fun keyboardOpensAnAnnouncement() {
        // A hardware key press leaves touch mode, which makes the rows focusable; injected test keys don't.
        InstrumentationRegistry.getInstrumentation().setInTouchMode(false)
        rule.setContent { AnnouncementApp(viewModel()) }
        waitForList()
        val firstRowFocused = hasText(title(1)) and isFocused()
        repeat(10) {
            if (rule.onAllNodes(firstRowFocused).fetchSemanticsNodes().isEmpty()) rule.onRoot().performKeyInput { pressKey(Key.Tab) }
        }
        rule.onNode(firstRowFocused).assertExists()
        rule.onRoot().performKeyInput { pressKey(Key.DirectionDown) }
        rule.onNode(hasText(title(2)) and isFocused()).assertExists()
        rule.onRoot().performKeyInput { pressKey(Key.Enter) }
        rule.onNodeWithTag("detail").assertIsDisplayed()
    }

    // T-Keyboard_Exit: Esc closes the filter sheet (it is its own window; the activity's Esc handling never sees it).
    @Test fun escClosesTheFilterSheet() {
        rule.setContent { AnnouncementApp(viewModel()) }
        waitForList()
        rule.onNodeWithContentDescription(context.getString(R.string.filter)).performClick()
        rule.onNodeWithText(context.getString(R.string.done)).assertIsDisplayed()
        rule.onNodeWithText(context.getString(R.string.done)).performKeyInput { pressKey(Key.Escape) }
        rule.onNodeWithText(context.getString(R.string.done)).assertDoesNotExist()
    }

    // T-Content_Zoom: Ctrl + mouse wheel and pinch make the detail text larger (it rewraps, so it grows taller).
    @Test fun ctrlWheelAndPinchZoomTheDetail() {
        rule.setContent { AnnouncementApp(viewModel()) }
        waitForList()
        openDetail(1)
        val detail = rule.onNodeWithTag("detail")
        save("zoom-1-before", rule.onRoot().captureToImage())
        val start = detailTitleHeight()
        // One multi-modal batch, so Ctrl is down when the wheel events are sent.
        detail.performMultiModalInput { key { withKeyDown(Key.CtrlLeft) { mouse { moveTo(center); scroll(-1f); scroll(-1f); scroll(-1f) } } } }
        rule.waitForIdle()
        save("zoom-2-ctrl-wheel", rule.onRoot().captureToImage())
        val wheel = detailTitleHeight()
        assertTrue("Ctrl+wheel: $start -> $wheel", wheel > start)
        detail.performTouchInput {
            pinch(center - Offset(20f, 0f), center - Offset(200f, 0f), center + Offset(20f, 0f), center + Offset(200f, 0f))
        }
        rule.waitForIdle()
        save("zoom-3-pinch", rule.onRoot().captureToImage())
        val pinched = detailTitleHeight()
        assertTrue("pinch: $wheel -> $pinched", pinched > wheel)
    }

    // T-Hover_States: a row under the mouse pointer shows a hover state (its pixels change).
    @Test fun hoverShowsAState() {
        rule.setContent { AnnouncementApp(viewModel()) }
        waitForList()
        val row = rule.onNode(hasText(title(3)) and hasClickAction())
        val before = row.captureToImage()
        row.performMouseInput { moveTo(center) }
        rule.waitForIdle()
        save("hover-row-3", rule.onRoot().captureToImage())
        val after = row.captureToImage()
        assertTrue("row looks the same under the pointer", before.asAndroidBitmap().sameAs(after.asAndroidBitmap()).not())
    }

    // T-Keyboard_Shortcuts: text in the detail can be selected and copied with Ctrl+C.
    // Ctrl+A is not handled by Compose's SelectionContainer; "select all" is in its selection menu instead.
    @Test fun selectAndCopyTheDetail() {
        rule.setContent { AnnouncementApp(viewModel()) }
        waitForList()
        openDetail(1)
        val body = rule.onNode(hasText("本文 1", substring = true) and hasAnyAncestor(hasTestTag("detail")), useUnmergedTree = true)
        body.performTouchInput { longClick(center) }
        rule.waitForIdle()
        save("copy-1-long-press", rule.onRoot().captureToImage())
        val clipboard = context.getSystemService(ClipboardManager::class.java)
        fun copied() = rule.runOnIdle { clipboard.primaryClip?.getItemAt(0)?.text?.toString().orEmpty() }
        rule.onNodeWithTag("detail").performKeyInput { withKeyDown(Key.CtrlLeft) { pressKey(Key.C) } }
        val word = copied()
        assertTrue("Ctrl+C after a long press copied '$word'", word.isNotEmpty() && "本文 1。メンテナンスのため、サービスを一時停止します。".contains(word))
    }

    private fun detailTitleHeight() =
        rule.onNode(hasText(title(1)) and hasAnyAncestor(hasTestTag("detail")), useUnmergedTree = true).fetchSemanticsNode().size.height
}
