package dev.pam.widgets

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView

/**
 * Lets the user choose which identifier a placed widget shows: the most
 * recent update, or one of the identifiers the app published. The launcher
 * opens it when the widget is placed (Android 8 to 11) or reconfigured.
 */
class PamWidgetConfigureActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val widgetId = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        setResult(RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        val manager = AppWidgetManager.getInstance(this)
        // Exported for the launcher: only configure a widget this app placed.
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID || widgetId !in PamWidgetProvider.placedIds(this, manager)) {
            finish()
            return
        }
        val store = widgetStore()
        val choices = listOf<String?>(null) + store.identifiers().asReversed()
        val labels = choices.map { identifier ->
            if (identifier == null) {
                getString(R.string.pam_widget_latest)
            } else {
                store.snapshot(identifier)?.title?.takeIf { it.isNotEmpty() }?.let { "$it ($identifier)" } ?: identifier
            }
        }
        setTitle(R.string.pam_widget_choose)
        val list = ListView(this)
        list.adapter = ArrayAdapter(this, android.R.layout.simple_list_item_single_choice, labels)
        list.choiceMode = ListView.CHOICE_MODE_SINGLE
        list.setItemChecked(choices.indexOf(store.binding(widgetId)).coerceAtLeast(0), true)
        list.setOnItemClickListener { _, _, position, _ ->
            store.bind(widgetId, choices[position])
            PamWidgetProvider.refresh(this, manager, intArrayOf(widgetId))
            setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
            finish()
        }
        setContentView(list)
    }
}
