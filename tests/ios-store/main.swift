// Contracts of ios/Shared/PamWidgetStore.swift (Foundation only, so they run on Linux):
// swiftc ios/Shared/PamWidgetStore.swift tests/ios-store/main.swift -o store && ./store
import Foundation

final class Results: @unchecked Sendable {
    var failures = 0
    var count = 0
}
let results = Results()
func check(_ name: String, _ passed: Bool) {
    results.count += 1
    if !passed { results.failures += 1 }
    print((passed ? "PASS " : "FAIL ") + name)
}

func freshDefaults() -> UserDefaults {
    let suite = "pam.widgets.test.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

typealias Snapshot = PamWidgetStore.Snapshot
let balance = Snapshot(title: "Available balance", subtitle: "Updated just now", value: "$1,284.00", deepLink: "myapp://account")
let orders = Snapshot(title: "Open orders", subtitle: "Today", value: "7", deepLink: "myapp://orders")

check("only the final .widgets is removed from the extension bundle ID",
      PamWidgetStore.applicationIdentifier(extensionBundleIdentifier: "com.acme.widgets.app.widgets") == "com.acme.widgets.app")
check("an extension bundle ID without the suffix stays as it is",
      PamWidgetStore.applicationIdentifier(extensionBundleIdentifier: "com.acme.app") == "com.acme.app")
check("the app group matches the entitlements",
      PamWidgetStore.appGroup(applicationIdentifier: "com.acme.widgets.app") == "group.com.acme.widgets.app.pam-native")
check("identifiers follow the PHP rule",
      PamWidgetStore.isValid(identifier: "account-summary") && PamWidgetStore.isValid(identifier: "a.b_c-1")
          && !PamWidgetStore.isValid(identifier: "") && !PamWidgetStore.isValid(identifier: "-x")
          && !PamWidgetStore.isValid(identifier: "a\n") && !PamWidgetStore.isValid(identifier: String(repeating: "a", count: 65)))

do {
    let store = PamWidgetStore(defaults: freshDefaults())
    store.publish("account-summary", balance, updatedAtMillis: 1)
    store.publish("orders", orders, updatedAtMillis: 2)
    check("each identifier keeps its own snapshot",
          store.snapshot(chosen: "account-summary") == balance && store.snapshot(chosen: "orders") == orders)
    check("a widget without a choice shows the most recent update", store.snapshot(chosen: nil) == orders)
    let newer = Snapshot(title: balance.title, subtitle: balance.subtitle, value: "$1,300.00", deepLink: balance.deepLink)
    store.publish("account-summary", newer, updatedAtMillis: 3)
    check("an update of one identifier does not reach the other",
          store.snapshot(chosen: "orders") == orders && store.snapshot(chosen: "account-summary") == newer)
    check("identifiers are kept most recent last", store.identifiers() == ["orders", "account-summary"])
}

do {
    let defaults = freshDefaults()
    for (key, value) in ["title": "Old", "subtitle": "s", "value": "1", "deepLink": ""] {
        defaults.set(value, forKey: "pam.widget.\(key)")
    }
    let store = PamWidgetStore(defaults: defaults)
    check("the 0.2.x snapshot shows until the first update",
          store.snapshot(chosen: nil) == Snapshot(title: "Old", subtitle: "s", value: "1", deepLink: ""))
    store.publish("orders", orders, updatedAtMillis: 1)
    check("after the first update the new snapshot shows", store.snapshot(chosen: nil) == orders)
}

do {
    let defaults = freshDefaults()
    let store = PamWidgetStore(defaults: defaults)
    for i in 0...PamWidgetStore.maxIdentifiers { store.publish("w\(i)", orders, updatedAtMillis: Int64(i)) }
    check("only the most recent identifiers are kept",
          store.identifiers().count == PamWidgetStore.maxIdentifiers && store.identifiers().first == "w1")
    check("an evicted identifier's data is removed", defaults.string(forKey: "pam.widget.w0.title") == nil)
    check("a widget configured with an identifier that is gone shows nothing",
          store.snapshot(chosen: "w0") == PamWidgetStore.empty)
}

print("\(results.count) tests, \(results.failures) failures")
exit(results.failures == 0 ? 0 : 1)
