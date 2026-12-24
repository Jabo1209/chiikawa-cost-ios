import SwiftUI
import UniformTypeIdentifiers
import AVFoundation

struct ContentView: View {
    @EnvironmentObject private var store: PurchaseStore
    @Environment(\.calendar) private var calendar
    @State private var displayedMonth = Date.now
    @State private var selectedDay: Date?
    @State private var searchText = ""
    @State private var statusFilter = "全部"
    @State private var paymentFilter = "全部"
    @State private var sortOption = SortOption.orderDateDescending
    @State private var editingRecord: PurchaseRecord?
    @State private var presentingNewRecord = false
    @State private var importing = false
    @State private var exporting = false
    @State private var showingRecentlyDeleted = false
    @State private var exportDocument = ExcelFileDocument(data: Data())
    @State private var message: String?
    @State private var undoAction: UndoAction?
    @State private var errorMessage: String?
    @AppStorage("usagiDarkMode") private var darkMode = false

    private var hasActiveFilters: Bool {
        selectedDay != nil || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || statusFilter != "全部" || paymentFilter != "全部"
    }

    private var matchingRecords: [PurchaseRecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let day = selectedDay.flatMap { calendar.dateInterval(of: .day, for: $0) }
        let visible = store.records.filter { record in
            if let day, record.orderDate < day.start || record.orderDate >= day.end { return false }
            if statusFilter != "全部" && record.status != statusFilter { return false }
            if paymentFilter != "全部" && record.payment != paymentFilter { return false }
            return query.isEmpty || [record.product, record.platform, record.payment].joined(separator: " ").lowercased().contains(query)
        }
        return visible.sorted { lhs, rhs in
            switch sortOption {
            case .orderDateDescending: lhs.orderDate > rhs.orderDate
            case .orderDateAscending: lhs.orderDate < rhs.orderDate
            case .arrivalMonthDescending:
                lhs.arrivalMonth == rhs.arrivalMonth ? lhs.orderDate > rhs.orderDate : lhs.arrivalMonth > rhs.arrivalMonth
            case .arrivalMonthAscending:
                lhs.arrivalMonth == rhs.arrivalMonth ? lhs.orderDate > rhs.orderDate : lhs.arrivalMonth < rhs.arrivalMonth
            }
        }
    }

    var body: some View {
        let filteredRecords = matchingRecords
        return NavigationStack {
            List {
                RecordCalendar(
                    orders: store.calendarOrders(for: calendar),
                    anchor: $displayedMonth,
                    selectedDay: $selectedDay
                )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 17, leading: 16, bottom: 15, trailing: 16))
                FilterBar(
                    status: $statusFilter,
                    payment: $paymentFilter,
                    sort: $sortOption,
                    resultCount: filteredRecords.count,
                    hasActiveFilters: hasActiveFilters,
                    reset: resetFilters
                )
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 7, trailing: 16))
                ForEach(filteredRecords) { record in
                    RecordRow(record: record)
                        .equatable()
                        .contentShape(Rectangle())
                        .onTapGesture { editingRecord = record }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) { delete(record) } label: {
                                PulsoLabel(title: "刪除", iconKey: "trash").foregroundStyle(.white)
                            }
                            .tint(UsagiTheme.deleteAction)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button { updateStatus(record, to: "已收到") } label: {
                                PulsoLabel(title: "已收到", iconKey: "circle-check-big", solid: true).foregroundStyle(.white)
                            }
                            .tint(UsagiTheme.receiveAction)
                            Button { updateStatus(record, to: "已購買") } label: {
                                PulsoLabel(title: "已購買", iconKey: "shopping-cart", solid: true).foregroundStyle(.white)
                            }
                            .tint(UsagiTheme.purchaseAction)
                        }
                        .contextMenu {
                            Button { editingRecord = record } label: { PulsoLabel(title: "編輯", iconKey: "pencil") }
                            Button(role: .destructive) { delete(record) } label: {
                                PulsoLabel(title: "刪除", iconKey: "trash")
                            }
                            .tint(UsagiTheme.danger)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                }
                if filteredRecords.isEmpty { EmptyRecordsView(hasRecords: !store.records.isEmpty, add: { presentingNewRecord = true }) }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(UsagiTheme.background)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "搜尋商品或平台"
            )
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button { showingRecentlyDeleted = true } label: {
                        PulsoGlyph("undo-2", size: 21)
                    }
                    .accessibilityLabel("最近刪除，可復原 \(store.deletedRecords.count) 筆")
                    Button { importing = true } label: {
                        PulsoGlyph("download", size: 21)
                    }
                    .accessibilityLabel("匯入 Excel")
                    Button { prepareExport() } label: {
                        PulsoGlyph("upload", size: 21)
                    }
                    .accessibilityLabel("匯出 Excel")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { presentingNewRecord = true } label: { PulsoGlyph("plus", size: 21) }
                        .accessibilityLabel("新增紀錄")
                    Button { darkMode.toggle() } label: {
                        PulsoGlyph(darkMode ? "sun" : "moon", size: 21)
                    }
                    .accessibilityLabel(darkMode ? "切換淺色模式" : "切換深色模式")
                }
            }
            .sheet(isPresented: $presentingNewRecord) { RecordEditor(record: PurchaseRecord()) { save($0, isNew: true) } }
            .sheet(item: $editingRecord) { record in RecordEditor(record: record) { save($0, isNew: false) } }
            .sheet(isPresented: $showingRecentlyDeleted) { RecentlyDeletedView() }
            .alert("發生錯誤", isPresented: Binding(get: { errorMessage != nil || store.lastError != nil }, set: { if !$0 { errorMessage = nil; store.lastError = nil } })) {
                Button("好") { errorMessage = nil; store.lastError = nil }
            } message: { Text(errorMessage ?? store.lastError ?? "未知錯誤") }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.xlsxWorkbook], allowsMultipleSelection: false, onCompletion: importExcel)
            .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .xlsxWorkbook, defaultFilename: "敗家紀錄_備份") { result in
                if case .success = result { showMessage("Excel 已匯出") }
                if case .failure(let error) = result { errorMessage = "匯出失敗：\(error.localizedDescription)" }
            }
            .overlay(alignment: .bottom) {
                if let message {
                    ToastView(text: message, actionTitle: undoAction == nil ? nil : "復原", action: performUndo)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: filteredRecords.map(\.id))
        }
        .tint(UsagiTheme.ink)
        .preferredColorScheme(darkMode ? .dark : .light)
    }

    private func save(_ record: PurchaseRecord, isNew: Bool) {
        undoAction = nil
        store.upsert(record)
        showMessage(isNew ? "已新增並儲存在手機" : "已更新並儲存在手機")
    }

    private func delete(_ record: PurchaseRecord) {
        undoAction = .restoreDeleted(record.id)
        store.delete(record)
        showMessage("已移到最近刪除（保留 30 天）")
    }

    private func updateStatus(_ record: PurchaseRecord, to status: String) {
        undoAction = nil
        guard record.status != status else {
            showMessage("「\(record.product)」已經是\(status)")
            return
        }
        var updated = record
        let previousStatus = record.status
        updated.status = status
        undoAction = .restoreStatus(record.id, previousStatus)
        store.upsert(updated)
        showMessage("已將「\(record.product)」設為\(status)")
    }

    private func performUndo() {
        guard let action = undoAction else { return }
        undoAction = nil
        switch action {
        case .restoreDeleted(let id):
            store.restore(recordID: id)
            showMessage("已復原刪除的物品")
        case .restoreStatus(let id, let status):
            guard var record = store.records.first(where: { $0.id == id }) else { return }
            record.status = status
            store.upsert(record)
            showMessage("已復原為\(status)")
        }
    }

    private func resetFilters() {
        withAnimation {
            selectedDay = nil
            searchText = ""
            statusFilter = "全部"
            paymentFilter = "全部"
        }
    }

    private func importExcel(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let scoped = url.startAccessingSecurityScopedResource(); defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let records = try ExcelCodec.decode(Data(contentsOf: url))
            guard !records.isEmpty else {
                errorMessage = "Excel 裡沒有找到可匯入的紀錄，手機內原有資料未變更。"
                return
            }
            store.replace(with: records)
            showMessage("已匯入 \(records.count) 筆，並儲存在手機")
        } catch { errorMessage = "匯入失敗：\(error.localizedDescription)" }
    }

    private func prepareExport() {
        do { exportDocument = ExcelFileDocument(data: try ExcelCodec.encode(store.records)); exporting = true }
        catch { errorMessage = "建立 Excel 失敗：\(error.localizedDescription)" }
    }

    private func showMessage(_ text: String) {
        withAnimation { message = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            withAnimation {
                if message == text {
                    message = nil
                    undoAction = nil
                }
            }
        }
    }
}

