package com.valtooy.hiw.db

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.io.File
import java.util.Locale
import java.util.concurrent.Executors
import java.util.zip.GZIPInputStream
import kotlin.math.roundToInt

/**
 * Disk-based, read-only SQLite FTS4 reader for the 3.5M AllMain5 global food database.
 *
 * Low-end guarantees (3-4 GB RAM devices):
 * - NEVER extracts or loads millions of rows into RAM when the widget starts.
 * - Streams compressed JSON into a local search index
 *   using atomic temp-file swap + free-space check.
 * - Opens SQLiteDatabase.OPEN_READONLY and queries via external-content FTS4 (< 50 ms typical).
 * - Exposes genuine vs AI-estimate status (`isEstimated`) transparently.
 */
class GlobalFoodIndexDb private constructor(private val appContext: Context) {

    data class GlobalFoodRow(
        val id: Long,
        val name: String,
        val country: String,
        val kcalPer100g: Double,
        val carbsPer100g: Double,
        val proteinPer100g: Double,
        val fatsPer100g: Double,
        val fiberPer100g: Double,
        val servingWeightG: Int,
        val isEstimated: Boolean,
        val isRegional: Boolean,
        val diet: Int
    ) {
        fun toMap(tier: String): Map<String, Any?> = mapOf(
            "id" to "g_$id",
            "name" to name,
            "country" to country,
            "caloriesPer100g" to kcalPer100g.roundToInt(),
            "carbsPer100g" to carbsPer100g,
            "proteinPer100g" to proteinPer100g,
            "fatsPer100g" to fatsPer100g,
            "fiberPer100g" to fiberPer100g,
            "servingWeightG" to servingWeightG,
            "isEstimated" to isEstimated,
            "isRegional" to isRegional,
            "diet" to when (diet) {
                1 -> "Veg"
                2 -> "Non-Veg"
                else -> "Standard"
            },
            "tier" to tier
        )
    }

    companion object {
        private const val DIR_NAME = "food_index"
        private const val DB_FILE_NAME = "hiw_food_index_35m.db"
        private const val TMP_FILE_NAME = "hiw_food_index_35m-json-v1.tmp"
        private const val MIN_FREE_BYTES = 600L * 1024L * 1024L // actual DB ~477 MB + safety headroom

        @Volatile
        private var instance: GlobalFoodIndexDb? = null

        fun get(context: Context): GlobalFoodIndexDb {
            return instance ?: synchronized(this) {
                instance ?: GlobalFoodIndexDb(context.applicationContext).also { instance = it }
            }
        }
    }

    private val extractExecutor = Executors.newSingleThreadExecutor()
    @Volatile private var readDb: SQLiteDatabase? = null
    @Volatile private var extracting = false
    @Volatile private var lastError: String? = null

    private fun dbFile(): File {
        val dir = File(appContext.filesDir, DIR_NAME)
        if (!dir.exists()) dir.mkdirs()
        return File(dir, DB_FILE_NAME)
    }

    fun isExtracted(): Boolean {
        val f = dbFile()
        return f.exists() && f.length() > 1_000_000L
    }

    fun status(): Map<String, Any?> {
        val f = dbFile()
        val ready = openIfReady() != null
        val rowCount = if (ready) {
            try {
                readDb?.rawQuery("SELECT v FROM meta WHERE k='total_rows' LIMIT 1", null)?.use { c ->
                    if (c.moveToFirst()) c.getString(0).toIntOrNull() ?: 0 else 0
                } ?: 0
            } catch (_: Throwable) {
                0
            }
        } else {
            0
        }
        return mapOf(
            "ready" to ready,
            "extracting" to extracting,
            "dbBytes" to if (f.exists()) f.length() else 0L,
            "totalRows" to rowCount,
            "engine" to "sqlite-fts4-unicode61",
            "lastError" to lastError
        )
    }

