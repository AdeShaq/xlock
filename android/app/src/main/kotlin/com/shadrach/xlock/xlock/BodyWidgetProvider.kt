package com.shadrach.xlock.xlock

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class BodyWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_body).apply {
                val water = widgetData.getInt("waterBottles", 0)
                val pushups = widgetData.getInt("pushups", 0)

                setTextViewText(R.id.water_count, water.toString())
                setTextViewText(R.id.pushups_count, pushups.toString())
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
