import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Text("Ayarlar").font(.system(size: 15, weight: .bold))
                Spacer()
                Button("Bitti") { dismiss() }
                    .font(.system(size: 13, weight: .medium))
                    .frame(minHeight: 44)
            }
            slider("Uygulama yazı boyutu", value: $store.settings.appText, range: Settings.appRange)
            slider("Widget yazı boyutu", value: $store.settings.widgetText, range: Settings.widgetRange)
            Text("Widget'ta yazılar bu boyda görünür")
                .font(.system(size: store.settings.widgetText, weight: .light))
                .foregroundColor(Theme.text)
            Spacer(minLength: 0)
        }
        .foregroundColor(Theme.title)
        .tint(.white)
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .presentationDetents([.height(320)])
        .presentationBackground(Theme.todayCard)
        .preferredColorScheme(.dark)
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue))").foregroundColor(Theme.faint)
            }
            .font(.system(size: 13))
            Slider(value: value, in: range, step: 1)
                .accessibilityLabel(title)
        }
    }
}
