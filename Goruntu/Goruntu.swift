import SwiftUI
import XCTest

/// Ekranların resmini $GORUNTU klasörüne kaydeder.
@MainActor
final class Goruntu: XCTestCase {
    private let folder = URL(fileURLWithPath: ProcessInfo.processInfo.environment["GORUNTU"] ?? NSTemporaryDirectory())

    private func planner(perSection: Int? = nil) -> Planner {
        var planner = Planner()
        if let perSection {
            for section in ListSection.allCases {
                for i in 1...perSection { planner.add("Uzunca yazılmış bir görev metni \(i)", to: section) }
            }
            return planner
        }
        planner.add("Kitap oku", to: .pazartesi)
        planner.add("Faturayı öde", to: .pazartesi)
        planner.add("Spor", to: .persembe)
        for item in planner.items { planner.toggle(item.id) }
        planner.add("Market alışverişi", to: .cumartesi)
        planner.add("Çiçekleri sula", to: .cumartesi)
        planner.add("Toplantı", to: .onemli)
        return planner
    }

    private func save(_ image: UIImage?, _ name: String) throws {
        let data = try XCTUnwrap(image?.pngData())
        try data.write(to: folder.appendingPathComponent(name + ".png"))
    }

    private func widget(_ name: String, _ planner: Planner, text: CGFloat, width: CGFloat, height: CGFloat, small: Bool = false) throws {
        let view = WeekWidgetView(planner: planner, today: .cumartesi, size: text, onlyToday: small)
            .padding(16).frame(width: width, height: height).background(Theme.ground).ignoresSafeArea()
        try screen(name, view, size: CGSize(width: width, height: height))
    }

    private func screen(_ name: String, _ view: some View, size: CGSize = CGSize(width: 393, height: 852), wait: Double = 0.6) throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = UIHostingController(rootView: view.preferredColorScheme(.dark))
        window.makeKeyAndVisible()
        RunLoop.main.run(until: Date().addingTimeInterval(wait))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        window.isHidden = true
        try save(image, name)
    }

    func testWidget() throws {
        try widget("widget-tam", planner(), text: 8, width: 338, height: 550)
        try widget("widget-tam-dolu", planner(perSection: 5), text: 8, width: 338, height: 550)
        try widget("widget-tam-14", planner(perSection: 3), text: 14, width: 338, height: 550)
        try widget("widget-buyuk", planner(), text: 8, width: 338, height: 354)
        try widget("widget-kucuk", planner(), text: 8, width: 158, height: 158, small: true)
    }

    func testUygulama() throws {
        let store = Store()
        store.planner = planner()
        store.settings = Settings()
        try screen("uygulama", WeekView(store: store))
        try screen("ayarlar", SettingsView(store: store), size: CGSize(width: 393, height: 320))
        store.settings.appText = 16
        try screen("uygulama-16", WeekView(store: store))
        store.settings = Settings()
    }

    func testTiklemeKaydi() async throws {
        let store = Store()
        store.planner = planner()
        let id = store.planner.items(in: .onemli)[0].id
        _ = try await ToggleTask(id).perform()
        XCTAssertFalse(store.planner.items(in: .onemli)[0].done, "uygulama henüz yeniden okumadı")
        store.reload()
        XCTAssertTrue(store.planner.items(in: .onemli)[0].done, "widget'taki tik uygulamaya geçer")
        store.planner = Planner()
    }
}
