package dev.pam.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import dev.pam.nativeapp.modules.*
import dev.pam.nativeapp.protocol.*

class WidgetsModule(private val context: Context) : NativeModule {
    override fun invoke(method: String, payload: ByteArray, completion: ModuleCompletion) {
        if (method != "update") {
            completion.complete(ModuleResultStatus.FAILURE, "Unknown method: $method".toByteArray())
            return
        }
        runCatching {
            val v = WireMap.decode(payload)
            val identifier = v.text("identifier")
            require(IDENTIFIER.matches(identifier)) { "Invalid widget identifier." }
            context.widgetStore().publish(
                identifier,
                WidgetStore.Snapshot(v.text("title"), v.text("subtitle"), v.text("value"), v.text("deepLink")),
                v.integer("updatedAtMillis"),
            )
            val manager = AppWidgetManager.getInstance(context)
            PamWidgetProvider.refresh(context, manager, PamWidgetProvider.placedIds(context, manager))
        }.onSuccess { completion.complete(ModuleResultStatus.SUCCESS, WireMap.encode(emptyMap())) }
            .onFailure { completion.complete(ModuleResultStatus.FAILURE, it.message.orEmpty().toByteArray()) }
    }

    private fun Map<String, WireValue>.text(k: String) = (get(k) as? WireValue.Text)?.value.orEmpty()

    private fun Map<String, WireValue>.integer(k: String) = (get(k) as? WireValue.Integer)?.value ?: 0

    private companion object {
        /** The same rule as Widgets::update() in PHP. */
        val IDENTIFIER = Regex("[A-Za-z0-9][A-Za-z0-9_.-]{0,63}")
    }
}