private enum UndoAction {
    case restoreDeleted(UUID)
    case restoreStatus(UUID, String)
}

private struct RecentlyDeletedView: View {
    @EnvironmentObject private var store: PurchaseStore
    @Environment(\.dismiss) private var dismiss
    @State private var permanentlyDeleting: DeletedPurchaseRecord?

    var body: some View {
        NavigationStack {
            Group {
                if store.deletedRecords.isEmpty {
                    VStack(spacing: 12) {
                        PulsoGlyph("undo-2", size: 42)
                            .foregroundStyle(.secondary)
                        Text("沒有可復原的物品")
                            .font(.headline)
                        Text("刪除的物品會在這裡保留 30 天。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    List {
                        Section {
                            ForEach(store.deletedRecords.sorted { $0.deletedAt > $1.deletedAt }) { deleted in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(alignment: .top, spacing: 12) {
                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(deleted.record.product.isEmpty ? "未命名物品" : deleted.record.product)
                                                .font(.headline)
                                            Text("\(deleted.record.platform) · \(deleted.record.total.currency)")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                            Text("剩下 \(deleted.daysRemaining) 天後永久刪除")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button("復原") { store.restore(deleted) }
                                            .buttonStyle(.borderedProminent)
                                            .controlSize(.small)
                                    }
                                }
                                .padding(.vertical, 4)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) { permanentlyDeleting = deleted } label: {
                                        PulsoLabel(title: "永久刪除", iconKey: "trash").foregroundStyle(.white)
                                    }
                                    .tint(UsagiTheme.deleteAction)
                                }
                            }
                        } header: {
                            Text("刪除的物品會保留 30 天，之後自動永久刪除")
                        }
                    }
                }
            }
            .navigationTitle("最近刪除")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .confirmationDialog(
                "永久刪除這個物品？",
                isPresented: Binding(
                    get: { permanentlyDeleting != nil },
                    set: { if !$0 { permanentlyDeleting = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("永久刪除", role: .destructive) {
                    if let permanentlyDeleting { store.permanentlyDelete(permanentlyDeleting) }
                    permanentlyDeleting = nil
                }
                .tint(UsagiTheme.danger)
                Button("取消", role: .cancel) { permanentlyDeleting = nil }
            } message: {
                Text("永久刪除後無法復原。")
            }
            .onAppear { store.purgeExpiredDeletedRecords() }
        }
        .tint(UsagiTheme.ink)
    }
}

private enum SortOption: String, CaseIterable, Identifiable {
    case orderDateDescending = "下單日：新到舊"
    case orderDateAscending = "下單日：舊到新"
    case arrivalMonthDescending = "到貨月：大到小"
    case arrivalMonthAscending = "到貨月：小到大"
    var id: String { rawValue }
    var compactTitle: String {
        switch self {
        case .orderDateDescending: return "新到舊"
        case .orderDateAscending: return "舊到新"
        case .arrivalMonthDescending: return "到貨月 ↓"
        case .arrivalMonthAscending: return "到貨月 ↑"
        }
    }
}

// Only the paper layers observe the continuous gesture values.
@Observable
private final class PageMotion {
    var progress: CGFloat = 0
    var slope: CGFloat = 0

