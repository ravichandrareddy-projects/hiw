package com.valtooy.hiw.voice

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import kotlin.math.max
import kotlin.math.min

/**
 * Single-session, zero-bloat, offline-preferred English STT engine.
 *
 * Low-end guarantees (3-4 GB RAM devices):
 * - Uses Android's built-in on-device SpeechRecognizer (0 MB bundled model).
 * - Never saves raw audio; transcripts are transient strings only.
 * - Throttles RMS callbacks to ~10 Hz (never 60 Hz UI churn).
 * - Hard 25 s session timeout; user taps "Add more" to append another sentence.
 * - Stops immediately on audio focus loss, cancel, stop, error, or timeout.
 * - Explicitly calls recognizer.destroy() on every teardown to avoid Binder leaks.
 */
object OfflineSpeechEngine {
    interface Listener {
        fun onListeningStarted(startedAtElapsedMs: Long, locale: String)
        fun onRmsChanged(level: Float) // 0f..1f, throttled ~10 Hz
        fun onPartialTranscript(text: String)
        fun onFinalTranscript(text: String, alternatives: List<String>, latencyMs: Long)
        fun onError(reason: String, message: String)
        fun onStopped()
    }

    private const val MAX_SESSION_MS = 25_000L
    private const val RMS_MIN_INTERVAL_MS = 95L // ~10.5 Hz max

    private val mainHandler = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var listener: Listener? = null
    private var audioManager: AudioManager? = null
    private var focusRequest: AudioFocusRequest? = null
    private var isListening = false
    private var sessionStartMs = 0L
    private var stopRequestedAtMs = 0L
    private var lastRmsEmitMs = 0L
    private var lastPartialText = ""

    private val timeoutRunnable = Runnable {
        if (!isListening) return@Runnable
        val fallback = lastPartialText.trim()
        if (fallback.isNotEmpty()) {
            val cb = listener
            val latency = if (stopRequestedAtMs > 0L) {
                SystemClock.elapsedRealtime() - stopRequestedAtMs
            } else {
                0L
            }
            teardown()
            cb?.onFinalTranscript(fallback, emptyList(), max(0L, latency))
        } else {
            val cb = listener
            teardown()
            cb?.onError(VoiceErrorReason.TIMEOUT, "Listening timed out. Tap mic to try again.")
        }
    }

