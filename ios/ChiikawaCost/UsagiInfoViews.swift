import SwiftUI

struct UsagiHelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("這個圖鑑怎麼用").font(.title2.weight(.bold)).foregroundColor(UsagiTheme.text)
                    helpRow("✓", "點卡片或按勾選按鈕", "收到的商品就點一下，卡片會亮起來並打勾，再點一次取消。未登入會保存在這台手機。")
                    helpRow("≡", "分類與搜尋", "上方分類捷徑可以快速跳到商品類型，也可以搜尋名稱、尺寸或分類。")
                    helpRow("♡", "想收清單", "登入後挑選想要的商品，可以產生圖片；不會改動你的收藏。")
                    helpRow("✦", "收藏護照", "登入後把目前已擁有的商品做成唯讀分享連結。")
                    helpRow("↺", "重設目前分類", "清除目前分類的收藏勾選；登入後仍會先留在手機，需確認才同步。")
                    Text("收藏變更會離線保留。只有你按下確認同步後，才會上傳到會員帳號。")
                        .font(.subheadline).foregroundColor(UsagiTheme.mutedText)
                }
                .padding(22)
            }
            .background(UsagiTheme.background.ignoresSafeArea())
            .navigationTitle("說明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("關閉") { dismiss() } } }
        }
        .tint(UsagiTheme.accentPink)
    }

    private func helpRow(_ symbol: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(symbol).font(.title3.weight(.bold)).foregroundColor(UsagiTheme.accentPink).frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline).foregroundColor(UsagiTheme.text)
                Text(body).font(.subheadline).foregroundColor(UsagiTheme.mutedText)
            }
        }
    }
}

struct UsagiUpdatesView: View {
    @State private var entries: [UsagiUpdate] = []
    @State private var isLoading = true
    @State private var unavailable = false

    var body: some View {
        List {
            if isLoading {
                HStack { Spacer(); ProgressView("載入更新紀錄…"); Spacer() }
                    .listRowBackground(Color.clear)
            } else if unavailable {
                Text("更新紀錄暫時無法載入，請稍後再試。")
                    .foregroundColor(UsagiTheme.mutedText)
                    .listRowBackground(Color.clear)
            } else if entries.isEmpty {
                Text("還沒有任何更新紀錄。")
                    .foregroundColor(UsagiTheme.mutedText)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(entry.publishedOn).font(.caption.weight(.semibold)).foregroundColor(UsagiTheme.accentPink)
                        Text(entry.body).font(.body).foregroundColor(UsagiTheme.text)
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(UsagiTheme.surface)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(UsagiTheme.background)
        .navigationTitle("更新紀錄")
        .task { await load() }
    }

    private func load() async {
        defer { isLoading = false }
        // The web project renders this page with its server-side Supabase key.
        // Reading the deployed page keeps native updates identical to /updates
        // without exposing that server key in the app.
        let url = URL(string: "https://usagi-dex.vercel.app/updates")!
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
            entries = Self.parseWebUpdates(String(decoding: data, as: UTF8.self))
            unavailable = entries.isEmpty
        } catch {
            unavailable = true
        }
    }

    private static func parseWebUpdates(_ html: String) -> [UsagiUpdate] {
        let pattern = #"<time[^>]*dateTime="([^"]+)"[^>]*>[^<]*</time>\s*<p>(.*?)</p>"#
        guard let expression = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return [] }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        return expression.matches(in: html, range: range).enumerated().compactMap { index, match in
            guard let dateRange = Range(match.range(at: 1), in: html), let bodyRange = Range(match.range(at: 2), in: html) else { return nil }
            return UsagiUpdate(id: index, publishedOn: String(html[dateRange]), body: Self.decodeHTML(String(html[bodyRange])))
        }
    }

    private static func decodeHTML(_ value: String) -> String {
        value.replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&quot;", with: "\"")
    }
}

private struct UsagiUpdate: Identifiable, Decodable {
    let id: Int
    let publishedOn: String
    let body: String
    enum CodingKeys: String, CodingKey { case id; case publishedOn = "published_on"; case body }

}

struct UsagiAboutView: View {
    var body: some View {
        UsagiInfoPage(title: "關於本站") {
            Text("兔兔收藏圖鑑").font(.title2.weight(.bold)).foregroundColor(UsagiTheme.text)
            Text("這是一個整理兔兔（烏薩奇）收藏的粉絲工具，讓你可以瀏覽圖鑑、記錄收藏與製作分享護照。")
            Text("本網站為非官方粉絲收藏工具，與ナガノ（Nagano）及相關權利人無任何官方關聯、合作或背書。")
        }
    }
}