    var destination: Int {
        guard abs(progress) >= 0.4 else { return 0 }
        return progress > 0 ? 1 : -1
    }
}

private struct MovingPaper: ViewModifier {
    let motion: PageMotion
    let position: Int
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        let fraction = min(1, max(0, motion.progress - CGFloat(position)))
        content.modifier(PaperTurn(fold: fraction, slope: motion.slope, reduceMotion: reduceMotion))
    }
}

private struct RecordCalendar: View {
    let orders: CalendarOrders
    @Binding var anchor: Date
    @Binding var selectedDay: Date?
    @Environment(\.calendar) private var calendar
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var motion = PageMotion()
    @State private var preview = 0
    @State private var adjacent = 0
    @Namespace private var paperSpace
    @State private var pageSize = CGSize(width: 340, height: 360)
    @State private var turning = false
    @GestureState private var dragging = false

    private func month(_ step: Int) -> Date {
        let start = calendar.dateInterval(of: .month, for: anchor)?.start ?? anchor
        return calendar.date(byAdding: .month, value: step, to: start) ?? start
    }

    private func turn(_ step: Int) {
        guard !turning else { return }
        if motion.progress == 0 { motion.slope = 0 }
        let target = month(step)
        if step != 0 { adjacent = step }
        preview = step
        turning = true
        let remaining = Double(abs(CGFloat(step) - motion.progress))
        let duration = 0.10 + 0.26 * remaining
        let animation: Animation
        if reduceMotion {
            animation = .easeOut(duration: 0.14)
        } else if step == 0 {
            animation = .spring(duration: 0.23, bounce: 0.1)
        } else {
            animation = motion.progress == 0 ? .easeInOut(duration: duration) : .easeOut(duration: duration)
        }
        withAnimation(animation, completionCriteria: .removed) {
            motion.progress = CGFloat(step)
        } completion: {
            if step != 0 {
                anchor = target
                selectedDay = nil
            }
            preview = 0
            adjacent = 0
            motion.progress = 0
            turning = false
        }
    }

    private var pageDrag: some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .named(paperSpace))
            .updating($dragging) { _, active, _ in active = true }
            .onChanged { value in
                guard !turning else { return }
                let delta = value.translation
                let width = max(1, pageSize.width)
                let height = max(1, pageSize.height)
                let grip = min(1, max(-1, 2 * value.startLocation.x / width - 1))
                let rise = -delta.height
                let inward = -grip * delta.width
                let corner = value.startLocation.y > height * 0.65 && abs(grip) > 0.45
                // A corner can lift sideways before the finger starts moving up.
                let lateral = corner ? max(0, inward) : 0
                let travel = hypot(max(0, rise), lateral) + min(0, rise)
                let direction: CGFloat = travel >= 0 ? 1 : -1
                let diagonal = direction * delta.width / max(24, abs(rise))
                motion.slope = min(1.25, max(-1.25, diagonal * 0.8 - grip * 0.35))
                motion.progress = max(-1, min(1, travel / height))
                let neighbor = travel == 0 ? 0 : (travel > 0 ? 1 : -1)
                if adjacent != neighbor { adjacent = neighbor }
                if preview != motion.destination { preview = motion.destination }
            }
            .onEnded { _ in
                if motion.progress != 0 { turn(motion.destination) }
            }
    }

    var body: some View {
        let total = orders.totals[month(preview)] ?? 0
        VStack(spacing: 36) {
            VStack(spacing: 5) {
                Text(total.currency)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText(value: total))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.34), value: total)
                Text("當月總花費")
                    .font(.subheadline)
                    .foregroundStyle(UsagiTheme.mutedText)
            }
            // Keep both animation modifiers mounted, but build only the sheet being revealed.
            page(month(0), counts: orders.counts)
                .allowsHitTesting(!turning)
                .modifier(MovingPaper(motion: motion, position: 0, reduceMotion: reduceMotion))
                .background {
                    if adjacent == 1 {
                        page(month(1), counts: orders.counts)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                            .transition(.identity)
                    }
                }
                .overlay {
                    Color.clear
                        .overlay {
                            if adjacent == -1 {
                                page(month(-1), counts: orders.counts)
                                    .transition(.identity)
                            }
                        }
                        .modifier(MovingPaper(motion: motion, position: -1, reduceMotion: reduceMotion))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .coordinateSpace(name: paperSpace)
                .background {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(UsagiTheme.border)
                        .padding(.horizontal, 5)
                        .offset(y: 5)
                        .shadow(color: .black.opacity(0.19), radius: 13, y: 8)
                }
                .onGeometryChange(for: CGSize.self) { $0.size } action: { pageSize = $0 }
                .onChange(of: dragging) { _, active in
                    if !active && !turning && motion.progress != 0 { turn(0) }
                }
                .overlay(alignment: .top) { bindingRings }
        }
        .foregroundStyle(UsagiTheme.text)
    }

    private func page(_ date: Date, counts: [Date: Int]) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(date, format: .dateTime.month(.wide))
                    .font(.title3.weight(.semibold))
                Text(date, format: .dateTime.year())
                    .font(.subheadline)
                    .foregroundStyle(UsagiTheme.mutedText)
                    .padding(.leading, 6)
                Spacer()
                Button { turn(-1) } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("上一個月")
                Button { turn(1) } label: {
                    Image(systemName: "chevron.right").frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("下一個月")
            }
            .padding(.leading, 10)
            .buttonStyle(.plain)
            .padding(.horizontal, 10)
            .padding(.top, 20)
            .contentShape(Rectangle())
            .highPriorityGesture(pageDrag)
            HStack(spacing: 0) {
                ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { weekday in
                    Text(weekday).font(.caption).foregroundStyle(UsagiTheme.mutedText)
                        .frame(maxWidth: .infinity, minHeight: 30)
                }
            }
            .padding(.horizontal, 10)
            let offset = (calendar.component(.weekday, from: date) + 5) % 7
            let length = calendar.range(of: .day, in: .month, for: date)?.count ?? 0
            ForEach(0..<6, id: \.self) { week in
                CalendarWeek(month: date, firstDay: week * 7 - offset, length: length,
                             counts: counts, selectedDay: selectedDay) { day in
                    selectedDay = day
                }
                .equatable()
                .padding(.horizontal, 10)
                .padding(.top, 2)
                .padding(.bottom, week == 5 ? 10 : 0)
                .contentShape(Rectangle())
                .highPriorityGesture(pageDrag, isEnabled: week >= 4)
            }
        }
        .usagiSurface(cornerRadius: 22, elevated: false)
    }

    private var bindingRings: some View {
        HStack {
            ForEach(0..<11, id: \.self) { _ in
                Capsule()
                    .strokeBorder(
                        LinearGradient(colors: [.gray, .white, .gray], startPoint: .leading, endPoint: .trailing),
                        lineWidth: 2.5
                    )
                    .frame(width: 10, height: 24)
                    .shadow(color: .black.opacity(0.22), radius: 1, y: 2)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 16)
        .offset(y: -11)
        .allowsHitTesting(false)
    }

}

