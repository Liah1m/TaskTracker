package dev.liah1m.tasktracker

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

class HabitWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val payload = widgetData.getString("habit_widget_payload", null)
        val habits = try {
            payload?.let { JSONObject(it).optJSONArray("habits") }
        } catch (_: Exception) {
            null
        }
        val date = try {
            payload?.let { JSONObject(it).optString("date", "") } ?: ""
        } catch (_: Exception) {
            ""
        }

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.habit_widget)

            views.setViewVisibility(R.id.widget_title, View.GONE)
            views.setTextViewText(R.id.widget_date, date)
            views.setOnClickPendingIntent(
                R.id.widget_header,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )

            val count = habits?.length() ?: 0
            for (index in 0 until ROW_COUNT) {
                val rowId = ROW_ROOTS[index]
                if (index >= count) {
                    views.setViewVisibility(rowId, View.GONE)
                    continue
                }
                val habit = habits!!.optJSONObject(index) ?: continue
                val done = habit.optBoolean("done", false)
                val status = when {
                    done -> "✓"
                    else -> habit.optString("status", "")
                }

                views.setViewVisibility(rowId, View.VISIBLE)
                views.setTextViewText(EMOJIS[index], habit.optString("emoji", "•"))
                views.setTextViewText(TITLES[index], habit.optString("title", ""))
                views.setTextViewText(STATUSES[index], status)

                val id = habit.optString("id", "")
                if (id.isNotEmpty()) {
                    views.setOnClickPendingIntent(
                        rowId,
                        HomeWidgetBackgroundIntent.getBroadcast(
                            context,
                            Uri.parse("tasktracker://toggle?id=$id"),
                        ),
                    )
                }
            }

            views.setViewVisibility(
                R.id.widget_empty,
                if (count == 0) View.VISIBLE else View.GONE,
            )

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    companion object {
        private const val ROW_COUNT = 5

        private val ROW_ROOTS = intArrayOf(
            R.id.row_1,
            R.id.row_2,
            R.id.row_3,
            R.id.row_4,
            R.id.row_5,
        )

        private val EMOJIS = intArrayOf(
            R.id.row1_emoji,
            R.id.row2_emoji,
            R.id.row3_emoji,
            R.id.row4_emoji,
            R.id.row5_emoji,
        )

        private val TITLES = intArrayOf(
            R.id.row1_title,
            R.id.row2_title,
            R.id.row3_title,
            R.id.row4_title,
            R.id.row5_title,
        )

        private val STATUSES = intArrayOf(
            R.id.row1_status,
            R.id.row2_status,
            R.id.row3_status,
            R.id.row4_status,
            R.id.row5_status,
        )
    }
}
