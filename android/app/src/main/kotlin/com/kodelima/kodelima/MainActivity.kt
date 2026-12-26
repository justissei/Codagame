package com.kodelima.kodelima

import android.graphics.Bitmap
import android.os.Build
import android.os.Bundle
import android.window.SplashScreenView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Android fades its empty launch screen out over the name being typed.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener(SplashScreenView::remove)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Flutter reads photos but cannot write JPEG.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kodelima/jpeg")
            .setMethodCallHandler { call, result ->
                thread {
                    val jpeg = runCatching {
                        encode(
                            call.argument<ByteArray>("rgba")!!,
                            call.argument<Int>("width")!!,
                            call.argument<Int>("height")!!,
                            call.argument<Int>("maxBytes")!!,
                        )
                    }
                    runOnUiThread {
                        jpeg.fold(result::success) { result.error("jpeg", it.message, null) }
                    }
                }
            }
    }

    /** A JPEG of bare pixels, so without place, time or phone; null when it stays too large. */
    private fun encode(rgba: ByteArray, width: Int, height: Int, maxBytes: Int): ByteArray? {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        bitmap.copyPixelsFromBuffer(ByteBuffer.wrap(rgba))
        for (quality in listOf(85, 70, 55, 40, 25)) {
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.JPEG, quality, out)
            if (out.size() <= maxBytes) return out.toByteArray()
        }
        return null
    }
}
