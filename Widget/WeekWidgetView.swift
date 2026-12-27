import SwiftUI

struct WeekWidgetView: View {
    let planner: Planner
    let today: ListSection
    /// Yazı boyutu, uygulamadaki ayarlardan gelir.
    let size: CGFloat
    /// Küçük boy yalnızca bugünü gösterir.
    let onlyToday: Bool

    private var minRow: CGFloat { size * 1.5 }
    private var maxRow: CGFloat { size * 2.75 }

    var body: some View {
        GeometryReader { space in
            if onlyToday { day(height: space.size.height) } else { week(height: space.size.height) }
        }
    }

    private func week(height: CGFloat) -> some View {
        let blocks = planner.blocks(rows: Int(height / minRow), today: today)
        let count = blocks.reduce(0) { $0 + 1 + $1.items.count }
        let row = min(maxRow, height / CGFloat(count))
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(blocks, id: \.section) { block in
                if block.section != blocks.first?.section { Spacer(minLength: 0) }
                heading(block.section, hidden: block.hidden, row: row)
                ForEach(block.items) { line($0, row: row) }
            }
        }
    }

    private func day(height: CGFloat) -> some View {
        let row = size * 2.2
        let all = planner.items(in: today)
        let sorted = all.filter { !$0.done } + all.filter { $0.done }
        // Yer yetmezse önce bitmemişler seçilir, sıra uygulamadakiyle aynı kalır.
        let shown = Set(sorted.prefix(max(0, Int(height / row) - 1)).map(\.id))
        let visible = all.filter { shown.contains($0.id) }
        return VStack(alignment: .leading, spacing: 0) {
            heading(today, hidden: all.count - visible.count, row: row)
            ForEach(visible) { line($0, row: row) }
        }
    }

    private func heading(_ section: ListSection, hidden: Int, row: CGFloat) -> some View {
        HStack(spacing: 6) {
            Text(section.title)
                .font(.system(size: size, weight: .bold))
                .foregroundColor(Theme.title)
            if section == today {
                Text("bugün").font(.system(size: size, weight: .light)).foregroundColor(Theme.faint)
            }
            if hidden > 0 {
                Text("+\(hidden)").font(.system(size: size, weight: .light)).foregroundColor(Theme.faint)
            }
            Spacer(minLength: 0)
            // Küçük boyda bağlantı çalışmaz, o yüzden artı yalnızca büyük boylarda var.
            if !onlyToday {
                Link(destination: section.url) {
                    Image(systemName: "plus")
                        .font(.system(size: size + 1, weight: .light))
                        .foregroundColor(Theme.text)
                        .frame(width: 44, height: row, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("\(section.title), görev ekle")
            }
        }
        .lineLimit(1)
        .frame(height: row)
    }

    private func line(_ item: Item, row: CGFloat) -> some View {
        Toggle(isOn: item.done, intent: ToggleTask(item.id)) { Text(item.text) }
            .toggleStyle(TaskStyle(color: Theme.dot(item.color), size: size, row: row))
    }
}

/// Dokunulduğu anda tikli görünür, kaydın bitmesi beklenmez.
private struct TaskStyle: ToggleStyle {
    let color: Color
    let size: CGFloat
    let row: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 7) {
            Tick(done: configuration.isOn, color: color, size: size + 2)
            configuration.label
                .font(.system(size: size, weight: .light))
                .strikethrough(configuration.isOn)
                .foregroundColor(configuration.isOn ? Theme.faint : Theme.text)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .frame(height: row)
        .contentShape(Rectangle())
    }
}