    /**
     * Triggers lazy background extraction (safe to call multiple times).
     * Never call this from the widget render path.
     */
    @Synchronized
    fun ensureExtractedAsync(onDone: ((Boolean, String?) -> Unit)? = null) {
        if (isExtracted()) {
            val ok = openIfReady() != null
            onDone?.invoke(ok, lastError)
            return
        }
        if (extracting) {
            onDone?.invoke(false, "Already extracting index…")
            return
        }
        extracting = true
        lastError = null
        extractExecutor.execute {
            val ok = extractBlocking()
            extracting = false
            onDone?.invoke(ok, lastError)
        }
    }

    // Each chunk commits its own checkpoint. Android may kill a background
    // process during setup, so resume without replaying millions of rows.
    private fun importTable(db: SQLiteDatabase, table: String, rows: Int, types: String) {
        val parts = (rows + 49999) / 50000
        val start = android.database.DatabaseUtils.longForQuery(
            db, "SELECT COALESCE(MAX(next_part),0) FROM progress WHERE name=?", arrayOf(table)
        ).toInt()
        val params = List(types.length) { "?" }.joinToString(",")
        db.compileStatement("INSERT INTO $table VALUES($params)").use { insert ->
            for (part in start until parts) {
                db.beginTransaction()
                try {
                    val path = "flutter_assets/assets/food_index_json/$table-$part.json.gz"
                    var count = 0
                    appContext.assets.open(path).use { source ->
                        GZIPInputStream(source, 65536).bufferedReader().use { reader ->
                            android.util.JsonReader(reader).use { json ->
                                json.beginArray()
                                while (json.hasNext()) {
                                    json.beginArray()
                                    for (i in types.indices) {
                                        if (json.peek() == android.util.JsonToken.NULL) {
                                            json.nextNull()
                                            insert.bindNull(i + 1)
                                        } else when (types[i]) {
                                            's' -> insert.bindString(i + 1, json.nextString())
                                            'i' -> insert.bindLong(i + 1, json.nextLong())
                                            else -> insert.bindDouble(i + 1, json.nextDouble())
                                        }
                                    }
                                    json.endArray()
                                    insert.execute()
                                    count++
                                }
                                json.endArray()
                                check(json.peek() == android.util.JsonToken.END_DOCUMENT)
                            }
                        }
                    }
                    check(count == minOf(50000, rows - part * 50000))
                    db.execSQL("INSERT OR REPLACE INTO progress VALUES(?,?)", arrayOf<Any>(table, part + 1))
                    db.setTransactionSuccessful()
                } finally {
                    db.endTransaction()
                }
            }
        }
        check(android.database.DatabaseUtils.queryNumEntries(db, table) == rows.toLong())
    }

    private fun buildIndex(tmp: File) {
        SQLiteDatabase.openOrCreateDatabase(tmp, null).use { db ->
            db.disableWriteAheadLogging()
            db.execSQL("CREATE TABLE IF NOT EXISTS progress(name TEXT PRIMARY KEY,next_part INTEGER)")
            db.execSQL("CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY,v TEXT NOT NULL)")
            db.execSQL("CREATE TABLE IF NOT EXISTS countries(id INTEGER PRIMARY KEY,name TEXT UNIQUE NOT NULL)")
            db.execSQL("CREATE TABLE IF NOT EXISTS foods(id INTEGER PRIMARY KEY,name TEXT,country_id INTEGER,kcal REAL,carbs REAL,protein REAL,fats REAL,fiber REAL,serving_g INTEGER,is_est INTEGER,diet INTEGER,is_regional INTEGER)")
            db.execSQL("CREATE TABLE IF NOT EXISTS food_micros(food_id INTEGER PRIMARY KEY,vit_a REAL,vit_c REAL,vit_b6 REAL,ca REAL,fe REAL,k REAL,mg REAL,na REAL,zn REAL)")
            importTable(db, "meta", 6, "ss")
            importTable(db, "countries", 242, "is")
            importTable(db, "foods", 3499998, "isidddddiiii")
            importTable(db, "food_micros", 3023950, "iddddddddd")
            db.beginTransaction()
            try {
                db.execSQL("CREATE VIRTUAL TABLE IF NOT EXISTS foods_fts USING fts4(content='foods', name, tokenize=unicode61)")
                db.execSQL("INSERT INTO foods_fts(foods_fts) VALUES('rebuild')")
                db.setTransactionSuccessful()
            } finally {
                db.endTransaction()
            }
        }
    }

