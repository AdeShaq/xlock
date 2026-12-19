package com.shadrach.xlock.xlock

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class AppWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                val mental = widgetData.getInt("mentalStreak", 0)
                val spiritual = widgetData.getInt("spiritualStreak", 0)
                val recovery = widgetData.getInt("recoveryStreak", 0)

                setTextViewText(R.id.streak_mental, mental.toString())
                setTextViewText(R.id.streak_spiritual, spiritual.toString())
                setTextViewText(R.id.streak_recovery, recovery.toString())
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
