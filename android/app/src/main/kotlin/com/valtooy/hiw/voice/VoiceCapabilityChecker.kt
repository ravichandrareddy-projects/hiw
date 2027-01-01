package com.valtooy.hiw.voice

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionSupport
import android.speech.RecognitionSupportCallback
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.content.ContextCompat
import java.util.concurrent.Executors

/**
 * Checks offline English STT availability before opening the mic.
 * Never silently falls back to an online recognizer (PRD §3 V1).
 */
object VoiceCapabilityChecker {
    const val DEFAULT_LOCALE = "en-IN"
    val SUPPORTED_ENGLISH_LOCALES = listOf("en-IN", "en-US")

    private val mainHandler = Handler(Looper.getMainLooper())
    private val callbackExecutor = Executors.newSingleThreadExecutor()

    fun hasMicPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED

    fun hasRecognizerService(context: Context): Boolean {
        val intent = Intent("android.speech.RecognitionService")
        val services = context.packageManager.queryIntentServices(intent, 0)
        return services.isNotEmpty() || SpeechRecognizer.isRecognitionAvailable(context)
    }

    fun check(
        context: Context,
        preferredLocale: String = DEFAULT_LOCALE,
        onResult: (VoiceCapability) -> Unit
    ) {
        val appCtx = context.applicationContext
        val api = Build.VERSION.SDK_INT
        val hasPerm = hasMicPermission(appCtx)
        val hasSvc = hasRecognizerService(appCtx)
        val normalizedLocale =
            if (preferredLocale in SUPPORTED_ENGLISH_LOCALES) preferredLocale else DEFAULT_LOCALE

        if (!hasPerm) {
            deliver(
                onResult,
                VoiceCapability(
                    apiLevel = api,
                    hasMicPermission = false,
                    hasRecognizerService = hasSvc,
                    onDeviceAvailable = isOnDeviceFlagTrue(appCtx),
                    installedEnglishLocales = emptyList(),
                    downloadableEnglishLocales = emptyList(),
                    activeLocale = normalizedLocale,
                    offlineVerified = false,
                    unavailableReason = VoiceErrorReason.PERMISSION_DENIED,
                    userMessage = "Microphone permission is needed to log by voice."
                )
            )
            return
        }

        if (!hasSvc) {
            deliver(
                onResult,
                VoiceCapability(
                    apiLevel = api,
                    hasMicPermission = true,
                    hasRecognizerService = false,
                    onDeviceAvailable = false,
                    installedEnglishLocales = emptyList(),
                    downloadableEnglishLocales = emptyList(),
                    activeLocale = normalizedLocale,
                    offlineVerified = false,
                    unavailableReason = VoiceErrorReason.RECOGNIZER_MISSING,
                    userMessage = "No speech recognizer is installed. Use typing instead."
                )
            )
            return
        }

        // API 31+ provides explicit on-device recognition detection.
        if (api >= Build.VERSION_CODES.S) {
            val onDevice = try {
                SpeechRecognizer.isOnDeviceRecognitionAvailable(appCtx)
            } catch (_: Throwable) {
                false
            }
            if (!onDevice) {
                deliver(
                    onResult,
                    VoiceCapability(
                        apiLevel = api,
                        hasMicPermission = true,
                        hasRecognizerService = true,
                        onDeviceAvailable = false,
                        installedEnglishLocales = emptyList(),
                        downloadableEnglishLocales = emptyList(),
                        activeLocale = normalizedLocale,
                        offlineVerified = false,
                        unavailableReason = VoiceErrorReason.OFFLINE_UNAVAILABLE,
                        userMessage = "On-device English speech is unavailable. Use typing instead."
                    )
                )
                return
            }

            // API 33+ lets us verify installed English language packs directly.
            if (api >= Build.VERSION_CODES.TIRAMISU) {
                checkSupportApi33(appCtx, normalizedLocale, onResult)
                return
            }

            deliver(
                onResult,
                VoiceCapability(
                    apiLevel = api,
                    hasMicPermission = true,
                    hasRecognizerService = true,
                    onDeviceAvailable = true,
                    installedEnglishLocales = listOf(normalizedLocale),
                    downloadableEnglishLocales = emptyList(),
                    activeLocale = normalizedLocale,
                    offlineVerified = true,
                    unavailableReason = null,
                    userMessage = "Ready for offline English voice logging."
                )
            )
            return
        }

        // API 26-30: Android does not expose an API to guarantee offline packs exist.
        // We still pass EXTRA_PREFER_OFFLINE=true and block online errors explicitly.
        deliver(
            onResult,
            VoiceCapability(
                apiLevel = api,
                hasMicPermission = true,
                hasRecognizerService = true,
                onDeviceAvailable = true,
                installedEnglishLocales = emptyList(),
                downloadableEnglishLocales = emptyList(),
                activeLocale = normalizedLocale,
                offlineVerified = false,
                unavailableReason = null,
                userMessage = "Ready (offline-preferred mode). Typing is always available."
            )
        )
    }

