import Foundation
import Combine
import Network

struct CatalogItem: Identifiable, Codable, Equatable {
    let id: Int
    let type: String?
    let name: String
    let img: String
    let size: String?
    let createdAt: String?
}

struct CatalogTab: Identifiable, Codable, Equatable {
    var id: String { name }
    let name: String
    let icon: String?
    let color: String?
    let items: [CatalogItem]
}

struct SiteCatalog: Codable, Equatable {
    let siteTitle: String
    let subtitle: String?
    let logo: String?
    let tabs: [CatalogTab]
}

@MainActor
final class CatalogStore: ObservableObject {
    @Published private(set) var catalog: SiteCatalog?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedTabName: String?
    @Published var selectedTypeName: String?
    @Published var searchText = ""
    @Published var filter: CatalogFilter = .all

    private let endpoint = URL(string: "https://usagi-dex.vercel.app/api/catalog")!

    init() {
        loadCachedCatalog()
        Task { await refresh() }
    }

    var selectedTab: CatalogTab? {
        guard let catalog else { return nil }
        return catalog.tabs.first { $0.name == selectedTabName } ?? catalog.tabs.first
    }

    func typeNames(in tab: CatalogTab) -> [String] {
        var seen = Set<String>()
        return tab.items.compactMap(\.type).filter { seen.insert($0).inserted }
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)!
            // Vercel's catalog route is CDN cached. A changing query key makes
            // a foreground/manual refresh fetch the latest web catalog.
            components.queryItems = [URLQueryItem(name: "_app_refresh", value: String(Int(Date().timeIntervalSince1970)))]
            var request = URLRequest(url: components.url!)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode(SiteCatalog.self, from: data)
            catalog = decoded
            selectedTabName = selectedTabName.flatMap { name in decoded.tabs.contains { $0.name == name } ? name : nil } ?? decoded.tabs.first?.name
            selectedTypeName = nil
            persist(decoded)
            errorMessage = nil
        } catch {
            if catalog == nil { errorMessage = "圖鑑目前無法載入，請確認網路後重試。" }
        }
    }

    func visibleItems(in tab: CatalogTab, collectedIDs: Set<Int>, wantedIDs: Set<Int>) -> [CatalogItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return tab.items.filter { item in
            let matchesType = selectedTypeName == nil || item.type == selectedTypeName
            let searchable = [item.name, item.type ?? "", item.size ?? ""].joined(separator: " ").lowercased()
            let matchesSearch = query.isEmpty || searchable.contains(query)
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .collected: matchesFilter = collectedIDs.contains(item.id)
            case .uncollected: matchesFilter = !collectedIDs.contains(item.id)
            case .wanted: matchesFilter = wantedIDs.contains(item.id)
            }
            return matchesType && matchesSearch && matchesFilter
        }
    }

    private var cacheURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("usagi-catalog.json")
    }

    private func loadCachedCatalog() {
        do {
            guard FileManager.default.fileExists(atPath: cacheURL.path) else { return }
            let cached = try JSONDecoder().decode(SiteCatalog.self, from: Data(contentsOf: cacheURL))
            catalog = cached
            selectedTabName = cached.tabs.first?.name
            selectedTypeName = nil
        } catch {
            errorMessage = "手機內的圖鑑快取無法讀取。"
        }
    }

    private func persist(_ catalog: SiteCatalog) {
        do {
            try FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(catalog).write(to: cacheURL, options: .atomic)
        } catch {
            errorMessage = "圖鑑快取儲存失敗。"
        }
    }
}

enum CatalogFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case collected = "已收藏"
    case uncollected = "未收藏"
    case wanted = "想收"
    var id: String { rawValue }
}

@MainActor
final class CollectionStore: ObservableObject {
    @Published private(set) var collectedIDs: Set<Int> = []
    @Published private(set) var wantedIDs: Set<Int> = []
    @Published private(set) var receivedDates: [Int: Date] = [:]
    @Published private(set) var detailsByID: [Int: CollectionDetails] = [:]
    @Published private(set) var lastSyncedCollectedIDs: Set<Int>?
    @Published private(set) var pendingChanges: [PendingCollectionChange] = []

