import AppIntents
import WidgetKit

/// Widget'taki yuvarlak kutuya dokununca uygulama açılmadan çalışır.
struct ToggleTask: AppIntent {
    static let title: LocalizedStringResource = "Görevi tikle"
    static let isDiscoverable = false

    @Parameter(title: "Görev") var task: String

    init() {}
    init(_ id: UUID) { task = id.uuidString }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: task), var planner = Storage.load() {
            planner.toggle(id)
            Storage.save(planner)
            WidgetCenter.shared.reloadAllTimelines()
        }
        return .result()
    }
}