    private fun checkSupportApi33(
        appCtx: Context,
        preferredLocale: String,
        onResult: (VoiceCapability) -> Unit
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        mainHandler.post {
            var tempRecognizer: SpeechRecognizer? = null
            var finished = false
            fun finish(cap: VoiceCapability) {
                if (finished) return
                finished = true
                try {
                    tempRecognizer?.destroy()
                } catch (_: Throwable) {
                }
                tempRecognizer = null
                deliver(onResult, cap)
            }

            // Guard against OEM recognizers that never invoke the support callback.
            mainHandler.postDelayed({
                finish(
                    VoiceCapability(
                        apiLevel = Build.VERSION.SDK_INT,
                        hasMicPermission = true,
                        hasRecognizerService = true,
                        onDeviceAvailable = true,
                        installedEnglishLocales = listOf(preferredLocale),
                        downloadableEnglishLocales = emptyList(),
                        activeLocale = preferredLocale,
                        offlineVerified = false,
                        unavailableReason = null,
                        userMessage = "Ready for offline English voice logging."
                    )
                )
            }, 1800L)

            try {
                tempRecognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(appCtx)
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(
                        RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                        RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                    )
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, preferredLocale)
                    putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
                }
                tempRecognizer?.checkRecognitionSupport(
                    intent,
                    callbackExecutor,
                    object : RecognitionSupportCallback {
                        override fun onSupportResult(recognitionSupport: RecognitionSupport) {
                            val installed = recognitionSupport.installedOnDeviceLanguages
                                .filter { it.startsWith("en", ignoreCase = true) }
                            val pending = recognitionSupport.pendingOnDeviceLanguages
                                .filter { it.startsWith("en", ignoreCase = true) }
                            val supported = recognitionSupport.supportedOnDeviceLanguages
                                .filter { it.startsWith("en", ignoreCase = true) }

                            val exactMatch = installed.firstOrNull {
                                it.equals(preferredLocale, ignoreCase = true)
                            } ?: installed.firstOrNull() ?: preferredLocale.takeIf {
                                // Some OEM services return no language metadata. Try the local service.
                                installed.isEmpty() && pending.isEmpty() && supported.isEmpty()
                            }

                            val downloadable = (supported + pending)
                                .distinct()
                                .filter { it in SUPPORTED_ENGLISH_LOCALES && it !in installed }

                            if (exactMatch != null) {
                                finish(
                                    VoiceCapability(
                                        apiLevel = Build.VERSION.SDK_INT,
                                        hasMicPermission = true,
                                        hasRecognizerService = true,
                                        onDeviceAvailable = true,
                                        installedEnglishLocales = installed,
                                        downloadableEnglishLocales = downloadable,
                                        activeLocale = exactMatch,
                                        offlineVerified = installed.isNotEmpty(),
                                        unavailableReason = null,
                                        userMessage = "Offline English ready ($exactMatch)."
                                    )
                                )
                            } else {
                                finish(
                                    VoiceCapability(
                                        apiLevel = Build.VERSION.SDK_INT,
                                        hasMicPermission = true,
                                        hasRecognizerService = true,
                                        onDeviceAvailable = true,
                                        installedEnglishLocales = installed,
                                        downloadableEnglishLocales = downloadable,
                                        activeLocale = preferredLocale,
                                        offlineVerified = true,
                                        unavailableReason = VoiceErrorReason.OFFLINE_PACK_MISSING,
                                        userMessage = if (downloadable.isNotEmpty()) {
                                            "Download the offline English pack ($preferredLocale) or type instead."
                                        } else {
                                            "Offline English pack not installed. Use typing instead."
                                        }
                                    )
                                )
                            }
                        }

                        override fun onError(error: Int) {
                            finish(
                                VoiceCapability(
                                    apiLevel = Build.VERSION.SDK_INT,
                                    hasMicPermission = true,
                                    hasRecognizerService = true,
                                    onDeviceAvailable = true,
                                    installedEnglishLocales = emptyList(),
                                    downloadableEnglishLocales = emptyList(),
                                    activeLocale = preferredLocale,
                                    offlineVerified = false,
                                    unavailableReason = null,
                                    userMessage = "Ready (offline-preferred). Typing is available if unavailable."
                                )
                            )
                        }
                    }
                )
            } catch (_: Throwable) {
                finish(
                    VoiceCapability(
                        apiLevel = Build.VERSION.SDK_INT,
                        hasMicPermission = true,
                        hasRecognizerService = true,
                        onDeviceAvailable = false,
                        installedEnglishLocales = emptyList(),
                        downloadableEnglishLocales = emptyList(),
                        activeLocale = preferredLocale,
                        offlineVerified = false,
                        unavailableReason = VoiceErrorReason.OFFLINE_UNAVAILABLE,
                        userMessage = "On-device English speech is unavailable. Use typing instead."
                    )
                )
            }
        }
    }

    /**
     * Requests Android's system UI to download an offline English pack (API 33+).
     */
    fun triggerEnglishModelDownload(
        context: Context,
        locale: String = DEFAULT_LOCALE,
        onComplete: (Boolean, String) -> Unit
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            onComplete(false, "Offline pack downloads require Android 13 or newer.")
            return
        }
        val appCtx = context.applicationContext
        val chosen = if (locale in SUPPORTED_ENGLISH_LOCALES) locale else DEFAULT_LOCALE
        mainHandler.post {
            try {
                val recognizer = SpeechRecognizer.createOnDeviceSpeechRecognizer(appCtx)
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(
                        RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                        RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                    )
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, chosen)
                }
                recognizer.triggerModelDownload(intent)
                mainHandler.postDelayed({
                    try {
                        recognizer.destroy()
                    } catch (_: Throwable) {
                    }
                }, 4000L)
                onComplete(true, "Offline English pack ($chosen) download requested.")
            } catch (e: Throwable) {
                onComplete(false, e.message ?: "Unable to request offline pack download.")
            }
        }
    }

    private fun isOnDeviceFlagTrue(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                SpeechRecognizer.isOnDeviceRecognitionAvailable(context)
            } catch (_: Throwable) {
                false
            }
        } else {
            hasRecognizerService(context)
        }
    }

    private fun deliver(onResult: (VoiceCapability) -> Unit, cap: VoiceCapability) {
        mainHandler.post { onResult(cap) }
    }
}
