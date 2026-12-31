package com.valtooy.hiw.voice

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter bridge for the native offline English STT engine.
 * Channels are scoped by packageName so HIW and HIW-T remain cleanly isolated.
 */
class VoiceBridge(private val context: Context) :
    MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    private var eventSink: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    fun register(flutterEngine: FlutterEngine) {
        val pkg = context.packageName
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "$pkg/voice")
            .setMethodCallHandler(this)
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "$pkg/voice_events")
            .setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkCapability" -> {
                val locale = call.argument<String>("locale") ?: VoiceCapabilityChecker.DEFAULT_LOCALE
                VoiceCapabilityChecker.check(context, locale) { cap ->
                    result.success(cap.toMap())
                }
            }
            "downloadEnglishPack" -> {
                val locale = call.argument<String>("locale") ?: VoiceCapabilityChecker.DEFAULT_LOCALE
                VoiceCapabilityChecker.triggerEnglishModelDownload(context, locale) { ok, msg ->
                    result.success(mapOf("ok" to ok, "message" to msg))
                }
            }
            "startListening" -> {
                val locale = call.argument<String>("locale") ?: VoiceCapabilityChecker.DEFAULT_LOCALE
                OfflineSpeechEngine.start(context, locale, object : OfflineSpeechEngine.Listener {
                    override fun onListeningStarted(startedAtElapsedMs: Long, locale: String) {
                        emit(mapOf(
                            "type" to "started",
                            "startedAtElapsedMs" to startedAtElapsedMs,
                            "locale" to locale
                        ))
                    }

                    override fun onRmsChanged(level: Float) {
                        emit(mapOf("type" to "rms", "level" to level.toDouble()))
                    }

                    override fun onPartialTranscript(text: String) {
                        emit(mapOf("type" to "partial", "text" to text))
                    }

                    override fun onFinalTranscript(
                        text: String,
                        alternatives: List<String>,
                        latencyMs: Long
                    ) {
                        emit(mapOf(
                            "type" to "final",
                            "text" to text,
                            "alternatives" to alternatives,
                            "latencyMs" to latencyMs
                        ))
                    }

                    override fun onError(reason: String, message: String) {
                        emit(mapOf(
                            "type" to "error",
                            "reason" to reason,
                            "message" to message
                        ))
                    }

                    override fun onStopped() {
                        emit(mapOf("type" to "stopped"))
                    }
                })
                result.success(true)
            }
            "stopListening" -> {
                OfflineSpeechEngine.stop()
                result.success(true)
            }
            "cancelListening" -> {
                OfflineSpeechEngine.cancel()
                result.success(true)
            }
            "isListening" -> {
                result.success(OfflineSpeechEngine.isActive())
            }
            else -> result.notImplemented()
        }
    }

    private fun emit(event: Map<String, Any?>) {
        mainHandler.post {
            try {
                eventSink?.success(event)
            } catch (_: Throwable) {
            }
        }
    }
}
