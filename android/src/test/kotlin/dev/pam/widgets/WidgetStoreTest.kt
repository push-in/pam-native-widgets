package dev.pam.widgets

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WidgetStoreTest {
    private class MemoryValues(val map: MutableMap<String, String> = linkedMapOf()) : WidgetStore.Values {
        override fun get(key: String): String? = map[key]

        override fun apply(changes: Map<String, String?>) {
            for ((key, value) in changes) if (value == null) map.remove(key) else map[key] = value
        }
    }

    private val balance = WidgetStore.Snapshot("Available balance", "Updated just now", "$1,284.00", "myapp://account")
    private val orders = WidgetStore.Snapshot("Open orders", "Today", "7", "myapp://orders")

    @Test
    fun eachWidgetShowsTheIdentifierItWasConfiguredWith() {
        val store = WidgetStore(MemoryValues())
        store.publish("account-summary", balance, 1)
        store.publish("orders", orders, 2)
        store.bind(10, "account-summary")
        store.bind(11, "orders")

        assertEquals(balance, store.snapshotFor(10))
        assertEquals(orders, store.snapshotFor(11))

        // A later update of one identifier does not reach the other widget.
        val newer = balance.copy(value = "$1,300.00")
        store.publish("account-summary", newer, 3)
        assertEquals(newer, store.snapshotFor(10))
        assertEquals(orders, store.snapshotFor(11))
    }

    @Test
    fun aWidgetWithoutAChoiceShowsTheMostRecentUpdate() {
        val store = WidgetStore(MemoryValues())
        store.publish("account-summary", balance, 1)
        store.publish("orders", orders, 2)
        assertEquals(orders, store.snapshotFor(12))

        store.publish("account-summary", balance, 3)
        assertEquals(balance, store.snapshotFor(12))
        assertEquals(listOf("orders", "account-summary"), store.identifiers())

        store.bind(12, "orders")
        store.bind(12, null)
        assertNull(store.binding(12))
        assertEquals(balance, store.snapshotFor(12))
    }

    @Test
    fun theSnapshotOfAnEarlierVersionStillShowsUntilTheFirstUpdate() {
        // 0.2.x stored one snapshot under plain keys.
        val values = MemoryValues(linkedMapOf("title" to "Old", "subtitle" to "s", "value" to "1", "deepLink" to ""))
        val store = WidgetStore(values)
        assertEquals(WidgetStore.Snapshot("Old", "s", "1", ""), store.snapshotFor(1))

        store.publish("orders", orders, 1)
        assertEquals(orders, store.snapshotFor(1))
    }

    @Test
    fun removedAndRestoredWidgetsKeepOrDropTheirChoice() {
        val values = MemoryValues()
        val store = WidgetStore(values)
        store.publish("account-summary", balance, 1)
        store.publish("orders", orders, 2)
        store.bind(1, "account-summary")
        store.bind(2, "orders")

        store.move(intArrayOf(1, 2), intArrayOf(2, 3))
        assertEquals("account-summary", store.binding(2))
        assertEquals("orders", store.binding(3))
        assertNull(store.binding(1))

        store.unbind(intArrayOf(2, 3))
        assertEquals(emptyList<String>(), values.map.keys.filter { it.startsWith("instance.") })
    }

    @Test
    fun onlyTheMostRecentIdentifiersAreKept() {
        val values = MemoryValues()
        val store = WidgetStore(values)
        for (i in 0..WidgetStore.MAX_IDENTIFIERS) store.publish("w$i", orders, i.toLong())
        store.bind(5, "w0")

        assertEquals(WidgetStore.MAX_IDENTIFIERS, store.identifiers().size)
        assertEquals("w1", store.identifiers().first())
        assertEquals(emptyList<String>(), values.map.keys.filter { it.startsWith("widget.w0.") })
        // A widget configured with an identifier that is gone shows nothing rather than another widget's data.
        assertEquals(WidgetStore.Snapshot("", "", "", ""), store.snapshotFor(5))
    }
}
