import Foundation
import PamNative
import WidgetKit

public final class WidgetsModule: NativeModule, @unchecked Sendable {
    public init() {}

    public func invoke(method: String, payload: Data, completion: @escaping ModuleCompletion) {
        guard method == "update" else {
            completion(.failure, Data("Unknown method: \(method)".utf8))
            return
        }
        do {
            let v = try WireMap.decode(payload)
            let identifier = try v.text("identifier")
            guard PamWidgetStore.isValid(identifier: identifier) else { throw WidgetError.message("Invalid widget identifier.") }
            let group = PamWidgetStore.appGroup(applicationIdentifier: Bundle.main.bundleIdentifier ?? "")
            guard let defaults = UserDefaults(suiteName: group) else { throw WidgetError.message("App group \(group) is not available.") }
            PamWidgetStore(defaults: defaults).publish(
                identifier,
                PamWidgetStore.Snapshot(
                    title: try v.text("title"),
                    subtitle: try v.text("subtitle"),
                    value: try v.text("value"),
                    deepLink: try v.text("deepLink")
                ),
                updatedAtMillis: v.integer("updatedAtMillis")
            )
            WidgetCenter.shared.reloadAllTimelines()
            completion(.success, try WireMap.encode([:]))
        } catch let WidgetError.message(message) {
            completion(.failure, Data(message.utf8))
        } catch {
            completion(.failure, Data(String(describing: error).utf8))
        }
    }
}

private enum WidgetError: Error {
    case message(String)
}

private extension Dictionary where Key == String, Value == WireValue {
    func text(_ k: String) throws -> String {
        guard case let .text(v)? = self[k] else { throw WidgetError.message("Missing \(k).") }
        return v
    }

    func integer(_ k: String) -> Int64 {
        guard case let .integer(v)? = self[k] else { return 0 }
        return Int64(v)
    }
}
