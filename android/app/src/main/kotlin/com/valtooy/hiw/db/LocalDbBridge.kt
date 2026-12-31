package com.valtooy.hiw.db

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.valtooy.hiw.BuildConfig
import com.valtooy.hiw.voice.EnglishMealParser
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter bridge to HiwLocalDb (single SQLite WAL writer) + GlobalFoodIndexDb (3.5M FTS4).
 * Also exposes actual native BuildConfig flavor name so Dart stays 100% in sync.
 */
class LocalDbBridge(private val context: Context) : MethodChannel.MethodCallHandler {
    private val db: HiwLocalDb get() = HiwLocalDb.get(context)
    private val globalDb: GlobalFoodIndexDb get() = GlobalFoodIndexDb.get(context)

    fun register(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "${context.packageName}/db")
            .setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "getNativeFlavor" -> {
                    result.success(mapOf(
                        "flavor" to BuildConfig.FLAVOR_NAME,
                        "isTestFlavor" to BuildConfig.IS_TEST_FLAVOR,
                        "packageName" to context.packageName
                    ))
                }
                "commitBundle" -> {
                    val opId = call.argument<String>("opId")
                        ?: return result.error("INVALID_ARG", "opId required", null)
                    val localDate = call.argument<String>("localDate") ?: HiwLocalDb.todayDateKey()
                    val mealType = call.argument<String>("mealType") ?: "snack"
                    val source = call.argument<String>("source") ?: "app"
                    @Suppress("UNCHECKED_CAST")
                    val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                    val waterMl = call.argument<Int>("waterMl") ?: 0
                    val healthDelta = call.argument<Double>("healthDelta")
                    val energyDelta = call.argument<Double>("energyDelta")
                    val xpDelta = call.argument<Int>("xpDelta")
                    result.success(
                        db.commitBundle(
                            opId = opId,
                            localDate = localDate,
                            mealType = mealType,
                            source = source,
                            items = items,
                            waterMl = waterMl,
                            requestedHealthDelta = healthDelta,
                            requestedEnergyDelta = energyDelta,
                            requestedXpDelta = xpDelta
                        )
                    )
                }
                "commitMeal" -> {
                    val opId = call.argument<String>("opId")
                        ?: return result.error("INVALID_ARG", "opId required", null)
                    val localDate = call.argument<String>("localDate") ?: HiwLocalDb.todayDateKey()
                    val mealType = call.argument<String>("mealType") ?: "snack"
                    val source = call.argument<String>("source") ?: "app"
                    @Suppress("UNCHECKED_CAST")
                    val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                    result.success(db.commitMeal(opId, localDate, mealType, source, items))
                }
                "commitWater" -> {
                    val opId = call.argument<String>("opId")
                        ?: return result.error("INVALID_ARG", "opId required", null)
                    val localDate = call.argument<String>("localDate") ?: HiwLocalDb.todayDateKey()
                    val volumeMl = call.argument<Int>("volumeMl") ?: 250
                    val source = call.argument<String>("source") ?: "app"
                    result.success(db.commitWater(opId, localDate, volumeMl, source))
                }
                "undoOperation" -> {
                    val opId = call.argument<String>("opId")
                        ?: return result.error("INVALID_ARG", "opId required", null)
                    result.success(db.undoOperation(opId))
                }
                "getTodaySummary" -> {
                    val dateKey = call.argument<String>("date") ?: HiwLocalDb.todayDateKey()
                    result.success(db.getTodaySummary(dateKey))
                }
                "getEntriesForDate" -> {
                    val dateKey = call.argument<String>("date") ?: HiwLocalDb.todayDateKey()
                    result.success(db.getEntriesForDate(dateKey))
                }
                "getRewardTotals" -> {
                    result.success(db.getRewardTotals())
                }
                "migrateLegacyRecords" -> {
                    @Suppress("UNCHECKED_CAST")
                    val meals = call.argument<List<Map<String, Any?>>>("meals") ?: emptyList()
                    @Suppress("UNCHECKED_CAST")
                    val waters = call.argument<List<Map<String, Any?>>>("waters") ?: emptyList()
                    result.success(db.migrateLegacyRecords(meals, waters))
                }
                "setTargets" -> {
                    db.setTargets(
                        targetKcal = call.argument<Int>("targetKcal"),
                        targetProteinG = call.argument<Int>("targetProteinG"),
                        targetWaterMl = call.argument<Int>("targetWaterMl")
                    )
                    result.success(true)
                }
                "setPrivacyHidden" -> {
                    db.setPrivacyHidden(call.argument<Boolean>("hidden") ?: false)
                    result.success(true)
                }
                "setWidgetStyle" -> {
                    if (!BuildConfig.IS_TEST_FLAVOR) {
                        return result.error("FORBIDDEN", "Widget lab customization is HIWT-only.", null)
                    }
                    db.setWidgetStyle(
                        themeMode = call.argument<String>("themeMode") ?: "dark",
                        animationsEnabled = call.argument<Boolean>("animationsEnabled") ?: true
                    )
                    result.success(true)
                }
                "toggleFavoriteFood" -> {
                    val added = db.toggleFavoriteFood(
                        foodKey = call.argument<String>("foodKey") ?: "",
                        name = call.argument<String>("name") ?: "",
                        servingWeightG = call.argument<Int>("servingWeightG") ?: 100,
                        kcalPer100g = call.argument<Double>("kcalPer100g") ?: 0.0,
                        proteinPer100g = call.argument<Double>("proteinPer100g") ?: 0.0,
                        carbsPer100g = call.argument<Double>("carbsPer100g") ?: 0.0,
                        fatsPer100g = call.argument<Double>("fatsPer100g") ?: 0.0,
                        fiberPer100g = call.argument<Double>("fiberPer100g") ?: 0.0
                    )
                    result.success(added)
                }
                "lookupQuickFoods" -> {
                    val query = call.argument<String>("query") ?: ""
                    val limit = call.argument<Int>("limit") ?: 20
                    result.success(db.searchTieredFoods(query, limit))
                }
                "ensureGlobalIndex" -> {
                    val mainHandler = Handler(Looper.getMainLooper())
                    globalDb.ensureExtractedAsync { ok, err ->
                        mainHandler.post {
                            try {
                                result.success(mapOf("ok" to ok, "error" to err, "status" to globalDb.status()))
                            } catch (_: Throwable) {
                            }
                        }
                    }
                }
                "getGlobalIndexStatus" -> {
                    result.success(globalDb.status())
                }
                "refreshWidget" -> {
                    val mode = call.argument<String>("mode") ?: "today"
                    val msg = call.argument<String>("message")
                    val reason = call.argument<String>("unavailableReason")
                    db.refreshWidgetSnapshotAndNotify(
                        widgetMode = mode,
                        savedMessage = msg,
                        unavailableReason = reason,
                        unavailableMessage = msg
                    )
                    result.success(true)
                }
                "simulateWidgetDraft" -> {
                    if (!BuildConfig.IS_TEST_FLAVOR) {
                        return result.error("FORBIDDEN", "Test tool disabled in production.", null)
                    }
                    val text = call.argument<String>("text")
                        ?: "2 boiled eggs and 1 toast. 500 ml water."
                    val parsed = EnglishMealParser.parse(db, text)
                    db.saveWidgetDraft(parsed.toJson())
                    result.success(true)
                }
                "clearWidgetDraft" -> {
                    db.clearWidgetDraft()
                    result.success(true)
                }
                "getDiagnostics" -> {
                    result.success(db.getDiagnostics())
                }
                else -> result.notImplemented()
            }
        } catch (e: Throwable) {
            result.error("DB_ERROR", e.message, null)
        }
    }
}