// Keep calendar arithmetic and day buttons independent of drag updates.
private struct CalendarWeek: View, Equatable {
    let month: Date
    let firstDay: Int
    let length: Int
    let counts: [Date: Int]
    let selectedDay: Date?
    let select: (Date?) -> Void
    @Environment(\.calendar) private var calendar

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.month == rhs.month && lhs.firstDay == rhs.firstDay && lhs.length == rhs.length
            && lhs.selectedDay == rhs.selectedDay && lhs.counts == rhs.counts
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { column in
                let day = firstDay + column
                if day >= 0, day < length, let date = calendar.date(byAdding: .day, value: day, to: month) {
                    let selected = selectedDay == date
                    let count = counts[calendar.startOfDay(for: date), default: 0]
                    Button {
                        select(selected ? nil : date)
                    } label: {
                        Text(String(day + 1))
                            .font(.subheadline.weight(count > 0 ? .bold : .regular))
                            .foregroundStyle(selected ? UsagiTheme.background : UsagiTheme.text)
                            .frame(width: 36, height: 36)
                            .background(selected ? UsagiTheme.ink : Color.clear, in: Circle())
                            .overlay {
                                if calendar.isDateInToday(date) {
                                    Circle().stroke(UsagiTheme.ink, lineWidth: 1)
                                }
                            }
                            .overlay(alignment: .topTrailing) {
                                if count > 0 {
                                    Circle().fill(Color.green).frame(width: 7, height: 7)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(day + 1) 日，\(count) 筆紀錄")
                } else {
                    Color.clear.frame(minWidth: 36, maxWidth: .infinity, minHeight: 40)
                }
            }
        }
    }
}

// The crease is y = slope * x + intercept. Both faces use the same line.
private struct PaperFold {
    let size: CGSize
    let progress: CGFloat
    let slope: CGFloat

    var intercept: CGFloat {
        let span = size.height + abs(slope) * size.width
        let bottom = size.height - min(0, slope * size.width)
        // Start with a shallow fold, then roll the remaining sheet over the rings.
        return bottom - span * (0.5 * progress + 0.5 * progress * progress)
    }

    func face() -> Path {
        let far = -size.height * 4
        var path = Path()
        path.move(to: CGPoint(x: 0, y: intercept))
        path.addLine(to: CGPoint(x: size.width, y: intercept + slope * size.width))
        path.addLine(to: CGPoint(x: size.width, y: far))
        path.addLine(to: CGPoint(x: 0, y: far))
        path.closeSubpath()
        return path
    }

    // Reflect the lifted corner across the crease, compressing the back as it rolls up.
    var reverse: CGAffineTransform {
        let compression = 1 - progress * progress
        let k = (1 + compression) / (1 + slope * slope)
        return CGAffineTransform(a: 1 - k * slope * slope, b: k * slope,
                                 c: k * slope, d: 1 - k,
                                 tx: -k * slope * intercept, ty: k * intercept)
    }
}

private struct PaperFace: Shape {
    let fraction: CGFloat
    let slope: CGFloat

    func path(in rect: CGRect) -> Path {
        PaperFold(size: rect.size, progress: fraction, slope: slope).face()
    }
}

private struct PaperTurn: AnimatableModifier {
    var fold: CGFloat
    let slope: CGFloat
    let reduceMotion: Bool

    var animatableData: CGFloat {
        get { fold }
        set { fold = newValue }
    }

    func body(content: Content) -> some View {
        let fraction = max(0, min(1, fold))
        let tilt = slope * (1 - fraction * fraction)
        if reduceMotion {
            content.opacity(Double(1 - fraction))
        } else {
            content
                .clipShape(PaperFace(fraction: fraction, slope: tilt))
                .overlay {
                    if fraction > 0 && fraction < 1 {
                        Canvas { context, size in
                            let paper = PaperFold(size: size, progress: fraction, slope: tilt)
                            let sheet = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 22)
                            // The reflected sheet crosses the same crease. Clip after transforming
                            // so the renderer never needs to compute a path intersection.
                            context.clip(to: paper.face())
                            let back = sheet.applying(paper.reverse)
                            let start = CGPoint(x: 0, y: paper.intercept)
                            let depth = max(1, (size.height - min(0, tilt * size.width) - paper.intercept)
                                            * (1 - fraction * fraction) / (1 + tilt * tilt))
                            let end = CGPoint(x: tilt * depth, y: start.y - depth)
                            let colors = [UsagiTheme.paperShade, UsagiTheme.surfaceSoft,
                                          UsagiTheme.paperLight, UsagiTheme.surface]
                            context.fill(back.offsetBy(dx: 0, dy: 3), with: .color(.black.opacity(0.12)))
                            context.fill(back, with: .linearGradient(Gradient(colors: colors), startPoint: start, endPoint: end))
                        }
                        .allowsHitTesting(false)
                    }
                }
        }
    }
}

