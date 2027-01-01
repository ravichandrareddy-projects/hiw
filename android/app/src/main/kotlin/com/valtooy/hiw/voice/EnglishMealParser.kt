package com.valtooy.hiw.voice

import com.valtooy.hiw.db.HiwLocalDb
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.UUID
import java.util.regex.Pattern
import kotlin.math.roundToInt

/**
 * Hardened English-only meal & hydration parser (mirrored 1:1 with Dart MealDraftParser).
 *
 * Supports:
 * - Multiple foods + water in one sentence
 * - Indian English spellings/pronunciation variants (idly, dosai, biriyani, chapathi, curd/dahi, etc.)
 * - Spoken numbers, decimals ("one point five"), compound fractions ("one and a half", "half", "quarter")
 * - Grams, kg, ml, litres/liters, pieces, bowls/katoris, plates, cups, glasses, bottles, scoops, tbsp/tsp
 * - Breakfast, lunch, dinner, snacks & relative dates (today / yesterday)
 * - In-draft corrections ("actually make that two bananas", "change rice to 150g"), adding, removing
 * - Persistent stable draft `opId` created BEFORE commit so double-taps/retries never duplicate
 * - Never silently saves unmatched foods with 0 kcal (blocks one-tap Confirm until resolved)
 */
object EnglishMealParser {
    private val WORD_NUMBERS = linkedMapOf(
        "twenty" to "20", "fifteen" to "15", "twelve" to "12", "eleven" to "11",
        "zero" to "0", "one" to "1", "single" to "1", "two" to "2", "double" to "2",
        "three" to "3", "four" to "4", "five" to "5", "six" to "6",
        "seven" to "7", "eight" to "8", "nine" to "9", "ten" to "10",
        "a" to "1", "an" to "1", "half" to "0.5", "quarter" to "0.25"
    )

    private val INDIAN_ENGLISH_ALIASES = linkedMapOf(
        "idly" to "idli",
        "idlies" to "idlis",
        "dosai" to "dosa",
        "biriyani" to "biryani",
        "briyani" to "biryani",
        "chapathi" to "chapati",
        "phulka" to "roti",
        "sambhar" to "sambar",
        "omlet" to "omelette",
        "omelet" to "omelette",
        "yoghurt" to "yogurt",
        "dahi" to "curd",
        "chiken" to "chicken",
        "protien" to "protein",
        "boild" to "boiled",
        "bananna" to "banana",
        "grammes" to "grams",
        "gramme" to "gram",
        "katori" to "bowl",
        "katoris" to "bowls",
        "lite" to "litre"
    )

    data class DraftFood(
        val name: String,
        val qty: Double,
        val unit: String,
        val weightG: Int,
        val calories: Int,
        val protein: Double,
        val carbs: Double,
        val fats: Double,
        val fiber: Double,
        val needsQuantity: Boolean,
        val unmatched: Boolean,
        val isEstimated: Boolean = false,
        val tier: String = "regional"
    ) {
        fun toJson(): JSONObject = JSONObject().apply {
            put("name", name)
            put("qty", qty)
            put("unit", unit)
            put("weightG", weightG)
            put("calories", calories)
            put("protein", protein)
            put("carbs", carbs)
            put("fats", fats)
            put("fiber", fiber)
            put("needsQuantity", needsQuantity)
            put("unmatched", unmatched)
            put("isEstimated", isEstimated)
            put("tier", tier)
        }
    }

    data class DraftWater(
        val volumeMl: Int,
        val label: String,
        val needsSize: Boolean = false
    ) {
        fun toJson(): JSONObject = JSONObject().apply {
            put("volumeMl", volumeMl)
            put("label", label)
            put("needsSize", needsSize)
        }
    }

