package com.bfrozenx.discover_himalaya

import android.os.Bundle
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    private var isFlutterUiDisplayed = false

    override fun onCreate(savedInstanceState: Bundle?) {
        val splashScreen = installSplashScreen()
        super.onCreate(savedInstanceState)

        // If a pre-warmed engine already rendered a frame, do not stall dismissal.
        if (flutterEngine?.renderer?.isDisplayingFlutterUi == true) {
            isFlutterUiDisplayed = true
        }

        // Keep the native launch screen visible until Flutter draws its first frame,
        // eliminating any blank/black intermediate screen.
        splashScreen.setKeepOnScreenCondition { !isFlutterUiDisplayed }

        // Smoothly crossfade directly onto Flutter's already-visible crest frame.
        splashScreen.setOnExitAnimationListener { splashScreenView ->
            splashScreenView.view.animate()
                .alpha(0f)
                .setDuration(100L)
                .withEndAction { splashScreenView.remove() }
                .start()
        }
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        isFlutterUiDisplayed = true
    }

    override fun onFlutterUiNoLongerDisplayed() {
        super.onFlutterUiNoLongerDisplayed()
        isFlutterUiDisplayed = false
    }
}
