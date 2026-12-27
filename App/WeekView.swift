import SwiftUI
import UIKit

struct WeekView: View {
    /// Yazı alanının yeri: bir başlığın altındaki yeni görev ya da düzenlenen görev.
    private enum Slot: Hashable {
        case new(ListSection)
        case edit(UUID)
    }

    @ObservedObject var store: Store
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date()
    @State private var showsSettings = false
    @State private var moving: Item?
    @State private var dragged: Dragged?
    @State private var dropTime = Date.distantPast
    @State private var frames = RowFrames()
    @State private var slot: Slot?
    @State private var text = ""
    @State private var changingFocus = false
    @FocusState private var focus: Slot?

    var body: some View {
        ScrollViewReader { scroll in
            List {
                Section { header.plainRow(.clear) }
                ForEach(ListSection.allCases) { section in
                    card(section)
                }
                // Listenin altındaki boşluğa dokununca klavye kapanır.
                Section {
                    Color.clear.frame(height: 240).contentShape(Rectangle())
                        .onTapGesture { focus = nil }
                        .accessibilityHidden(true)
                        .plainRow(.clear)
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(6)
            .contentMargins(.horizontal, 14, for: .scrollContent)
            .contentMargins(.top, 0, for: .scrollContent)
            .environment(\.defaultMinListRowHeight, 1)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.ground.ignoresSafeArea())
            .overlay { floatingRow }
            .onOpenURL { url in
                guard let section = ListSection(url: url) else { return }
                showsSettings = false
                open(.new(section))
                scroll.scrollTo(section, anchor: .center)
            }
        }
        .confirmationDialog("Hangi güne taşınsın?", isPresented: Binding(get: { moving != nil }, set: { if !$0 { moving = nil } }),
                            titleVisibility: .visible, presenting: moving) { item in
            ForEach(ListSection.allCases.filter { $0 != item.section }) { target in
                Button(target.title) { withAnimation { store.planner.move(item.id, to: target) } }
            }
        }
        .sheet(isPresented: $showsSettings) { SettingsView(store: store) }
        .onChange(of: focus) { _, value in
            if value == nil && !changingFocus { finish() }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                store.reload()
                now = Date()
            case .background:
                // Yalnızca arka planda: bildirim merkezi açılınca yarım yazı eklenmesin.
                commit()
            default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            now = Date()
        }
    }

    // MARK: - Görünüm

    private var size: CGFloat { store.settings.appText }
    private var rowHeight: CGFloat { max(32, size * 2.6) }
    private var today: ListSection { ListSection.today(now) }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Week Planner OB").font(.system(size: size + 8, weight: .bold)).foregroundColor(Theme.title)
                Text(weekTitle(now)).font(.system(size: size, weight: .light)).foregroundColor(Theme.faint)
            }
            Spacer()
            Button {
                finish()
                showsSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 15, weight: .light))
                    .foregroundColor(Theme.text)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ayarlar")
        }
        .padding(.leading, 12)
        .padding(.vertical, 6)
    }

    /// Her gün listenin bir bölümüdür: kaydırarak silme listeden hazır gelir.
    private func card(_ section: ListSection) -> some View {
        let items = store.planner.items(in: section)
        let ground = section == today ? Theme.todayCard : Theme.card
        return Section {
            heading(section, left: items.filter { !$0.done }.count)
                .plainRow(ground)
                .id(section)
            ForEach(items) { item in
                line(item, isLast: item.id == items.last?.id, in: items)
                .plainRow(ground)
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        delete(item.id)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                    Button {
                        moving = item
                    } label: {
                        Label("Taşı", systemImage: "arrow.right")
                    }
                    .tint(.gray)
                }
            }
            if slot == .new(section) {
                field(.new(section), color: Theme.dot(store.planner.nextColor), done: false)
                    .padding(.bottom, 6)
                    .plainRow(ground)
            }
        }
    }

    /// Görevin satırı ya da düzenlenirken yazı alanı, bırakma çizgisiyle birlikte.
    private func line(_ item: Item, isLast: Bool, in items: [Item]) -> some View {
        Group {
            if slot == .edit(item.id) {
                field(.edit(item.id), color: Theme.dot(item.color), done: item.done)
            } else {
                row(item)
            }
        }
        .opacity(dragged?.item.id == item.id ? 0.25 : 1)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.rows[item.id] = $0 }
        .onDisappear { frames.rows[item.id] = nil }
        .overlay(alignment: .top) { dropLine(shown: dropsBefore(item, in: items)) }
        .overlay(alignment: .bottom) { dropLine(shown: isLast && dropsLast(in: items)) }
        .padding(.bottom, isLast ? 6 : 0)
    }

    /// Başlığın kendisi görev eklemez, yalnızca artı ekler.
    private func heading(_ section: ListSection, left: Int) -> some View {
        HStack(spacing: 6) {
            Text(section.title)
                .font(.system(size: size, weight: .bold))
                .foregroundColor(Theme.title)
            if section == today {
                Text("bugün")
                    .font(.system(size: size, weight: .medium))
                    .foregroundColor(Theme.ground)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Color.white, in: Capsule())
            }
            if left > 0 {
                Text("\(left)")
                    .font(.system(size: size, weight: .light))
                    .foregroundColor(Theme.faint)
                    .accessibilityLabel("\(left) görev kaldı")
            }
            Spacer(minLength: 0)
            Button {
                open(.new(section))
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Theme.title)
                    .frame(width: 22, height: 22)
                    .background(Color.white.opacity(0.1), in: Circle())
                    .frame(width: 44, height: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(section.title.capitalized(with: Locale(identifier: "tr_TR"))), görev ekle")
        }
        .padding(.leading, 12)
        .contentShape(Rectangle())
        .contextMenu {
            if store.planner.items(in: section).contains(where: { $0.done }) {
                Button(role: .destructive) {
                    withAnimation { store.planner.clearDone(in: section) }
                } label: {
                    Label("Tamamlananları sil", systemImage: "trash")
                }
            }
        }
    }

    private func row(_ item: Item) -> some View {
        HStack(spacing: 0) {
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.easeOut(duration: 0.15)) { store.planner.toggle(item.id) }
            } label: {
                Tick(done: item.done, color: Theme.dot(item.color), size: size + 4)
                    .frame(width: 40, height: rowHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.text), tamamlandı")
            .accessibilityValue(item.done ? "Evet" : "Hayır")
            // Dokununca düzenlenir, basılı tutunca sürüklenir.
            Text(item.text)
                .font(.system(size: size, weight: .light))
                .strikethrough(item.done)
                .foregroundColor(item.done ? Theme.faint : Theme.text)
                .multilineTextAlignment(.leading)
                .padding(.vertical, 4)
                .padding(.trailing, 12)
                .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    // Sürükleyip bırakmak dokunma sayılmasın.
                    guard dragged == nil, Date().timeIntervalSince(dropTime) > 0.3 else { return }
                    open(.edit(item.id), text: item.text)
                }
                .gesture(HoldDrag(began: { beginDrag(item, at: $0) }, moved: moveDrag, ended: endDrag))
                .accessibilityAction(named: "Yukarı taşı") { step(item, by: -1) }
                .accessibilityAction(named: "Aşağı taşı") { step(item, by: 1) }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Düzenlemek için dokun")
        }
    }

    // MARK: - Sıralama

    private func beginDrag(_ item: Item, at y: CGFloat) {
        guard let frame = frames.rows[item.id],
              let index = store.planner.items(in: item.section).firstIndex(where: { $0.id == item.id }) else { return }
        if slot != nil { finish() }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        dragged = Dragged(item: item, grab: y - frame.midY, y: y, target: index)
    }

    private func moveDrag(to y: CGFloat) {
        guard var drag = dragged else { return }
        drag.y = y
        let items = store.planner.items(in: drag.item.section)
        let below = items.firstIndex { (frames.rows[$0.id]?.midY ?? -.infinity) > drag.middle }
        let target = below ?? items.count
        if target != drag.target { UISelectionFeedbackGenerator().selectionChanged() }
        drag.target = target
        dragged = drag
    }

    private func endDrag(dropped: Bool) {
        guard let drag = dragged else { return }
        dropTime = Date()
        dragged = nil
        let section = drag.item.section
        guard dropped, let index = store.planner.items(in: section).firstIndex(where: { $0.id == drag.item.id }),
              drag.target != index, drag.target != index + 1 else { return }
        withAnimation { store.planner.reorder(in: section, from: IndexSet(integer: index), to: drag.target) }
    }

    /// VoiceOver için: bir sıra yukarı ya da aşağı.
    private func step(_ item: Item, by offset: Int) {
        let items = store.planner.items(in: item.section)
        guard let index = items.firstIndex(where: { $0.id == item.id }), items.indices.contains(index + offset) else { return }
        withAnimation {
            store.planner.reorder(in: item.section, from: IndexSet(integer: index), to: offset < 0 ? index - 1 : index + 2)
        }
    }

    /// Bırakılınca yeri değişecekse gideceği sıra, değişmeyecekse `nil`.
    private func dropIndex(in items: [Item]) -> Int? {
        guard let drag = dragged, let index = items.firstIndex(where: { $0.id == drag.item.id }),
              drag.target != index, drag.target != index + 1 else { return nil }
        return drag.target
    }

    private func dropsBefore(_ item: Item, in items: [Item]) -> Bool {
        guard let target = dropIndex(in: items), items.indices.contains(target) else { return false }
        return items[target].id == item.id
    }

    private func dropsLast(in items: [Item]) -> Bool { dropIndex(in: items) == items.count }

    private func dropLine(shown: Bool) -> some View {
        Capsule().fill(Theme.title)
            .frame(height: 2)
            .padding(.horizontal, 12)
            .opacity(shown ? 1 : 0)
            .allowsHitTesting(false)
    }

    /// Sürüklenen görevin parmağı izleyen kopyası.
    @ViewBuilder private var floatingRow: some View {
        if let drag = dragged {
            GeometryReader { space in
                let area = space.frame(in: .global)
                HStack(spacing: 0) {
                    Tick(done: drag.item.done, color: Theme.dot(drag.item.color), size: size + 4)
                        .frame(width: 40, height: rowHeight)
                    Text(drag.item.text)
                        .font(.system(size: size, weight: .light))
                        .foregroundColor(Theme.title)
                        .lineLimit(1)
                    Spacer(minLength: 12)
                }
                .frame(width: max(0, area.width - 28))
                .background(Theme.todayCard, in: RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.5), radius: 10, y: 4)
                .position(x: area.width / 2, y: drag.middle - area.minY)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func field(_ place: Slot, color: Color, done: Bool) -> some View {
        HStack(spacing: 0) {
            Tick(done: done, color: color, size: size + 4).frame(width: 40)
                .accessibilityHidden(true)
            TextField("Görev yaz", text: $text)
                .font(.system(size: size, weight: .light))
                .foregroundColor(Theme.title)
                .tint(color)
                .submitLabel(.done)
                .focused($focus, equals: place)
                .onSubmit(submit)
                .padding(.trailing, 12)
        }
        .frame(minHeight: rowHeight)
    }

    // MARK: - Yazma

    private func open(_ place: Slot, text newText: String = "") {
        commit()
        text = newText
        slot = place
        moveFocus(to: place)
    }

    /// Yeni görevde alan açık kalır, art arda yazılabilir. Boşken onaylamak alanı kapatır.
    private func submit() {
        guard let place = slot, case .new = place,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            finish()
            return
        }
        commit()
        moveFocus(to: place)
    }

    /// Yazılanı kaydeder. Yeni görevde alanı boşaltır, böylece iki kez eklenmez.
    private func commit() {
        switch slot {
        case .new(let section):
            store.planner.add(text, to: section)
            text = ""
        case .edit(let id):
            store.planner.rename(id, to: text)
        case nil:
            break
        }
    }

    private func delete(_ id: UUID) {
        if slot == .edit(id) {
            slot = nil
            text = ""
            focus = nil
        }
        withAnimation { store.planner.delete(id) }
    }

    private func finish() {
        commit()
        slot = nil
        text = ""
        focus = nil
    }

    /// Alan ekrana geldikten sonra klavyeyi açar. Bu arada odağın kısa süre
    /// kaybolması alanı kapatmasın diye `changingFocus` kullanılır.
    private func moveFocus(to place: Slot) {
        changingFocus = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { focus = place }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            // Satır ekranda değilken ilk deneme boşa gidebilir.
            if slot == place && focus != place { focus = place }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { changingFocus = false }
    }
}

private extension View {
    func plainRow(_ ground: Color) -> some View {
        listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(ground)
    }
}