    private var fileURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("usagi-collection.json")
    }

    init() { load() }

    func toggleCollected(_ id: Int) {
        if collectedIDs.contains(id) {
            collectedIDs.remove(id)
            receivedDates.removeValue(forKey: id)
        } else {
            collectedIDs.insert(id)
            receivedDates[id] = Date()
        }
        recordPendingChange(for: id)
        persist()
    }

    func resetCollected(_ ids: [Int]) {
        for id in ids where collectedIDs.contains(id) {
            collectedIDs.remove(id)
            receivedDates.removeValue(forKey: id)
            recordPendingChange(for: id)
        }
        persist()
    }

    func details(for itemID: Int) -> CollectionDetails { detailsByID[itemID] ?? CollectionDetails() }

    func saveDetails(_ details: CollectionDetails, for itemID: Int) {
        detailsByID[itemID] = details
        if details.receivedOn != nil { receivedDates[itemID] = details.receivedOn! }
        recordPendingChange(for: itemID)
        persist()
    }

    func toggleWanted(_ id: Int) {
        if wantedIDs.contains(id) { wantedIDs.remove(id) } else { wantedIDs.insert(id) }
        // 「想收」是裝置端的瀏覽整理狀態，不會寫入收藏同步佇列，
        // 避免切換想收時被誤當成取消雲端收藏。
        persist()
    }

    func markSynchronized(_ ids: Set<Int>) {
        pendingChanges.removeAll { ids.contains($0.itemID) }
        persist()
    }

    func discardPendingChanges() {
        pendingChanges.removeAll()
        persist()
    }

    func applyRemoteCollected(_ ids: Set<Int>) {
        collectedIDs = ids
        lastSyncedCollectedIDs = ids
        let now = Date()
        for id in ids where receivedDates[id] == nil { receivedDates[id] = now }
        receivedDates = receivedDates.filter { ids.contains($0.key) }
        detailsByID = detailsByID.filter { ids.contains($0.key) }
        persist()
    }

    func applyRemoteDetails(_ details: [Int: CollectionDetails]) {
        detailsByID.merge(details) { _, remote in remote }
        for (id, value) in details where value.receivedOn != nil { receivedDates[id] = value.receivedOn! }
        persist()
    }

    private struct Payload: Codable {
        let collected: [Int]
        let wanted: [Int]
        let pendingChanges: [PendingCollectionChange]
        let receivedDates: [Int: Date]
        let detailsByID: [Int: CollectionDetails]
        let lastSyncedCollected: [Int]?

        init(collected: [Int], wanted: [Int], pendingChanges: [PendingCollectionChange], receivedDates: [Int: Date], detailsByID: [Int: CollectionDetails], lastSyncedCollected: [Int]?) {
            self.collected = collected
            self.wanted = wanted
            self.pendingChanges = pendingChanges
            self.receivedDates = receivedDates
            self.detailsByID = detailsByID
            self.lastSyncedCollected = lastSyncedCollected
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            collected = try container.decodeIfPresent([Int].self, forKey: .collected) ?? []
            wanted = try container.decodeIfPresent([Int].self, forKey: .wanted) ?? []
            pendingChanges = try container.decodeIfPresent([PendingCollectionChange].self, forKey: .pendingChanges) ?? []
            receivedDates = try container.decodeIfPresent([Int: Date].self, forKey: .receivedDates) ?? [:]
            detailsByID = try container.decodeIfPresent([Int: CollectionDetails].self, forKey: .detailsByID) ?? [:]
            lastSyncedCollected = try container.decodeIfPresent([Int].self, forKey: .lastSyncedCollected)
        }
    }

    private func recordPendingChange(for itemID: Int) {
        let change = PendingCollectionChange(
            itemID: itemID,
            collected: collectedIDs.contains(itemID),
            wanted: wantedIDs.contains(itemID),
            details: detailsByID[itemID]
        )
        pendingChanges.removeAll { $0.itemID == itemID }
        pendingChanges.append(change)
    }

    private func load() {
        do {
            guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
            let payload = try JSONDecoder().decode(Payload.self, from: Data(contentsOf: fileURL))
            collectedIDs = Set(payload.collected)
            wantedIDs = Set(payload.wanted)
            pendingChanges = payload.pendingChanges
            receivedDates = payload.receivedDates
            detailsByID = payload.detailsByID
            lastSyncedCollectedIDs = payload.lastSyncedCollected.map { Set($0) }
        } catch { /* A corrupt cache should not prevent the catalogue from opening. */ }
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let payload = Payload(collected: collectedIDs.sorted(), wanted: wantedIDs.sorted(), pendingChanges: pendingChanges, receivedDates: receivedDates, detailsByID: detailsByID, lastSyncedCollected: lastSyncedCollectedIDs?.sorted())
            try JSONEncoder().encode(payload).write(to: fileURL, options: .atomic)
        } catch { /* The next local change will retry. */ }
    }
}

@MainActor
final class SyncNetworkMonitor: ObservableObject {
    @Published private(set) var isOnline = false
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "usagi.sync.network")

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.isOnline = path.status == .satisfied
            }
        }
        monitor.start(queue: queue)
    }

    deinit { monitor.cancel() }
}

struct PendingCollectionChange: Identifiable, Codable, Equatable {
    let id: UUID
    let itemID: Int
    let collected: Bool
    let wanted: Bool
    let changedAt: Date
    let details: CollectionDetails?

    enum CodingKeys: String, CodingKey { case id, itemID, collected, wanted, changedAt, details }

    init(id: UUID = UUID(), itemID: Int, collected: Bool, wanted: Bool, changedAt: Date = Date(), details: CollectionDetails? = nil) {
        self.id = id
        self.itemID = itemID
        self.collected = collected
        self.wanted = wanted
        self.changedAt = changedAt
        self.details = details
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        itemID = try container.decode(Int.self, forKey: .itemID)
        collected = try container.decode(Bool.self, forKey: .collected)
        wanted = try container.decode(Bool.self, forKey: .wanted)
        changedAt = try container.decode(Date.self, forKey: .changedAt)
        details = try container.decodeIfPresent(CollectionDetails.self, forKey: .details)
    }
}

struct CollectionDetails: Codable, Equatable {
    var receivedOn: Date?
    var purchaseDate: Date?
    var purchasePrice: Double?
    var shippingFee: Double?
    var purchasePlatform: String
    var notes: String

    init(receivedOn: Date? = nil, purchaseDate: Date? = nil, purchasePrice: Double? = nil, shippingFee: Double? = nil, purchasePlatform: String = "", notes: String = "") {
        self.receivedOn = receivedOn
        self.purchaseDate = purchaseDate
        self.purchasePrice = purchasePrice
        self.shippingFee = shippingFee
        self.purchasePlatform = purchasePlatform
        self.notes = notes
    }
}
