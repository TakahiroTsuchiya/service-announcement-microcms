package com.example.serviceannouncement

import android.os.Bundle
import android.view.KeyEvent
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import io.ktor.client.engine.okhttp.OkHttp
import com.example.serviceannouncement.data.AnnouncementRepository
import com.example.serviceannouncement.ui.AnnouncementApp
import com.example.serviceannouncement.ui.AnnouncementListViewModel
import com.example.serviceannouncement.ui.theme.ServiceAnnouncementTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val domain = requireSetting("MICROCMS_SERVICE_DOMAIN", BuildConfig.MICROCMS_SERVICE_DOMAIN)
        val apiKey = requireSetting("MICROCMS_API_KEY", BuildConfig.MICROCMS_API_KEY)
        setContent {
            ServiceAnnouncementTheme {
                // The repository is made with the ViewModel (and closed with it), not on every onCreate (#87).
                AnnouncementApp(viewModel(factory = viewModelFactory {
                    initializer { AnnouncementListViewModel(AnnouncementRepository(OkHttp.create(), domain, apiKey)) }
                }))
            }
        }
    }

    /** Esc goes back (detail → list on a phone) when the screen didn't use it; never leaves the app (Keyboard_Exit, #166). */
    override fun onKeyUp(keyCode: Int, event: KeyEvent): Boolean {
        if (keyCode == KeyEvent.KEYCODE_ESCAPE && onBackPressedDispatcher.hasEnabledCallbacks()) {
            onBackPressedDispatcher.onBackPressed()
            return true
        }
        return super.onKeyUp(keyCode, event)
    }
}

/** Values come from android/secrets.properties via BuildConfig. See secrets.example.properties. */
private fun requireSetting(key: String, value: String): String {
    check(value.isNotEmpty() && !value.startsWith("your-")) {
        "$key is not set. Copy android/secrets.example.properties to android/secrets.properties and fill in your values."
    }
    return value
}
