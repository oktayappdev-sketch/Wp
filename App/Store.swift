import Foundation
import WidgetKit

final class Store: ObservableObject {
    @Published var planner: Planner {
        didSet {
            guard loaded, planner != oldValue else { return }
            Storage.save(planner)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    @Published var settings: Settings {
        didSet {
            guard settings != oldValue else { return }
            Storage.save(settings)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Liste okunamadıysa kayıt yapılmaz, yoksa eski görevler silinir.
    private var loaded: Bool

    init() {
        let saved = Storage.load()
        loaded = saved != nil
        planner = saved ?? Planner()
        settings = Storage.loadSettings()
    }

    /// Widget'ta tiklenenleri almak için uygulama her öne gelişinde listeyi yeniden okur.
    func reload() {
        guard let saved = Storage.load() else { return }
        loaded = false
        planner = saved
        loaded = true
    }
}
