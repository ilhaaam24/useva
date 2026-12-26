package com.ilhaaam24.useva

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class UsevaWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.useva_widget_layout)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            val urgentCount = widgetData.getInt("widget_urgent_count", 0)
            val subtitle = widgetData.getString("widget_subtitle", "All products are safe")
                ?: "All products are safe"

            views.setTextViewText(R.id.widget_title, "Useva · Use First")
            views.setTextViewText(R.id.widget_badge, "$urgentCount")
            views.setTextViewText(R.id.widget_subtitle, subtitle)

            bindRow(
                views,
                R.id.widget_row_1,
                R.id.widget_item_1_name,
                R.id.widget_item_1_status,
                widgetData.getString("widget_item_1_name", "") ?: "",
                widgetData.getString("widget_item_1_status", "") ?: "",
            )
            bindRow(
                views,
                R.id.widget_row_2,
                R.id.widget_item_2_name,
                R.id.widget_item_2_status,
                widgetData.getString("widget_item_2_name", "") ?: "",
                widgetData.getString("widget_item_2_status", "") ?: "",
            )
            bindRow(
                views,
                R.id.widget_row_3,
                R.id.widget_item_3_name,
                R.id.widget_item_3_status,
                widgetData.getString("widget_item_3_name", "") ?: "",
                widgetData.getString("widget_item_3_status", "") ?: "",
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun bindRow(
        views: RemoteViews,
        rowId: Int,
        nameId: Int,
        statusId: Int,
        name: String,
        status: String,
    ) {
        if (name.isBlank()) {
            views.setViewVisibility(rowId, View.GONE)
        } else {
            views.setViewVisibility(rowId, View.VISIBLE)
            views.setTextViewText(nameId, name)
            views.setTextViewText(statusId, status)
        }
    }
}