private struct SummaryPanel: View {
    let records: [PurchaseRecord]
    @State private var selectedMonth: Int?
    private var unpaid: Double { records.filter { selectedMonth == nil || $0.arrivalMonth == selectedMonth }.reduce(0) { $0 + $1.unpaid } }
    private var waiting: Int { records.filter { $0.status == "已購買" }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                LoopingSummaryVideo()
                    .frame(width: 116, height: 65)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(.white.opacity(0.3), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("消費總覽").font(.headline)
                    Text("\(records.count) 筆紀錄")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(UsagiTheme.mutedText)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Menu {
                    Button("全部月份") { selectedMonth = nil }
                    ForEach(1...12, id: \.self) { month in Button("\(month) 月") { selectedMonth = month } }
                } label: {
                    MetricTile(
                        title: selectedMonth.map { "\($0) 月未付款" } ?? "全部未付款",
                        value: unpaid.currency,
                        iconKey: "clock",
                        showsMenuIndicator: true
                    )
                }
                .buttonStyle(.plain)
                MetricTile(title: "待收貨", value: "\(waiting) 筆", iconKey: "package")
            }
        }
        .foregroundStyle(UsagiTheme.text)
        .padding(18)
        .usagiSurface(cornerRadius: 24)
    }
}

private struct MonthKey: Hashable {
    let year: Int
    let month: Int

    var title: String { "\(year) 年 \(month) 月" }
}

private struct MonthlySpending: Identifiable {
    let key: MonthKey
    let cardAmount: Double
    let transferAmount: Double
    let cashOnDeliveryAmount: Double
    let count: Int

    var id: String { "\(key.year)-\(key.month)" }
    var title: String { key.title }
    var amount: Double { cardAmount + transferAmount + cashOnDeliveryAmount }
}

private struct MonthlySpendingAccumulator {
    var cardAmount = 0.0
    var transferAmount = 0.0
    var cashOnDeliveryAmount = 0.0
    var recordIDs: Set<UUID> = []
}

private struct MonthlyPurchaseContribution: Identifiable {
    let record: PurchaseRecord
    let cardAmount: Double
    let transferAmount: Double
    let cashOnDeliveryAmount: Double

    var id: UUID { record.id }
    var amount: Double { cardAmount + transferAmount + cashOnDeliveryAmount }
}

private func contribution(for record: PurchaseRecord, in key: MonthKey) -> MonthlyPurchaseContribution? {
    guard record.status != "未購買" else { return nil }
    let components = Calendar.current.dateComponents([.year, .month], from: record.orderDate)
    guard let orderYear = components.year, let orderMonth = components.month else { return nil }
    let orderKey = MonthKey(year: orderYear, month: orderMonth)
    let arrivalKey = MonthKey(
        year: orderYear + (record.arrivalMonth < orderMonth ? 1 : 0),
        month: record.arrivalMonth
    )

    var cardAmount = 0.0
    var transferAmount = 0.0
    var cashOnDeliveryAmount = 0.0
    var belongsToMonth = false
    switch record.payment {
    case "刷卡":
        if orderKey == key {
            cardAmount = record.cardTotal
            belongsToMonth = true
        }
        if arrivalKey == key, record.shipping != 0 {
            cashOnDeliveryAmount = record.shipping
            belongsToMonth = true
        }
    case "到付" where arrivalKey == key:
        cashOnDeliveryAmount = record.productPrice + record.shipping
        belongsToMonth = true
    case "匯款+到付":
        if orderKey == key {
            transferAmount = record.transferred
            belongsToMonth = true
        }
        if arrivalKey == key {
            cashOnDeliveryAmount = record.codAmount + record.shipping
            belongsToMonth = true
        }
    default:
        break
    }

    guard belongsToMonth else { return nil }
    return MonthlyPurchaseContribution(
        record: record,
        cardAmount: cardAmount,
        transferAmount: transferAmount,
        cashOnDeliveryAmount: cashOnDeliveryAmount
    )
}

struct MonthlySpendingView: View {
    @EnvironmentObject private var store: PurchaseStore

    private var monthlyTotals: [MonthlySpending] {
        let calendar = Calendar.current
        var totals: [MonthKey: MonthlySpendingAccumulator] = [:]

        for record in store.records where record.status != "未購買" {
            let orderComponents = calendar.dateComponents([.year, .month], from: record.orderDate)
            guard let orderYear = orderComponents.year, let orderMonth = orderComponents.month else { continue }
            let orderKey = MonthKey(year: orderYear, month: orderMonth)
            let arrivalKey = MonthKey(
                year: orderYear + (record.arrivalMonth < orderMonth ? 1 : 0),
                month: record.arrivalMonth
            )

            switch record.payment {
            case "刷卡":
                var monthly = totals[orderKey, default: MonthlySpendingAccumulator()]
                monthly.cardAmount += record.cardTotal
                monthly.recordIDs.insert(record.id)
                totals[orderKey] = monthly

                if record.shipping != 0 {
                    var arrivalMonthly = totals[arrivalKey, default: MonthlySpendingAccumulator()]
                    arrivalMonthly.cashOnDeliveryAmount += record.shipping
                    arrivalMonthly.recordIDs.insert(record.id)
                    totals[arrivalKey] = arrivalMonthly
                }
            case "到付":
                var monthly = totals[arrivalKey, default: MonthlySpendingAccumulator()]
                monthly.cashOnDeliveryAmount += record.productPrice + record.shipping
                monthly.recordIDs.insert(record.id)
                totals[arrivalKey] = monthly
            case "匯款+到付":
                var orderMonthly = totals[orderKey, default: MonthlySpendingAccumulator()]
                orderMonthly.transferAmount += record.transferred
                orderMonthly.recordIDs.insert(record.id)
                totals[orderKey] = orderMonthly

                var arrivalMonthly = totals[arrivalKey, default: MonthlySpendingAccumulator()]
                arrivalMonthly.cashOnDeliveryAmount += record.codAmount + record.shipping
                arrivalMonthly.recordIDs.insert(record.id)
                totals[arrivalKey] = arrivalMonthly
            default:
                continue
            }
        }

        return totals.map { key, total in
            MonthlySpending(
                key: key,
                cardAmount: total.cardAmount,
                transferAmount: total.transferAmount,
                cashOnDeliveryAmount: total.cashOnDeliveryAmount,
                count: total.recordIDs.count
            )
        }
        .sorted { lhs, rhs in
            lhs.key.year == rhs.key.year ? lhs.key.month > rhs.key.month : lhs.key.year > rhs.key.year
        }
    }

