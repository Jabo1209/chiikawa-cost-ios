import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: PurchaseStore
    @State private var searchText = ""
    @State private var statusFilter = "全部"
    @State private var paymentFilter = "全部"
    @State private var sortOption = SortOption.orderDateDescending
    @State private var unpaidMonth: Int?
    @State private var editingRecord: PurchaseRecord?
    @State private var presentingNewRecord = false
    @State private var importing = false
    @State private var exporting = false
    @State private var exportDocument = ExcelFileDocument(data: Data())
    @State private var message: String?
    @State private var deletedRecord: PurchaseRecord?
    @State private var errorMessage: String?
    @AppStorage("usagiDarkMode") private var darkMode = false

    private var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || statusFilter != "全部" || paymentFilter != "全部"
    }

    private var filteredRecords: [PurchaseRecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = store.records.filter { record in
            let matchesSearch = query.isEmpty || [record.product, record.platform, record.payment].joined(separator: " ").lowercased().contains(query)
            return matchesSearch && (statusFilter == "全部" || record.status == statusFilter) && (paymentFilter == "全部" || record.payment == paymentFilter)
        }
        return matches.sorted { lhs, rhs in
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
        NavigationStack {
            List {
                SummaryPanel(records: store.records, selectedMonth: $unpaidMonth)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 7, trailing: 16))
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
                        .contentShape(Rectangle())
                        .onTapGesture { editingRecord = record }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) { delete(record) } label: { Label("刪除", systemImage: "trash") }
                        }
                        .contextMenu {
                            Button { editingRecord = record } label: { Label("編輯", systemImage: "pencil") }
                            Button(role: .destructive) { delete(record) } label: { Label("刪除", systemImage: "trash") }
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
                    Button { importing = true } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .accessibilityLabel("匯入 Excel")
                    Button { prepareExport() } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("匯出 Excel")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { presentingNewRecord = true } label: { Image(systemName: "plus").fontWeight(.semibold) }
                        .accessibilityLabel("新增紀錄")
                    Button { darkMode.toggle() } label: {
                        Image(systemName: darkMode ? "sun.max" : "moon")
                    }
                    .accessibilityLabel(darkMode ? "切換淺色模式" : "切換深色模式")
                }
            }
            .sheet(isPresented: $presentingNewRecord) { RecordEditor(record: PurchaseRecord()) { save($0, isNew: true) } }
            .sheet(item: $editingRecord) { record in RecordEditor(record: record) { save($0, isNew: false) } }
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
                    ToastView(text: message, actionTitle: deletedRecord == nil ? nil : "復原", action: restoreDeleted)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: filteredRecords.map(\.id))
        }
        .tint(UsagiTheme.accentPink)
        .preferredColorScheme(darkMode ? .dark : .light)
    }

    private func save(_ record: PurchaseRecord, isNew: Bool) {
        deletedRecord = nil
        store.upsert(record)
        showMessage(isNew ? "已新增並儲存在手機" : "已更新並儲存在手機")
    }

    private func delete(_ record: PurchaseRecord) {
        deletedRecord = record
        store.delete(record)
        showMessage("已刪除「\(record.product)」")
    }

    private func restoreDeleted() {
        guard let record = deletedRecord else { return }
        store.upsert(record)
        deletedRecord = nil
        showMessage("已復原「\(record.product)」")
    }

    private func resetFilters() {
        withAnimation {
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
                    deletedRecord = nil
                }
            }
        }
    }
}

private enum SortOption: String, CaseIterable, Identifiable {
    case orderDateDescending = "下單日：新到舊"
    case orderDateAscending = "下單日：舊到新"
    case arrivalMonthDescending = "到貨月：大到小"
    case arrivalMonthAscending = "到貨月：小到大"
    var id: String { rawValue }
}

private struct SummaryPanel: View {
    let records: [PurchaseRecord]
    @Binding var selectedMonth: Int?
    private var total: Double { records.reduce(0) { $0 + $1.total } }
    private var unpaid: Double { records.filter { selectedMonth == nil || $0.arrivalMonth == selectedMonth }.reduce(0) { $0 + $1.unpaid } }
    private var waiting: Int { records.filter { $0.status == "已購買" }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("消費總覽").font(.headline)
                Spacer()
                Text("\(records.count) 筆紀錄")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
            }

