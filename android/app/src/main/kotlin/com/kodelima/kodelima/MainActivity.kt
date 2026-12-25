package com.kodelima.kodelima

import android.os.Build
import android.os.Bundle
import android.window.SplashScreenView
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Android fades its empty launch screen out over the name being typed.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener(SplashScreenView::remove)
        }
        super.onCreate(savedInstanceState)
    }
}
