package com.valtooy.hiw.widget

import android.content.Context

/**
 * Flavor-isolated widget broadcast actions (HIW vs HIWT never collide).
 */
object HiwWidgetActions {
    const val EXTRA_TOKEN = "hiw_action_token"
    const val EXTRA_OP_ID = "opId"
    const val EXTRA_WATER_ML = "waterMl"

    fun quickWater(ctx: Context) = "${ctx.packageName}.WIDGET_QUICK_WATER"
    fun tabFood(ctx: Context) = "${ctx.packageName}.WIDGET_TAB_FOOD"
    fun tabWater(ctx: Context) = "${ctx.packageName}.WIDGET_TAB_WATER"
    fun setWaterStep(ctx: Context) = "${ctx.packageName}.WIDGET_SET_WATER_STEP"
    fun sleepStart(ctx: Context) = "${ctx.packageName}.WIDGET_SLEEP_START"
    fun sleepWake(ctx: Context) = "${ctx.packageName}.WIDGET_SLEEP_WAKE"
    fun sleepCancel(ctx: Context) = "${ctx.packageName}.WIDGET_SLEEP_CANCEL"
    fun togglePrivacy(ctx: Context) = "${ctx.packageName}.WIDGET_TOGGLE_PRIVACY"
    fun listenStop(ctx: Context) = "${ctx.packageName}.WIDGET_LISTEN_STOP"
    fun listenCancel(ctx: Context) = "${ctx.packageName}.WIDGET_LISTEN_CANCEL"
    fun reviewConfirm(ctx: Context) = "${ctx.packageName}.WIDGET_REVIEW_CONFIRM"
    fun reviewCancel(ctx: Context) = "${ctx.packageName}.WIDGET_REVIEW_CANCEL"
    fun undoLast(ctx: Context) = "${ctx.packageName}.WIDGET_UNDO"
    fun returnToday(ctx: Context) = "${ctx.packageName}.WIDGET_TODAY"
}
