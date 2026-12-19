package com.shadrach.xlock.xlock

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class FaithWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_faith).apply {
                val verseText = widgetData.getString("faithVerseText", "Wait on the Lord.")
                val verseRef = widgetData.getString("faithVerseRef", "Faith")

                setTextViewText(R.id.verse_text, verseText)
                setTextViewText(R.id.verse_ref, verseRef)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
