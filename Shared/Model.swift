import Foundation

/// Listedeki başlıklar, ekranda göründükleri sırayla.
enum ListSection: String, CaseIterable, Codable, Identifiable {
    case pazartesi, sali, carsamba, persembe, cuma, cumartesi, pazar, onemli, random

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pazartesi: return "PAZARTESİ"
        case .sali: return "SALI"
        case .carsamba: return "ÇARŞAMBA"
        case .persembe: return "PERŞEMBE"
        case .cuma: return "CUMA"
        case .cumartesi: return "CUMARTESİ"
        case .pazar: return "PAZAR"
        case .onemli: return "ÖNEMLİ"
        case .random: return "RANDOM GÖREV"
        }
    }

    static let days: [ListSection] = [.pazartesi, .sali, .carsamba, .persembe, .cuma, .cumartesi, .pazar]

    static func today(_ date: Date = Date(), calendar: Calendar = .current) -> ListSection {
        // Calendar'da 1 = pazar, 2 = pazartesi…
        days[(calendar.component(.weekday, from: date) + 5) % 7]
    }

    /// Widget'taki artıya dokununca uygulamayı o başlıkta yazmaya hazır açan adres.
    var url: URL { URL(string: "hafta://ekle/\(rawValue)")! }

    init?(url: URL) {
        guard url.scheme == "hafta" else { return nil }
        self.init(rawValue: url.lastPathComponent)
    }
}

/// Pazartesiden pazara haftanın tarihi: "21–27 Aralık" ya da "28 Aralık – 3 Ocak".
func weekTitle(_ date: Date = Date(), timeZone: TimeZone = .current) -> String {
    var calendar = Calendar(identifier: .iso8601)
    calendar.timeZone = timeZone
    guard let week = calendar.dateInterval(of: .weekOfYear, for: date),
          let sunday = calendar.date(byAdding: .day, value: 6, to: week.start) else { return "" }
    let format = DateFormatter()
    format.locale = Locale(identifier: "tr_TR")
    format.timeZone = timeZone
    format.dateFormat = "d MMMM"
    let last = format.string(from: sunday)
    if calendar.isDate(week.start, equalTo: sunday, toGranularity: .month) {
        return "\(calendar.component(.day, from: week.start))–\(last)"
    }
    return "\(format.string(from: week.start)) – \(last)"
}

struct Settings: Codable, Equatable {
    static let appRange = 8.0...16.0
    static let widgetRange = 7.0...14.0

    var appText = 9.0
    var widgetText = 8.0
}

struct Item: Codable, Identifiable, Equatable {
    var id = UUID()
    var text: String
    var section: ListSection
    var done = false
    var color: Int
}

struct Planner: Codable, Equatable {
    static let colorCount = 6

    var items: [Item] = []
    var nextColor = 0

    func items(in section: ListSection) -> [Item] {
        items.filter { $0.section == section }
    }

    mutating func add(_ text: String, to section: ListSection) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        items.append(Item(text: text, section: section, color: nextColor))
        nextColor = (nextColor + 1) % Self.colorCount
    }

    /// Metin boş bırakılırsa görev silinir.
    mutating func rename(_ id: UUID, to text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        if text.isEmpty { items.remove(at: i) } else { items[i].text = text }
    }

    mutating func toggle(_ id: UUID) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        items[i].done.toggle()
    }

    mutating func move(_ id: UUID, to section: ListSection) {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        var item = items.remove(at: i)
        item.section = section
        items.append(item)
    }

    /// Aynı başlık içindeki sırayı değiştirir. `target`, sürüklenen çıkarılmadan önceki sıradır.
    mutating func reorder(in section: ListSection, from source: IndexSet, to target: Int) {
        let places = items.indices.filter { items[$0].section == section }
        let own = places.map { items[$0] }
        guard let last = source.last, last < own.count else { return }
        let moved = source.map { own[$0] }
        var rest = own.indices.filter { !source.contains($0) }.map { own[$0] }
        let before = source.filter { $0 < target }.count
        rest.insert(contentsOf: moved, at: min(max(0, target - before), rest.count))
        for (place, item) in zip(places, rest) { items[place] = item }
    }

    mutating func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
    }

    mutating func clearDone(in section: ListSection) {
        items.removeAll { $0.section == section && $0.done }
    }

    struct Block: Equatable {
        var section: ListSection
        var items: [Item]
        var hidden: Int
    }

    /// Widget'a sığacak görevleri seçer. Başlıkların hepsi kalır; yer yetmezse
    /// görevler bugünden başlayarak sırayla dağıtılır, bitmemişler önce gelir.
    func blocks(rows: Int, today: ListSection) -> [Block] {
        let all = ListSection.allCases
        let start = all.firstIndex(of: today) ?? 0
        let order = Array(all[start...] + all[..<start])
        var queues = Dictionary(uniqueKeysWithValues: all.map { section in
            let own = items(in: section)
            return (section, own.filter { !$0.done } + own.filter { $0.done })
        })
        var shown: Set<UUID> = []
        var room = max(0, rows - all.count)
        while room > 0, queues.values.contains(where: { !$0.isEmpty }) {
            for section in order where room > 0 {
                guard let first = queues[section]?.first else { continue }
                queues[section]?.removeFirst()
                shown.insert(first.id)
                room -= 1
            }
        }
        return all.map { section in
            let own = items(in: section)
            let visible = own.filter { shown.contains($0.id) }
            return Block(section: section, items: visible, hidden: own.count - visible.count)
        }
    }
}
