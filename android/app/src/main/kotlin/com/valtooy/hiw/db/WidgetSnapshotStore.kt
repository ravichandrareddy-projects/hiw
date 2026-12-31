package com.valtooy.hiw.db

import android.content.Context
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream

/**
 * Atomic, tiny (< 2 KB) snapshot read by the 4x2 home-screen widget.
 * Never holds the Flutter VM, camera, 3D avatar, or full food database.
 */
object WidgetSnapshotStore {
    private const val DIR_NAME = "widget"
    private const val FILE_NAME = "widget_summary.json"
    private const val TMP_NAME = "widget_summary.json.tmp"
    private val lock = Any()

    private fun file(context: Context): File {
        val dir = File(context.filesDir, DIR_NAME)
        if (!dir.exists()) dir.mkdirs()
        return File(dir, FILE_NAME)
    }

    fun write(context: Context, snapshot: JSONObject) {
        synchronized(lock) {
            val target = file(context)
            val tmp = File(target.parentFile, TMP_NAME)
            val bytes = snapshot.toString().toByteArray(Charsets.UTF_8)
            FileOutputStream(tmp).use { out ->
                out.write(bytes)
                out.flush()
                try {
                    out.fd.sync()
                } catch (_: Throwable) {
                }
            }
            if (!tmp.renameTo(target)) {
                tmp.copyTo(target, overwrite = true)
                tmp.delete()
            }
        }
    }

    fun read(context: Context): JSONObject? {
        synchronized(lock) {
            val f = file(context)
            if (!f.exists() || f.length() == 0L) return null
            return try {
                JSONObject(f.readText(Charsets.UTF_8))
            } catch (_: Throwable) {
                null
            }
        }
    }
}