    var body: some View {
        let months = monthlyTotals
        let average = months.isEmpty ? 0 : months.reduce(0.0) { $0 + $1.amount } / Double(months.count)
        let maximum = max(months.map(\.amount).max() ?? 0, 1)
        return NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [UsagiTheme.background, UsagiTheme.ink.opacity(0.12), UsagiTheme.background],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        SummaryPanel(records: store.records)
                        if months.isEmpty {
                            VStack(spacing: 12) {
                                PulsoGlyph("chart-bar", size: 42)
                                    .foregroundStyle(UsagiTheme.ink)
                                Text("還沒有花費紀錄").font(.headline)
                                Text("將物品設為已購買或已收到後，這裡會自動加總。")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(28)
                            .glassEffect(.regular.tint(UsagiTheme.ink.opacity(0.12)), in: .rect(cornerRadius: 26))
                            .padding()
                        } else {
                            HStack {
                                VStack(alignment: .leading, spacing: 6) {
                                    PulsoLabel(title: "每月平均", iconKey: "circle-equal")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Text(average.currency)
                                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                        .monospacedDigit()
                                }
                                Spacer()
                                PulsoGlyph("sparkles", size: 28)
                                    .foregroundStyle(UsagiTheme.ink)
                            }
                            .padding(20)
                            .glassEffect(.regular.tint(UsagiTheme.ink.opacity(0.12)), in: .rect(cornerRadius: 24))

                            Text("每月明細")
                                .font(.headline)
                                .padding(.horizontal, 4)

                            LazyVStack(spacing: 14) {
                                ForEach(months) { month in
                                    NavigationLink(value: month.key) {
                                        MonthlySpendingCard(month: month, maximum: maximum)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Text("刷卡與匯款依下單月份計算；到付與運費依預計到貨月計算。未購買的項目不列入花費。")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("每月花費")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: MonthKey.self) { key in
                MonthlySpendingDetailView(key: key)
            }
        }
        .tint(UsagiTheme.ink)
    }
}

private struct MonthlySpendingCard: View {
    let month: MonthlySpending
    let maximum: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(month.title).font(.headline)
                    Text("\(month.count) 筆紀錄")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(month.amount.currency)
                    .font(.headline.monospacedDigit())
                PulsoGlyph("chevron-right", size: 13)
                    .foregroundStyle(.tertiary)
            }
            VStack(spacing: 6) {
                SpendingComponentRow(title: "刷卡", amount: month.cardAmount, iconKey: "credit-card")
                SpendingComponentRow(title: "匯款", amount: month.transferAmount, iconKey: "banknote")
                SpendingComponentRow(title: "到付＋運費", amount: month.cashOnDeliveryAmount, iconKey: "package")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            GeometryReader { proxy in
                Capsule()
                    .fill(.primary.opacity(0.08))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(UsagiTheme.ink.gradient)
                            .frame(width: proxy.size.width * month.amount / maximum)
                    }
            }
            .frame(height: 8)
            .accessibilityHidden(true)
        }
        .padding(17)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }
}

private struct MonthlySpendingDetailView: View {
    @EnvironmentObject private var store: PurchaseStore
    let key: MonthKey

    private var sortedContributions: [MonthlyPurchaseContribution] {
        store.records
            .compactMap { contribution(for: $0, in: key) }
            .sorted { $0.record.orderDate > $1.record.orderDate }
    }

