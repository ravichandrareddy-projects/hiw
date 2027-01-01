package com.valtooy.hiw

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import com.valtooy.hiw.db.HiwLocalDb
import com.valtooy.hiw.db.LocalDbBridge
import com.valtooy.hiw.voice.VoiceBridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val LENS_CHANNEL = "com.valtooy.hiw/lens"
    private var voiceBridge: VoiceBridge? = null
    private var dbBridge: LocalDbBridge? = null

    private var speech: android.speech.tts.TextToSpeech? = null
    private var speechReady = false
    private var pendingRead: MethodChannel.Result? = null

    private fun readSummary(text: String, result: MethodChannel.Result) {
        if (pendingRead != null || text.isBlank()) { result.success(false); return }
        if (speechReady) {
            result.success(speech?.speak(text, android.speech.tts.TextToSpeech.QUEUE_FLUSH,
                null, "hiw-summary") == android.speech.tts.TextToSpeech.SUCCESS)
            return
        }
        pendingRead = result
        speech = android.speech.tts.TextToSpeech(this) { code ->
            runOnUiThread {
                val reply = pendingRead ?: return@runOnUiThread
                pendingRead = null
                val engine = speech
                val voice = if (code == android.speech.tts.TextToSpeech.SUCCESS)
                    engine?.voices?.filter { !it.isNetworkConnectionRequired && it.locale.language == "en" }
                        ?.maxByOrNull { if (it.locale.country == "IN") 2 else if (it.locale.country == "US") 1 else 0 }
                    else null
                speechReady = voice != null && engine?.setVoice(voice) == android.speech.tts.TextToSpeech.SUCCESS
                if (speechReady) readSummary(text, reply) else {
                    engine?.shutdown()
                    speech = null
                    reply.success(false)
                }
            }
        }
    }

    override fun onDestroy() {
        pendingRead?.success(false)
        pendingRead = null
        speech?.shutdown()
        speech = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Register flavor-isolated offline English STT + single-writer SQLite bridges.
        voiceBridge = VoiceBridge(this).also { it.register(flutterEngine) }
        dbBridge = LocalDbBridge(this).also { it.register(flutterEngine) }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hiw/home_widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "read") {
                    readSummary(call.arguments as? String ?: "", result)
                } else if (call.method == "silence") {
                    pendingRead?.success(false)
                    if (pendingRead != null) { speech?.shutdown(); speech = null }
                    pendingRead = null
                    speech?.stop()
                    result.success(true)
                } else if (call.method != "pin") {
                    result.notImplemented()
                } else if (android.os.Build.VERSION.SDK_INT < 26) {
                    result.success(false)
                } else {
                    val manager = android.appwidget.AppWidgetManager.getInstance(this)
                    val provider = android.content.ComponentName(this, com.valtooy.hiw.widget.HiwWidgetProvider::class.java)
                    result.success(runCatching {
                        manager.isRequestPinAppWidgetSupported &&
                            manager.requestPinAppWidget(provider, null, null)
                    }.getOrDefault(false))
                }
            }

        // Keep widget summary fresh whenever the app opens or resumes.
        HiwLocalDb.get(this).refreshWidgetSnapshotAndNotify(widgetMode = "today")

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LENS_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openWithGoogleLens") {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("INVALID_ARG", "No path provided", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val file = File(path)
                        val uri: Uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.provider",
                            file
                        )

                        val lensIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "image/*")
                            setPackage("com.google.android.googlequicksearchbox")
                            putExtra("from_voice_search", false)
                            flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_ACTIVITY_NEW_TASK
                        }

                        try {
                            startActivity(lensIntent)
                            result.success("lens_opened")
                        } catch (e: ActivityNotFoundException) {
                            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                type = "image/*"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            val chooser = Intent.createChooser(shareIntent, "Open with Google Lens").apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(chooser)
                            result.success("share_opened")
                        }
                    } catch (e: Exception) {
                        result.error("LENS_ERROR", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