    data class ParsedDraft(
        val opId: String,
        val rawTranscript: String,
        val localDate: String,
        val dateLabel: String,
        val mealType: String,
        val foods: List<DraftFood>,
        val waters: List<DraftWater>
    ) {
        val totalCalories: Int get() = foods.sumOf { it.calories }
        val totalProtein: Double get() = ((foods.sumOf { it.protein }) * 10.0).roundToInt() / 10.0
        val totalCarbs: Double get() = ((foods.sumOf { it.carbs }) * 10.0).roundToInt() / 10.0
        val totalFats: Double get() = ((foods.sumOf { it.fats }) * 10.0).roundToInt() / 10.0
        val totalFiber: Double get() = ((foods.sumOf { it.fiber }) * 10.0).roundToInt() / 10.0
        val totalWaterMl: Int get() = waters.sumOf { it.volumeMl }
        val hasUnmatched: Boolean get() = foods.any { it.unmatched }
        val needsReview: Boolean get() = foods.any { it.needsQuantity || it.unmatched } || waters.any { it.needsSize }

        fun summaryLine(): String {
            val parts = mutableListOf<String>()
            for (f in foods) {
                val qStr = when (f.unit) {
                    "g", "ml" -> "${f.weightG}${f.unit} ${f.name}"
                    else -> {
                        val n = if (f.qty % 1.0 == 0.0) f.qty.toInt().toString() else f.qty.toString()
                        "$n ${f.name}"
                    }
                }
                parts.add(if (f.unmatched) "$qStr (?)" else qStr)
            }
            if (totalWaterMl > 0) parts.add("${totalWaterMl} ml water")
            return parts.joinToString(", ")
        }

        fun toJson(): JSONObject = JSONObject().apply {
            put("opId", opId)
            put("rawTranscript", rawTranscript)
            put("localDate", localDate)
            put("dateLabel", dateLabel)
            put("mealType", mealType)
            put("foods", JSONArray().apply { foods.forEach { put(it.toJson()) } })
            put("waters", JSONArray().apply { waters.forEach { put(it.toJson()) } })
            put("totalCalories", totalCalories)
            put("totalProtein", totalProtein)
            put("totalWaterMl", totalWaterMl)
            put("hasUnmatched", hasUnmatched)
            put("needsReview", needsReview)
            put("summary", summaryLine())
        }
    }

    fun parse(db: HiwLocalDb, raw: String, existing: ParsedDraft? = null): ParsedDraft {
        val text = raw.trim()
        val stableOpId = existing?.opId ?: "wd_${UUID.randomUUID()}"
        if (text.isEmpty()) {
            return existing ?: emptyDraft(stableOpId, "", defaultMealType())
        }
        val lower = text.lowercase(Locale.ENGLISH)

        if (existing != null && isCorrection(lower)) {
            return applyCorrection(db, lower, existing, raw)
        }

        val (localDate, dateLabel) = detectDate(lower)
        val mealType = detectMealType(lower) ?: existing?.mealType ?: defaultMealType()
        val cleaned = normalizePhrases(lower)

        val foods = existing?.foods?.toMutableList() ?: mutableListOf()
        val waters = existing?.waters?.toMutableList() ?: mutableListOf()

        val clauses = cleaned
            .split(Regex("""\s*(?:,|(?<!\d)\.(?!\d)|;|\band\b|\bwith\b|\bplus\b|\balso\b|\bthen\b)\s*"""))
            .map { it.trim() }
            .filter { it.isNotEmpty() }

        for (clause in clauses) {
            val water = tryParseWater(clause)
            if (water != null) {
                waters.add(water)
                continue
            }
            val food = parseFoodClause(db, clause)
            if (food != null) {
                foods.add(food)
            }
        }

        return ParsedDraft(
            opId = stableOpId,
            rawTranscript = if (existing == null) text else "${existing.rawTranscript} | $text",
            localDate = if (lower.contains("yesterday") || existing == null) localDate else existing.localDate,
            dateLabel = if (lower.contains("yesterday") || existing == null) dateLabel else existing.dateLabel,
            mealType = mealType,
            foods = foods,
            waters = waters
        )
    }