struct UsagiPrivacyView: View {
    var body: some View {
        UsagiInfoPage(title: "隱私權政策") {
            Text("本機收藏會先儲存在你的裝置。只有在登入並確認同步後，收藏狀態才會寫入 Supabase 會員資料。")
            Text("App 不會將花費紀錄上傳到圖鑑服務；花費資料仍由本機資料庫管理。")
            Text("Google 登入由 Supabase Auth 處理，App 不會接觸你的 Google 密碼。")
        }
    }
}

struct UsagiTermsView: View {
    var body: some View {
        UsagiInfoPage(title: "服務條款") {
            Text("本工具提供收藏整理與分享功能，內容與圖片可能隨圖鑑資料更新而變動。")
            Text("分享護照是收藏快照，不代表官方商品資訊、價格或存貨狀態。")
            Text("請勿將本工具用於侵犯他人權利或散播未經授權的內容。")
        }
    }
}

struct CollectionTimelineView: View {
    let items: [CatalogItem]
    @ObservedObject var collectionStore: CollectionStore
    @ObservedObject var authStore: UsagiAuthStore
    @State private var remoteEntries: [CollectionTimelineEntry] = []
    @State private var isLoading = true
    @State private var selectedDate: String?

    fileprivate struct DayEntry: Identifiable {
        let id: String
        let date: String
        let item: CatalogItem
    }

    private var dayEntries: [DayEntry] {
        let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        if !remoteEntries.isEmpty {
            return remoteEntries.compactMap { entry in
                guard let item = byID[entry.itemID] else { return nil }
                return DayEntry(id: entry.id, date: entry.dateKey, item: item)
            }
        }
        return collectionStore.collectedIDs.compactMap { id in
            guard let item = byID[id] else { return nil }
            let details = collectionStore.details(for: id)
            let date = details.receivedOn ?? collectionStore.receivedDates[id]
            guard let date else { return nil }
            return DayEntry(id: "local-\(id)", date: Self.key(for: date), item: item)
        }
    }

    private var grouped: [(String, [DayEntry])] {
        let grouped = Dictionary(grouping: dayEntries, by: \.date)
        return grouped.keys.sorted(by: >).map { ($0, grouped[$0, default: []]) }
    }

    private var selectedEntries: [DayEntry] { grouped.first(where: { $0.0 == selectedDate })?.1 ?? [] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("COLLECTION JOURNAL").font(.caption.weight(.bold)).tracking(1.2).foregroundColor(UsagiTheme.accentPink)
                Text("收藏時間軸").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(UsagiTheme.text)
                Text("每一隻兔兔，都有值得記住的入手日。").font(.subheadline).foregroundColor(UsagiTheme.mutedText)
                if isLoading {
                    ProgressView("正在整理兔兔的收藏足跡…")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 80)
                } else if dayEntries.isEmpty {
                    VStack(spacing: 10) {
                        Text("♡").font(.system(size: 48)).foregroundColor(UsagiTheme.accentPink)
                        Text("還沒有收藏時間軸").font(.headline).foregroundColor(UsagiTheme.text)
                        Text("收藏商品後，它會出現在這裡。\n目前時間軸使用本機加入收藏的日期。")
                            .font(.subheadline).foregroundColor(UsagiTheme.mutedText).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                } else {
                    ForEach(months, id: \.self) { month in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(monthLabel(month)).font(.headline).foregroundColor(UsagiTheme.text)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { Text($0).font(.caption2).foregroundColor(UsagiTheme.mutedText) }
                                ForEach(calendarCells(for: month), id: \.self) { cell in
                                    if let date = cell {
                                        let matches = grouped.first(where: { $0.0 == date })?.1 ?? []
                                        Button {
                                            guard !matches.isEmpty else { return }
                                            selectedDate = date
                                        } label: {
                                            ZStack {
                                                if let first = matches.first {
                                                    CachedCatalogImage(path: first.item.img)
                                                        .frame(width: 34, height: 34)
                                                        .clipShape(Circle())
                                                        .opacity(0.28)
                                                }
                                                Text(String(Int(date.suffix(2)) ?? 0))
                                                    .font(.caption.weight(.bold))
                                                    .foregroundColor(matches.isEmpty ? UsagiTheme.mutedText : UsagiTheme.text)
                                            }
                                            .frame(maxWidth: .infinity).frame(height: 48)
                                            .background(matches.isEmpty ? UsagiTheme.surface.opacity(0.45) : UsagiTheme.accentPinkSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        }.buttonStyle(.plain).disabled(matches.isEmpty)
                                    } else { Color.clear.frame(height: 48) }
                                }
                            }
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(UsagiTheme.background.ignoresSafeArea())
        .navigationTitle("收藏時間軸")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadRemoteTimeline() }
        .fullScreenCover(isPresented: Binding(get: { selectedDate != nil }, set: { if !$0 { selectedDate = nil } })) {
            TimelineCarouselOverlay(date: selectedDate ?? "", entries: selectedEntries) { selectedDate = nil }
                .interactiveDismissDisabled(true)
        }
    }

    private var months: [String] { Array(Set(grouped.map { String($0.0.prefix(7)) })).sorted(by: >) }

    private func calendarCells(for month: String) -> [String?] {
        let parts = month.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2, let first = Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: 1)), let count = Calendar.current.range(of: .day, in: .month, for: first)?.count else { return [] }
        let leading = Calendar.current.component(.weekday, from: first) - 1
        return Array(repeating: nil, count: leading) + (1...count).map { "\(month)-\(String(format: "%02d", $0))" }
    }

    private func monthLabel(_ value: String) -> String { value.replacingOccurrences(of: "-", with: " 年 ") + " 月" }

    private func loadRemoteTimeline() async {
        defer { isLoading = false }
        guard authStore.isSignedIn, let token = try? await authStore.ensureValidAccessToken() else { return }
        remoteEntries = (try? await SupabaseCollectionSync().fetchTimeline(accessToken: token)) ?? []
    }

    private static func key(for date: Date) -> String {
        let formatter = DateFormatter(); formatter.calendar = Calendar(identifier: .gregorian); formatter.dateFormat = "yyyy-MM-dd"; return formatter.string(from: date)
    }
}

