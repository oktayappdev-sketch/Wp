import SwiftUI

@main
struct HaftaApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            WeekView(store: store)
                .preferredColorScheme(.dark)
        }
    }
}
