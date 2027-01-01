package com.valtooy.hiw.voice

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.util.AttributeSet
import android.view.View

class SpeechMeter(context: Context, attrs: AttributeSet?) : View(context, attrs) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { strokeCap = Paint.Cap.ROUND }
    private val levels = FloatArray(9)
    fun reset() { levels.fill(0f); invalidate() }
    fun sample(level: Float) {
        levels.copyInto(levels, 0, 1)
        levels[8] = level.coerceIn(0f, 1f)
        postInvalidateOnAnimation()
    }
    override fun onDraw(canvas: Canvas) {
        val unit = minOf(width, height) / 80f
        canvas.translate(width / 2f, height / 2f)
        canvas.scale(unit, unit)
        paint.color = 0xFF103D40.toInt()
        canvas.drawCircle(0f, 0f, 40f, paint)
        paint.strokeWidth = 4f
        paint.color = 0xFF5AF5CA.toInt()
        for (i in -4..4) {
            val h = 1f + levels[i + 4] * (23 - 3 * kotlin.math.abs(i))
            canvas.drawLine(i * 6.5f, -h, i * 6.5f, h, paint)
        }
    }
}