    private fun extractBlocking(): Boolean {
        val target = dbFile()
        if (isExtracted()) return openIfReady() != null
        val tmp = File(target.parentFile, TMP_FILE_NAME)
        val freeBytes = target.parentFile?.usableSpace ?: 0L
        if (freeBytes + tmp.length() < MIN_FREE_BYTES) {
            lastError = "Free 600 MB for the offline food search index."
            return false
        }
        return try {
            buildIndex(tmp)
            check(tmp.renameTo(target)) { "Could not publish food index" }
            openIfReady() != null
        } catch (e: Throwable) {
            if (e is android.database.sqlite.SQLiteDatabaseCorruptException) {
                SQLiteDatabase.deleteDatabase(tmp)
            }
            lastError = e.message ?: "Global index asset unavailable."
            false
        }
    }

    @Synchronized
    private fun openIfReady(): SQLiteDatabase? {
        readDb?.let {
            if (it.isOpen) return it
        }
        val f = dbFile()
        if (!f.exists() || f.length() < 1_000_000L) return null
        return try {
            SQLiteDatabase.openDatabase(f.absolutePath, null, SQLiteDatabase.OPEN_READONLY).also {
                readDb = it
            }
        } catch (e: Throwable) {
            lastError = e.message
            null
        }
    }

    /**
     * Indexed FTS4 prefix search across up to 3.5M foods directly off flash storage.
     * Prioritizes genuine + regional (India) matches.
     */
    fun search(query: String, limit: Int = 20): List<GlobalFoodRow> {
        val db = openIfReady() ?: return emptyList()
        val ftsQuery = buildFtsQuery(query) ?: return emptyList()
        val safeLimit = limit.coerceIn(1, 50)
        val out = mutableListOf<GlobalFoodRow>()
        val qNorm = query.lowercase(Locale.ENGLISH).trim()
        val sql = """
            SELECT f.id, f.name, c.name, f.kcal, f.carbs, f.protein, f.fats, f.fiber,
                   COALESCE(f.serving_g, 100), f.is_est, f.is_regional, f.diet
            FROM foods_fts
            JOIN foods f ON f.id = foods_fts.rowid
            JOIN countries c ON c.id = f.country_id
            WHERE foods_fts MATCH ?
            ORDER BY
                CASE WHEN LOWER(f.name) = ? THEN 0
                     WHEN LOWER(f.name) LIKE ? THEN 1
                     ELSE 2 END ASC,
                f.is_regional DESC,
                f.is_est ASC,
                LENGTH(f.name) ASC
            LIMIT ?
        """.trimIndent()
        try {
            db.rawQuery(sql, arrayOf(ftsQuery, qNorm, "$qNorm %", safeLimit.toString())).use { c ->
                while (c.moveToNext()) {
                    out.add(
                        GlobalFoodRow(
                            id = c.getLong(0),
                            name = c.getString(1),
                            country = c.getString(2),
                            kcalPer100g = c.getDouble(3),
                            carbsPer100g = c.getDouble(4),
                            proteinPer100g = c.getDouble(5),
                            fatsPer100g = c.getDouble(6),
                            fiberPer100g = c.getDouble(7),
                            servingWeightG = c.getInt(8).coerceAtLeast(1),
                            isEstimated = c.getInt(9) == 1,
                            isRegional = c.getInt(10) == 1,
                            diet = c.getInt(11)
                        )
                    )
                }
            }
        } catch (_: Throwable) {
            return emptyList()
        }
        return out
    }

    private fun buildFtsQuery(raw: String): String? {
        val tokens = raw
            .lowercase(Locale.ENGLISH)
            .replace(Regex("""[^a-z0-9\s]"""), " ")
            .trim()
            .split(Regex("""\s+"""))
            .filter { it.length >= 2 }
            .take(5)
        if (tokens.isEmpty()) return null
        // FTS4 prefix query: "chicken* biryani*"
        return tokens.joinToString(" ") { "$it*" }
    }
}
