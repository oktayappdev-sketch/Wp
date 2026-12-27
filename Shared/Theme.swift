import SwiftUI

enum Theme {
    static let ground = Color(red: 0.03, green: 0.03, blue: 0.04)
    static let card = Color(red: 0.07, green: 0.07, blue: 0.085)
    static let todayCard = Color(red: 0.14, green: 0.14, blue: 0.16)
    static let title = Color.white
    static let text = Color.white.opacity(0.88)
    static let faint = Color.white.opacity(0.58)

    static let dots: [Color] = [
        Color(red: 1.00, green: 0.44, blue: 0.26),
        Color(red: 0.61, green: 0.80, blue: 0.24),
        Color(red: 0.70, green: 0.53, blue: 1.00),
        Color(red: 0.35, green: 0.66, blue: 1.00),
        Color(red: 1.00, green: 0.82, blue: 0.29),
        Color(red: 1.00, green: 0.44, blue: 0.62)
    ]

    static func dot(_ color: Int) -> Color { dots[color % dots.count] }
}

/// Görevin başındaki yuvarlak kutu.
struct Tick: View {
    let done: Bool
    let color: Color
    let size: CGFloat

    var body: some View {
        Image(systemName: done ? "checkmark.circle.fill" : "circle")
            .font(.system(size: size, weight: .light))
            .foregroundColor(color)
    }
}