    var body: some View {
        let contributions = sortedContributions
        let total = contributions.reduce(0.0) { $0 + $1.amount }
        return ZStack {
            LinearGradient(
                colors: [UsagiTheme.background, UsagiTheme.ink.opacity(0.12), UsagiTheme.background],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("本月合計")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(total.currency)
                                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                .monospacedDigit()
                        }
                        Spacer()
                        Text("\(contributions.count) 項商品")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(UsagiTheme.ink)
                    }
                    .padding(20)
                    .glassEffect(.regular.tint(UsagiTheme.ink.opacity(0.12)), in: .rect(cornerRadius: 24))

                    ForEach(contributions) { contribution in
                        MonthlyPurchaseRow(contribution: contribution)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle(key.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct MonthlyPurchaseRow: View {
    let contribution: MonthlyPurchaseContribution

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(contribution.record.product.isEmpty ? "未命名物品" : contribution.record.product)
                        .font(.headline)
                    Text("\(contribution.record.platform) · \(contribution.record.payment)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 12)
                Text(contribution.amount.currency)
                    .font(.headline.monospacedDigit())
            }

            if contribution.cardAmount != 0 {
                SpendingComponentRow(title: "刷卡", amount: contribution.cardAmount, iconKey: "credit-card")
            }
            if contribution.transferAmount != 0 {
                SpendingComponentRow(title: "匯款", amount: contribution.transferAmount, iconKey: "banknote")
            }
            if contribution.cashOnDeliveryAmount != 0 {
                SpendingComponentRow(title: "到付＋運費", amount: contribution.cashOnDeliveryAmount, iconKey: "package")
            }

            PulsoLabel(title: contribution.record.orderDate.formatted(date: .numeric, time: .omitted), iconKey: "calendar")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(17)
        .usagiSurface(cornerRadius: 22)
        .accessibilityElement(children: .combine)
    }
}

private struct SpendingComponentRow: View {
    let title: String
    let amount: Double
    let iconKey: String

    var body: some View {
        HStack {
            PulsoLabel(title: title, iconKey: iconKey)
            Spacer()
            Text(amount.currency).monospacedDigit()
        }
    }
}

private struct LoopingSummaryVideo: UIViewRepresentable {
    func makeUIView(context: Context) -> LoopingVideoUIView {
        LoopingVideoUIView()
    }

    func updateUIView(_ uiView: LoopingVideoUIView, context: Context) {}

    static func dismantleUIView(_ uiView: LoopingVideoUIView, coordinator: ()) {
        uiView.pause()
    }
}

private final class LoopingVideoUIView: UIView {
    private var queuePlayer: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?

    private var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }

    override class var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor.white.withAlphaComponent(0.12)
        playerLayer.videoGravity = .resizeAspectFill

        guard let url = Bundle.main.url(forResource: "SummaryOverview", withExtension: "mp4") else { return }
        let player = AVQueuePlayer()
        player.isMuted = true
        queuePlayer = player
        playerLooper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        playerLayer.player = player
        if !UIAccessibility.isReduceMotionEnabled { player.play() }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil || UIAccessibility.isReduceMotionEnabled {
            queuePlayer?.pause()
        } else {
            queuePlayer?.play()
        }
    }

    func pause() {
        queuePlayer?.pause()
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let iconKey: String
    var showsMenuIndicator = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                PulsoLabel(title: title, iconKey: iconKey, iconSize: 14)
                if showsMenuIndicator { PulsoGlyph("chevron-down", size: 8) }
            }
            .font(.caption2)
            .foregroundStyle(UsagiTheme.mutedText)
            .lineLimit(1)
            Text(value)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(UsagiTheme.surfaceSoft, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}

private struct FilterBar: View {
    @Binding var status: String
    @Binding var payment: String
    @Binding var sort: SortOption
    let resultCount: Int
    let hasActiveFilters: Bool
    let reset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("顯示 \(resultCount) 筆")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if hasActiveFilters {
                    Button("清除篩選", action: reset)
                        .font(.caption.weight(.semibold))
                }
            }
            HStack(spacing: 6) {
                FilterMenu(title: status == "全部" ? "全部狀態" : status, iconKey: "package", values: ["全部","未購買","已購買","已收到"], selection: $status)
                FilterMenu(title: payment == "全部" ? "全部付款" : payment, iconKey: "credit-card", values: ["全部","刷卡","到付","匯款+到付"], selection: $payment)
                Menu {
                    ForEach(SortOption.allCases) { option in Button { sort = option } label: { if option == sort { PulsoLabel(title: option.rawValue, iconKey: "check") } else { Text(option.rawValue) } } }
                } label: {
                    PulsoLabel(title: sort.compactTitle, iconKey: "arrow-up-down", iconSize: 14)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 8)
                        .background(UsagiTheme.surface, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 1)
        }
    }
}

private struct FilterMenu: View {
    let title: String; let iconKey: String; let values: [String]; @Binding var selection: String
    var body: some View {
        Menu { ForEach(values, id: \.self) { value in Button { selection = value } label: { if value == selection { PulsoLabel(title: value, iconKey: "check") } else { Text(value) } } } }
        label: {
            PulsoLabel(title: title, iconKey: iconKey, iconSize: 14)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 7)
                .padding(.vertical, 8)
                .background(UsagiTheme.surface, in: Capsule())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}

private struct RecordRow: View, Equatable {
    let record: PurchaseRecord
    private var badgeColor: Color {
        switch record.status {
        case "已收到": UsagiTheme.received
        case "已購買": UsagiTheme.purchased
        case "未購買": UsagiTheme.unpurchased
        default: UsagiTheme.mutedText
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                PlatformIcon(platform: record.platform, received: record.status == "已收到")
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.product).font(.headline).foregroundStyle(.primary).lineLimit(2)
                    Text([record.platform, record.payment].filter { !$0.isEmpty }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 6)
                Text(record.total.currency).font(.headline).monospacedDigit()
            }
            HStack(spacing: 8) {
                Text(record.status).font(.caption.weight(.semibold)).foregroundStyle(badgeColor).padding(.horizontal, 9).padding(.vertical, 5).background(badgeColor.opacity(0.11), in: Capsule())
                PulsoLabel(title: record.orderDate.formatted(date: .numeric, time: .omitted), iconKey: "calendar", iconSize: 13).font(.caption).foregroundStyle(.secondary)
                PulsoLabel(title: "\(record.arrivalMonth) 月", iconKey: "package", iconSize: 13).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("×\(record.quantity)").font(.caption.weight(.medium)).foregroundStyle(.secondary)
            }
        }
        .padding(15)
        .usagiSurface(cornerRadius: 20)
        .accessibilityElement(children: .combine)
        .accessibilityHint("點兩下編輯，向右滑動可改為已購買或已收到，向左滑動可刪除")
    }
}

private struct PlatformIcon: View {
    let platform: String
    let received: Bool
    private var assetName: String? {
        let normalized = platform.lowercased()
        if normalized.contains("煤爐") { return "platform-mercari" }
        if normalized.contains("facebook") { return "platform-facebook" }
        if normalized.contains("doorzo") { return "platform-doorzo" }
        if normalized.contains("line") { return "platform-line" }
        if normalized.contains("threads") { return "platform-threads" }
        if normalized.contains("吉伊卡哇官網") { return "platform-chiikawa-official" }
        return nil
    }
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13).fill(received ? UsagiTheme.received.opacity(0.12) : UsagiTheme.surfaceSoft)
            if received {
                PulsoGlyph("circle-check-big", size: 24, solid: true).foregroundStyle(UsagiTheme.received)
            } else if let assetName {
                Image(assetName)
                    .resizable()
                    .scaledToFit()
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: assetName == "platform-chiikawa-official" ? 9 : 0,
                            style: .continuous
                        )
                    )
                    .padding(assetName == "platform-chiikawa-official" ? 2 : 7)
            } else {
                PulsoGlyph("store", size: 22, solid: true).foregroundStyle(UsagiTheme.ink)
            }
        }.frame(width: 46, height: 46)
    }
}

