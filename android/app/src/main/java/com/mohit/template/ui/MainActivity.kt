package com.mohit.template.ui

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.mohit.template.BuildConfig
import com.mohit.template.R
import com.mohit.template.update.UpdateCard
import com.mohit.template.update.Updater
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.platform.LocalContext

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { AppTheme { Home() } }
    }
}

@Composable
fun AppTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = if (isSystemInDarkTheme()) darkColorScheme() else lightColorScheme(), content = content)
}

@Composable
fun Home() {
    val ctx = LocalContext.current
    // Auto-update: install a newer CI build as soon as the app starts (silent on Android 12+ after the first approval)
    LaunchedEffect(Unit) {
        val r = Updater.check(ctx) ?: return@LaunchedEffect
        if (Updater.canInstall(ctx)) Updater.install(ctx, r.apkUrl) else Updater.openInstallPermission(ctx)
    }
    Scaffold { pad ->
        Column(
            Modifier.fillMaxSize().padding(pad).padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Text(androidx.compose.ui.res.stringResource(R.string.app_name), style = MaterialTheme.typography.headlineMedium)
            Text("Build ${BuildConfig.VERSION_CODE} · updates from github.com/${BuildConfig.UPDATE_REPO}")
            // Shows only when a newer build-N release exists; pass always = true on a settings screen.
            UpdateCard(always = true)
        }
    }
}