    private fun isCorrection(lower: String): Boolean =
        lower.startsWith("actually") ||
            lower.contains("make that") ||
            lower.contains("make it") ||
            lower.startsWith("change ") ||
            lower.startsWith("update ") ||
            lower.startsWith("remove ") ||
            lower.startsWith("delete ") ||
            lower.startsWith("no ")

    private fun applyCorrection(
        db: HiwLocalDb,
        lower: String,
        existing: ParsedDraft,
        raw: String
    ): ParsedDraft {
        val foods = existing.foods.toMutableList()
        val waters = existing.waters.toMutableList()

        val removeMatch = Regex("""(?:remove|delete)\s+([a-z\s]+)""").find(lower)
        if (removeMatch != null) {
            val target = normalizeIndianEnglish(removeMatch.groupValues[1].trim())
            foods.removeAll {
                val n = it.name.lowercase(Locale.ENGLISH)
                n.contains(target) || target.contains(n)
            }
            if (target.contains("water")) waters.clear()
            return existing.copy(
                rawTranscript = "${existing.rawTranscript} | $raw",
                foods = foods,
                waters = waters
            )
        }

        val stripped = normalizePhrases(
            lower
                .replace(Regex("""^(actually,?\s*)?(make that|make it|change|update|no,?\s*)\s*"""), "")
                .replace(Regex("""\bto\b"""), " ")
                .trim()
        )
        val updatedWater = tryParseWater(stripped)
        if (updatedWater != null) {
            if (waters.isNotEmpty()) waters[waters.lastIndex] = updatedWater else waters.add(updatedWater)
            return existing.copy(rawTranscript = "${existing.rawTranscript} | $raw", waters = waters)
        }
        val updatedFood = parseFoodClause(db, stripped)
        if (updatedFood != null) {
            val idx = foods.indexOfFirst {
                val a = it.name.lowercase(Locale.ENGLISH)
                val b = updatedFood.name.lowercase(Locale.ENGLISH)
                a == b || a.contains(b) || b.contains(a)
            }
            if (idx >= 0) foods[idx] = updatedFood else foods.add(updatedFood)
        }
        return existing.copy(rawTranscript = "${existing.rawTranscript} | $raw", foods = foods, waters = waters)
    }

    private fun tryParseWater(clause: String): DraftWater? {
        if (!clause.contains("water") && !clause.contains("hydration")) return null
        val mlMatch = Regex("""(\d+(?:\.\d+)?)\s*(ml|millilitres|milliliters)\b""").find(clause)
        if (mlMatch != null) {
            val ml = mlMatch.groupValues[1].toDoubleOrNull()?.roundToInt() ?: 0
            if (ml > 0) return DraftWater(ml, "$ml ml water")
        }
        val lMatch = Regex("""(\d+(?:\.\d+)?)\s*(l|litre|liter|litres|liters)\b""").find(clause)
        if (lMatch != null) {
            val ml = ((lMatch.groupValues[1].toDoubleOrNull() ?: 0.0) * 1000.0).roundToInt()
            if (ml > 0) return DraftWater(ml, "$ml ml water")
        }
        val glassMatch = Regex("""(\d+(?:\.\d+)?)\s*glass(?:es)?\b""").find(clause)
        if (glassMatch != null) {
            val ml = ((glassMatch.groupValues[1].toDoubleOrNull() ?: 1.0) * 250.0).roundToInt()
            return DraftWater(ml, "$ml ml water")
        }
        val bottleMatch = Regex("""(\d+(?:\.\d+)?)\s*bottle(?:s)?\b""").find(clause)
        if (bottleMatch != null) {
            val ml = ((bottleMatch.groupValues[1].toDoubleOrNull() ?: 1.0) * 500.0).roundToInt()
            return DraftWater(ml, "$ml ml water", needsSize = true)
        }
        return DraftWater(250, "250 ml water", needsSize = true)
    }

