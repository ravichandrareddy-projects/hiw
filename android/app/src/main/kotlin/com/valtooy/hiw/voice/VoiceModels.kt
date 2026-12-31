package com.valtooy.hiw.voice

import org.json.JSONArray
import org.json.JSONObject

/**
 * Structured capability report returned to both Flutter and the 4x2 widget.
 * English-only release: checks en-IN (default) and en-US (fallback).
 */
data class VoiceCapability(
    val apiLevel: Int,
    val hasMicPermission: Boolean,
    val hasRecognizerService: Boolean,
    val onDeviceAvailable: Boolean,
    val installedEnglishLocales: List<String>,
    val downloadableEnglishLocales: List<String>,
    val activeLocale: String,
    val offlineVerified: Boolean,
    val unavailableReason: String?,
    val userMessage: String
) {
    val canListenOffline: Boolean
        get() = hasMicPermission &&
            hasRecognizerService &&
            onDeviceAvailable &&
            unavailableReason == null

    fun toMap(): Map<String, Any?> = mapOf(
        "apiLevel" to apiLevel,
        "hasMicPermission" to hasMicPermission,
        "hasRecognizerService" to hasRecognizerService,
        "onDeviceAvailable" to onDeviceAvailable,
        "installedEnglishLocales" to installedEnglishLocales,
        "downloadableEnglishLocales" to downloadableEnglishLocales,
        "activeLocale" to activeLocale,
        "offlineVerified" to offlineVerified,
        "canListenOffline" to canListenOffline,
        "unavailableReason" to unavailableReason,
        "userMessage" to userMessage
    )

    fun toJson(): JSONObject = JSONObject().apply {
        put("apiLevel", apiLevel)
        put("hasMicPermission", hasMicPermission)
        put("hasRecognizerService", hasRecognizerService)
        put("onDeviceAvailable", onDeviceAvailable)
        put("installedEnglishLocales", JSONArray(installedEnglishLocales))
        put("downloadableEnglishLocales", JSONArray(downloadableEnglishLocales))
        put("activeLocale", activeLocale)
        put("offlineVerified", offlineVerified)
        put("canListenOffline", canListenOffline)
        put("unavailableReason", unavailableReason ?: JSONObject.NULL)
        put("userMessage", userMessage)
    }
}

object VoiceErrorReason {
    const val PERMISSION_DENIED = "permission_denied"
    const val RECOGNIZER_MISSING = "recognizer_missing"
    const val OFFLINE_UNAVAILABLE = "offline_unavailable"
    const val OFFLINE_PACK_MISSING = "offline_pack_missing"
    const val BUSY = "busy"
    const val NO_MATCH = "no_match"
    const val TIMEOUT = "timeout"
    const val AUDIO_INTERRUPTED = "audio_interrupted"
    const val NETWORK_REQUIRED_BLOCKED = "network_required_blocked"
    const val UNKNOWN = "unknown"
}