            VStack(alignment: .leading, spacing: 4) {
                Label("總金額", systemImage: "dollarsign.circle")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.76))
                Text(total.currency)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }

            HStack(spacing: 10) {
                Menu {
                    Button("全部月份") { selectedMonth = nil }
                    ForEach(1...12, id: \.self) { month in Button("\(month) 月") { selectedMonth = month } }
                } label: {
                    MetricTile(
                        title: selectedMonth.map { "\($0) 月未付款" } ?? "全部未付款",
                        value: unpaid.currency,
                        icon: "clock",
                        showsMenuIndicator: true
                    )
                }
                .buttonStyle(.plain)
                MetricTile(title: "待收貨", value: "\(waiting) 筆", icon: "shippingbox")
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(LinearGradient(colors: [UsagiTheme.accentPink, Color(hex: 0xCFAE9E)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: UsagiTheme.accentPink.opacity(0.18), radius: 16, y: 8)
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let icon: String
    var showsMenuIndicator = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Label(title, systemImage: icon)
                if showsMenuIndicator { Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold)) }
            }
            .font(.caption2)
            .foregroundStyle(.white.opacity(0.75))
            .lineLimit(1)
            Text(value)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.13), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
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
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterMenu(title: status == "全部" ? "全部狀態" : status, icon: "shippingbox", values: ["全部","未購買","已購買","已收到"], selection: $status)
                    FilterMenu(title: payment == "全部" ? "全部付款" : payment, icon: "creditcard", values: ["全部","刷卡","到付","匯款+到付"], selection: $payment)
                    Menu {
                        ForEach(SortOption.allCases) { option in Button { sort = option } label: { if option == sort { Label(option.rawValue, systemImage: "checkmark") } else { Text(option.rawValue) } } }
                    } label: {
                        Label(sort.rawValue, systemImage: "arrow.up.arrow.down")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(UsagiTheme.surface, in: Capsule())
                    }
                }
                .padding(.vertical, 1)
            }
        }
    }
}

private struct FilterMenu: View {
    let title: String; let icon: String; let values: [String]; @Binding var selection: String
    var body: some View {
        Menu { ForEach(values, id: \.self) { value in Button { selection = value } label: { if value == selection { Label(value, systemImage: "checkmark") } else { Text(value) } } } }
        label: { Label(title, systemImage: icon).font(.subheadline.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 9).background(UsagiTheme.surface, in: Capsule()) }
    }
}

private struct RecordRow: View {
    let record: PurchaseRecord
    private var badgeColor: Color { record.status == "已收到" ? .green : record.status == "已購買" ? .orange : UsagiTheme.accentPink }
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
                Label(record.orderDate.formatted(date: .numeric, time: .omitted), systemImage: "calendar").font(.caption).foregroundStyle(.secondary)
                Label("\(record.arrivalMonth) 月", systemImage: "shippingbox").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("×\(record.quantity)").font(.caption.weight(.medium)).foregroundStyle(.secondary)
            }
        }
        .padding(15)
        .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.045), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("點兩下編輯，向左滑動可刪除")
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
            RoundedRectangle(cornerRadius: 13).fill(received ? Color.green.opacity(0.12) : UsagiTheme.surfaceSoft)
            if received {
                Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.green)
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
                Image(systemName: "storefront.fill").font(.title3).foregroundStyle(UsagiTheme.accentPink)
            }
        }.frame(width: 46, height: 46)
    }
}

private struct EmptyRecordsView: View {
    let hasRecords: Bool; let add: () -> Void
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: hasRecords ? "line.3.horizontal.decrease.circle" : "bag.badge.plus").font(.system(size: 42)).foregroundStyle(UsagiTheme.accentPink)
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
                    if record.payment == "刷卡" { MoneyField(title: "刷卡總價", value: $record.cardTotal) }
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
    @FocusState private var isFocused: Bool
    init(title: String, value: Binding<Double>) {
        self.title = title
        self._value = value
        self._text = State(initialValue: value.wrappedValue == 0 ? "" : String(format: "%g", value.wrappedValue))
    }
    var body: some View {
        HStack {
            Text(title); Spacer()
            TextField("輸入金額", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 140)
                .focused($isFocused)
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
}

private struct ToastView: View {
    let text: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            Label(text, systemImage: "checkmark.circle.fill")
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let actionTitle, let action {
                Divider().frame(height: 18).overlay(.white.opacity(0.35))
                Button(actionTitle, action: action)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
            }
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .foregroundStyle(.white)
        .background(.black.opacity(0.86), in: Capsule())
        .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
    }
}

private extension Double {
    var currency: String { formatted(.currency(code: "TWD").precision(.fractionLength(0))) }
}