    private fun parseFoodClause(db: HiwLocalDb, rawClause: String): DraftFood? {
        val c = rawClause
            .replace(Regex("""\b(yesterday|today|this morning|morning|afternoon|evening|night|at|for|breakfast|lunch|dinner|snacks?|i|ate|had|drank|drink|eat|eating|some|of|the|my|me)\b"""), " ")
            .replace(Regex("""\s+"""), " ")
            .trim()
        if (c.isEmpty()) return null

        val qtyPattern = Pattern.compile("""^(\d+(?:\.\d+)?)\s*(g|gm|gms|gram|grams|kg|kilo|kilos|ml|l|litre|liter|litres|liters|bowl|bowls|plate|plates|piece|pieces|pc|pcs|slice|slices|cup|cups|tbsp|tsp|scoop|scoops|glass|glasses)?\s*(.*)$""")
        val trailingPattern = Pattern.compile("""^([a-z][a-z\s]+?)\s+(\d+(?:\.\d+)?)\s*(g|gm|gms|gram|grams|kg|kilo|kilos|ml|l|litre|liter|litres|liters|bowl|bowls|plate|plates|piece|pieces|pc|pcs|slice|slices|cup|cups|tbsp|tsp|scoop|scoops|glass|glasses)?$""")
        val matcher = qtyPattern.matcher(c)
        val trailingMatcher = trailingPattern.matcher(c)
        var qty = 1.0
        var unit = "serving"
        var hasExplicitQty = false
        var namePart = c

        if (matcher.matches() || trailingMatcher.matches()) {
            val lead = matcher.matches()
            qty = (if (lead) matcher.group(1) else trailingMatcher.group(2))?.toDoubleOrNull() ?: 1.0
            val rawUnit = (if (lead) matcher.group(2) else trailingMatcher.group(3))?.lowercase(Locale.ENGLISH) ?: ""
            namePart = ((if (lead) matcher.group(3) else trailingMatcher.group(1)) ?: "").trim()
            hasExplicitQty = true
            unit = when (rawUnit) {
                "g", "gm", "gms", "gram", "grams" -> "g"
                "kg", "kilo", "kilos" -> { qty *= 1000.0; "g" }
                "ml" -> "ml"
                "l", "litre", "liter", "litres", "liters" -> { qty *= 1000.0; "ml" }
                "bowl", "bowls" -> "bowl"
                "plate", "plates" -> "plate"
                "slice", "slices" -> "slice"
                "cup", "cups" -> "cup"
                "scoop", "scoops" -> "scoop"
                "glass", "glasses" -> "glass"
                "tbsp" -> "tbsp"
                "tsp" -> "tsp"
                else -> "piece"
            }
        }

        val query = namePart.trim().let { if (it.length > 3 && it.endsWith("s")) it.dropLast(1) else it }
        if (query.isEmpty()) return null

        val match = db.lookupQuickFood(namePart) ?: db.lookupQuickFood(query)
        if (match == null) {
            return DraftFood(
                name = namePart.replaceFirstChar { it.uppercaseChar() },
                qty = qty,
                unit = unit,
                weightG = if (unit == "g") qty.roundToInt() else 0,
                calories = 0,
                protein = 0.0,
                carbs = 0.0,
                fats = 0.0,
                fiber = 0.0,
                needsQuantity = !hasExplicitQty,
                unmatched = true,
                isEstimated = false,
                tier = "unmatched"
            )
        }

        val weightG = when (unit) {
            "g", "ml" -> qty.roundToInt()
            "plate" -> (qty * match.servingWeightG * 1.25).roundToInt()
            "tbsp" -> (qty * 15.0).roundToInt()
            "tsp" -> (qty * 5.0).roundToInt()
            else -> (qty * match.servingWeightG).roundToInt()
        }.coerceAtLeast(1)

        val factor = weightG / 100.0
        val exactGlobal = match.tier != "global_3.5m" ||
            match.name.equals(namePart.trim(), ignoreCase = true) ||
            match.name.equals(query.trim(), ignoreCase = true)
        val needsQty = (!hasExplicitQty && match.requiresQty == 1) || !exactGlobal

        return DraftFood(
            name = match.name,
            qty = qty,
            unit = if (unit == "serving") (if (match.requiresQty == 1) "bowl" else "piece") else unit,
            weightG = weightG,
            calories = (match.kcalPer100g * factor).roundToInt(),
            protein = ((match.proteinPer100g * factor) * 10.0).roundToInt() / 10.0,
            carbs = ((match.carbsPer100g * factor) * 10.0).roundToInt() / 10.0,
            fats = ((match.fatsPer100g * factor) * 10.0).roundToInt() / 10.0,
            fiber = ((match.fiberPer100g * factor) * 10.0).roundToInt() / 10.0,
            needsQuantity = needsQty,
            unmatched = false,
            isEstimated = match.isEstimated,
            tier = match.tier
        )
    }

