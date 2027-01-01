package com.valtooy.hiw.voice

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import android.view.View
import android.widget.Button
import android.widget.Chronometer
import android.widget.EditText
import android.widget.ImageButton
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.core.app.ActivityCompat
import com.valtooy.hiw.R
import com.valtooy.hiw.db.HiwLocalDb
import org.json.JSONObject
import java.util.UUID
import kotlin.math.roundToInt

/**
 * Ultra-lightweight translucent pure-Kotlin recorder & review activity.
 *
 * Launched directly from the 4x2 home-screen widget so low-end 3-4 GB RAM phones
 * NEVER have to cold-boot the Flutter VM, Thermion 3D avatar, or .tsv.gz food index.
 * Returns straight to the home screen via finish() after Confirm or Cancel.
 */
class VoiceCaptureActivity : Activity() {
    companion object {
        const val EXTRA_MODE = "mode"
        const val MODE_VOICE = "voice"
        const val MODE_TYPE = "type"
        const val MODE_REVIEW = "review"
        private const val REQ_MIC = 9001
    }

    private lateinit var db: HiwLocalDb
    private lateinit var txtTitle: TextView
    private lateinit var txtStatus: TextView
    private lateinit var chronometer: Chronometer
    private lateinit var meterBox: LinearLayout
    private lateinit var rmsBar: SpeechMeter
    private lateinit var inputBox: EditText
    private lateinit var reviewBox: LinearLayout
    private lateinit var txtReviewMeta: TextView
    private lateinit var txtReviewLines: TextView
    private lateinit var txtReviewTotals: TextView
    private lateinit var btnPrimary: Button
    private lateinit var btnSecondary: Button
    private lateinit var btnClose: ImageButton

