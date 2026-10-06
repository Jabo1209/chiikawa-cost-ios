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
        let url = URL(string: "https://srmozpwnvwvgcjqnblpc.supabase.co/rest/v1/updates?select=id,published_on,body&order=published_on.desc,id.desc")!
        var request = URLRequest(url: url)
        request.setValue("sb_publishable_PZwqT9KsTej4-w9KGhZYMw_CntvG8DS", forHTTPHeaderField: "apikey")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
            entries = try JSONDecoder().decode([UsagiUpdate].self, from: data)
            if entries.isEmpty { entries = UsagiUpdate.fallback }
        } catch {
            // Keep the page useful when the optional updates table is empty or
            // unavailable. The catalog itself remains fully offline-capable.
            entries = UsagiUpdate.fallback
            unavailable = false
        }
    }
}

private struct UsagiUpdate: Identifiable, Decodable {
    let id: Int
    let publishedOn: String
    let body: String
    enum CodingKeys: String, CodingKey { case id; case publishedOn = "published_on"; case body }

    static let fallback: [UsagiUpdate] = [
        UsagiUpdate(id: 1, publishedOn: "2026-10-06", body: "原生 SwiftUI 圖鑑上線：支援離線瀏覽、收藏與待同步變更。"),
        UsagiUpdate(id: 2, publishedOn: "2026-10-06", body: "新增 Google 登入與收藏同步，登入後上傳前會先詢問確認。"),
        UsagiUpdate(id: 3, publishedOn: "2026-10-06", body: "更新 Liquid Glass 互動介面與收藏時間軸。")
    ]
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

    private struct Event: Identifiable {
        let id: String
        let date: Date
        let item: CatalogItem
        let title: String
        let icon: String
    }

    private var events: [Event] {
        let byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        return collectionStore.collectedIDs.sorted().flatMap { id -> [Event] in
            guard let item = byID[id] else { return [] }
            let details = collectionStore.details(for: id)
            let receivedDate = details.receivedOn ?? collectionStore.receivedDates[id]
            var result: [Event] = []
            if let receivedDate {
                result.append(Event(id: "received-\(id)", date: receivedDate, item: item, title: "收到收藏", icon: "checkmark.circle.fill"))
            }
            if let purchaseDate = details.purchaseDate {
                result.append(Event(id: "purchase-\(id)", date: purchaseDate, item: item, title: "購入商品", icon: "bag.fill"))
            }
            return result
        }.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("COLLECTION JOURNAL").font(.caption.weight(.bold)).tracking(1.2).foregroundColor(UsagiTheme.accentPink)
                Text("收藏時間軸").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(UsagiTheme.text)
                Text("每一隻兔兔，都有值得記住的入手日。").font(.subheadline).foregroundColor(UsagiTheme.mutedText)
                if events.isEmpty {
                    VStack(spacing: 10) {
                        Text("♡").font(.system(size: 48)).foregroundColor(UsagiTheme.accentPink)
                        Text("還沒有收藏時間軸").font(.headline).foregroundColor(UsagiTheme.text)
                        Text("收藏商品後，它會出現在這裡。\n目前時間軸使用本機加入收藏的日期。")
                            .font(.subheadline).foregroundColor(UsagiTheme.mutedText).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 80)
                } else {
                    ForEach(events) { event in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 4) {
                                Image(systemName: event.icon)
                                    .font(.title3)
                                    .foregroundColor(UsagiTheme.accentPink)
                                Rectangle()
                                    .fill(UsagiTheme.border)
                                    .frame(width: 1)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(event.title).font(.subheadline.weight(.bold)).foregroundColor(UsagiTheme.text)
                                    Spacer()
                                    Text(event.date.formatted(.dateTime.year().month().day()))
                                        .font(.caption).foregroundColor(UsagiTheme.mutedText)
                                }
                                HStack(spacing: 10) {
                                    CachedCatalogImage(path: event.item.img)
                                        .frame(width: 72, height: 72)
                                        .background(UsagiTheme.surfaceSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(event.item.name).font(.subheadline.weight(.semibold)).foregroundColor(UsagiTheme.text)
                                        if let size = event.item.size { Text(size).font(.caption).foregroundColor(UsagiTheme.mutedText) }
                                    }
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .usagiGlass(cornerRadius: UsagiTheme.cardRadius)
                        }
                    }
                }
            }
            .padding(18)
        }
        .background(UsagiTheme.background.ignoresSafeArea())
        .navigationTitle("收藏時間軸")
        .navigationBarTitleDisplayMode(.inline)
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
