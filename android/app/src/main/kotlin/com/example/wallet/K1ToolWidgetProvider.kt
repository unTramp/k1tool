package com.k1tool

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import androidx.annotation.ColorRes
import androidx.annotation.IdRes
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject

/**
 * K1TOOL Home Screen widget: balance, income, workers, 30-day chart.
 *
 * Computes nothing and makes no network calls: shows a ready snapshot
 * that the app writes after every data refresh
 * (lib/home_widget/home_widget_snapshot.dart). So the numbers match
 * the app, and the update time is shown.
 *
 * Colors are @color/widget_* resources with a night variant: the widget
 * follows the device theme. On Android 12+ status colors are also passed as
 * resources, so the launcher recolors them immediately on a theme change.
 */
class K1ToolWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = readSnapshot(widgetData)
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(
                id, render(context, snapshot, appWidgetManager.getAppWidgetOptions(id))
            )
        }
    }

    // Size changed: before Android 12 we pick the variant ourselves (wide — with
    // the right column); on 12+ the launcher does it (see render). On any
    // version, re-fit the amount font size to the new width (fitNumbers).
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        val snapshot = readSnapshot(HomeWidgetPlugin.getData(context))
        appWidgetManager.updateAppWidget(appWidgetId, render(context, snapshot, newOptions))
    }

    private fun readSnapshot(data: SharedPreferences): JSONObject? {
        val json = data.getString(SNAPSHOT_KEY, null) ?: return null
        val snapshot = runCatching { JSONObject(json) }.getOrNull() ?: return null
        return if (snapshot.optInt("v") == SNAPSHOT_VERSION) snapshot else null
    }

    private fun render(context: Context, snapshot: JSONObject?, options: Bundle?): RemoteViews {
        // Widget width in dp (portrait); 0 — the launcher hasn't reported it yet.
        val width = (options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0).toFloat()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // The launcher picks the variant by widget size itself.
            return RemoteViews(
                mapOf(
                    SizeF(110f, 110f) to build(context, snapshot, wide = false,
                        widthDp = width.takeIf { it > 0f && it < WIDE_MIN_DP } ?: 110f),
                    SizeF(WIDE_MIN_DP, 110f) to build(context, snapshot, wide = true,
                        widthDp = width.takeIf { it >= WIDE_MIN_DP } ?: WIDE_MIN_DP),
                )
            )
        }
        val wide = width >= WIDE_MIN_DP
        return build(context, snapshot, wide = wide,
            widthDp = if (width > 0) width else if (wide) WIDE_MIN_DP else 110f)
    }

    private fun build(
        context: Context,
        snapshot: JSONObject?,
        wide: Boolean,
        widthDp: Float,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_k1tool)
        views.setOnClickPendingIntent(android.R.id.background, openApp(context))

        if (snapshot == null || snapshot.optString("state") != "portfolio") {
            views.setViewVisibility(R.id.widget_data, View.GONE)
            views.setViewVisibility(R.id.widget_side, View.GONE)
            views.setViewVisibility(R.id.widget_message, View.VISIBLE)
            views.setTextViewText(
                R.id.widget_message,
                snapshot?.optString("message")?.takeIf { it.isNotEmpty() }
                    ?: context.getString(R.string.widget_sign_in),
            )
            return views
        }

        views.setViewVisibility(R.id.widget_message, View.GONE)
        views.setViewVisibility(R.id.widget_data, View.VISIBLE)

        val demo = snapshot.optBoolean("demo")
        views.setViewVisibility(R.id.widget_demo, if (demo) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.widget_demo, snapshot.optString("demoLabel"))

        // Data older than 3 hours: the time is yellow with an icon.
        val updatedAt = snapshot.optLong("updatedAt")
        val stale = updatedAt > 0 && System.currentTimeMillis() - updatedAt >= STALE_AFTER_MS
        views.setTextViewText(R.id.widget_time, snapshot.optString("updatedTime"))
        views.setViewVisibility(R.id.widget_stale, if (stale) View.VISIBLE else View.GONE)
        if (stale) {
            setTextColor(context, views, R.id.widget_time, R.color.widget_warning)
            setIconTint(context, views, R.id.widget_stale, R.color.widget_warning)
        }

        views.setTextViewText(R.id.widget_balance_label, snapshot.optString("balanceLabel"))
        views.setTextViewText(R.id.widget_balance, snapshot.optString("balance"))

        // Income: color and ↗/↘ arrow, as on the balance card.
        val dayTone = snapshot.optString("dayTone")
        views.setTextViewText(R.id.widget_day, snapshot.optString("day"))
        views.setTextViewText(R.id.widget_day_label, snapshot.optString("dayLabel"))
        val dayIcon = when (dayTone) {
            "positive" -> R.drawable.ic_widget_trend_up
            "negative" -> R.drawable.ic_widget_trend_down
            else -> null
        }
        views.setViewVisibility(R.id.widget_day_icon, if (dayIcon == null) View.GONE else View.VISIBLE)
        if (dayIcon != null) {
            val color = toneColor(dayTone)
            views.setImageViewResource(R.id.widget_day_icon, dayIcon)
            setIconTint(context, views, R.id.widget_day_icon, color)
            setTextColor(context, views, R.id.widget_day, color)
        }

        // Workers: ✓ / ⚠ / ✕ icon and color, as on the badge in the app.
        val online = snapshot.optInt("workersOnline")
        val total = snapshot.optInt("workersTotal")
        val workersTone = snapshot.optString("workersTone")
        views.setImageViewResource(
            R.id.widget_workers_icon,
            when (workersTone) {
                "positive" -> R.drawable.ic_widget_workers_ok
                "warning" -> R.drawable.ic_widget_workers_warning
                "negative" -> R.drawable.ic_widget_workers_down
                else -> R.drawable.ic_widget_workers_none
            },
        )
        setIconTint(context, views, R.id.widget_workers_icon, toneColor(workersTone))
        views.setTextViewText(R.id.widget_workers_count, if (total > 0) "$online/$total" else "0")
        views.setTextViewText(R.id.widget_workers_label, snapshot.optString("workersLabel"))

        // 30-day chart: in the narrow widget it sits in the middle, between balance
        // and income; in the wide one it's on the right, and this slot stays empty.
        val trend = snapshot.optJSONArray("trend")?.let { sparkline(it) }
        if (!wide && trend != null) {
            views.setImageViewBitmap(R.id.widget_trend_small, trend)
            setIconTint(context, views, R.id.widget_trend_small, R.color.widget_accent)
            views.setViewVisibility(R.id.widget_trend_small, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.widget_trend_small, View.INVISIBLE)
        }

        views.setViewVisibility(R.id.widget_side, if (wide) View.VISIBLE else View.GONE)
        if (wide) buildSide(context, views, snapshot, trend)
        fitNumbers(context, views, snapshot, wide, widthDp)
        return views
    }

    /**
     * Huge amounts («+₽10 303 702 602») are not truncated: the font size is fitted
     * to the column width, and the adjacent label is hidden if it doesn't fit
     * alongside the amount. The launcher can't do this on its own: autoSize
     * doesn't work in a row with a label.
     */
    private fun fitNumbers(
        context: Context,
        views: RemoteViews,
        snapshot: JSONObject,
        wide: Boolean,
        widthDp: Float,
    ) {
        val padding = context.resources.getDimension(R.dimen.widget_padding) /
            context.resources.displayMetrics.density
        val inner = widthDp - padding * 2
        val column = if (wide) (inner - SIDE_GAP_DP) / 2 else inner
        val medium = Typeface.create("sans-serif-medium", Typeface.NORMAL)

        // 24h income: arrow (16 dp) + amount + label.
        val day = snapshot.optString("day")
        val dayLabel = snapshot.optString("dayLabel")
        val dayRoom = column - 16f
        val dayFull = textWidthDp(context, day, 13f, medium)
        val showDayLabel =
            dayFull + 4f + textWidthDp(context, dayLabel, 11f, Typeface.DEFAULT) <= dayRoom
        views.setViewVisibility(R.id.widget_day_label, if (showDayLabel) View.VISIBLE else View.GONE)
        views.setTextViewTextSize(R.id.widget_day, TypedValue.COMPLEX_UNIT_SP,
            fitSp(context, day, dayRoom, 13f, 8f, medium))

        // Workers: icon (17 dp) + «9998/10000» + label.
        val workers = snapshot.optInt("workersTotal").let { total ->
            if (total > 0) "${snapshot.optInt("workersOnline")}/$total" else "0"
        }
        val workersLabel = snapshot.optString("workersLabel")
        val workersRoom = column - 17f
        val showWorkersLabel = textWidthDp(context, workers, 12f, medium) + 4f +
            textWidthDp(context, workersLabel, 11f, Typeface.DEFAULT) <= workersRoom
        views.setViewVisibility(R.id.widget_workers_label,
            if (showWorkersLabel) View.VISIBLE else View.GONE)
        views.setTextViewTextSize(R.id.widget_workers_count, TypedValue.COMPLEX_UNIT_SP,
            fitSp(context, workers, workersRoom, 12f, 8f, medium))

        if (!wide) return
        // 30 days: the label stays, the amount scales down.
        val month = snapshot.optString("month")
        val monthRoom = column - 6f -
            textWidthDp(context, snapshot.optString("monthLabel"), 11f, medium)
        views.setTextViewTextSize(R.id.widget_month, TypedValue.COMPLEX_UNIT_SP,
            fitSp(context, month, monthRoom, 13f, 8f, medium))

        // Coins: ticker no wider than COIN_SYMBOL_MAX_DP (see WidgetCoinSymbol).
        val coins = snapshot.optJSONArray("coins")
        COIN_ROWS.forEachIndexed { index, (_, _, value) ->
            val coin = coins?.optJSONObject(index) ?: return@forEachIndexed
            val symbolWidth = minOf(
                textWidthDp(context, coin.optString("symbol"), 11f, medium), COIN_SYMBOL_MAX_DP
            )
            val text = coin.optString("value")
            views.setTextViewTextSize(value, TypedValue.COMPLEX_UNIT_SP,
                fitSp(context, text, column - symbolWidth - 6f, 12f, 8f, Typeface.DEFAULT))
        }
    }

    /** Line width in dp at font size [sp] (digits are monospaced, as in the mockup). */
    private fun textWidthDp(context: Context, text: String, sp: Float, typeface: Typeface): Float {
        val metrics = context.resources.displayMetrics
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.typeface = typeface
            fontFeatureSettings = "tnum"
            textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, sp, metrics)
        }
        return paint.measureText(text) / metrics.density
    }

    /** Largest font size from [maxSp] down to [minSp] at which [text] fits in [widthDp]. */
    private fun fitSp(
        context: Context,
        text: String,
        widthDp: Float,
        maxSp: Float,
        minSp: Float,
        typeface: Typeface,
    ): Float {
        var sp = maxSp
        while (sp > minSp && textWidthDp(context, text, sp, typeface) > widthDp) sp -= 0.5f
        return sp
    }

    // Right column of the wide widget: 30 days, chart, up to three coins.
    private fun buildSide(context: Context, views: RemoteViews, snapshot: JSONObject, trend: Bitmap?) {
        views.setTextViewText(R.id.widget_month, snapshot.optString("month"))
        views.setTextViewText(R.id.widget_month_label, snapshot.optString("monthLabel"))

        views.setViewVisibility(R.id.widget_trend, if (trend == null) View.GONE else View.VISIBLE)
        if (trend != null) {
            views.setImageViewBitmap(R.id.widget_trend, trend)
            setIconTint(context, views, R.id.widget_trend, R.color.widget_accent)
        }

        val coins = snapshot.optJSONArray("coins")
        COIN_ROWS.forEachIndexed { index, (row, symbol, value) ->
            val coin = coins?.optJSONObject(index)
            views.setViewVisibility(row, if (coin == null) View.GONE else View.VISIBLE)
            if (coin != null) {
                views.setTextViewText(symbol, coin.optString("symbol"))
                views.setTextViewText(value, coin.optString("value"))
            }
        }
    }

    /**
     * Sparkline as on the balance card: a smooth line with a dot at the end.
     * Drawn in white, colored via tint (follows the theme on Android 12+).
     */
    private fun sparkline(values: JSONArray): Bitmap? {
        if (values.length() < 2) return null
        val points = (0 until values.length()).map { values.optDouble(it, 0.0) }
        val low = points.min()
        val range = points.max() - low
        val bitmap = Bitmap.createBitmap(SPARK_WIDTH, SPARK_HEIGHT, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val inset = 8f
        val step = (SPARK_WIDTH - inset * 2) / (points.size - 1)
        val height = SPARK_HEIGHT - inset * 2
        val xy = points.mapIndexed { i, v ->
            val y = if (range > 0) ((v - low) / range).toFloat() else 0.5f
            inset + i * step to inset + height * (1 - y)
        }
        val path = Path().apply {
            moveTo(xy[0].first, xy[0].second)
            for (i in 1 until xy.size) {
                val (x0, y0) = xy[i - 1]
                val (x1, y1) = xy[i]
                val mid = (x0 + x1) / 2
                cubicTo(mid, y0, mid, y1, x1, y1)
            }
        }
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = 5f
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        canvas.drawPath(path, paint)
        paint.style = Paint.Style.FILL
        canvas.drawCircle(xy.last().first, xy.last().second, 6.5f, paint)
        return bitmap
    }

    @ColorRes
    private fun toneColor(tone: String): Int = when (tone) {
        "positive" -> R.color.widget_positive
        "negative" -> R.color.widget_negative
        "warning" -> R.color.widget_warning
        else -> R.color.widget_text_tertiary
    }

    /** Android 12+: a color resource; the launcher picks day/night itself. */
    private fun setTextColor(context: Context, views: RemoteViews, @IdRes id: Int, @ColorRes color: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(id, "setTextColor", color)
        } else {
            views.setTextColor(id, context.getColor(color))
        }
    }

    private fun setIconTint(context: Context, views: RemoteViews, @IdRes id: Int, @ColorRes color: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(id, "setImageTintList", color)
        } else {
            views.setInt(id, "setColorFilter", context.getColor(color))
        }
    }

    private fun openApp(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(
            context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
    }

    private companion object {
        const val SNAPSHOT_KEY = "snapshot"
        const val SNAPSHOT_VERSION = 1

        /** From this width (≈ 4 columns) the right column is shown. */
        const val WIDE_MIN_DP = 220f

        /** Right column margin (layout_marginStart of widget_side). */
        const val SIDE_GAP_DP = 14f

        /** Ticker maxWidth in the coin row (WidgetCoinSymbol style). */
        const val COIN_SYMBOL_MAX_DP = 56f

        const val STALE_AFTER_MS = 3 * 60 * 60 * 1000L

        /** Sparkline image size (stretched to the column width). */
        const val SPARK_WIDTH = 480
        const val SPARK_HEIGHT = 96

        val COIN_ROWS = listOf(
            Triple(R.id.widget_coin1, R.id.widget_coin1_symbol, R.id.widget_coin1_value),
            Triple(R.id.widget_coin2, R.id.widget_coin2_symbol, R.id.widget_coin2_value),
            Triple(R.id.widget_coin3, R.id.widget_coin3_symbol, R.id.widget_coin3_value),
        )
    }
}
