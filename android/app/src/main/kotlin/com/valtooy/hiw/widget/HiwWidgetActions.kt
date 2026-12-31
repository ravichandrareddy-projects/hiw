package com.valtooy.hiw.widget

import android.content.Context

/**
 * Flavor-isolated widget broadcast actions (HIW vs HIWT never collide).
 */
object HiwWidgetActions {
    const val EXTRA_TOKEN = "hiw_action_token"
    const val EXTRA_OP_ID = "opId"

    fun quickWater(ctx: Context) = "${ctx.packageName}.WIDGET_QUICK_WATER"
    fun togglePrivacy(ctx: Context) = "${ctx.packageName}.WIDGET_TOGGLE_PRIVACY"
    fun listenStop(ctx: Context) = "${ctx.packageName}.WIDGET_LISTEN_STOP"
    fun listenCancel(ctx: Context) = "${ctx.packageName}.WIDGET_LISTEN_CANCEL"
    fun reviewConfirm(ctx: Context) = "${ctx.packageName}.WIDGET_REVIEW_CONFIRM"
    fun reviewCancel(ctx: Context) = "${ctx.packageName}.WIDGET_REVIEW_CANCEL"
    fun undoLast(ctx: Context) = "${ctx.packageName}.WIDGET_UNDO"
    fun returnToday(ctx: Context) = "${ctx.packageName}.WIDGET_TODAY"
}
