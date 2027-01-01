package com.valtooy.hiw.db

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import com.valtooy.hiw.widget.HiwWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID
import kotlin.math.roundToInt

/**
 * Single authoritative local SQLite WAL writer shared by:
 * - Flutter app (via LocalDbBridge)
 * - 4x2 Android home-screen widget (quick water, confirm, undo, privacy)
 * - Pure-Kotlin VoiceCaptureActivity (closed-app voice review)
 *
 * Guarantees (PRD §3, §7):
 * - Atomic `commitBundle`: multiple foods + water + reward ledger + recent foods in 1 transaction.
 * - Idempotent `op_id` created BEFORE commit; double taps / retries never duplicate rows or rewards.
 * - `undoOperation` reverses every food & water row AND returns exact avatar/XP reward deltas.
 * - Water logged in actual ml, completely decoupled from stamina reward cooldowns/caps.
 * - Tiered food lookup: 1) recent, 2) favorites, 3) frequent regional, 4) 3.5M disk FTS4 index.
 * - Preserves existing user data across schema upgrades (onUpgrade never drops tables).
 * - Generates a per-install internal widget action token for trusted PendingIntent verification.
 */
class HiwLocalDb private constructor(private val appContext: Context) :
    SQLiteOpenHelper(appContext, DB_NAME, null, DB_VERSION) {

    data class QuickFoodMatch(
        val id: String,
        val name: String,
        val alias: String,
        val servingWeightG: Int,
        val kcalPer100g: Double,
        val proteinPer100g: Double,
        val carbsPer100g: Double,
        val fatsPer100g: Double,
        val fiberPer100g: Double,
        val requiresQty: Int,
        val isEstimated: Boolean = false,
        val tier: String = "regional"
    )

    companion object {
        const val DB_NAME = "hiw_local.db"
        const val DB_VERSION = 2
        const val DRAFT_TTL_MS = 30L * 60L * 1000L // 30 minutes
        const val SAVED_BANNER_TTL_MS = 6_000L
        const val WATER_REWARD_COOLDOWN_MS = 60L * 60L * 1000L // 60 minutes (reward only, never blocks logging!)
        const val WATER_REWARD_DAILY_CAP = 16

        @Volatile
        private var instance: HiwLocalDb? = null
        @Volatile
        private var quickFoodsSeededThisProcess = false

        fun get(context: Context): HiwLocalDb {
            return instance ?: synchronized(this) {
                instance ?: HiwLocalDb(context.applicationContext).also { instance = it }
            }
        }

        fun todayDateKey(): String =
            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        private fun currentUtcIso(): String {
            val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            fmt.timeZone = TimeZone.getTimeZone("UTC")
            return fmt.format(Date())
        }

        private fun currentTzOffsetMin(): Int =
            TimeZone.getDefault().getOffset(System.currentTimeMillis()) / 60_000
    }

    override fun onConfigure(db: SQLiteDatabase) {
        super.onConfigure(db)
        db.setForeignKeyConstraintsEnabled(true)
        db.enableWriteAheadLogging()
    }

    override fun onCreate(db: SQLiteDatabase) {
        createV1Tables(db)
        createV2Tables(db)
        seedQuickFoods(db)
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Strictly additive — never drop user records.
        if (oldVersion < 2) {
            createV2Tables(db)
        }
        seedQuickFoods(db)
    }

    override fun onOpen(db: SQLiteDatabase) {
        super.onOpen(db)
        if (!db.isReadOnly && !quickFoodsSeededThisProcess) {
            try {
                seedQuickFoods(db)
                quickFoodsSeededThisProcess = true
            } catch (_: Throwable) {
            }
        }
    }

    private fun createV1Tables(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS operations (
                op_id TEXT PRIMARY KEY,
                kind TEXT NOT NULL,
                revision INTEGER NOT NULL,
                created_at_utc TEXT NOT NULL,
                undone INTEGER NOT NULL DEFAULT 0
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS meal_events (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                op_id TEXT NOT NULL UNIQUE,
                local_date TEXT NOT NULL,
                meal_type TEXT NOT NULL,
                logged_at_utc TEXT NOT NULL,
                tz_offset_min INTEGER NOT NULL,
                source TEXT NOT NULL,
                total_kcal INTEGER NOT NULL,
                total_protein REAL,
                total_carbs REAL,
                total_fats REAL,
                total_fiber REAL,
                deleted INTEGER NOT NULL DEFAULT 0
            )
            """.trimIndent()
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_meal_date ON meal_events(local_date, deleted)")

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS meal_items (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                meal_event_id INTEGER NOT NULL,
                food_name TEXT NOT NULL,
                food_id TEXT,
                qty REAL NOT NULL,
                unit TEXT NOT NULL,
                weight_g INTEGER,
                kcal INTEGER NOT NULL,
                protein REAL,
                carbs REAL,
                fats REAL,
                fiber REAL,
                vitamin_a REAL,
                vitamin_c REAL,
                vitamin_b6 REAL,
                calcium REAL,
                iron REAL,
                potassium REAL,
                magnesium REAL,
                sodium REAL,
                zinc REAL,
                FOREIGN KEY(meal_event_id) REFERENCES meal_events(id) ON DELETE CASCADE
            )
            """.trimIndent()
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS water_entries (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                op_id TEXT NOT NULL UNIQUE,
                local_date TEXT NOT NULL,
                volume_ml INTEGER NOT NULL,
                logged_at_utc TEXT NOT NULL,
                tz_offset_min INTEGER NOT NULL,
                source TEXT NOT NULL,
                deleted INTEGER NOT NULL DEFAULT 0
            )
            """.trimIndent()
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_water_date ON water_entries(local_date, deleted)")

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS recovery_journal (
                seq INTEGER PRIMARY KEY AUTOINCREMENT,
                op_id TEXT NOT NULL,
                kind TEXT NOT NULL,
                created_at_utc TEXT NOT NULL
            )
            """.trimIndent()
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS app_kv (
                k TEXT PRIMARY KEY,
                v TEXT NOT NULL
            )
            """.trimIndent()
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS food_quick_lookup (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                alias_lower TEXT NOT NULL,
                serving_weight_g INTEGER NOT NULL,
                kcal_per_100g INTEGER NOT NULL,
                protein_per_100g REAL NOT NULL,
                carbs_per_100g REAL NOT NULL,
                fats_per_100g REAL NOT NULL,
                fiber_per_100g REAL NOT NULL,
                requires_qty INTEGER NOT NULL DEFAULT 0
            )
            """.trimIndent()
        )
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_quick_alias ON food_quick_lookup(alias_lower)")
    }

    private fun createV2Tables(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS reward_ledger (
                op_id TEXT PRIMARY KEY,
                health_delta REAL NOT NULL DEFAULT 0,
                energy_delta REAL NOT NULL DEFAULT 0,
                stamina_delta REAL NOT NULL DEFAULT 0,
                xp_delta INTEGER NOT NULL DEFAULT 0,
                reversed INTEGER NOT NULL DEFAULT 0,
                created_at_utc TEXT NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS recent_foods (
                food_key TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                serving_weight_g INTEGER NOT NULL,
                kcal_per_100g REAL NOT NULL,
                protein_per_100g REAL NOT NULL,
                carbs_per_100g REAL NOT NULL,
                fats_per_100g REAL NOT NULL,
                fiber_per_100g REAL NOT NULL,
                use_count INTEGER NOT NULL DEFAULT 1,
                last_used_ms INTEGER NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS favorite_foods (
                food_key TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                serving_weight_g INTEGER NOT NULL,
                kcal_per_100g REAL NOT NULL,
                protein_per_100g REAL NOT NULL,
                carbs_per_100g REAL NOT NULL,
                fats_per_100g REAL NOT NULL,
                fiber_per_100g REAL NOT NULL,
                added_ms INTEGER NOT NULL
            )
            """.trimIndent()
        )
    }

    private fun nextRevision(db: SQLiteDatabase): Long {
        val cur = getKvRaw(db, "revision")?.toLongOrNull() ?: 0L
        val next = cur + 1L
        setKvRaw(db, "revision", next.toString())
        return next
    }

    private fun getKvRaw(db: SQLiteDatabase, key: String): String? {
        db.rawQuery("SELECT v FROM app_kv WHERE k = ? LIMIT 1", arrayOf(key)).use { c ->
            return if (c.moveToFirst()) c.getString(0) else null
        }
    }

    private fun setKvRaw(db: SQLiteDatabase, key: String, value: String) {
        val cv = ContentValues().apply {
            put("k", key)
            put("v", value)
        }
        db.insertWithOnConflict("app_kv", null, cv, SQLiteDatabase.CONFLICT_REPLACE)
    }

    private fun operationExists(db: SQLiteDatabase, opId: String): Boolean {
        db.rawQuery("SELECT 1 FROM operations WHERE op_id = ? LIMIT 1", arrayOf(opId)).use { c ->
            return c.moveToFirst()
        }
    }

    /** Per-install secret token verified on widget broadcasts to block spoofed intents. */
    fun getOrCreateActionToken(): String {
        val db = writableDatabase
        val existing = getKvRaw(db, "widget_action_token")
        if (!existing.isNullOrEmpty()) return existing
        val created = UUID.randomUUID().toString()
        setKvRaw(db, "widget_action_token", created)
        return created
    }

    fun isValidActionToken(token: String?): Boolean {
        if (token.isNullOrEmpty()) return false
        return getOrCreateActionToken() == token
    }

    /**
     * Authoritative atomic commit for one recording or log action:
     * Multiple foods + water + reward ledger + recent foods + journal = ONE transaction.
     * If any step fails, the entire transaction rolls back cleanly.
     */
    fun commitBundle(
        opId: String,
        localDate: String,
        mealType: String,
        source: String,
        items: List<Map<String, Any?>>,
        waterMl: Int = 0,
        requestedHealthDelta: Double? = null,
        requestedEnergyDelta: Double? = null,
        requestedXpDelta: Int? = null,
        clearDraft: Boolean = true
    ): Map<String, Any?> {
        val safeOpId = opId.trim()
        require(safeOpId.isNotEmpty()) { "opId must not be empty" }

        val db = writableDatabase
        var alreadyApplied = false
        var revision = 0L
        var totalKcal = 0
        var totalProtein = 0.0
        var totalCarbs = 0.0
        var totalFats = 0.0
        var totalFiber = 0.0
        val safeWaterMl = waterMl.coerceIn(0, 5000)

        var appliedHealth = 0.0
        var appliedEnergy = 0.0
        var appliedStamina = 0.0
        var appliedXp = 0

        db.beginTransaction()
        try {
            if (operationExists(db, safeOpId)) {
                alreadyApplied = true
                revision = getKvRaw(db, "revision")?.toLongOrNull() ?: 0L
            } else {
                val nowIso = currentUtcIso()
                val nowMs = System.currentTimeMillis()
                val tzMin = currentTzOffsetMin()
                revision = nextRevision(db)

                db.insertOrThrow("operations", null, ContentValues().apply {
                    put("op_id", safeOpId)
                    put("kind", if (items.isNotEmpty() && safeWaterMl > 0) "bundle" else if (items.isNotEmpty()) "meal" else "water")
                    put("revision", revision)
                    put("created_at_utc", nowIso)
                    put("undone", 0)
                })

                if (items.isNotEmpty()) {
                    for (it in items) {
                        totalKcal += (it["calories"] as? Number)?.toInt() ?: 0
                        totalProtein += (it["protein"] as? Number)?.toDouble() ?: 0.0
                        totalCarbs += (it["carbs"] as? Number)?.toDouble() ?: 0.0
                        totalFats += (it["fats"] as? Number)?.toDouble() ?: 0.0
                        totalFiber += (it["fiber"] as? Number)?.toDouble() ?: 0.0
                    }

                    val eventId = db.insertOrThrow("meal_events", null, ContentValues().apply {
                        put("op_id", safeOpId)
                        put("local_date", localDate)
                        put("meal_type", mealType)
                        put("logged_at_utc", nowIso)
                        put("tz_offset_min", tzMin)
                        put("source", source)
                        put("total_kcal", totalKcal)
                        put("total_protein", round1(totalProtein))
                        put("total_carbs", round1(totalCarbs))
                        put("total_fats", round1(totalFats))
                        put("total_fiber", round1(totalFiber))
                        put("deleted", 0)
                    })

                    for (it in items) {
                        val fName = it["name"] as? String ?: "Food"
                        val weightG = (it["weightG"] as? Number)?.toInt()
                        val kcal = (it["calories"] as? Number)?.toInt() ?: 0
                        val prot = (it["protein"] as? Number)?.toDouble()
                        val carbs = (it["carbs"] as? Number)?.toDouble()
                        val fats = (it["fats"] as? Number)?.toDouble()
                        val fiber = (it["fiber"] as? Number)?.toDouble()

                        db.insertOrThrow("meal_items", null, ContentValues().apply {
                            put("meal_event_id", eventId)
                            put("food_name", fName)
                            put("food_id", it["foodId"] as? String)
                            put("qty", (it["qty"] as? Number)?.toDouble() ?: 1.0)
                            put("unit", it["unit"] as? String ?: "serving")
                            putNullableInt(this, "weight_g", weightG)
                            put("kcal", kcal)
                            putNullableDouble(this, "protein", prot)
                            putNullableDouble(this, "carbs", carbs)
                            putNullableDouble(this, "fats", fats)
                            putNullableDouble(this, "fiber", fiber)
                            putNullableDouble(this, "vitamin_a", (it["vitaminA"] as? Number)?.toDouble())
                            putNullableDouble(this, "vitamin_c", (it["vitaminC"] as? Number)?.toDouble())
                            putNullableDouble(this, "vitamin_b6", (it["vitaminB6"] as? Number)?.toDouble())
                            putNullableDouble(this, "calcium", (it["calcium"] as? Number)?.toDouble())
                            putNullableDouble(this, "iron", (it["iron"] as? Number)?.toDouble())
                            putNullableDouble(this, "potassium", (it["potassium"] as? Number)?.toDouble())
                            putNullableDouble(this, "magnesium", (it["magnesium"] as? Number)?.toDouble())
                            putNullableDouble(this, "sodium", (it["sodium"] as? Number)?.toDouble())
                            putNullableDouble(this, "zinc", (it["zinc"] as? Number)?.toDouble())
                        })

                        // Record in Tier 1 recent_foods for fast offline matching next time.
                        val effectiveG = (weightG ?: 100).coerceAtLeast(1)
                        val factor = 100.0 / effectiveG
                        val key = fName.lowercase(Locale.ENGLISH).trim()
                        var prevCount = 0
                        db.rawQuery("SELECT use_count FROM recent_foods WHERE food_key = ? LIMIT 1", arrayOf(key)).use { rc ->
                            if (rc.moveToFirst()) prevCount = rc.getInt(0)
                        }
                        db.insertWithOnConflict("recent_foods", null, ContentValues().apply {
                            put("food_key", key)
                            put("name", fName)
                            put("serving_weight_g", effectiveG)
                            put("kcal_per_100g", round1(kcal * factor))
                            put("protein_per_100g", round1((prot ?: 0.0) * factor))
                            put("carbs_per_100g", round1((carbs ?: 0.0) * factor))
                            put("fats_per_100g", round1((fats ?: 0.0) * factor))
                            put("fiber_per_100g", round1((fiber ?: 0.0) * factor))
                            put("use_count", prevCount + 1)
                            put("last_used_ms", nowMs)
                        }, SQLiteDatabase.CONFLICT_REPLACE)
                    }

                    // LOCKED CORE AVATAR MECHANISM (mirrors AvatarLogic.dart — DO NOT MODIFY):
                    // Healthy = +3.2 H, Energy base = 3.85 (100 / 26 meals/week), 20 XP per meal.
                    appliedHealth = requestedHealthDelta ?: if (mealType == "lateNight") -2.0 else 3.2
                    appliedEnergy = requestedEnergyDelta ?: if (mealType == "lateNight") 0.0 else 3.85
                    if (totalProtein >= 15.0) appliedStamina += 1.0
                    appliedXp += requestedXpDelta ?: 20
                }

                if (safeWaterMl > 0) {
                    db.insertOrThrow("water_entries", null, ContentValues().apply {
                        put("op_id", safeOpId)
                        put("local_date", localDate)
                        put("volume_ml", safeWaterMl)
                        put("logged_at_utc", nowIso)
                        put("tz_offset_min", tzMin)
                        put("source", source)
                        put("deleted", 0)
                    })

                    // Water stamina reward cooldown is COMPLETELY separate from logging ml!
                    val lastRewardMs = getKvRaw(db, "last_water_reward_ms")?.toLongOrNull() ?: 0L
                    val rewardDate = getKvRaw(db, "water_reward_date") ?: ""
                    val dailyRewardCount = if (rewardDate == localDate) {
                        getKvRaw(db, "water_reward_count")?.toIntOrNull() ?: 0
                    } else 0
                    val cooldownOk = (nowMs - lastRewardMs) >= WATER_REWARD_COOLDOWN_MS
                    if (cooldownOk && dailyRewardCount < WATER_REWARD_DAILY_CAP) {
                        appliedStamina += 1.0
                        appliedXp += 2
                        setKvRaw(db, "last_water_reward_ms", nowMs.toString())
                        setKvRaw(db, "water_reward_date", localDate)
                        setKvRaw(db, "water_reward_count", (dailyRewardCount + 1).toString())
                    }
                }

                db.insertOrThrow("reward_ledger", null, ContentValues().apply {
                    put("op_id", safeOpId)
                    put("health_delta", round1(appliedHealth))
                    put("energy_delta", round1(appliedEnergy))
                    put("stamina_delta", round1(appliedStamina))
                    put("xp_delta", appliedXp)
                    put("reversed", 0)
                    put("created_at_utc", nowIso)
                })

                db.insertOrThrow("recovery_journal", null, ContentValues().apply {
                    put("op_id", safeOpId)
                    put("kind", "bundle")
                    put("created_at_utc", nowIso)
                })

                setKvRaw(db, "last_op_id", safeOpId)
                if (clearDraft) {
                    db.delete("app_kv", "k = ?", arrayOf("active_draft"))
                }
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }

        if (!alreadyApplied) {
            val parts = mutableListOf<String>()
            if (items.isNotEmpty()) parts.add("$totalKcal kcal")
            if (safeWaterMl > 0) parts.add("+$safeWaterMl ml water")
            val msg = if (parts.isEmpty()) "Saved" else "Saved • ${parts.joinToString(" • ")}"
            setKvRaw(writableDatabase, "last_op_label", msg)
            refreshWidgetSnapshotAndNotify(
                widgetMode = "saved",
                savedMessage = msg,
                undoOpId = safeOpId
            )
        }

        return mapOf(
            "applied" to !alreadyApplied,
            "alreadyApplied" to alreadyApplied,
            "opId" to safeOpId,
            "revision" to revision,
            "totalCalories" to totalKcal,
            "totalProtein" to round1(totalProtein),
            "volumeMl" to safeWaterMl,
            "healthDelta" to round1(appliedHealth),
            "energyDelta" to round1(appliedEnergy),
            "staminaDelta" to round1(appliedStamina),
            "xpDelta" to appliedXp
        )
    }

    fun commitMeal(
        opId: String,
        localDate: String,
        mealType: String,
        source: String,
        items: List<Map<String, Any?>>
    ): Map<String, Any?> = commitBundle(opId, localDate, mealType, source, items, waterMl = 0)

    fun commitWater(
        opId: String,
        localDate: String,
        volumeMl: Int,
        source: String
    ): Map<String, Any?> = commitBundle(opId, localDate, "hydration", source, emptyList(), waterMl = volumeMl)

    /**
     * Atomically reverses every food item, water entry, AND reward ledger entry for [opId].
     */
    fun undoOperation(opId: String): Map<String, Any?> {
        val db = writableDatabase
        var undone = false
        var revHealth = 0.0
        var revEnergy = 0.0
        var revStamina = 0.0
        var revXp = 0

        db.beginTransaction()
        try {
            db.rawQuery("SELECT undone FROM operations WHERE op_id = ? LIMIT 1", arrayOf(opId)).use { c ->
                if (c.moveToFirst() && c.getInt(0) == 0) {
                    val rev = nextRevision(db)
                    db.update("operations", ContentValues().apply { put("undone", 1) }, "op_id = ?", arrayOf(opId))
                    db.update("meal_events", ContentValues().apply { put("deleted", 1) }, "op_id = ?", arrayOf(opId))
                    db.update("water_entries", ContentValues().apply { put("deleted", 1) }, "op_id = ?", arrayOf(opId))

                    db.rawQuery(
                        "SELECT health_delta, energy_delta, stamina_delta, xp_delta FROM reward_ledger WHERE op_id = ? AND reversed = 0 LIMIT 1",
                        arrayOf(opId)
                    ).use { rc ->
                        if (rc.moveToFirst()) {
                            revHealth = rc.getDouble(0)
                            revEnergy = rc.getDouble(1)
                            revStamina = rc.getDouble(2)
                            revXp = rc.getInt(3)
                            db.update(
                                "reward_ledger",
                                ContentValues().apply { put("reversed", 1) },
                                "op_id = ?",
                                arrayOf(opId)
                            )
                        }
                    }

                    db.insertOrThrow("recovery_journal", null, ContentValues().apply {
                        put("op_id", opId)
                        put("kind", "undo_rev_$rev")
                        put("created_at_utc", currentUtcIso())
                    })
                    undone = true
                }
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }

        if (undone) {
            refreshWidgetSnapshotAndNotify(widgetMode = "today")
        }
        return mapOf(
            "undone" to undone,
            "opId" to opId,
            "reversedHealthDelta" to round1(revHealth),
            "reversedEnergyDelta" to round1(revEnergy),
            "reversedStaminaDelta" to round1(revStamina),
            "reversedXpDelta" to revXp
        )
    }

    fun getRewardTotals(): Map<String, Any?> {
        val db = readableDatabase
        var h = 0.0
        var e = 0.0
        var s = 0.0
        var xp = 0
        var count = 0
        db.rawQuery(
            "SELECT COALESCE(SUM(health_delta),0), COALESCE(SUM(energy_delta),0), COALESCE(SUM(stamina_delta),0), COALESCE(SUM(xp_delta),0), COUNT(*) FROM reward_ledger WHERE reversed = 0",
            null
        ).use { c ->
            if (c.moveToFirst()) {
                h = c.getDouble(0)
                e = c.getDouble(1)
                s = c.getDouble(2)
                xp = c.getInt(3)
                count = c.getInt(4)
            }
        }
        return mapOf(
            "healthDelta" to round1(h),
            "energyDelta" to round1(e),
            "staminaDelta" to round1(s),
            "xpTotal" to xp,
            "activeRewardEvents" to count
        )
    }

    fun getTodaySummary(dateKey: String = todayDateKey()): Map<String, Any?> {
        val db = readableDatabase
        var eatenKcal = 0
        var proteinG = 0.0
        var carbsG = 0.0
        var fatsG = 0.0
        var fiberG = 0.0
        var waterMl = 0
        var mealCount = 0

        db.rawQuery(
            """
            SELECT COALESCE(SUM(total_kcal),0), COALESCE(SUM(total_protein),0),
                   COALESCE(SUM(total_carbs),0), COALESCE(SUM(total_fats),0),
                   COALESCE(SUM(total_fiber),0), COUNT(*)
            FROM meal_events WHERE local_date = ? AND deleted = 0
            """.trimIndent(),
            arrayOf(dateKey)
        ).use { c ->
            if (c.moveToFirst()) {
                eatenKcal = c.getInt(0)
                proteinG = c.getDouble(1)
                carbsG = c.getDouble(2)
                fatsG = c.getDouble(3)
                fiberG = c.getDouble(4)
                mealCount = c.getInt(5)
            }
        }

        db.rawQuery(
            "SELECT COALESCE(SUM(volume_ml),0) FROM water_entries WHERE local_date = ? AND deleted = 0",
            arrayOf(dateKey)
        ).use { c ->
            if (c.moveToFirst()) waterMl = c.getInt(0)
        }

        return mapOf(
            "date" to dateKey,
            "revision" to (getKvRaw(db, "revision")?.toLongOrNull() ?: 0L),
            "lastOpId" to (getKvRaw(db, "last_op_id") ?: ""),
            "eatenKcal" to eatenKcal,
            "targetKcal" to (getKvRaw(db, "target_kcal")?.toIntOrNull() ?: 2000),
            "proteinG" to round1(proteinG),
            "targetProteinG" to (getKvRaw(db, "target_protein_g")?.toIntOrNull() ?: 120),
            "carbsG" to round1(carbsG),
            "fatsG" to round1(fatsG),
            "fiberG" to round1(fiberG),
            "waterMl" to waterMl,
            "targetWaterMl" to (getKvRaw(db, "target_water_ml")?.toIntOrNull() ?: 2500),
            "mealCount" to mealCount,
            "privacyHidden" to (getKvRaw(db, "privacy_hidden") == "1")
        )
    }

    fun getEntriesForDate(dateKey: String): Map<String, Any?> {
        val db = readableDatabase
        val meals = mutableListOf<Map<String, Any?>>()
        db.rawQuery(
            """
            SELECT id, op_id, meal_type, logged_at_utc, source, total_kcal, total_protein, total_carbs, total_fats, total_fiber
            FROM meal_events WHERE local_date = ? AND deleted = 0 ORDER BY id DESC
            """.trimIndent(),
            arrayOf(dateKey)
        ).use { c ->
            while (c.moveToNext()) {
                val eventId = c.getLong(0)
                val items = mutableListOf<Map<String, Any?>>()
                db.rawQuery(
                    "SELECT food_name, qty, unit, weight_g, kcal, protein, carbs, fats, fiber FROM meal_items WHERE meal_event_id = ?",
                    arrayOf(eventId.toString())
                ).use { ic ->
                    while (ic.moveToNext()) {
                        items.add(mapOf(
                            "name" to ic.getString(0),
                            "qty" to ic.getDouble(1),
                            "unit" to ic.getString(2),
                            "weightG" to if (ic.isNull(3)) null else ic.getInt(3),
                            "calories" to ic.getInt(4),
                            "protein" to if (ic.isNull(5)) null else ic.getDouble(5),
                            "carbs" to if (ic.isNull(6)) null else ic.getDouble(6),
                            "fats" to if (ic.isNull(7)) null else ic.getDouble(7),
                            "fiber" to if (ic.isNull(8)) null else ic.getDouble(8)
                        ))
                    }
                }
                meals.add(mapOf(
                    "id" to eventId,
                    "opId" to c.getString(1),
                    "mealType" to c.getString(2),
                    "loggedAtUtc" to c.getString(3),
                    "source" to c.getString(4),
                    "totalCalories" to c.getInt(5),
                    "totalProtein" to if (c.isNull(6)) null else c.getDouble(6),
                    "totalCarbs" to if (c.isNull(7)) null else c.getDouble(7),
                    "totalFats" to if (c.isNull(8)) null else c.getDouble(8),
                    "totalFiber" to if (c.isNull(9)) null else c.getDouble(9),
                    "items" to items
                ))
            }
        }

        val waters = mutableListOf<Map<String, Any?>>()
        db.rawQuery(
            "SELECT id, op_id, volume_ml, logged_at_utc, source FROM water_entries WHERE local_date = ? AND deleted = 0 ORDER BY id DESC",
            arrayOf(dateKey)
        ).use { c ->
            while (c.moveToNext()) {
                waters.add(mapOf(
                    "id" to c.getLong(0),
                    "opId" to c.getString(1),
                    "volumeMl" to c.getInt(2),
                    "loggedAtUtc" to c.getString(3),
                    "source" to c.getString(4)
                ))
            }
        }
        return mapOf("date" to dateKey, "meals" to meals, "waters" to waters)
    }

    /**
     * Non-destructive one-time legacy Hive import. Unknown historical macros stay NULL.
     */
    fun migrateLegacyRecords(
        meals: List<Map<String, Any?>>,
        waterEntries: List<Map<String, Any?>>
    ): Int {
        val db = writableDatabase
        var imported = 0
        db.beginTransaction()
        try {
            if (getKvRaw(db, "legacy_hive_migrated_v2") == "1") {
                db.setTransactionSuccessful()
                return 0
            }
            for ((idx, m) in meals.withIndex()) {
                val opId = (m["opId"] as? String) ?: "legacy_meal_$idx"
                if (operationExists(db, opId)) continue
                val dateKey = (m["localDate"] as? String) ?: todayDateKey()
                val kcal = (m["calories"] as? Number)?.toInt() ?: 0
                val mealType = (m["mealType"] as? String) ?: "snack"
                val nowIso = (m["loggedAtUtc"] as? String) ?: currentUtcIso()

                db.insertOrThrow("operations", null, ContentValues().apply {
                    put("op_id", opId)
                    put("kind", "legacy_meal")
                    put("revision", nextRevision(db))
                    put("created_at_utc", nowIso)
                    put("undone", 0)
                })
                val eventId = db.insertOrThrow("meal_events", null, ContentValues().apply {
                    put("op_id", opId)
                    put("local_date", dateKey)
                    put("meal_type", mealType)
                    put("logged_at_utc", nowIso)
                    put("tz_offset_min", currentTzOffsetMin())
                    put("source", "legacy_hive")
                    put("total_kcal", kcal)
                    putNullableDouble(this, "total_protein", (m["protein"] as? Number)?.toDouble())
                    putNullableDouble(this, "total_carbs", (m["carbs"] as? Number)?.toDouble())
                    putNullableDouble(this, "total_fats", (m["fats"] as? Number)?.toDouble())
                    putNullableDouble(this, "total_fiber", (m["fiber"] as? Number)?.toDouble())
                    put("deleted", 0)
                })
                db.insertOrThrow("meal_items", null, ContentValues().apply {
                    put("meal_event_id", eventId)
                    put("food_name", (m["name"] as? String) ?: "Food")
                    put("qty", 1.0)
                    put("unit", "serving")
                    put("kcal", kcal)
                    putNullableDouble(this, "protein", (m["protein"] as? Number)?.toDouble())
                    putNullableDouble(this, "carbs", (m["carbs"] as? Number)?.toDouble())
                    putNullableDouble(this, "fats", (m["fats"] as? Number)?.toDouble())
                    putNullableDouble(this, "fiber", (m["fiber"] as? Number)?.toDouble())
                })
                imported++
            }
            for ((idx, w) in waterEntries.withIndex()) {
                val opId = (w["opId"] as? String) ?: "legacy_water_$idx"
                if (operationExists(db, opId)) continue
                val ml = ((w["volumeMl"] as? Number)?.toInt() ?: 0).coerceIn(1, 5000)
                val dateKey = (w["localDate"] as? String) ?: todayDateKey()
                val nowIso = currentUtcIso()
                db.insertOrThrow("operations", null, ContentValues().apply {
                    put("op_id", opId)
                    put("kind", "legacy_water")
                    put("revision", nextRevision(db))
                    put("created_at_utc", nowIso)
                    put("undone", 0)
                })
                db.insertOrThrow("water_entries", null, ContentValues().apply {
                    put("op_id", opId)
                    put("local_date", dateKey)
                    put("volume_ml", ml)
                    put("logged_at_utc", nowIso)
                    put("tz_offset_min", currentTzOffsetMin())
                    put("source", "legacy_hive")
                    put("deleted", 0)
                })
                imported++
            }
            setKvRaw(db, "legacy_hive_migrated_v2", "1")
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
        if (imported > 0) refreshWidgetSnapshotAndNotify(widgetMode = "today")
        return imported
    }

    fun setTargets(targetKcal: Int?, targetProteinG: Int?, targetWaterMl: Int?) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            if (targetKcal != null && targetKcal > 0) setKvRaw(db, "target_kcal", targetKcal.toString())
            if (targetProteinG != null && targetProteinG > 0) setKvRaw(db, "target_protein_g", targetProteinG.toString())
            if (targetWaterMl != null && targetWaterMl > 0) setKvRaw(db, "target_water_ml", targetWaterMl.toString())
            nextRevision(db)
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun setPrivacyHidden(hidden: Boolean) {
        val db = writableDatabase
        setKvRaw(db, "privacy_hidden", if (hidden) "1" else "0")
        nextRevision(db)
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun isPrivacyHidden(): Boolean = getKvRaw(readableDatabase, "privacy_hidden") == "1"

    fun getWidgetTab(): String =
        if (getKvRaw(readableDatabase, "widget_tab") == "water") "water" else "food"

    fun setWidgetTab(tab: String) {
        val normalized = if (tab == "water") "water" else "food"
        setKvRaw(writableDatabase, "widget_tab", normalized)
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun getQuickWaterMl(): Int =
        (getKvRaw(readableDatabase, "quick_water_ml")?.toIntOrNull() ?: 250).coerceIn(50, 1000)

    fun setQuickWaterMl(ml: Int) {
        val clamped = ml.coerceIn(50, 1000)
        setKvRaw(writableDatabase, "quick_water_ml", clamped.toString())
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun getPendingSleepStartMs(): Long =
        getKvRaw(readableDatabase, "pending_sleep_start_ms")?.toLongOrNull() ?: 0L

    fun startBedtime() {
        val nowMs = System.currentTimeMillis()
        val elapsedMs = android.os.SystemClock.elapsedRealtime()
        val db = writableDatabase
        setKvRaw(db, "pending_sleep_start_ms", nowMs.toString())
        setKvRaw(db, "pending_sleep_elapsed_ms", elapsedMs.toString())
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun cancelBedtime() {
        val db = writableDatabase
        db.delete("app_kv", "k IN (?, ?)", arrayOf("pending_sleep_start_ms", "pending_sleep_elapsed_ms"))
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun wakeFromBedtime(): Long {
        val db = writableDatabase
        val startMs = getKvRaw(db, "pending_sleep_start_ms")?.toLongOrNull() ?: 0L
        val endMs = System.currentTimeMillis()
        val durMin = if (startMs > 0L) ((endMs - startMs) / 60_000L).coerceAtLeast(1L) else 0L
        db.delete("app_kv", "k IN (?, ?)", arrayOf("pending_sleep_start_ms", "pending_sleep_elapsed_ms"))
        if (durMin > 0L) {
            val h = durMin / 60L
            val m = durMin % 60L
            val label = if (h > 0L) "Sleep: ${h}h ${m}m" else "Sleep: ${m}m"
            refreshWidgetSnapshotAndNotify(
                widgetMode = "saved",
                savedMessage = label,
                undoOpId = null
            )
        } else {
            refreshWidgetSnapshotAndNotify(widgetMode = "today")
        }
        return durMin
    }

    fun setWidgetStyle(themeMode: String, animationsEnabled: Boolean) {
        val db = writableDatabase
        setKvRaw(db, "widget_theme_mode", themeMode)
        setKvRaw(db, "widget_anim_enabled", if (animationsEnabled) "1" else "0")
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun saveWidgetDraft(draftJson: JSONObject) {
        draftJson.put("expiresAtMs", System.currentTimeMillis() + DRAFT_TTL_MS)
        setKvRaw(writableDatabase, "active_draft", draftJson.toString())
        refreshWidgetSnapshotAndNotify(widgetMode = "review")
    }

    fun getActiveWidgetDraft(): JSONObject? {
        val raw = getKvRaw(readableDatabase, "active_draft") ?: return null
        return try {
            val obj = JSONObject(raw)
            val expires = obj.optLong("expiresAtMs", 0L)
            if (expires in 1..System.currentTimeMillis()) {
                writableDatabase.delete("app_kv", "k = ?", arrayOf("active_draft"))
                null
            } else {
                obj
            }
        } catch (_: Throwable) {
            null
        }
    }

    fun clearWidgetDraft() {
        writableDatabase.delete("app_kv", "k = ?", arrayOf("active_draft"))
        refreshWidgetSnapshotAndNotify(widgetMode = "today")
    }

    fun toggleFavoriteFood(
        foodKey: String,
        name: String,
        servingWeightG: Int,
        kcalPer100g: Double,
        proteinPer100g: Double,
        carbsPer100g: Double,
        fatsPer100g: Double,
        fiberPer100g: Double
    ): Boolean {
        val k = foodKey.lowercase(Locale.ENGLISH).trim()
        val db = writableDatabase
        val exists = db.rawQuery("SELECT 1 FROM favorite_foods WHERE food_key = ? LIMIT 1", arrayOf(k)).use { it.moveToFirst() }
        return if (exists) {
            db.delete("favorite_foods", "food_key = ?", arrayOf(k))
            false
        } else {
            db.insertWithOnConflict("favorite_foods", null, ContentValues().apply {
                put("food_key", k)
                put("name", name)
                put("serving_weight_g", servingWeightG.coerceAtLeast(1))
                put("kcal_per_100g", kcalPer100g)
                put("protein_per_100g", proteinPer100g)
                put("carbs_per_100g", carbsPer100g)
                put("fats_per_100g", fatsPer100g)
                put("fiber_per_100g", fiberPer100g)
                put("added_ms", System.currentTimeMillis())
            }, SQLiteDatabase.CONFLICT_REPLACE)
            true
        }
    }

    /**
     * Tiered food lookup (PRD Phase 3):
     * 1) Recently consumed foods
     * 2) User-confirmed favorites
     * 3) Frequently consumed regional foods (tiny quick index)
     * 4) 3.5M global disk FTS4 database (when extracted, zero RAM blowup)
     */
    fun lookupQuickFood(query: String): QuickFoodMatch? {
        val q = query.lowercase(Locale.ENGLISH).trim().replace(Regex("""\s+"""), " ")
        if (q.isEmpty()) return null
        val db = readableDatabase

        // Tier 1: Recent consumed foods
        db.rawQuery(
            "SELECT food_key, name, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g FROM recent_foods WHERE food_key = ? OR food_key LIKE ? ORDER BY last_used_ms DESC LIMIT 1",
            arrayOf(q, "%$q%")
        ).use { c ->
            if (c.moveToFirst()) {
                return QuickFoodMatch(
                    id = "r_${c.getString(0)}", name = c.getString(1), alias = c.getString(0),
                    servingWeightG = c.getInt(2), kcalPer100g = c.getDouble(3),
                    proteinPer100g = c.getDouble(4), carbsPer100g = c.getDouble(5),
                    fatsPer100g = c.getDouble(6), fiberPer100g = c.getDouble(7),
                    requiresQty = 0, tier = "recent"
                )
            }
        }

        // Tier 2: Favorites
        db.rawQuery(
            "SELECT food_key, name, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g FROM favorite_foods WHERE food_key = ? OR food_key LIKE ? ORDER BY added_ms DESC LIMIT 1",
            arrayOf(q, "%$q%")
        ).use { c ->
            if (c.moveToFirst()) {
                return QuickFoodMatch(
                    id = "f_${c.getString(0)}", name = c.getString(1), alias = c.getString(0),
                    servingWeightG = c.getInt(2), kcalPer100g = c.getDouble(3),
                    proteinPer100g = c.getDouble(4), carbsPer100g = c.getDouble(5),
                    fatsPer100g = c.getDouble(6), fiberPer100g = c.getDouble(7),
                    requiresQty = 0, tier = "favorite"
                )
            }
        }

        // Tier 3: Everyday regional quick lookup (exact then longest matching alias)
        db.rawQuery(
            "SELECT id, name, alias_lower, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g, requires_qty FROM food_quick_lookup WHERE alias_lower = ? OR LOWER(name) = ? LIMIT 1",
            arrayOf(q, q)
        ).use { c ->
            if (c.moveToFirst()) return readQuickRow(c)
        }
        db.rawQuery(
            "SELECT id, name, alias_lower, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g, requires_qty FROM food_quick_lookup WHERE ? LIKE '%' || alias_lower || '%' ORDER BY LENGTH(alias_lower) DESC LIMIT 1",
            arrayOf(q)
        ).use { c ->
            if (c.moveToFirst()) return readQuickRow(c)
        }
        db.rawQuery(
            "SELECT id, name, alias_lower, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g, requires_qty FROM food_quick_lookup WHERE alias_lower LIKE ? OR LOWER(name) LIKE ? ORDER BY LENGTH(alias_lower) ASC LIMIT 1",
            arrayOf("%$q%", "%$q%")
        ).use { c ->
            if (c.moveToFirst()) return readQuickRow(c)
        }

        // Tier 4: Global 3.5M disk FTS4 database (never triggers extraction on widget path)
        val global = GlobalFoodIndexDb.get(appContext)
        if (global.isExtracted()) {
            val hit = global.search(q, limit = 1).firstOrNull()
            if (hit != null) {
                return QuickFoodMatch(
                    id = "g_${hit.id}",
                    name = hit.name,
                    alias = q,
                    servingWeightG = hit.servingWeightG,
                    kcalPer100g = hit.kcalPer100g,
                    proteinPer100g = hit.proteinPer100g,
                    carbsPer100g = hit.carbsPer100g,
                    fatsPer100g = hit.fatsPer100g,
                    fiberPer100g = hit.fiberPer100g,
                    requiresQty = 0,
                    isEstimated = hit.isEstimated,
                    tier = "global_3.5m"
                )
            }
        }
        return null
    }

    fun searchTieredFoods(query: String, limit: Int = 20): List<Map<String, Any?>> {
        val q = query.lowercase(Locale.ENGLISH).trim()
        if (q.isEmpty()) return emptyList()
        val results = mutableListOf<Map<String, Any?>>()
        val seen = HashSet<String>()
        val db = readableDatabase

        // Tier 1: Recent
        db.rawQuery(
            "SELECT food_key, name, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g FROM recent_foods WHERE food_key LIKE ? ORDER BY last_used_ms DESC LIMIT 5",
            arrayOf("%$q%")
        ).use { c ->
            while (c.moveToNext()) {
                val n = c.getString(1)
                if (seen.add(n.lowercase(Locale.ENGLISH))) {
                    results.add(mapOf(
                        "id" to "r_${c.getString(0)}", "name" to n,
                        "servingWeightG" to c.getInt(2),
                        "caloriesPer100g" to c.getDouble(3).roundToInt(),
                        "proteinPer100g" to c.getDouble(4), "carbsPer100g" to c.getDouble(5),
                        "fatsPer100g" to c.getDouble(6), "fiberPer100g" to c.getDouble(7),
                        "tier" to "recent", "isEstimated" to false
                    ))
                }
            }
        }

        // Tier 2: Favorites
        db.rawQuery(
            "SELECT food_key, name, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g FROM favorite_foods WHERE food_key LIKE ? ORDER BY added_ms DESC LIMIT 5",
            arrayOf("%$q%")
        ).use { c ->
            while (c.moveToNext()) {
                val n = c.getString(1)
                if (seen.add(n.lowercase(Locale.ENGLISH))) {
                    results.add(mapOf(
                        "id" to "f_${c.getString(0)}", "name" to n,
                        "servingWeightG" to c.getInt(2),
                        "caloriesPer100g" to c.getDouble(3).roundToInt(),
                        "proteinPer100g" to c.getDouble(4), "carbsPer100g" to c.getDouble(5),
                        "fatsPer100g" to c.getDouble(6), "fiberPer100g" to c.getDouble(7),
                        "tier" to "favorite", "isEstimated" to false
                    ))
                }
            }
        }

        // Tier 3: Quick regional
        db.rawQuery(
            "SELECT id, name, serving_weight_g, kcal_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g, fiber_per_100g FROM food_quick_lookup WHERE alias_lower LIKE ? OR LOWER(name) LIKE ? ORDER BY LENGTH(name) ASC LIMIT 8",
            arrayOf("%$q%", "%$q%")
        ).use { c ->
            while (c.moveToNext()) {
                val n = c.getString(1)
                if (seen.add(n.lowercase(Locale.ENGLISH))) {
                    results.add(mapOf(
                        "id" to c.getString(0), "name" to n,
                        "servingWeightG" to c.getInt(2),
                        "caloriesPer100g" to c.getInt(3),
                        "proteinPer100g" to c.getDouble(4), "carbsPer100g" to c.getDouble(5),
                        "fatsPer100g" to c.getDouble(6), "fiberPer100g" to c.getDouble(7),
                        "tier" to "regional", "isEstimated" to false
                    ))
                }
            }
        }

        // Tier 4: Global 3.5M disk FTS4
        val remaining = (limit - results.size).coerceAtLeast(0)
        if (remaining > 0) {
            for (row in GlobalFoodIndexDb.get(appContext).search(q, remaining + 5)) {
                if (results.size >= limit) break
                if (seen.add(row.name.lowercase(Locale.ENGLISH))) {
                    results.add(row.toMap("global_3.5m"))
                }
            }
        }
        return results
    }

    /** Writes atomic widget_summary.json and updates all pinned widget instances. */
    fun refreshWidgetSnapshotAndNotify(
        widgetMode: String = "today",
        savedMessage: String? = null,
        undoOpId: String? = null,
        unavailableReason: String? = null,
        unavailableMessage: String? = null,
        listeningStartedAtMs: Long = 0L
    ) {
        val summary = getTodaySummary()
        val activeDraft = getActiveWidgetDraft()
        val effectiveMode = when {
            widgetMode == "listening" || widgetMode == "preparing" || widgetMode == "processing" -> widgetMode
            activeDraft != null && widgetMode != "saved" && widgetMode != "unavailable" -> "review"
            else -> widgetMode
        }
        val savedUntilMs = if (effectiveMode == "saved") {
            System.currentTimeMillis() + SAVED_BANNER_TTL_MS
        } else 0L

        val db = readableDatabase
        val json = JSONObject().apply {
            put("date", summary["date"])
            put("revision", summary["revision"])
            put("lastOpId", summary["lastOpId"])
            put("eatenKcal", summary["eatenKcal"])
            put("targetKcal", summary["targetKcal"])
            put("proteinG", summary["proteinG"])
            put("targetProteinG", summary["targetProteinG"])
            put("waterMl", summary["waterMl"])
            put("targetWaterMl", summary["targetWaterMl"])
            put("mealCount", summary["mealCount"])
            put("privacyHidden", summary["privacyHidden"])
            put("themeMode", getKvRaw(db, "widget_theme_mode") ?: "dark")
            put("animEnabled", getKvRaw(db, "widget_anim_enabled") != "0")
            put("widgetTab", if (getKvRaw(db, "widget_tab") == "water") "water" else "food")
            put("quickWaterMl", (getKvRaw(db, "quick_water_ml")?.toIntOrNull() ?: 250).coerceIn(50, 1000))
            val lastWaterRewardMs = getKvRaw(db, "last_water_reward_ms")?.toLongOrNull() ?: 0L
            val nextWaterDueMs = if (lastWaterRewardMs > 0L) lastWaterRewardMs + WATER_REWARD_COOLDOWN_MS else 0L
            put("lastWaterRewardMs", lastWaterRewardMs)
            put("nextWaterDueMs", nextWaterDueMs)
            put("mode", effectiveMode)
            put("savedMessage", savedMessage ?: JSONObject.NULL)
            put("savedUntilMs", savedUntilMs)
            put("undoOpId", undoOpId ?: JSONObject.NULL)
            put("unavailableReason", unavailableReason ?: JSONObject.NULL)
            put("unavailableMessage", unavailableMessage ?: JSONObject.NULL)
            put("listeningStartedAtMs", listeningStartedAtMs)
            put("draft", activeDraft ?: JSONObject.NULL)
            val sleepStartMs = getKvRaw(db, "pending_sleep_start_ms")?.toLongOrNull() ?: 0L
            val sleepElapsedMs = getKvRaw(db, "pending_sleep_elapsed_ms")?.toLongOrNull() ?: 0L
            if (sleepStartMs > 0L) {
                put("sleep", JSONObject().apply {
                    put("startWallMs", sleepStartMs)
                    put("startElapsedMs", sleepElapsedMs)
                })
            } else {
                put("sleep", JSONObject.NULL)
            }
            put("updatedAtMs", System.currentTimeMillis())
        }

        WidgetSnapshotStore.write(appContext, json)
        HiwWidgetProvider.refreshAll(appContext)
    }

    fun getDiagnostics(): Map<String, Any?> {
        val db = readableDatabase
        fun count(sql: String): Int = db.rawQuery(sql, null).use { if (it.moveToFirst()) it.getInt(0) else 0 }
        val dbSizeBytes = appContext.getDatabasePath(DB_NAME).takeIf { it.exists() }?.length() ?: 0L
        return mapOf(
            "dbVersion" to DB_VERSION,
            "dbSizeBytes" to dbSizeBytes,
            "operationsCount" to count("SELECT COUNT(*) FROM operations"),
            "activeMealsCount" to count("SELECT COUNT(*) FROM meal_events WHERE deleted = 0"),
            "activeWaterEntriesCount" to count("SELECT COUNT(*) FROM water_entries WHERE deleted = 0"),
            "recentFoodsCount" to count("SELECT COUNT(*) FROM recent_foods"),
            "favoriteFoodsCount" to count("SELECT COUNT(*) FROM favorite_foods"),
            "quickLookupCount" to count("SELECT COUNT(*) FROM food_quick_lookup"),
            "lastOpId" to (getKvRaw(db, "last_op_id") ?: ""),
            "rewardTotals" to getRewardTotals(),
            "globalIndex" to GlobalFoodIndexDb.get(appContext).status()
        )
    }

    private fun readQuickRow(c: android.database.Cursor): QuickFoodMatch = QuickFoodMatch(
        id = c.getString(0), name = c.getString(1), alias = c.getString(2),
        servingWeightG = c.getInt(3), kcalPer100g = c.getDouble(4),
        proteinPer100g = c.getDouble(5), carbsPer100g = c.getDouble(6),
        fatsPer100g = c.getDouble(7), fiberPer100g = c.getDouble(8),
        requiresQty = c.getInt(9), isEstimated = false, tier = "regional"
    )

    private fun putNullableInt(cv: ContentValues, key: String, v: Int?) {
        if (v == null) cv.putNull(key) else cv.put(key, v)
    }

    private fun putNullableDouble(cv: ContentValues, key: String, v: Double?) {
        if (v == null) cv.putNull(key) else cv.put(key, v)
    }

    private fun round1(v: Double): Double = (v * 10.0).roundToInt() / 10.0

    private fun seedQuickFoods(db: SQLiteDatabase) {
        data class Seed(
            val id: String, val name: String, val alias: String, val g: Int,
            val kcal: Int, val p: Double, val c: Double, val f: Double, val fib: Double, val reqQty: Int
        )
        val rows = listOf(
            Seed("rice", "Steamed White Rice", "rice", 180, 130, 2.7, 28.2, 0.3, 0.4, 1),
            Seed("brown_rice", "Brown Rice", "brown rice", 180, 112, 2.6, 23.5, 0.9, 1.8, 1),
            Seed("chicken_cooked", "Chicken (Cooked)", "chicken", 100, 165, 31.0, 0.0, 3.6, 0.0, 0),
            Seed("chicken_curry", "Chicken Curry", "chicken curry", 180, 145, 16.0, 4.5, 7.0, 1.0, 1),
            Seed("chicken_biryani", "Chicken Biryani", "biryani", 300, 168, 9.2, 22.0, 4.8, 1.2, 0),
            Seed("curd", "Plain Curd / Yogurt", "curd", 100, 61, 3.5, 4.7, 3.3, 0.0, 0),
            Seed("yogurt", "Plain Yogurt", "yogurt", 100, 61, 3.5, 4.7, 3.3, 0.0, 0),
            Seed("greek_yogurt", "Greek Yogurt", "greek yogurt", 150, 97, 9.0, 3.6, 5.0, 0.0, 0),
            Seed("banana", "Banana", "banana", 118, 89, 1.1, 22.8, 0.3, 2.6, 0),
            Seed("apple", "Apple", "apple", 150, 52, 0.3, 13.8, 0.2, 2.4, 0),
            Seed("orange", "Orange", "orange", 130, 47, 0.9, 11.8, 0.1, 2.4, 0),
            Seed("mango", "Mango", "mango", 160, 60, 0.8, 15.0, 0.4, 1.6, 0),
            Seed("egg_boiled", "Boiled Egg", "boiled egg", 50, 155, 12.6, 1.1, 10.6, 0.0, 0),
            Seed("egg", "Whole Egg", "egg", 50, 155, 12.6, 1.1, 10.6, 0.0, 0),
            Seed("omelette", "Egg Omelette", "omelette", 100, 154, 10.6, 0.7, 11.6, 0.0, 0),
            Seed("idli", "Idli", "idli", 60, 146, 4.0, 29.0, 0.6, 1.5, 0),
            Seed("dosa", "Plain Dosa", "dosa", 120, 168, 3.9, 29.0, 3.7, 1.2, 0),
            Seed("masala_dosa", "Masala Dosa", "masala dosa", 180, 195, 4.0, 28.5, 7.2, 2.1, 0),
            Seed("roti", "Whole Wheat Roti", "roti", 40, 297, 9.0, 52.0, 3.7, 7.0, 0),
            Seed("chapati", "Chapati", "chapati", 40, 297, 9.0, 52.0, 3.7, 7.0, 0),
            Seed("paratha", "Plain Paratha", "paratha", 80, 326, 6.4, 45.0, 13.0, 4.5, 0),
            Seed("dal", "Dal (Cooked)", "dal", 180, 116, 6.8, 17.5, 2.2, 4.5, 1),
            Seed("sambar", "Sambar", "sambar", 180, 58, 2.5, 8.2, 1.6, 2.0, 1),
            Seed("paneer", "Paneer", "paneer", 100, 265, 18.3, 1.2, 20.8, 0.0, 0),
            Seed("tofu", "Tofu", "tofu", 100, 76, 8.0, 1.9, 4.8, 0.3, 0),
            Seed("oats", "Rolled Oats (Cooked)", "oats", 200, 71, 2.5, 12.0, 1.5, 1.7, 1),
            Seed("milk", "Whole Milk", "milk", 250, 61, 3.2, 4.8, 3.3, 0.0, 0),
            Seed("toast", "Whole Wheat Toast", "toast", 30, 265, 9.4, 49.0, 3.2, 6.0, 0),
            Seed("bread", "Bread Slice", "bread", 30, 265, 9.4, 49.0, 3.2, 6.0, 0),
            Seed("sandwich", "Veg Sandwich", "sandwich", 180, 210, 7.5, 27.0, 8.0, 3.0, 0),
            Seed("salad", "Mixed Veg Salad", "salad", 150, 25, 1.2, 4.5, 0.3, 2.2, 0),
            Seed("peanut_butter", "Peanut Butter", "peanut butter", 16, 588, 25.0, 20.0, 50.0, 6.0, 0),
            Seed("almonds", "Almonds", "almonds", 28, 579, 21.2, 21.6, 49.9, 12.5, 0),
            Seed("whey_protein", "Whey Protein Scoop", "protein shake", 30, 385, 76.0, 8.0, 5.0, 1.0, 0),
            Seed("whey_isolate", "Whey Protein Isolate", "whey", 30, 380, 80.0, 4.0, 2.0, 0.5, 0),
            Seed("soya_chunks", "Soya Chunks (Dry)", "soya chunks", 50, 345, 52.0, 33.0, 0.5, 13.0, 0),
            Seed("soy_chunks", "Soya Chunks (Dry)", "soy chunks", 50, 345, 52.0, 33.0, 0.5, 13.0, 0),
            Seed("meal_maker", "Soya Chunks (Meal Maker)", "meal maker", 50, 345, 52.0, 33.0, 0.5, 13.0, 0),
            Seed("soya", "Soya Chunks (Dry)", "soya", 50, 345, 52.0, 33.0, 0.5, 13.0, 0),
            Seed("chicken_breast", "Chicken Breast (Cooked)", "chicken breast", 100, 165, 31.0, 0.0, 3.6, 0.0, 0),
            Seed("egg_white", "Egg White (Boiled)", "egg white", 33, 52, 10.9, 0.7, 0.2, 0.0, 0),
            Seed("moong_dal", "Moong Dal (Cooked)", "moong dal", 180, 105, 7.0, 19.0, 0.4, 4.5, 1),
            Seed("rajma", "Rajma / Kidney Beans", "rajma", 180, 127, 8.7, 22.8, 0.5, 6.4, 1),
            Seed("chana", "Chickpeas / Chana (Cooked)", "chana", 180, 164, 8.9, 27.4, 2.6, 7.6, 1),
            Seed("sprouts", "Moong Sprouts", "sprouts", 100, 30, 3.0, 5.9, 0.2, 1.8, 0),
            Seed("peanuts", "Roasted Peanuts", "peanuts", 30, 567, 25.8, 16.1, 49.2, 8.5, 0),
            Seed("fish", "Grilled Fish", "fish", 120, 145, 23.0, 0.0, 5.5, 0.0, 0),
            Seed("potato", "Boiled Potato", "potato", 150, 87, 1.9, 20.1, 0.1, 1.8, 0),
            Seed("sweet_potato", "Sweet Potato", "sweet potato", 130, 86, 1.6, 20.1, 0.1, 3.0, 0),
            Seed("coffee", "Coffee with Milk", "coffee", 200, 42, 1.8, 4.8, 1.6, 0.0, 0),
            Seed("tea", "Milk Tea / Chai", "tea", 180, 48, 1.5, 6.5, 1.7, 0.0, 0),
            Seed("samosa", "Samosa", "samosa", 80, 262, 4.5, 28.0, 15.0, 2.2, 0),
            Seed("pizza", "Pizza Slice", "pizza", 110, 266, 11.0, 33.0, 10.0, 2.3, 0),
            Seed("burger", "Burger", "burger", 180, 250, 13.0, 26.0, 10.5, 1.8, 0),
            Seed("pasta", "Cooked Pasta", "pasta", 180, 158, 5.8, 30.9, 0.9, 1.8, 1),
            Seed("noodles", "Cooked Noodles", "noodles", 180, 138, 4.5, 25.0, 2.1, 1.2, 1),
            Seed("poha", "Poha", "poha", 180, 130, 2.6, 23.0, 3.2, 1.8, 1),
            Seed("upma", "Upma", "upma", 180, 135, 3.5, 22.0, 3.8, 1.9, 1),
            Seed("vada", "Medu Vada", "vada", 70, 278, 8.2, 26.0, 15.5, 3.0, 0),
            Seed("ghee", "Ghee", "ghee", 5, 900, 0.0, 0.0, 100.0, 0.0, 0)
        )
        for (r in rows) {
            db.insertWithOnConflict("food_quick_lookup", null, ContentValues().apply {
                put("id", r.id)
                put("name", r.name)
                put("alias_lower", r.alias)
                put("serving_weight_g", r.g)
                put("kcal_per_100g", r.kcal)
                put("protein_per_100g", r.p)
                put("carbs_per_100g", r.c)
                put("fats_per_100g", r.f)
                put("fiber_per_100g", r.fib)
                put("requires_qty", r.reqQty)
            }, SQLiteDatabase.CONFLICT_REPLACE)
        }
    }
}
