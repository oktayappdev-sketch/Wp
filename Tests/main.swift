import Foundation

func check(_ ok: Bool, _ name: String) {
    print(ok ? "✓" : "✗", name)
    if !ok { exit(1) }
}

var utc = Calendar(identifier: .gregorian)
utc.timeZone = TimeZone(identifier: "UTC")!
func day(_ d: Int) -> Date { utc.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 12))! }
check((21...27).map { ListSection.today(day($0), calendar: utc) } == ListSection.days, "günler doğru eşleşiyor")

var p = Planner()
p.add("  Oku ", to: .pazartesi)
p.add("   ", to: .sali)
check(p.items.map(\.text) == ["Oku"], "boş görev eklenmez, boşluklar kırpılır")
p.add("A", to: .persembe)
check(p.items[0].color != p.items[1].color, "renkler sırayla değişir")
p.toggle(p.items[0].id)
check(p.items[0].done, "tamamlandı işareti")
p.move(p.items[0].id, to: .cuma)
check(p.items(in: .cuma).map(\.text) == ["Oku"] && p.items(in: .pazartesi).isEmpty, "taşıma")
let copy = try! JSONDecoder().decode(Planner.self, from: JSONEncoder().encode(p))
check(copy == p, "kaydet ve geri yükle")
p.rename(p.items(in: .persembe)[0].id, to: "B")
check(p.items(in: .persembe)[0].text == "B", "düzenleme")
p.rename(p.items(in: .persembe)[0].id, to: "")
check(p.items(in: .persembe).isEmpty, "metni silinen görev kalkar")
p.clearDone(in: .cuma)
check(p.items.isEmpty, "tamamlananları sil")

for s in ListSection.allCases { for n in 0..<5 { p.add("\(s) \(n)", to: s) } }
p.toggle(p.items(in: .cuma)[0].id)
let b = p.blocks(rows: 20, today: .cuma)
check(b.count == 9 && b.reduce(0) { $0 + $1.items.count } == 11, "widget satır sınırını aşmaz")
check(b[4].items.count == 2 && b[4].items.allSatisfy { !$0.done }, "bugün ve bitmemişler önce")
check(b.allSatisfy { $0.items.count + $0.hidden == 5 }, "gizlenen sayısı doğru")
check(p.blocks(rows: 3, today: .pazar).allSatisfy { $0.items.isEmpty }, "çok dar alanda çökmez")
check(ListSection.allCases.allSatisfy { ListSection(url: $0.url) == $0 }, "widget bağlantıları")
check(ListSection(url: URL(string: "hafta://ekle/yok")!) == nil, "geçersiz bağlantı")
let ist = TimeZone(identifier: "Europe/Istanbul")!
check(weekTitle(day(26), timeZone: ist) == "21–27 Aralık", "hafta başlığı: \(weekTitle(day(26), timeZone: ist))")
check(weekTitle(day(30), timeZone: ist) == "28 Aralık – 3 Ocak", "ay değişen hafta başlığı")
let small = try! JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(Settings(appText: 12, widgetText: 10)))
check(small == Settings(appText: 12, widgetText: 10), "ayarları kaydet ve geri yükle")
var r = Planner()
for t in ["a", "b", "c"] { r.add(t, to: .sali); r.add(t.uppercased(), to: .cuma) }
r.reorder(in: .sali, from: IndexSet(integer: 2), to: 0)
check(r.items(in: .sali).map(\.text) == ["c", "a", "b"], "sona olan başa sürüklenir")
r.reorder(in: .sali, from: IndexSet(integer: 0), to: 3)
check(r.items(in: .sali).map(\.text) == ["a", "b", "c"], "başta olan sona sürüklenir")
r.reorder(in: .sali, from: IndexSet(integer: 0), to: 1)
r.reorder(in: .sali, from: IndexSet(integer: 9), to: 0)
check(r.items(in: .sali).map(\.text) == ["a", "b", "c"], "yerinde bırakma ve geçersiz sıra zararsız")
check(r.items(in: .cuma).map(\.text) == ["A", "B", "C"], "diğer günlerin sırası değişmez")
