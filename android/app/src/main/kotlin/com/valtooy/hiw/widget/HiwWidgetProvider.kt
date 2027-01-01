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
import android.provider.Settings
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
import kotlin.math.ceil
import kotlin.math.roundToInt

/**
 * Hardened pure-Kotlin 4x2 home-screen widget (PRD §3 W1, Phases 5 & 6).
 *
 * HIW logo-styled obsidian dashboard with glowing cyan-to-lime border:
 * - Top: Brand leaf + HIW/HIWT + TODAY badge + privacy toggle + Food/Water segmented tabs.
 * - Food tab: Live flaming calorie icon + % bar, Protein card box, Live dripping water glass box.
 * - Water tab: Large live water glass + ml progress bar + 1h check-in status + cup-size picker (150/250/350/500 ml).
 * - Bottom dock: Quick water button (user-selected step), Type meal pill, Live waveform voice recorder card.
 *
 * Security:
 * - Every internal action PendingIntent is FLAG_IMMUTABLE and carries a per-install secret token.
 * - Isolated per flavor via context.packageName (HIW vs HIWT never affect each other).
 */
class HiwWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val AUTO_RETURN_REQ = 199
        private const val WATER_REMINDER_REQ = 200

        fun refreshAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val comp = ComponentName(context, HiwWidgetProvider::class.java)
            val ids = mgr.getAppWidgetIds(comp)
            if (ids.isEmpty()) return
            val snapshot = WidgetSnapshotStore.read(context)
            val mode = snapshot?.optString("mode", "today") ?: "today"
            val nowMs = System.currentTimeMillis()
            if (mode == "saved") {
                val until = snapshot?.optLong("savedUntilMs", 0L) ?: 0L
                if (until > nowMs) {
                    scheduleOneShotRefresh(context, until, AUTO_RETURN_REQ)
                }
            }
            val nextWaterDueMs = snapshot?.optLong("nextWaterDueMs", 0L) ?: 0L
            if (nextWaterDueMs > nowMs) {
                scheduleOneShotRefresh(context, nextWaterDueMs + 1_000L, WATER_REMINDER_REQ)
            }
            for (id in ids) {
                mgr.updateAppWidget(id, buildRemoteViews(context, snapshot))
            }
        }

        private fun scheduleOneShotRefresh(context: Context, triggerAtWallMs: Long, reqCode: Int) {
            try {
                val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
                val pi = broadcastPi(context, HiwWidgetActions.returnToday(context), reqCode)
                am.set(AlarmManager.RTC, triggerAtWallMs, pi)
            } catch (_: Throwable) {
            }
        }

        private fun isReducedMotion(context: Context): Boolean {
            return try {
                Settings.Global.getFloat(
                    context.contentResolver,
                    Settings.Global.ANIMATOR_DURATION_SCALE,
                    1f
                ) == 0f
            } catch (_: Throwable) {
                false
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
            extraOpId: String? = null,
            extraWaterMl: Int? = null
        ): PendingIntent {
            val token = HiwLocalDb.get(context).getOrCreateActionToken()
            val intent = Intent(context, HiwWidgetProvider::class.java).apply {
                this.action = action
                putExtra(HiwWidgetActions.EXTRA_TOKEN, token)
                if (extraOpId != null) putExtra(HiwWidgetActions.EXTRA_OP_ID, extraOpId)
                if (extraWaterMl != null) putExtra(HiwWidgetActions.EXTRA_WATER_ML, extraWaterMl)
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
            val targetKcal = (snapshot?.optInt("targetKcal", 2000) ?: 2000).coerceAtLeast(1)
            val proteinG = if (isStaleDate) 0.0 else snapshot?.optDouble("proteinG", 0.0) ?: 0.0
            val targetProteinG = (snapshot?.optInt("targetProteinG", 120) ?: 120).coerceAtLeast(1)
            val waterMl = if (isStaleDate) 0 else snapshot?.optInt("waterMl", 0) ?: 0
            val targetWaterMl = (snapshot?.optInt("targetWaterMl", 2500) ?: 2500).coerceAtLeast(1)
            val quickWaterMl = (snapshot?.optInt("quickWaterMl", 250) ?: 250).coerceIn(50, 1000)
            val nextWaterDueMs = snapshot?.optLong("nextWaterDueMs", 0L) ?: 0L
            val activeTab = if (snapshot?.optString("widgetTab", "food") == "water") "water" else "food"
            val privacyHidden = snapshot?.optBoolean("privacyHidden", false) ?: false
            val animsOn = (snapshot?.optBoolean("animEnabled", true) ?: true) && !isReducedMotion(context)

            val nowMs = System.currentTimeMillis()
            val waterDue = nextWaterDueMs <= nowMs
            val minsLeft = if (waterDue) 0 else ceil((nextWaterDueMs - nowMs) / 60_000.0).toInt().coerceIn(1, 60)

            val rawMode = snapshot?.optString("mode", "today") ?: "today"
            val savedUntil = snapshot?.optLong("savedUntilMs", 0L) ?: 0L
            val draft = snapshot?.optJSONObject("draft")
            val sleepActive = snapshot?.optJSONObject("sleep") != null

            val effectiveSaved = rawMode == "saved" && (savedUntil == 0L || savedUntil > nowMs)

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

            // Live animated vs static icons (respects widget anim toggle & reduced motion)
            val animVis = if (animsOn) View.VISIBLE else View.GONE
            val staticVis = if (animsOn) View.GONE else View.VISIBLE
            rv.setViewVisibility(R.id.anim_flame_view, animVis)
            rv.setViewVisibility(R.id.static_flame_view, staticVis)
            rv.setViewVisibility(R.id.anim_water_glass_view, animVis)
            rv.setViewVisibility(R.id.static_water_glass_view, staticVis)
            rv.setViewVisibility(R.id.anim_water_tab_glass, animVis)
            rv.setViewVisibility(R.id.static_water_tab_glass, staticVis)
            rv.setViewVisibility(R.id.anim_wave_view, animVis)
            rv.setViewVisibility(R.id.static_wave_view, staticVis)

            // Segmented header tabs: Food | Water
            val isFood = activeTab == "food"
            rv.setViewVisibility(R.id.panel_food, if (isFood) View.VISIBLE else View.GONE)
            rv.setViewVisibility(R.id.panel_water, if (!isFood) View.VISIBLE else View.GONE)
            rv.setInt(R.id.tab_food, "setBackgroundResource", if (isFood) R.drawable.bg_widget_tab_active else 0)
            rv.setInt(R.id.tab_water, "setBackgroundResource", if (!isFood) R.drawable.bg_widget_tab_water_active else 0)
            rv.setTextColor(R.id.txt_tab_food, if (isFood) 0xFF041A0E.toInt() else 0xFFCBE7F2.toInt())
            rv.setTextColor(R.id.txt_tab_water, if (!isFood) 0xFFFFFFFF.toInt() else 0xFFCBE7F2.toInt())

            rv.setOnClickPendingIntent(R.id.tab_food, broadcastPi(context, HiwWidgetActions.tabFood(context), 150))
            rv.setOnClickPendingIntent(R.id.tab_water, broadcastPi(context, HiwWidgetActions.tabWater(context), 151))
            rv.setOnClickPendingIntent(R.id.water_box_tap, broadcastPi(context, HiwWidgetActions.tabWater(context), 151))

            // 1. TODAY — Food & Water metrics
            if (privacyHidden) {
                rv.setTextViewText(R.id.txt_calories, "••••")
                rv.setTextViewText(R.id.txt_calories_goal, "/ hidden")
                rv.setProgressBar(R.id.prog_calories, 100, 0, false)
                rv.setTextViewText(R.id.txt_kcal_pct, "--")
                rv.setTextViewText(R.id.txt_protein, "•• g")
                rv.setTextViewText(R.id.txt_protein_goal, "")
                rv.setTextViewText(R.id.txt_water_value, "••• ml")
                rv.setTextViewText(R.id.txt_water_tab_ml, "••••")
                rv.setTextViewText(R.id.txt_water_tab_goal, "/ hidden")
                rv.setProgressBar(R.id.prog_water, 100, 0, false)
                rv.setImageViewResource(R.id.btn_privacy_toggle, R.drawable.ic_eye_off)
            } else {
                val pInt = proteinG.roundToInt()
                val kcalPct = ((eatenKcal * 100.0) / targetKcal).roundToInt().coerceIn(0, 100)
                val waterPct = ((waterMl * 100.0) / targetWaterMl).roundToInt().coerceIn(0, 100)
                rv.setTextViewText(R.id.txt_calories, "$eatenKcal")
                rv.setTextViewText(R.id.txt_calories_goal, "/ $targetKcal kcal")
                rv.setProgressBar(R.id.prog_calories, 100, kcalPct, false)
                rv.setTextViewText(R.id.txt_kcal_pct, "$kcalPct%")
                rv.setTextViewText(R.id.txt_protein, "$pInt g")
                rv.setTextViewText(R.id.txt_protein_goal, "/${targetProteinG}g")
                rv.setTextViewText(R.id.txt_water_value, "$waterMl ml")
                rv.setTextViewText(R.id.txt_water_tab_ml, "$waterMl")
                rv.setTextViewText(R.id.txt_water_tab_goal, "/ $targetWaterMl ml")
                rv.setProgressBar(R.id.prog_water, 100, waterPct, false)
                rv.setImageViewResource(R.id.btn_privacy_toggle, R.drawable.ic_eye)
            }

            // Hourly hydration check-in indicator (logging itself is NEVER blocked!)
            rv.setViewVisibility(R.id.dot_water_due, if (waterDue) View.VISIBLE else View.GONE)
            rv.setTextViewText(
                R.id.txt_water_reminder,
                if (waterDue) "Hourly update ready • tap +$quickWaterMl ml" else "Next 1h reward in ${minsLeft}m • log anytime"
            )
            rv.setTextViewText(
                R.id.btn_quick_water,
                if (waterDue) "+$quickWaterMl ml Water" else "+$quickWaterMl ml • ${minsLeft}m"
            )

            // Water cup-size preset chips inside Water tab
            val presetButtons = listOf(
                R.id.btn_water_150 to 150,
                R.id.btn_water_250 to 250,
                R.id.btn_water_350 to 350,
                R.id.btn_water_500 to 500
            )
            for ((idx, pair) in presetButtons.withIndex()) {
                val (viewId, mlVal) = pair
                val selected = quickWaterMl == mlVal
                rv.setInt(
                    viewId,
                    "setBackgroundResource",
                    if (selected) R.drawable.bg_widget_preset_active else R.drawable.bg_widget_preset_chip
                )
                rv.setOnClickPendingIntent(
                    viewId,
                    broadcastPi(context, HiwWidgetActions.setWaterStep(context), 160 + idx, extraWaterMl = mlVal)
                )
            }

            // Bottom dock & header tap targets
            rv.setOnClickPendingIntent(R.id.summary_tap_area, openAppPi(context))
            rv.setOnClickPendingIntent(R.id.food_metrics_tap, openAppPi(context))
            rv.setOnClickPendingIntent(R.id.btn_mic, captureActivityPi(context, VoiceCaptureActivity.MODE_VOICE, 101))
            rv.setOnClickPendingIntent(R.id.btn_type_entry, captureActivityPi(context, VoiceCaptureActivity.MODE_TYPE, 102))
            rv.setOnClickPendingIntent(R.id.btn_quick_water_box, broadcastPi(context, HiwWidgetActions.quickWater(context), 103))
            rv.setOnClickPendingIntent(R.id.btn_privacy_toggle, broadcastPi(context, HiwWidgetActions.togglePrivacy(context), 104))
            rv.setOnClickPendingIntent(R.id.btn_sleep, broadcastPi(context, HiwWidgetActions.sleepStart(context), 105))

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
                rv.setOnClickPendingIntent(R.id.btn_saved_done, openAppPi(context))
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

            // 10. BEDTIME ACTIVE (1-tap sleep tracking, food logging stays reachable)
            if (mode == "bedtime") {
                val sleepObj = snapshot?.optJSONObject("sleep")
                val startWallMs = sleepObj?.optLong("startWallMs", 0L) ?: 0L
                val startElapsed = sleepObj?.optLong("startElapsedMs", 0L) ?: 0L
                val clockText = if (startWallMs > 0L) {
                    val fmt = java.text.SimpleDateFormat("h:mm a", java.util.Locale.getDefault())
                    "Started ${fmt.format(java.util.Date(startWallMs))}"
                } else {
                    "Bedtime active"
                }
                val base = if (startElapsed > 0L && startElapsed <= SystemClock.elapsedRealtime()) {
                    startElapsed
                } else if (startWallMs > 0L) {
                    (SystemClock.elapsedRealtime() - (nowMs - startWallMs).coerceAtLeast(0L))
                } else {
                    SystemClock.elapsedRealtime()
                }
                rv.setTextViewText(R.id.txt_bedtime_sub, clockText)
                rv.setChronometer(R.id.sleep_timer, base, null, true)
                rv.setOnClickPendingIntent(R.id.btn_sleep_wake, broadcastPi(context, HiwWidgetActions.sleepWake(context), 170))
                rv.setOnClickPendingIntent(R.id.btn_sleep_log_food, captureActivityPi(context, VoiceCaptureActivity.MODE_VOICE, 171))
                rv.setOnClickPendingIntent(R.id.btn_sleep_cancel, broadcastPi(context, HiwWidgetActions.sleepCancel(context), 172))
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
            HiwWidgetActions.tabFood(context) -> db.setWidgetTab("food")
            HiwWidgetActions.tabWater(context) -> db.setWidgetTab("water")
            HiwWidgetActions.setWaterStep(context) -> {
                val ml = intent.getIntExtra(HiwWidgetActions.EXTRA_WATER_ML, 250)
                db.setQuickWaterMl(ml)
            }
            HiwWidgetActions.sleepStart(context) -> db.startBedtime()
            HiwWidgetActions.sleepCancel(context) -> db.cancelBedtime()
            HiwWidgetActions.sleepWake(context) -> {
                db.wakeFromBedtime()
                try {
                    context.startActivity(
                        Intent(context, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                        }
                    )
                } catch (_: Throwable) {
                }
            }
            HiwWidgetActions.quickWater(context) -> {
                val ml = db.getQuickWaterMl()
                db.commitWater(
                    opId = "w_${UUID.randomUUID()}",
                    localDate = HiwLocalDb.todayDateKey(),
                    volumeMl = ml,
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
                try {
                    context.startActivity(
                        Intent(context, MainActivity::class.java).apply {
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                        }
                    )
                } catch (_: Throwable) {
                }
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
