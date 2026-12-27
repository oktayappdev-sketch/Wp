import XCTest

@MainActor
final class Dokunma: XCTestCase {
    private let app = XCUIApplication()

    private func shot(_ name: String) {
        let folder = ProcessInfo.processInfo.environment["GORUNTU"] ?? NSTemporaryDirectory()
        try? XCUIScreen.main.screenshot().pngRepresentation
            .write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
    }

    private func task(_ text: String) -> XCUIElement { app.buttons[text].firstMatch }

    private func order() -> [String] {
        ["Bir", "Iki", "Uc"].filter { task($0).exists }.sorted { task($0).frame.minY < task($1).frame.minY }
    }

    func testEkleSiralaSil() {
        continueAfterFailure = false
        app.launch()
        app.buttons["Pazartesi, görev ekle"].tap()
        // Bulut Mac'i yavaş olabiliyor, süreler o yüzden uzun.
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30))
        sleep(4)
        for text in ["Bir", "Iki", "Uc"] {
            app.typeText(text + "\n")
            let added = task(text).waitForExistence(timeout: 30)
            if !added { shot("dokunma-hata") }
            XCTAssertTrue(added, "\(text) eklendi")
            sleep(1)
        }
        app.typeText("\n")
        sleep(1)
        XCTAssertEqual(order(), ["Bir", "Iki", "Uc"])
        shot("dokunma-1-eklendi")

        // Başlığa dokunmak görev alanı açmaz.
        app.staticTexts["SALI"].tap()
        sleep(1)
        XCTAssertFalse(app.textFields.firstMatch.exists)

        // Üçüncü görevi basılı tutup en üste sürükle. Olmazsa silme yine de denensin.
        continueAfterFailure = true
        for hold in [1.0, 2.5] where order().first != "Uc" {
            let start = task("Uc").coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            let end = task("Bir").coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.1))
            start.press(forDuration: hold, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 1)
            sleep(2)
            NSLog("SURUKLEME %.1f sn: %@", hold, order().joined(separator: ","))
        }
        shot("dokunma-2-siralandi")
        XCTAssertEqual(order(), ["Uc", "Bir", "Iki"])
        XCTAssertFalse(app.textFields.firstMatch.exists, "sürüklemek düzenlemeyi açmaz")

        // Aşağı da taşınır: Bir, Iki'nin altına.
        task("Bir").coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
            .press(forDuration: 1, thenDragTo: task("Iki").coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.95)),
                   withVelocity: .slow, thenHoldForDuration: 1)
        sleep(1)
        XCTAssertEqual(order(), ["Uc", "Iki", "Bir"])

        // Sola kaydır, Sil'e bas.
        task("Bir").swipeLeft(velocity: .slow)
        shot("dokunma-3-kaydirildi")
        if app.buttons["Sil"].waitForExistence(timeout: 2) { app.buttons["Sil"].tap() }
        sleep(1)
        XCTAssertEqual(order(), ["Uc", "Iki"])
    }

    /// Kapatıp açınca liste korunur; ana ekranda simgenin adı sığar.
    func testYenidenAcSimge() {
        app.launch()
        if !task("Kalici").exists {
            app.buttons["Salı, görev ekle"].tap()
            XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 30))
            sleep(4)
            app.typeText("Kalici\n")
            XCTAssertTrue(task("Kalici").waitForExistence(timeout: 30))
        }
        app.terminate()
        app.launch()
        XCTAssertTrue(task("Kalici").waitForExistence(timeout: 30))
        shot("dokunma-4-yeniden")

        // Ana ekranda simgenin altındaki ad sığıyor mu, resimden bakılır.
        XCUIDevice.shared.press(.home)
        sleep(2)
        let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = home.icons["Week Planner OB"].firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 5))
        for _ in 0..<3 where !icon.isHittable { home.swipeLeft(); sleep(1) }
        shot("dokunma-5-simge")
    }
}
