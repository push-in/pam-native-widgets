package dev.pam.widgets

/**
 * Widget state in the app's process-safe storage.
 *
 * Each identifier passed to `Widgets::update()` keeps its own snapshot. The
 * identifiers the app published are kept in update order (most recent last,
 * at most [MAX_IDENTIFIERS]). A placed widget shows the identifier chosen in
 * its configuration, or the most recent update when none was chosen.
 */
internal class WidgetStore(private val values: Values) {
    /** String storage; a null value in [apply] removes the key. */
    interface Values {
        fun get(key: String): String?
        fun apply(changes: Map<String, String?>)
    }

    data class Snapshot(
        val title: String,
        val subtitle: String,
        val value: String,
        val deepLink: String,
    )

    fun publish(identifier: String, snapshot: Snapshot, updatedAtMillis: Long) {
        val published = identifiers().filter { it != identifier } + identifier
        val kept = published.takeLast(MAX_IDENTIFIERS)
        val changes = linkedMapOf<String, String?>()
        for (evicted in published.dropLast(kept.size)) {
            for (field in FIELDS) changes[key(evicted, field)] = null
        }
        changes[key(identifier, "title")] = snapshot.title
        changes[key(identifier, "subtitle")] = snapshot.subtitle
        changes[key(identifier, "value")] = snapshot.value
        changes[key(identifier, "deepLink")] = snapshot.deepLink
        changes[key(identifier, "updatedAtMillis")] = updatedAtMillis.toString()
        changes[IDENTIFIERS] = kept.joinToString("\n")
        values.apply(changes)
    }

    /** Published identifiers, most recent last. */
    fun identifiers(): List<String> =
        values.get(IDENTIFIERS)?.split('\n')?.filter { it.isNotEmpty() }.orEmpty()

    fun snapshot(identifier: String): Snapshot? {
        val title = values.get(key(identifier, "title")) ?: return null
        return Snapshot(
            title,
            values.get(key(identifier, "subtitle")).orEmpty(),
            values.get(key(identifier, "value")).orEmpty(),
            values.get(key(identifier, "deepLink")).orEmpty(),
        )
    }

    /** The identifier a placed widget shows, or null for the most recent update. */
    fun binding(widgetId: Int): String? = values.get(instance(widgetId))

    fun bind(widgetId: Int, identifier: String?) = values.apply(mapOf(instance(widgetId) to identifier))

    fun unbind(widgetIds: IntArray) = values.apply(widgetIds.associate { instance(it) to null })

    /** Carries the choices over after a backup restore gives the widgets new IDs. */
    fun move(oldWidgetIds: IntArray, newWidgetIds: IntArray) {
        val changes = linkedMapOf<String, String?>()
        for (i in oldWidgetIds.indices) changes[instance(oldWidgetIds[i])] = null
        for (i in oldWidgetIds.indices) {
            if (i < newWidgetIds.size) changes[instance(newWidgetIds[i])] = binding(oldWidgetIds[i])
        }
        values.apply(changes)
    }

    /**
     * What a placed widget shows: its chosen identifier (empty when the app no
     * longer publishes it), else the most recent update, else the single
     * snapshot that 0.2.x and earlier stored.
     */
    fun snapshotFor(widgetId: Int): Snapshot {
        binding(widgetId)?.let { return snapshot(it) ?: EMPTY }
        identifiers().lastOrNull()?.let { latest -> snapshot(latest)?.let { return it } }
        return Snapshot(
            values.get("title").orEmpty(),
            values.get("subtitle").orEmpty(),
            values.get("value").orEmpty(),
            values.get("deepLink").orEmpty(),
        )
    }

    companion object {
        const val MAX_IDENTIFIERS = 32
        private const val IDENTIFIERS = "identifiers"
        private val FIELDS = listOf("title", "subtitle", "value", "deepLink", "updatedAtMillis")
        private val EMPTY = Snapshot("", "", "", "")

        private fun key(identifier: String, field: String) = "widget.$identifier.$field"
        private fun instance(widgetId: Int) = "instance.$widgetId"
    }
}
