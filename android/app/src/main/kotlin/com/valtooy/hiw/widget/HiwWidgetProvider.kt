package com.valtooy.hiw.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import com.valtooy.hiw.MainActivity
import com.valtooy.hiw.R
import com.valtooy.hiw.db.HiwLocalDb
import com.valtooy.hiw.db.WidgetSnapshotStore
import com.valtooy.hiw.voice.OfflineSpeechEngine
import com.valtooy.hiw.voice.VoiceCaptureActivity
import com.valtooy.hiw.voice.VoiceForegroundService
import org.json.JSONObject
import java.util.UUID
import kotlin.math.roundToInt

/**
 * Hardened pure-Kotlin 4x2 home-screen widget (PRD §3 W1, Phases 5 & 6).
 *
 * Security:
 * - Every internal action PendingIntent is FLAG_IMMUTABLE and carries a per-install secret token.
 * - Rejects spoofed external broadcasts targeting widget actions.
 * - Isolated per flavor via context.packageName (HIW vs HIWT never affect each other).
 *
 * Reliability:
 * - Reads only atomic widget_summary.json (< 2 KB) — zero Flutter VM or 3.5M DB load.
 * - Preserves pending drafts across unrelated refreshes and handles expiry gracefully.
 * - Auto-returns SAVED -> TODAY after 6 s via one-shot AlarmManager broadcast (zero polling).
 * - Commits combined foods + water under the draft's persistent stable opId (atomic commitBundle).
 * - Blocks one-tap Confirm when any food is unmatched or missing quantity.
 */
class HiwWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val AUTO_RETURN_REQ = 199

        fun refreshAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val comp = ComponentName(context, HiwWidgetProvider::class.java)
            val ids = mgr.getAppWidgetIds(comp)
            if (ids.isEmpty()) return
            val snapshot = WidgetSnapshotStore.read(context)
            val mode = snapshot?.optString("mode", "today") ?: "today"
            if (mode == "saved") {
                val until = snapshot?.optLong("savedUntilMs", 0L) ?: 0L
                if (until > System.currentTimeMillis()) {
                    scheduleAutoReturnToday(context, until)
                }
            }
            for (id in ids) {
                mgr.updateAppWidget(id, buildRemoteViews(context, snapshot))
            }
        }

        private fun scheduleAutoReturnToday(context: Context, triggerAtWallMs: Long) {
            try {
                val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                val pi = broadcastPi(context, HiwWidgetActions.returnToday(context), AUTO_RETURN_REQ)
                am.set(AlarmManager.RTC, triggerAtWallMs, pi)
            } catch (_: Throwable) {
            }
        }

        private fun immFlags(): Int = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        private fun broadcastPi(
            context: Context,
            action: String,
            reqCode: Int,
            extraOpId: String? = null
        ): PendingIntent {
            val token = HiwLocalDb.get(context).getOrCreateActionToken()
            val intent = Intent(context, HiwWidgetProvider::class.java).apply {
                this.action = action
                putExtra(HiwWidgetActions.EXTRA_TOKEN, token)
                if (extraOpId != null) putExtra(HiwWidgetActions.EXTRA_OP_ID, extraOpId)
            }
            return PendingIntent.getBroadcast(context, reqCode, intent, immFlags())
        }

        private fun captureActivityPi(
            context: Context,
            mode: String,
            reqCode: Int
        ): PendingIntent {
            val intent = Intent(context, VoiceCaptureActivity::class.java).apply {
                putExtra(VoiceCaptureActivity.EXTRA_MODE, mode)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            return PendingIntent.getActivity(context, reqCode, intent, immFlags())
        }

        private fun openAppPi(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(context, 100, intent, immFlags())
        }

        private fun buildRemoteViews(context: Context, snapshot: JSONObject?): RemoteViews {
            val rv = RemoteViews(context.packageName, R.layout.widget_hiw_4x2)
            rv.setTextViewText(R.id.widget_brand, context.getString(R.string.hiw_widget_label))

            val todayKey = HiwLocalDb.todayDateKey()
            val snapDate = snapshot?.optString("date", todayKey) ?: todayKey
            val isStaleDate = snapDate != todayKey

            val eatenKcal = if (isStaleDate) 0 else snapshot?.optInt("eatenKcal", 0) ?: 0
            val targetKcal = snapshot?.optInt("targetKcal", 2000) ?: 2000
            val proteinG = if (isStaleDate) 0.0 else snapshot?.optDouble("proteinG", 0.0) ?: 0.0
            val waterMl = if (isStaleDate) 0 else snapshot?.optInt("waterMl", 0) ?: 0
            val privacyHidden = snapshot?.optBoolean("privacyHidden", false) ?: false

            val rawMode = snapshot?.optString("mode", "today") ?: "today"
            val savedUntil = snapshot?.optLong("savedUntilMs", 0L) ?: 0L
            val draft = snapshot?.optJSONObject("draft")
            val sleepActive = snapshot?.optJSONObject("sleep") != null

            val effectiveSaved = rawMode == "saved" && (savedUntil == 0L || savedUntil > System.currentTimeMillis())

            // Active states always override bedtime suggestions.
            val mode = when {
                rawMode == "preparing" || rawMode == "listening" || rawMode == "processing" -> "listening"
                (rawMode == "review" || draft != null) && !effectiveSaved && rawMode != "unavailable" -> {
                    if (draft != null) "review" else "today"
                }
                effectiveSaved -> "saved"
                rawMode == "unavailable" -> "unavailable"
                sleepActive -> "bedtime"
                else -> "today"
            }

            rv.setViewVisibility(R.id.state_today, if (mode == "today") View.VISIBLE else View.GONE)
            rv.setViewVisibility(R.id.state_listening, if (mode == "listening") View.VISIBLE else View.GONE)
            rv.setViewVisibility(R.id.state_review, if (mode == "review") View.VISIBLE else View.GONE)
            rv.setViewVisibility(R.id.state_saved, if (mode == "saved") View.VISIBLE else View.GONE)
            rv.setViewVisibility(R.id.state_unavailable, if (mode == "unavailable") View.VISIBLE else View.GONE)
            rv.setViewVisibility(R.id.state_bedtime, if (mode == "bedtime") View.VISIBLE else View.GONE)

            // 1. TODAY
            if (privacyHidden) {
                rv.setTextViewText(R.id.txt_calories, "•••• kcal")
                rv.setTextViewText(R.id.txt_macros, "Protein ••g  •  Water ••••")
                rv.setImageViewResource(R.id.btn_privacy_toggle, R.drawable.ic_eye_off)
            } else {
                val waterStr = if (waterMl >= 1000) {
                    val liters = (waterMl / 100.0).roundToInt() / 10.0
                    "$liters L"
                } else {
                    "$waterMl ml"
                }
                rv.setTextViewText(R.id.txt_calories, "$eatenKcal / $targetKcal kcal")
                rv.setTextViewText(
                    R.id.txt_macros,
                    "Protein ${proteinG.roundToInt()}g  •  Water $waterStr"
                )
                rv.setImageViewResource(R.id.btn_privacy_toggle, R.drawable.ic_eye)
            }
            rv.setOnClickPendingIntent(R.id.summary_tap_area, openAppPi(context))
            rv.setOnClickPendingIntent(R.id.btn_mic, captureActivityPi(context, VoiceCaptureActivity.MODE_VOICE, 101))
            rv.setOnClickPendingIntent(R.id.btn_type_entry, captureActivityPi(context, VoiceCaptureActivity.MODE_TYPE, 102))
            rv.setOnClickPendingIntent(R.id.btn_quick_water, broadcastPi(context, HiwWidgetActions.quickWater(context), 103))
            rv.setOnClickPendingIntent(R.id.btn_privacy_toggle, broadcastPi(context, HiwWidgetActions.togglePrivacy(context), 104))

            // 2-4. PREPARING / LISTENING / PROCESSING
            if (mode == "listening") {
                val startedAt = snapshot?.optLong("listeningStartedAtMs", 0L) ?: 0L
                val base = if (startedAt > 0L) startedAt else SystemClock.elapsedRealtime()
                rv.setChronometer(R.id.listen_timer, base, null, rawMode == "listening")
            }
            rv.setOnClickPendingIntent(R.id.btn_listen_stop, broadcastPi(context, HiwWidgetActions.listenStop(context), 110))
            rv.setOnClickPendingIntent(R.id.btn_listen_cancel, broadcastPi(context, HiwWidgetActions.listenCancel(context), 111))

            // 5-7. REVIEW / EDIT / CONFIRM
            if (mode == "review" && draft != null) {
                val summaryText = draft.optString("summary", "Draft ready")
                val mealLabel = draft.optString("mealType", "meal").replaceFirstChar { it.uppercaseChar() }
                val dateLabel = draft.optString("dateLabel", "Today")
                val kcal = draft.optInt("totalCalories", 0)
                val prot = draft.optDouble("totalProtein", 0.0).roundToInt()
                val draftWater = draft.optInt("totalWaterMl", 0)
                val hasUnmatched = draft.optBoolean("hasUnmatched", false)
                val needsReview = draft.optBoolean("needsReview", false)
                rv.setTextViewText(
                    R.id.txt_review_title,
                    when {
                        hasUnmatched -> "RESOLVE ITEM • $dateLabel • $mealLabel"
                        needsReview -> "CHECK QUANTITY • $dateLabel • $mealLabel"
                        else -> "REVIEW DRAFT • $dateLabel • $mealLabel"
                    }
                )
                rv.setTextViewText(R.id.txt_review_summary, summaryText)
                rv.setTextViewText(
                    R.id.txt_review_totals,
                    buildString {
                        append("This entry: $kcal kcal • ${prot}g P")
                        if (draftWater > 0) append(" • $draftWater ml water")
                    }
                )
                if (needsReview || hasUnmatched) {
                    rv.setTextViewText(R.id.btn_review_confirm, "Review")
                    rv.setOnClickPendingIntent(R.id.btn_review_confirm, captureActivityPi(context, VoiceCaptureActivity.MODE_REVIEW, 120))
                } else {
                    rv.setTextViewText(R.id.btn_review_confirm, "Confirm")
                    rv.setOnClickPendingIntent(R.id.btn_review_confirm, broadcastPi(context, HiwWidgetActions.reviewConfirm(context), 120))
                }
            }
            rv.setOnClickPendingIntent(R.id.btn_review_edit, captureActivityPi(context, VoiceCaptureActivity.MODE_REVIEW, 121))
            rv.setOnClickPendingIntent(R.id.btn_review_cancel, broadcastPi(context, HiwWidgetActions.reviewCancel(context), 122))

            // 8. SAVED + UNDO
            if (mode == "saved") {
                val msg = snapshot?.optString("savedMessage", "Saved") ?: "Saved"
                val undoOpId = snapshot?.optString("undoOpId", "")?.takeIf { it.isNotEmpty() && it != "null" }
                rv.setTextViewText(R.id.txt_saved_title, "✓  $msg")
                rv.setTextViewText(
                    R.id.txt_saved_totals,
                    if (privacyHidden) "Today updated" else "Today: $eatenKcal kcal • ${proteinG.roundToInt()}g P • $waterMl ml"
                )
                rv.setViewVisibility(R.id.btn_saved_undo, if (undoOpId != null) View.VISIBLE else View.GONE)
                rv.setOnClickPendingIntent(R.id.btn_saved_undo, broadcastPi(context, HiwWidgetActions.undoLast(context), 130, undoOpId))
                rv.setOnClickPendingIntent(R.id.btn_saved_done, broadcastPi(context, HiwWidgetActions.returnToday(context), 131))
            }

            // 9. ERROR / UNAVAILABLE
            if (mode == "unavailable") {
                val msg = snapshot?.optString(
                    "unavailableMessage",
                    "Offline English voice needs permission or typing."
                ) ?: "Offline English voice needs permission or typing."
                rv.setTextViewText(R.id.txt_unavailable_msg, msg)
                rv.setOnClickPendingIntent(R.id.btn_unavail_fix, captureActivityPi(context, VoiceCaptureActivity.MODE_VOICE, 140))
                rv.setOnClickPendingIntent(R.id.btn_unavail_type, captureActivityPi(context, VoiceCaptureActivity.MODE_TYPE, 141))
                rv.setOnClickPendingIntent(R.id.btn_unavail_cancel, broadcastPi(context, HiwWidgetActions.returnToday(context), 142))
            }

            return rv
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        HiwLocalDb.get(context).refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action ?: return
        val db = HiwLocalDb.get(context)

        // System lifecycle broadcasts do not carry our internal token.
        when (action) {
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_BOOT_COMPLETED -> {
                db.refreshWidgetSnapshotAndNotify(widgetMode = "today")
                return
            }
        }

        // Security hardening: verify trusted internal action token on all widget mutation intents.
        val isOurAction = action.startsWith("${context.packageName}.WIDGET_")
        if (!isOurAction) return
        if (!db.isValidActionToken(intent.getStringExtra(HiwWidgetActions.EXTRA_TOKEN))) {
            return
        }

        when (action) {
            HiwWidgetActions.quickWater(context) -> {
                db.commitWater(
                    opId = "w_${UUID.randomUUID()}",
                    localDate = HiwLocalDb.todayDateKey(),
                    volumeMl = 250,
                    source = "widget_quick_water"
                )
            }
            HiwWidgetActions.togglePrivacy(context) -> {
                db.setPrivacyHidden(!db.isPrivacyHidden())
            }
            HiwWidgetActions.listenStop(context) -> {
                OfflineSpeechEngine.stop()
                VoiceForegroundService.stop(context)
            }
            HiwWidgetActions.listenCancel(context) -> {
                OfflineSpeechEngine.cancel()
                VoiceForegroundService.stop(context)
                db.refreshWidgetSnapshotAndNotify(widgetMode = "today")
            }
            HiwWidgetActions.reviewConfirm(context) -> {
                commitStoredDraftAtomically(db)
            }
            HiwWidgetActions.reviewCancel(context) -> {
                db.clearWidgetDraft()
            }
            HiwWidgetActions.undoLast(context) -> {
                val opId = intent.getStringExtra(HiwWidgetActions.EXTRA_OP_ID)
                if (!opId.isNullOrEmpty()) {
                    db.undoOperation(opId)
                } else {
                    db.refreshWidgetSnapshotAndNotify(widgetMode = "today")
                }
            }
            HiwWidgetActions.returnToday(context) -> {
                db.refreshWidgetSnapshotAndNotify(widgetMode = "today")
            }
        }
    }

    private fun commitStoredDraftAtomically(db: HiwLocalDb) {
        val draft = db.getActiveWidgetDraft() ?: run {
            db.refreshWidgetSnapshotAndNotify(widgetMode = "today")
            return
        }
        // Never silently save unmatched items with zero calories.
        if (draft.optBoolean("hasUnmatched", false)) {
            db.refreshWidgetSnapshotAndNotify(widgetMode = "review")
            return
        }
        val opId = draft.optString("opId", "").ifEmpty { "wb_${UUID.randomUUID()}" }
        val dateKey = draft.optString("localDate", HiwLocalDb.todayDateKey())
        val mealType = draft.optString("mealType", "snack")
        val foodsArr = draft.optJSONArray("foods")
        val watersArr = draft.optJSONArray("waters")

        val items = mutableListOf<Map<String, Any?>>()
        if (foodsArr != null) {
            for (i in 0 until foodsArr.length()) {
                val f = foodsArr.optJSONObject(i) ?: continue
                if (f.optBoolean("unmatched", false)) continue
                items.add(mapOf(
                    "name" to f.optString("name", "Food"),
                    "qty" to f.optDouble("qty", 1.0),
                    "unit" to f.optString("unit", "serving"),
                    "weightG" to f.optInt("weightG", 0),
                    "calories" to f.optInt("calories", 0),
                    "protein" to f.optDouble("protein", 0.0),
                    "carbs" to f.optDouble("carbs", 0.0),
                    "fats" to f.optDouble("fats", 0.0),
                    "fiber" to f.optDouble("fiber", 0.0)
                ))
            }
        }
        var totalMl = 0
        if (watersArr != null) {
            for (i in 0 until watersArr.length()) {
                totalMl += watersArr.optJSONObject(i)?.optInt("volumeMl", 0) ?: 0
            }
        }

        // Single atomic transaction for ALL foods + water + rewards + draft clear!
        db.commitBundle(
            opId = opId,
            localDate = dateKey,
            mealType = mealType,
            source = "widget_voice",
            items = items,
            waterMl = totalMl,
            clearDraft = true
        )
    }
}