private struct EmptyRecordsView: View {
    let hasRecords: Bool; let add: () -> Void
    var body: some View {
        VStack(spacing: 12) {
            PulsoGlyph(hasRecords ? "list-filter" : "shopping-bag", size: 42).foregroundStyle(UsagiTheme.ink)
            Text(hasRecords ? "沒有符合篩選的紀錄" : "還沒有敗家紀錄").font(.headline)
            Text(hasRecords ? "試著調整搜尋或篩選條件" : "新增第一筆，資料會安全地存在手機裡").font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if !hasRecords { Button("新增紀錄", action: add).buttonStyle(.borderedProminent) }
        }.frame(maxWidth: .infinity).padding(.vertical, 48).listRowBackground(Color.clear).listRowSeparator(.hidden)
    }
}

private struct RecordEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var record: PurchaseRecord
    let onSave: (PurchaseRecord) -> Void
    private let platforms = ["煤爐", "doorzo", "Facebook社團", "Line代購", "Threads", "吉伊卡哇官網"]
    init(record: PurchaseRecord, onSave: @escaping (PurchaseRecord) -> Void) {
        var initialRecord = record
        if initialRecord.platform.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            initialRecord.platform = "煤爐"
        }
        _record = State(initialValue: initialRecord)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("商品") {
                    TextField("商品名稱", text: $record.product)
                        .submitLabel(.done)
                    Picker("平台", selection: platformSelection) {
                        ForEach(platforms, id: \.self) { Text($0).tag($0) }
                        Text("其他").tag("其他")
                    }
                    if !platforms.contains(record.platform) {
                        TextField("輸入新平台名稱", text: $record.platform)
                            .submitLabel(.done)
                    }
                    Stepper("數量：\(record.quantity)", value: $record.quantity, in: 1...999)
                    TextField("商品連結（選填）", text: $record.productLink).textInputAutocapitalization(.never).keyboardType(.URL)
                }
                Section("進度") {
                    Picker("狀態", selection: $record.status) { ForEach(["未購買","已購買","已收到"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                    DatePicker("下單日", selection: $record.orderDate, displayedComponents: .date)
                    Picker("預計到貨月", selection: $record.arrivalMonth) { ForEach(1...12, id: \.self) { Text("\($0) 月").tag($0) } }
                }
                Section("付款") {
                    Picker("付款方式", selection: $record.payment) { ForEach(["刷卡","到付","匯款+到付"], id: \.self) { Text($0) } }
                    if record.payment == "刷卡" {
                        MoneyField(title: "刷卡總價", value: $record.cardTotal)
                        MoneyField(title: "運費", value: $record.shipping)
                    }
                    if record.payment == "到付" { MoneyField(title: "商品價格", value: $record.productPrice); MoneyField(title: "運費", value: $record.shipping) }
                    if record.payment == "匯款+到付" { MoneyField(title: "已匯款金額", value: $record.transferred); MoneyField(title: "到付金額", value: $record.codAmount); MoneyField(title: "運費", value: $record.shipping) }
                    HStack { Text("合計"); Spacer(); Text(record.total.currency).fontWeight(.semibold).monospacedDigit() }
                }
                Section {
                    DisclosureGroup("圖片網址（選填）") {
                        TextField("圖片網址 1", text: $record.image1)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                        TextField("圖片網址 2", text: $record.image2)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .background(UsagiTheme.background)
            .navigationTitle(record.product.isEmpty ? "新增紀錄" : "編輯紀錄").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        record.product = record.product.trimmingCharacters(in: .whitespacesAndNewlines)
                        record.platform = record.platform.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(record)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(
                        record.product.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        record.platform.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    )
                }
            }
        }
    }

    private var platformSelection: Binding<String> {
        Binding(
            get: { platforms.contains(record.platform) ? record.platform : "其他" },
            set: { value in record.platform = value == "其他" ? "" : value }
        )
    }
}

private struct MoneyField: View {
    let title: String; @Binding var value: Double
    @State private var text: String
    @State private var selection: TextSelection?
    @FocusState private var isFocused: Bool
    init(title: String, value: Binding<Double>) {
        self.title = title
        self._value = value
        self._text = State(initialValue: value.wrappedValue == 0 ? "" : String(format: "%g", value.wrappedValue))
    }
    var body: some View {
        HStack {
            Text(title); Spacer()
            TextField("輸入金額", text: $text, selection: $selection)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 140)
                .focused($isFocused)
                .onChange(of: isFocused) { _, focused in
                    if focused { moveCaretToEnd() }
                }
                .onChange(of: text) {
                    let normalized = $0.replacingOccurrences(of: ",", with: "")
                    if normalized != text { text = normalized }
                    value = max(0, Double(normalized) ?? 0)
                }
                .accessibilityLabel(title)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if isFocused {
                    Spacer()
                    Button("完成") { isFocused = false }
                }
            }
        }
    }

    private func moveCaretToEnd() {
        selection = TextSelection(insertionPoint: text.endIndex)
    }
}

private struct ToastView: View {
    let text: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            PulsoLabel(title: text, iconKey: "circle-check-big", solid: true)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let actionTitle, let action {
                Divider().frame(height: 18).overlay(UsagiTheme.background.opacity(0.35))
                Button(actionTitle, action: action)
                    .fontWeight(.bold)
                    .foregroundStyle(UsagiTheme.background)
            }
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .foregroundStyle(UsagiTheme.background)
        .background(UsagiTheme.ink, in: Capsule())
        .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
    }
}

private extension Double {
    var currency: String { formatted(.currency(code: "TWD").precision(.fractionLength(0))) }
}
