import Foundation

/// Widget state in the app group, written by WidgetsModule in the app and read
/// by the widget extension. Each identifier passed to `Widgets::update()` keeps
/// its own snapshot; the identifiers the app published are kept in update order
/// (most recent last, at most `maxIdentifiers`).
struct PamWidgetStore {
    struct Snapshot: Equatable {
        var title: String
        var subtitle: String
        var value: String
        var deepLink: String
    }

    static let maxIdentifiers = 32
    static let empty = Snapshot(title: "", subtitle: "", value: "", deepLink: "")
    private static let fields = ["title", "subtitle", "value", "deepLink", "updatedAtMillis"]
    private static let identifiersKey = "pam.widget.identifiers"

    let defaults: UserDefaults

    /// The app group shared by the app and its widget extension.
    static func appGroup(applicationIdentifier: String) -> String {
        "group.\(applicationIdentifier).pam-native"
    }

    /// The application ID behind the widget extension's bundle ID, which is the
    /// application ID plus `.widgets`. Only that suffix goes: an application ID
    /// such as `com.acme.widgets.app` keeps its own `.widgets`.
    static func applicationIdentifier(extensionBundleIdentifier identifier: String) -> String {
        let suffix = ".widgets"
        return identifier.hasSuffix(suffix) ? String(identifier.dropLast(suffix.count)) : identifier
    }

    /// The same rule as Widgets::update() in PHP. `\\z`, not `$`: ICU's `$` also
    /// matches before a final line break (PHP's pattern uses `/D` for the same reason).
    static func isValid(identifier: String) -> Bool {
        identifier.range(of: "\\A[A-Za-z0-9][A-Za-z0-9_.-]{0,63}\\z", options: .regularExpression) != nil
    }

    func publish(_ identifier: String, _ snapshot: Snapshot, updatedAtMillis: Int64) {
        let published = identifiers().filter { $0 != identifier } + [identifier]
        let kept = Array(published.suffix(Self.maxIdentifiers))
        for evicted in published.dropLast(kept.count) {
            for field in Self.fields { defaults.removeObject(forKey: Self.key(evicted, field)) }
        }
        defaults.set(snapshot.title, forKey: Self.key(identifier, "title"))
        defaults.set(snapshot.subtitle, forKey: Self.key(identifier, "subtitle"))
        defaults.set(snapshot.value, forKey: Self.key(identifier, "value"))
        defaults.set(snapshot.deepLink, forKey: Self.key(identifier, "deepLink"))
        defaults.set(updatedAtMillis, forKey: Self.key(identifier, "updatedAtMillis"))
        defaults.set(kept, forKey: Self.identifiersKey)
    }

    /// Published identifiers, most recent last.
    func identifiers() -> [String] {
        defaults.stringArray(forKey: Self.identifiersKey) ?? []
    }

    func snapshot(_ identifier: String) -> Snapshot? {
        guard let title = defaults.string(forKey: Self.key(identifier, "title")) else { return nil }
        return Snapshot(
            title: title,
            subtitle: defaults.string(forKey: Self.key(identifier, "subtitle")) ?? "",
            value: defaults.string(forKey: Self.key(identifier, "value")) ?? "",
            deepLink: defaults.string(forKey: Self.key(identifier, "deepLink")) ?? ""
        )
    }

    /// What a widget shows: the identifier chosen in its configuration (empty when
    /// the app no longer publishes it), else the most recent update, else the single
    /// snapshot that 0.2.x and earlier stored.
    func snapshot(chosen: String?) -> Snapshot {
        if let chosen { return snapshot(chosen) ?? Self.empty }
        if let latest = identifiers().last, let snapshot = snapshot(latest) { return snapshot }
        return Snapshot(
            title: defaults.string(forKey: "pam.widget.title") ?? "",
            subtitle: defaults.string(forKey: "pam.widget.subtitle") ?? "",
            value: defaults.string(forKey: "pam.widget.value") ?? "",
            deepLink: defaults.string(forKey: "pam.widget.deepLink") ?? ""
        )
    }

    private static func key(_ identifier: String, _ field: String) -> String {
        "pam.widget.\(identifier).\(field)"
    }
}