    private fun normalizeIndianEnglish(input: String): String {
        var s = input
        for ((from, to) in INDIAN_ENGLISH_ALIASES) {
            s = s.replace(Regex("""\b$from\b"""), to)
        }
        return s
    }

    private fun normalizePhrases(input: String): String {
        var s = normalizeIndianEnglish(input)
            .replace(Regex("""\bhalf a (litre|liter)\b"""), "500 ml")
            .replace(Regex("""\bhalf (litre|liter)\b"""), "500 ml")
            .replace(Regex("""\bquarter (litre|liter)\b"""), "250 ml")
            .replace(Regex("""\bone and a half\b|\bone and half\b|\b1 and a half\b|\b1 and half\b"""), "1.5")
            .replace(Regex("""\btwo and a half\b|\btwo and half\b|\b2 and a half\b|\b2 and half\b"""), "2.5")
            .replace(Regex("""\bthree and a half\b|\bthree and half\b|\b3 and a half\b|\b3 and half\b"""), "3.5")
            .replace(Regex("""\bthree quarters\b"""), "0.75")
            .replace(Regex("""\ba dozen\b"""), "12")
            .replace(Regex("""\bcouple of\b|\ba couple\b"""), "2")
            .replace(Regex("""\bzero point five\b"""), "0.5")
            .replace(Regex("""\bone point five\b"""), "1.5")
            .replace(Regex("""\btwo point five\b"""), "2.5")
            .replace(Regex("""\bone (litre|liter)\b|\ba (litre|liter)\b"""), "1000 ml")
        for ((word, num) in WORD_NUMBERS) {
            s = s.replace(Regex("""\b$word\b"""), num)
        }
        return s.replace(Regex("""\s+"""), " ").trim()
    }

    private fun detectDate(lower: String): Pair<String, String> {
        val cal = Calendar.getInstance()
        val label = if (lower.contains("yesterday")) {
            cal.add(Calendar.DAY_OF_YEAR, -1)
            "Yesterday"
        } else {
            "Today"
        }
        val key = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
        return key to label
    }

    private fun detectMealType(lower: String): String? = when {
        lower.contains("breakfast") || lower.contains("morning") -> "breakfast"
        lower.contains("lunch") || lower.contains("afternoon") -> "lunch"
        lower.contains("dinner") || lower.contains("night") -> "dinner"
        lower.contains("snack") || lower.contains("evening") -> "snack"
        else -> null
    }

    fun defaultMealType(): String {
        val h = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return when {
            h in 5..10 -> "breakfast"
            h in 11..15 -> "lunch"
            h in 16..18 -> "snack"
            else -> "dinner"
        }
    }

    private fun emptyDraft(opId: String, raw: String, mealType: String): ParsedDraft {
        val (date, label) = detectDate("")
        return ParsedDraft(opId, raw, date, label, mealType, emptyList(), emptyList())
    }
}
