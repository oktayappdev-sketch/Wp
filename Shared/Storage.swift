import Foundation

/// Uygulama yazar, widget okur. İkisi de App Group klasöründeki aynı dosyayı kullanır.
enum Storage {
    static let group = "group.com.oktayappdevv.hafta"

    private static var folder: URL {
        let files = FileManager.default
        return files.containerURL(forSecurityApplicationGroupIdentifier: group)
            ?? files.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private static var file: URL { folder.appendingPathComponent("hafta.json") }
    private static var settingsFile: URL { folder.appendingPathComponent("ayarlar.json") }

    static func loadSettings() -> Settings {
        guard let data = try? Data(contentsOf: settingsFile) else { return Settings() }
        return (try? JSONDecoder().decode(Settings.self, from: data)) ?? Settings()
    }

    static func save(_ settings: Settings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        try? data.write(to: settingsFile, options: .atomic)
    }

    /// Dosya var ama okunamıyorsa `nil` döner (örneğin telefon açıldıktan sonra
    /// kilit hiç açılmadıysa). Böylece boş liste gerçek listenin üstüne yazılmaz.
    static func load() -> Planner? {
        guard FileManager.default.fileExists(atPath: file.path) else { return Planner() }
        guard let data = try? Data(contentsOf: file) else { return nil }
        if let planner = try? JSONDecoder().decode(Planner.self, from: data) { return planner }
        // Bozuk dosya silinmez, kenara kopyalanır; uygulama boş listeyle çalışmaya devam eder.
        try? data.write(to: file.appendingPathExtension("bozuk"))
        return Planner()
    }

    static func save(_ planner: Planner) {
        guard let data = try? JSONEncoder().encode(planner) else { return }
        try? data.write(to: file, options: .atomic)
    }
}
