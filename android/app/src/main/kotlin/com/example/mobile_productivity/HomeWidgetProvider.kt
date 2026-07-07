package com.example.mobile_productivity

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class HomeWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                // Get the string saved from Flutter HomeWidget.saveWidgetData
                val title = widgetData.getString("widget_title", "Mobile Productivity")
                setTextViewText(R.id.widget_title, title)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