    private var currentDraft: EnglishMealParser.ParsedDraft? = null
    private var uiState = "checking"
    private var reduceMotion = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_voice_capture)

        db = HiwLocalDb.get(this)
        reduceMotion = isReducedMotion()

        txtTitle = findViewById(R.id.capture_title)
        txtStatus = findViewById(R.id.capture_status)
        chronometer = findViewById(R.id.capture_timer)
        meterBox = findViewById(R.id.capture_meter)
        rmsBar = findViewById(R.id.rms_bar)
        inputBox = findViewById(R.id.capture_input)
        reviewBox = findViewById(R.id.capture_review_box)
        txtReviewMeta = findViewById(R.id.capture_review_meta)
        txtReviewLines = findViewById(R.id.capture_review_lines)
        txtReviewTotals = findViewById(R.id.capture_review_totals)
        btnPrimary = findViewById(R.id.btn_capture_primary)
        btnSecondary = findViewById(R.id.btn_capture_secondary)
        btnClose = findViewById(R.id.capture_close)

        txtTitle.text = "${getString(R.string.hiw_widget_label)} Voice Log"

        btnClose.setOnClickListener { cancelAndFinish() }
        findViewById<View>(R.id.capture_backdrop).setOnClickListener {
            if (uiState != "listening") finish()
        }

        when (intent?.getStringExtra(EXTRA_MODE) ?: MODE_VOICE) {
            MODE_TYPE -> showTypeMode()
            MODE_REVIEW -> restoreOrType()
            else -> beginVoiceFlow()
        }
    }

    override fun onDestroy() {
        if (OfflineSpeechEngine.isActive()) {
            OfflineSpeechEngine.cancel()
        }
        VoiceForegroundService.stop(this)
        super.onDestroy()
    }

    private fun isReducedMotion(): Boolean {
        return try {
            Settings.Global.getFloat(
                contentResolver,
                Settings.Global.ANIMATOR_DURATION_SCALE,
                1f
            ) == 0f
        } catch (_: Throwable) {
            false
        }
    }

    private fun beginVoiceFlow() {
        if (!VoiceCapabilityChecker.hasMicPermission(this)) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.RECORD_AUDIO),
                REQ_MIC
            )
            return
        }
        uiState = "preparing"
        txtStatus.text = "Preparing microphone…"
        db.refreshWidgetSnapshotAndNotify(widgetMode = "preparing")
        VoiceCapabilityChecker.check(this, VoiceCapabilityChecker.DEFAULT_LOCALE) { cap ->
            if (!cap.canListenOffline) {
                db.refreshWidgetSnapshotAndNotify(
                    widgetMode = "unavailable",
                    unavailableReason = cap.unavailableReason,
                    unavailableMessage = cap.userMessage
                )
                showUnavailable(cap)
            } else {
                startListening(cap.activeLocale)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQ_MIC) return
        if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
            beginVoiceFlow()
        } else {
            db.refreshWidgetSnapshotAndNotify(
                widgetMode = "unavailable",
                unavailableReason = VoiceErrorReason.PERMISSION_DENIED,
                unavailableMessage = "Microphone permission denied. Tap Fix or Type."
            )
            txtStatus.text = "Microphone permission is needed for voice logging. You can type instead or open App Settings."
            inputBox.visibility = View.GONE
            reviewBox.visibility = View.GONE
            meterBox.visibility = View.GONE
            chronometer.visibility = View.GONE
            btnSecondary.text = "Type"
            btnSecondary.setOnClickListener { showTypeMode() }
            btnPrimary.text = "Settings"
            btnPrimary.setOnClickListener {
                startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", packageName, null)
                    }
                )
                finish()
            }
        }
    }

    private fun startListening(locale: String) {
        uiState = "listening"
        inputBox.visibility = View.GONE
        reviewBox.visibility = View.GONE
        meterBox.visibility = if (reduceMotion) View.GONE else View.VISIBLE
        rmsBar.reset()
        txtStatus.text = "Listening ($locale, offline)…"

        val startElapsed = SystemClock.elapsedRealtime()
        chronometer.base = startElapsed
        chronometer.visibility = View.VISIBLE
        chronometer.start()

        btnSecondary.text = "Cancel"
        btnSecondary.setOnClickListener { cancelAndFinish() }
        btnPrimary.text = "Stop"
        btnPrimary.setOnClickListener {
            db.refreshWidgetSnapshotAndNotify(widgetMode = "processing")
            OfflineSpeechEngine.stop()
            VoiceForegroundService.stop(this)
            txtStatus.text = "Processing…"
        }

        VoiceForegroundService.start(this)
        db.refreshWidgetSnapshotAndNotify(
            widgetMode = "listening",
            listeningStartedAtMs = startElapsed
        )

        OfflineSpeechEngine.start(this, locale, object : OfflineSpeechEngine.Listener {
            override fun onListeningStarted(startedAtElapsedMs: Long, locale: String) {
                chronometer.base = startedAtElapsedMs
            }

            override fun onRmsChanged(level: Float) {
                if (!reduceMotion) {
                    rmsBar.sample(level)
                }
            }

            override fun onPartialTranscript(text: String) {
                txtStatus.text = text
            }

            override fun onFinalTranscript(
                text: String,
                alternatives: List<String>,
                latencyMs: Long
            ) {
                chronometer.stop()
                chronometer.visibility = View.GONE
                meterBox.visibility = View.GONE
                VoiceForegroundService.stop(this@VoiceCaptureActivity)
                val parsed = EnglishMealParser.parse(db, text, currentDraft)
                currentDraft = parsed
                db.saveWidgetDraft(parsed.toJson())
                showReview(parsed)
            }

            override fun onError(reason: String, message: String) {
                chronometer.stop()
                chronometer.visibility = View.GONE
                meterBox.visibility = View.GONE
                VoiceForegroundService.stop(this@VoiceCaptureActivity)
                db.refreshWidgetSnapshotAndNotify(
                    widgetMode = "unavailable",
                    unavailableReason = reason,
                    unavailableMessage = message
                )
                txtStatus.text = message
                btnSecondary.text = "Type"
                btnSecondary.setOnClickListener { showTypeMode() }
                btnPrimary.text = "Retry"
                btnPrimary.setOnClickListener { beginVoiceFlow() }
            }

            override fun onStopped() {
                chronometer.stop()
                chronometer.visibility = View.GONE
                meterBox.visibility = View.GONE
                VoiceForegroundService.stop(this@VoiceCaptureActivity)
            }
        })
    }

    private fun showUnavailable(cap: VoiceCapability) {
        uiState = "unavailable"
        meterBox.visibility = View.GONE
        chronometer.visibility = View.GONE
        reviewBox.visibility = View.GONE
        inputBox.visibility = View.GONE
        txtStatus.text = cap.userMessage
        btnSecondary.text = "Type"
        btnSecondary.setOnClickListener { showTypeMode() }
        if (cap.unavailableReason == VoiceErrorReason.OFFLINE_PACK_MISSING &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU
        ) {
            btnPrimary.text = "Download"
            btnPrimary.setOnClickListener {
                VoiceCapabilityChecker.triggerEnglishModelDownload(this, cap.activeLocale) { _, msg ->
                    txtStatus.text = msg
                }
            }
        } else {
            btnPrimary.text = "Retry"
            btnPrimary.setOnClickListener { beginVoiceFlow() }
        }
    }

    private fun showTypeMode(prefill: String = "") {
        uiState = "type"
        meterBox.visibility = View.GONE
        chronometer.visibility = View.GONE
        reviewBox.visibility = View.GONE
        txtStatus.text = "Type your meal or water amount:"
        inputBox.visibility = View.VISIBLE
        if (prefill.isNotEmpty()) inputBox.setText(prefill)
        inputBox.requestFocus()

        btnSecondary.text = "Use Mic"
        btnSecondary.setOnClickListener { beginVoiceFlow() }
        btnPrimary.text = "Parse"
        btnPrimary.setOnClickListener {
            val text = inputBox.text.toString().trim()
            if (text.isEmpty()) return@setOnClickListener
            val parsed = EnglishMealParser.parse(db, text, currentDraft)
            currentDraft = parsed
            db.saveWidgetDraft(parsed.toJson())
            showReview(parsed)
        }
    }

    private fun restoreOrType() {
        val raw = db.getActiveWidgetDraft()
        if (raw == null) {
            showTypeMode()
            return
        }
        val transcript = raw.optString("rawTranscript", "")
        if (transcript.isNotEmpty()) {
            var folded: EnglishMealParser.ParsedDraft? = null
            for (segment in transcript.split(" | ")) {
                val clean = segment.trim()
                if (clean.isNotEmpty()) {
                    folded = EnglishMealParser.parse(db, clean, folded)
                }
            }
            if (folded != null) {
                currentDraft = folded
                showReview(folded)
                return
            }
        }
        showTypeMode()
    }

    private fun showReview(draft: EnglishMealParser.ParsedDraft) {
        uiState = "review"
        meterBox.visibility = View.GONE
        chronometer.visibility = View.GONE
        inputBox.visibility = View.GONE
        reviewBox.visibility = View.VISIBLE

        val mealLabel = draft.mealType.replaceFirstChar { it.uppercaseChar() }
        txtStatus.text = if (draft.foods.isEmpty() && draft.waters.isEmpty()) {
            "No food or water detected. Tap Add/Edit to refine."
        } else if (draft.needsReview) {
            "Please check quantity or unmatched items before saving."
        } else {
            "Ready to save:"
        }
        txtReviewMeta.text = "${draft.dateLabel} (${draft.localDate})  •  $mealLabel"

        val lines = mutableListOf<String>()
        for (f in draft.foods) {
            val qLabel = if (f.unit == "g" || f.unit == "ml") "${f.weightG}${f.unit}" else {
                val n = if (f.qty % 1.0 == 0.0) f.qty.toInt().toString() else f.qty.toString()
                "$n ${f.unit}"
            }
            val warn = when {
                f.unmatched -> " (pick match in app)"
                f.needsQuantity -> " (est. — adjust qty)"
                else -> ""
            }
            lines.add("• ${f.name} — $qLabel (${f.calories} kcal)$warn")
        }
        for (w in draft.waters) {
            lines.add("• Water — ${w.volumeMl} ml")
        }
        txtReviewLines.text = if (lines.isEmpty()) "No items yet" else lines.joinToString("\n")
        txtReviewTotals.text = buildString {
            append("Meal total: ${draft.totalCalories} kcal  •  ${draft.totalProtein}g P")
            if (draft.totalWaterMl > 0) append("  •  Water: ${draft.totalWaterMl} ml")
        }

        btnSecondary.text = "Add more"
        btnSecondary.setOnClickListener {
            showTypeMode()
        }
        btnPrimary.text = if (draft.hasUnmatched) "Edit item" else "Confirm"
        btnPrimary.setOnClickListener {
            if (draft.hasUnmatched) {
                showTypeMode()
            } else {
                commitAndClose(draft)
            }
        }
    }

    private fun commitAndClose(draft: EnglishMealParser.ParsedDraft) {
        if (draft.hasUnmatched) {
            showTypeMode()
            return
        }
        val items = draft.foods.map { f ->
            mapOf(
                "name" to f.name,
                "qty" to f.qty,
                "unit" to f.unit,
                "weightG" to f.weightG,
                "calories" to f.calories,
                "protein" to f.protein,
                "carbs" to f.carbs,
                "fats" to f.fats,
                "fiber" to f.fiber
            )
        }
        // Single atomic transaction under the draft's persistent stable opId!
        db.commitBundle(
            opId = draft.opId,
            localDate = draft.localDate,
            mealType = draft.mealType,
            source = "widget_voice",
            items = items,
            waterMl = draft.totalWaterMl,
            clearDraft = true
        )
        // Automatically open the main app so Dinner, macros, History & Avatar sync & display immediately.
        try {
            startActivity(
                Intent(this, com.valtooy.hiw.MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                }
            )
        } catch (_: Throwable) {
        }
        finish()
    }

    private fun cancelAndFinish() {
        OfflineSpeechEngine.cancel()
        VoiceForegroundService.stop(this)
        db.clearWidgetDraft()
        finish()
    }
}
