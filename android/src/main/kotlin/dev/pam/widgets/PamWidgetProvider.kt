package dev.pam.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

class PamWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = refresh(context, manager, ids)

    override fun onDeleted(context: Context, ids: IntArray) = context.widgetStore().unbind(ids)

    override fun onRestored(context: Context, oldIds: IntArray, newIds: IntArray) =
        context.widgetStore().move(oldIds, newIds)

    companion object {
        fun placedIds(context: Context, manager: AppWidgetManager): IntArray =
            manager.getAppWidgetIds(ComponentName(context, PamWidgetProvider::class.java))

        fun refresh(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val store = context.widgetStore()
            for (id in ids) {
                val snapshot = store.snapshotFor(id)
                val views = RemoteViews(context.packageName, R.layout.pam_widget)
                views.setTextViewText(R.id.pam_widget_title, snapshot.title)
                views.setTextViewText(R.id.pam_widget_subtitle, snapshot.subtitle)
                views.setTextViewText(R.id.pam_widget_value, snapshot.value)
                if (snapshot.deepLink.isNotEmpty()) {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(snapshot.deepLink)).setPackage(context.packageName)
                    views.setOnClickPendingIntent(
                        R.id.pam_widget_title,
                        PendingIntent.getActivity(context, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE),
                    )
                }
                manager.updateAppWidget(id, views)
            }
        }
    }
}

internal fun Context.widgetStore(): WidgetStore {
    val preferences = getSharedPreferences("pam.widgets", Context.MODE_PRIVATE)
    return WidgetStore(object : WidgetStore.Values {
        override fun get(key: String): String? = preferences.getString(key, null)

        override fun apply(changes: Map<String, String?>) {
            val editor = preferences.edit()
            for ((key, value) in changes) {
                if (value == null) editor.remove(key) else editor.putString(key, value)
            }
            editor.apply()
        }
    })
}
