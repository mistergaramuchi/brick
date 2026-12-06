package com.almondapps.brick

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPinBrickWidget" -> requestPinBrickWidget(
                        call.argument<String>("size") ?: "medium",
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestPinBrickWidget(size: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            result.success(PIN_RESULT_UNSUPPORTED)
            return
        }

        val providerClass = when (size) {
            "small" -> BrickWidgetSmallProvider::class.java
            "large" -> BrickWidgetLargeProvider::class.java
            else -> BrickWidgetMediumProvider::class.java
        }
        val appWidgetManager = AppWidgetManager.getInstance(applicationContext)
        if (!appWidgetManager.isRequestPinAppWidgetSupported) {
            result.success(PIN_RESULT_UNSUPPORTED)
            return
        }

        val requestId = UUID.randomUUID().toString()
        BrickWidgetPinRequestStore.register(requestId, result)

        val successIntent = Intent(this, BrickWidgetPinResultReceiver::class.java)
            .setAction(ACTION_PIN_WIDGET_RESULT)
            .putExtra(EXTRA_PIN_REQUEST_ID, requestId)
        val successCallback = PendingIntent.getBroadcast(
            this,
            requestId.hashCode(),
            successIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val requested = appWidgetManager.requestPinAppWidget(
            ComponentName(this, providerClass),
            null,
            successCallback,
        )
        if (!requested) {
            BrickWidgetPinRequestStore.resolve(requestId, PIN_RESULT_UNSUPPORTED)
        }
    }

    companion object {
        const val CHANNEL = "com.almondapps.brick/widgets"
        const val ACTION_PIN_WIDGET_RESULT = "com.almondapps.brick.widget.PIN_RESULT"
        const val EXTRA_PIN_REQUEST_ID = "pinRequestId"
        const val PIN_RESULT_ADDED = "added"
        const val PIN_RESULT_DENIED = "denied"
        const val PIN_RESULT_UNSUPPORTED = "unsupported"
    }
}

class BrickWidgetPinResultReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != MainActivity.ACTION_PIN_WIDGET_RESULT) return
        val requestId = intent.getStringExtra(MainActivity.EXTRA_PIN_REQUEST_ID) ?: return
        BrickWidgetPinRequestStore.resolve(requestId, MainActivity.PIN_RESULT_ADDED)
    }
}

private object BrickWidgetPinRequestStore {
    private data class PendingPinRequest(
        val result: MethodChannel.Result,
        val timeout: Runnable,
    )

    private const val TIMEOUT_MS = 12000L
    private val handler = Handler(Looper.getMainLooper())
    private val pending = mutableMapOf<String, PendingPinRequest>()

    fun register(requestId: String, result: MethodChannel.Result) {
        val timeout = Runnable {
            val request = pending.remove(requestId)
            if (request != null) {
                request.result.success(MainActivity.PIN_RESULT_DENIED)
            }
        }
        pending[requestId] = PendingPinRequest(result, timeout)
        handler.postDelayed(timeout, TIMEOUT_MS)
    }

    fun resolve(requestId: String, status: String) {
        handler.post {
            val request = pending.remove(requestId) ?: return@post
            handler.removeCallbacks(request.timeout)
            request.result.success(status)
        }
    }
}