    private val audioFocusListener = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS ||
            change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT
        ) {
            mainHandler.post {
                if (isListening) {
                    val cb = listener
                    teardown()
                    cb?.onError(
                        VoiceErrorReason.AUDIO_INTERRUPTED,
                        "Recording paused because another app needed audio."
                    )
                }
            }
        }
    }

    fun isActive(): Boolean = isListening

    fun start(
        context: Context,
        preferredLocale: String = VoiceCapabilityChecker.DEFAULT_LOCALE,
        callback: Listener
    ) {
        val appCtx = context.applicationContext
        mainHandler.post {
            if (isListening) {
                callback.onError(VoiceErrorReason.BUSY, "Voice recording is already active.")
                return@post
            }
            if (!VoiceCapabilityChecker.hasMicPermission(appCtx)) {
                callback.onError(
                    VoiceErrorReason.PERMISSION_DENIED,
                    "Microphone permission is required."
                )
                return@post
            }

            listener = callback
            lastPartialText = ""
            stopRequestedAtMs = 0L
            lastRmsEmitMs = 0L

            val chosenLocale =
                if (preferredLocale in VoiceCapabilityChecker.SUPPORTED_ENGLISH_LOCALES) {
                    preferredLocale
                } else {
                    VoiceCapabilityChecker.DEFAULT_LOCALE
                }

            val created = createOfflinePreferredRecognizer(appCtx)
            if (created == null) {
                teardown()
                callback.onError(
                    VoiceErrorReason.OFFLINE_UNAVAILABLE,
                    "On-device English speech is unavailable. Use typing instead."
                )
                return@post
            }

            recognizer = created
            requestAudioFocus(appCtx)

            created.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {
                    sessionStartMs = SystemClock.elapsedRealtime()
                    listener?.onListeningStarted(sessionStartMs, chosenLocale)
                }

                override fun onBeginningOfSpeech() {}

                override fun onRmsChanged(rmsdB: Float) {
                    val now = SystemClock.elapsedRealtime()
                    if (now - lastRmsEmitMs < RMS_MIN_INTERVAL_MS) return
                    lastRmsEmitMs = now
                    // Android RMS usually spans -2 dB (quiet) .. 10 dB (loud)
                    val normalized = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f)
                    listener?.onRmsChanged(normalized)
                }

                override fun onBufferReceived(buffer: ByteArray?) {
                    // Intentionally ignored — never retain raw audio.
                }

                override fun onEndOfSpeech() {
                    if (stopRequestedAtMs == 0L) {
                        stopRequestedAtMs = SystemClock.elapsedRealtime()
                    }
                }

                override fun onError(error: Int) {
                    val cb = listener
                    val (reason, msg) = mapError(error)
                    teardown()
                    cb?.onError(reason, msg)
                }

                override fun onResults(results: Bundle?) {
                    val matches = results
                        ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        ?.map { it.trim() }
                        ?.filter { it.isNotEmpty() }
                        ?: emptyList()

                    val best = matches.firstOrNull() ?: lastPartialText.trim()
                    val alts = if (matches.size > 1) matches.drop(1) else emptyList()
                    val latency = if (stopRequestedAtMs > 0L) {
                        SystemClock.elapsedRealtime() - stopRequestedAtMs
                    } else {
                        0L
                    }
                    val cb = listener
                    teardown()
                    if (best.isEmpty()) {
                        cb?.onError(
                            VoiceErrorReason.NO_MATCH,
                            "Didn't catch that. Try again or type it."
                        )
                    } else {
                        cb?.onFinalTranscript(best, alts, max(0L, latency))
                    }
                }

                override fun onPartialResults(partialResults: Bundle?) {
                    val partial = partialResults
                        ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        ?.firstOrNull()
                        ?.trim()
                        ?: ""
                    if (partial.isNotEmpty()) {
                        lastPartialText = partial
                        listener?.onPartialTranscript(partial)
                    }
                }

                override fun onEvent(eventType: Int, params: Bundle?) {}
            })

            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                )
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, chosenLocale)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, chosenLocale)
                putExtra(RecognizerIntent.EXTRA_ONLY_RETURN_LANGUAGE_PREFERENCE, false)
                // Critical privacy guardrail: prefer offline on-device recognition only.
                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                putExtra(
                    RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS,
                    1800L
                )
                putExtra(
                    RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS,
                    1500L
                )
            }

            try {
                isListening = true
                mainHandler.postDelayed(timeoutRunnable, MAX_SESSION_MS)
                created.startListening(intent)
            } catch (e: Throwable) {
                val cb = listener
                teardown()
                cb?.onError(
                    VoiceErrorReason.UNKNOWN,
                    e.message ?: "Could not start voice recognition."
                )
            }
        }
    }

    /** Stops capture and asks the recognizer to finalize what was heard so far. */
    fun stop() {
        mainHandler.post {
            if (!isListening) return@post
            stopRequestedAtMs = SystemClock.elapsedRealtime()
            try {
                recognizer?.stopListening()
            } catch (_: Throwable) {
                val cb = listener
                teardown()
                cb?.onStopped()
            }
        }
    }

    /** Immediately discards the session, transcript, and releases the microphone. */
    fun cancel() {
        mainHandler.post {
            val cb = listener
            teardown()
            cb?.onStopped()
        }
    }

    private fun createOfflinePreferredRecognizer(appCtx: Context): SpeechRecognizer? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (SpeechRecognizer.isOnDeviceRecognitionAvailable(appCtx)) {
                    // Explicitly binds ONLY the on-device recognizer — never silently uses cloud.
                    SpeechRecognizer.createOnDeviceSpeechRecognizer(appCtx)
                } else {
                    null
                }
            } else if (SpeechRecognizer.isRecognitionAvailable(appCtx)) {
                SpeechRecognizer.createSpeechRecognizer(appCtx)
            } else {
                null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun teardown() {
        mainHandler.removeCallbacks(timeoutRunnable)
        isListening = false
        lastPartialText = ""
        val r = recognizer
        recognizer = null
        listener = null
        if (r != null) {
            try {
                r.cancel()
            } catch (_: Throwable) {
            }
            try {
                r.destroy()
            } catch (_: Throwable) {
            }
        }
        abandonAudioFocus()
    }

    private fun requestAudioFocus(appCtx: Context) {
        val am = appCtx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        audioManager = am
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANCE_ACCESSIBILITY)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                    )
                    .setOnAudioFocusChangeListener(audioFocusListener)
                    .build()
                focusRequest = req
                am.requestAudioFocus(req)
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(
                    audioFocusListener,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE
                )
            }
        } catch (_: Throwable) {
        }
    }

    private fun abandonAudioFocus() {
        val am = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                focusRequest?.let { am.abandonAudioFocusRequest(it) }
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(audioFocusListener)
            }
        } catch (_: Throwable) {
        }
        focusRequest = null
        audioManager = null
    }

    private fun mapError(code: Int): Pair<String, String> = when (code) {
        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ->
            VoiceErrorReason.PERMISSION_DENIED to "Microphone permission is required."
        SpeechRecognizer.ERROR_RECOGNIZER_BUSY ->
            VoiceErrorReason.BUSY to "Speech recognizer is busy. Wait a moment and retry."
        SpeechRecognizer.ERROR_NO_MATCH ->
            VoiceErrorReason.NO_MATCH to "Didn't catch that. Try again or type it."
        SpeechRecognizer.ERROR_SPEECH_TIMEOUT ->
            VoiceErrorReason.TIMEOUT to "No speech heard. Tap mic or type instead."
        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
            VoiceErrorReason.NETWORK_REQUIRED_BLOCKED to
                "Offline English speech isn't ready on this phone. Use typing instead."
        SpeechRecognizer.ERROR_LANGUAGE_NOT_SUPPORTED, SpeechRecognizer.ERROR_LANGUAGE_UNAVAILABLE ->
            VoiceErrorReason.OFFLINE_PACK_MISSING to
                "Offline English language pack is missing. Download it or type instead."
        SpeechRecognizer.ERROR_AUDIO ->
            VoiceErrorReason.AUDIO_INTERRUPTED to "Microphone error. Please try again."
        else ->
            VoiceErrorReason.UNKNOWN to "Voice recognition unavailable (code $code). Use typing instead."
    }
}
