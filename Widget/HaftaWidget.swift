import SwiftUI
import WidgetKit

struct WeekEntry: TimelineEntry {
    let date: Date
    let planner: Planner
    var size = Storage.loadSettings().widgetText
}

struct WeekProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeekEntry {
        WeekEntry(date: Date(), planner: Planner())
    }

    func getSnapshot(in context: Context, completion: @escaping (WeekEntry) -> Void) {
        completion(WeekEntry(date: Date(), planner: Storage.load() ?? Planner()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeekEntry>) -> Void) {
        // Gece yarısı "bugün" işareti ilerlesin diye ikinci bir kayıt eklenir.
        let now = Date()
        let calendar = Calendar.current
        // Liste şu an okunamıyorsa (kilit henüz açılmadı) gece yarısını beklemeden yeniden dene.
        guard let planner = Storage.load() else {
            completion(Timeline(entries: [WeekEntry(date: now, planner: Planner())],
                                policy: .after(now.addingTimeInterval(300))))
            return
        }
        let midnight = calendar.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0),
                                         matchingPolicy: .nextTime) ?? now.addingTimeInterval(86_400)
        completion(Timeline(entries: [WeekEntry(date: now, planner: planner),
                                      WeekEntry(date: midnight, planner: planner)],
                            policy: .atEnd))
    }
}

struct WeekWidget: View {
    let entry: WeekEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        WeekWidgetView(planner: entry.planner, today: ListSection.today(entry.date),
                       size: entry.size, onlyToday: family == .systemSmall)
            .containerBackground(Theme.ground, for: .widget)
    }
}

@main
struct HaftaWidget: Widget {
    static var families: [WidgetFamily] {
        // Sayfanın tamamını kaplayan boy iOS 27 ile geldi, derlemek için Xcode 27 gerekir.
        if #available(iOS 27.0, *) { return [.systemExtraLargePortrait, .systemLarge, .systemSmall] }
        return [.systemLarge, .systemSmall]
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HaftaWidget", provider: WeekProvider()) { entry in
            WeekWidget(entry: entry)
        }
        .configurationDisplayName("Week Planner OB")
        .description("En büyük boy sayfanın tamamını kaplar. Küçük boy bugünü gösterir.")
        .supportedFamilies(Self.families)
    }
}
