import AppIntents
import SwiftUI
import WidgetKit

struct PamEntry: TimelineEntry {
    let date: Date
    let snapshot: PamWidgetStore.Snapshot
}

/// The app group store, from the extension's bundle ID (the application ID plus `.widgets`).
private func widgetStore() -> PamWidgetStore? {
    let application = PamWidgetStore.applicationIdentifier(extensionBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
    return UserDefaults(suiteName: PamWidgetStore.appGroup(applicationIdentifier: application)).map(PamWidgetStore.init)
}

private func entry(chosen: String?) -> PamEntry {
    PamEntry(date: .now, snapshot: widgetStore()?.snapshot(chosen: chosen) ?? PamWidgetStore.empty)
}

private let placeholderEntry = PamEntry(
    date: .now,
    snapshot: PamWidgetStore.Snapshot(title: "PAM Native", subtitle: "Widget", value: "—", deepLink: "")
)

struct PamWidgetView: View {
    let entry: PamEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.snapshot.title).font(.headline)
            Text(entry.snapshot.subtitle).font(.caption).foregroundColor(.secondary)
            Text(entry.snapshot.value).font(.title2).bold()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemBackground))
        .widgetURL(URL(string: entry.snapshot.deepLink))
    }
}

private let widgetKind = "PamNativeWidget"

// iOS 16: one widget that shows the most recent update.
struct PamProvider: TimelineProvider {
    func placeholder(in context: Context) -> PamEntry { placeholderEntry }

    func getSnapshot(in context: Context, completion: @escaping (PamEntry) -> Void) {
        completion(entry(chosen: nil))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PamEntry>) -> Void) {
        completion(Timeline(entries: [entry(chosen: nil)], policy: .never))
    }
}

struct PamNativeWidget: Widget {
    let kind = widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PamProvider()) { PamWidgetView(entry: $0) }
            .configurationDisplayName("PAM Native")
            .description("Live information from your app.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// iOS 17 and later: the same kind, and the user picks which identifier it shows
// (none = the most recent update, as on iOS 16).
@available(iOS 17.0, *)
struct PamWidgetEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Widget"
    static let defaultQuery = PamWidgetQuery()

    let id: String
    let title: String

    var displayRepresentation: DisplayRepresentation {
        title.isEmpty ? DisplayRepresentation(title: "\(id)") : DisplayRepresentation(title: "\(title)", subtitle: "\(id)")
    }
}

@available(iOS 17.0, *)
struct PamWidgetQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [PamWidgetEntity] {
        let store = widgetStore()
        return identifiers.map { PamWidgetEntity(id: $0, title: store?.snapshot($0)?.title ?? "") }
    }

    func suggestedEntities() async throws -> [PamWidgetEntity] {
        guard let store = widgetStore() else { return [] }
        return store.identifiers().reversed().map { PamWidgetEntity(id: $0, title: store.snapshot($0)?.title ?? "") }
    }
}

@available(iOS 17.0, *)
struct PamWidgetIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Show in this widget"
    static let description = IntentDescription("Choose what the app shows here, or leave it empty for the latest update.")

    @Parameter(title: "Content")
    var widget: PamWidgetEntity?
}

@available(iOS 17.0, *)
struct PamIntentProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PamEntry { placeholderEntry }

    func snapshot(for configuration: PamWidgetIntent, in context: Context) async -> PamEntry {
        entry(chosen: configuration.widget?.id)
    }

    func timeline(for configuration: PamWidgetIntent, in context: Context) async -> Timeline<PamEntry> {
        Timeline(entries: [entry(chosen: configuration.widget?.id)], policy: .never)
    }
}

@available(iOS 17.0, *)
struct PamNativeConfigurableWidget: Widget {
    let kind = widgetKind

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: PamWidgetIntent.self, provider: PamIntentProvider()) { PamWidgetView(entry: $0) }
            .configurationDisplayName("PAM Native")
            .description("Live information from your app.")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct PamWidgetsBundle: WidgetBundle {
    // WidgetBundleBuilder has no if/else: exactly one of the two is in the bundle.
    var body: some Widget {
        if #available(iOS 17.0, *) {
            PamNativeConfigurableWidget()
        }
        if #unavailable(iOS 17.0) {
            PamNativeWidget()
        }
    }
}
