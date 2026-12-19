import AppIntents
import Foundation

public struct MonitoredAppEntity: AppEntity, Identifiable, Hashable, Sendable {
    public static let typeDisplayRepresentation: TypeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("受控 App")
    )

    public static let defaultQuery = MonitoredAppEntityQuery()

    public let id: UUID
    public let name: String
    public let isEnabled: Bool

    public init(id: UUID, name: String, isEnabled: Bool) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
    }

    public init(app: MonitoredApp) {
        self.id = app.id
        self.name = app.name
        self.isEnabled = app.isEnabled
    }

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: LocalizedStringResource(stringLiteral: name),
            subtitle: LocalizedStringResource(stringLiteral: isEnabled ? "監控中" : "已暫停")
        )
    }
}

public struct MonitoredAppEntityQuery: EntityStringQuery {
    public init() {}

    @MainActor
    public func entities(for identifiers: [UUID]) async throws -> [MonitoredAppEntity] {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        return store.state.monitoredApps
            .filter { identifiers.contains($0.id) }
            .map { MonitoredAppEntity(app: $0) }
    }

    @MainActor
    public func entities(matching string: String) async throws -> [MonitoredAppEntity] {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        let query = string.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = query.isEmpty
            ? store.state.monitoredApps
            : store.state.monitoredApps.filter { $0.name.lowercased().contains(query) }
        return filtered.map { MonitoredAppEntity(app: $0) }
    }

    @MainActor
    public func suggestedEntities() async throws -> [MonitoredAppEntity] {
        let store = PhonebiaStore.shared
        store.reloadFromDisk()
        return store.state.monitoredApps.map { MonitoredAppEntity(app: $0) }
    }
}