private struct TimelineCarouselOverlay: View {
    let date: String
    let entries: [CollectionTimelineView.DayEntry]
    let dismiss: () -> Void
    @State private var currentIndex = 0
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.opacity(0.58).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("收藏日").font(.caption.weight(.semibold)).foregroundColor(.white.opacity(0.72))
                        Text(date).font(.headline.weight(.bold)).foregroundColor(.white)
                    }
                    Spacer()
                    Button(action: dismiss) {
                        PulsoGlyph("x", size: 18).foregroundColor(.white).padding(12).background(.black.opacity(0.35), in: Circle())
                    }
                    .accessibilityLabel("關閉")
                }
                .padding(.horizontal, 20)

                if !entries.isEmpty {
                    GeometryReader { proxy in
                        let cardWidth = min(proxy.size.width * 0.76, 340)
                        ZStack {
                            ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                                let position = relativePosition(for: index)
                                if abs(position) <= 3 {
                                    TimelineCollectionCard(item: entry.item)
                                        .frame(width: cardWidth)
                                        .scaleEffect(position == 0 ? 1 : max(0.78, 1 - CGFloat(abs(position)) * 0.08))
                                        .offset(x: CGFloat(position) * 42 + (position == 0 ? dragOffset : dragOffset * 0.35), y: CGFloat(abs(position)) * 13)
                                        .rotationEffect(.degrees(Double(position) * 4))
                                        .opacity(position == 0 ? 1 : max(0.55, 1 - Double(abs(position)) * 0.15))
                                        .zIndex(Double(10 - abs(position)))
                                        .allowsHitTesting(position == 0)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .gesture(
                            DragGesture(minimumDistance: 20)
                                .onChanged { value in
                                    dragOffset = value.translation.width
                                }
                                .onEnded { value in
                                    let threshold = max(45, proxy.size.width * 0.12)
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                                        if value.translation.width < -threshold { currentIndex = nextIndex }
                                        else if value.translation.width > threshold { currentIndex = previousIndex }
                                        dragOffset = 0
                                    }
                                }
                        )
                    }
                    .frame(height: 470)
                }
            }
            .padding(.top, 56)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .transition(.opacity)
    }

    private var nextIndex: Int {
        guard !entries.isEmpty else { return 0 }
        return (currentIndex + 1) % entries.count
    }

    private var previousIndex: Int {
        guard !entries.isEmpty else { return 0 }
        return (currentIndex - 1 + entries.count) % entries.count
    }

    private func relativePosition(for index: Int) -> Int {
        guard entries.count > 1 else { return 0 }
        var distance = (index - currentIndex + entries.count) % entries.count
        if distance > entries.count / 2 { distance -= entries.count }
        return distance
    }
}

private struct TimelineCollectionCard: View {
    let item: CatalogItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            CachedCatalogImage(path: item.img)
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(UsagiTheme.surfaceSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            Text(item.type ?? "收藏").font(.caption.weight(.semibold)).foregroundColor(UsagiTheme.accentPink)
            Text(item.name).font(.title2.weight(.bold)).foregroundColor(UsagiTheme.text).lineLimit(2)
            Text(item.size ?? "尺寸未記錄").font(.subheadline).foregroundColor(UsagiTheme.mutedText)
        }
        .padding(16)
        .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(UsagiTheme.accentPink, lineWidth: 1.5) }
    }
}

private struct UsagiInfoPage<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(title).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(UsagiTheme.text)
                content.font(.body).foregroundColor(UsagiTheme.mutedText).lineSpacing(5)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(UsagiTheme.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
