import Foundation

struct SupabaseCollectionSync {
    private let baseURL = URL(string: "https://srmozpwnvwvgcjqnblpc.supabase.co/rest/v1/user_collections")!
    private let publishableKey = "sb_publishable_PZwqT9KsTej4-w9KGhZYMw_CntvG8DS"

    func upload(_ changes: [PendingCollectionChange], accessToken: String, userID: String) async throws {
        for change in changes {
            if change.collected {
                var request = URLRequest(url: baseURL)
                request.httpMethod = "POST"
                request.setValue(publishableKey, forHTTPHeaderField: "apikey")
                request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
                var body: [String: Any] = ["user_id": userID, "item_id": change.itemID, "status": "collected"]
                if let details = change.details {
                    body["received_on"] = details.receivedOn.map { $0.usagiDateString } ?? NSNull()
                    body["purchase_date"] = details.purchaseDate.map { $0.usagiDateString } ?? NSNull()
                    body["purchase_price"] = details.purchasePrice ?? NSNull()
                    body["shipping_fee"] = details.shippingFee ?? NSNull()
                    body["purchase_platform"] = details.purchasePlatform.isEmpty ? NSNull() : details.purchasePlatform
                    body["notes"] = details.notes.isEmpty ? NSNull() : details.notes
                }
                request.httpBody = try JSONSerialization.data(withJSONObject: body)
                try await perform(request)
            } else {
                var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
                components.queryItems = [URLQueryItem(name: "user_id", value: "eq.\(userID)"), URLQueryItem(name: "item_id", value: "eq.\(change.itemID)")]
                var request = URLRequest(url: components.url!)
                request.httpMethod = "DELETE"
                request.setValue(publishableKey, forHTTPHeaderField: "apikey")
                request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
                try await perform(request)
            }
        }
    }

    func fetchCollected(accessToken: String) async throws -> Set<Int> {
        let snapshot = try await fetchSnapshot(accessToken: accessToken)
        return snapshot.collectedIDs
    }

    func fetchTimeline(accessToken: String) async throws -> [CollectionTimelineEntry] {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "select", value: "item_id,received_on,created_at,status"),
            URLQueryItem(name: "status", value: "eq.collected"),
            URLQueryItem(name: "order", value: "received_on.desc.nullslast,created_at.desc")
        ]
        var request = URLRequest(url: components.url!)
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode([CollectionTimelineEntry].self, from: data)
    }

    func fetchSnapshot(accessToken: String) async throws -> RemoteCollectionSnapshot {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "select", value: "item_id,status,received_on,purchase_price,purchase_platform,purchase_date,shipping_fee,notes"), URLQueryItem(name: "status", value: "eq.collected")]
        var request = URLRequest(url: components.url!)
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        let rows = try JSONDecoder().decode([RemoteCollection].self, from: data)
        var details: [Int: CollectionDetails] = [:]
        for row in rows {
            details[row.itemID] = CollectionDetails(
                receivedOn: row.receivedOn.flatMap(Date.usagiDate),
                purchaseDate: row.purchaseDate.flatMap(Date.usagiDate),
                purchasePrice: row.purchasePrice,
                shippingFee: row.shippingFee,
                purchasePlatform: row.purchasePlatform ?? "",
                notes: row.notes ?? ""
            )
        }
        return RemoteCollectionSnapshot(collectedIDs: Set(rows.map(\.itemID)), details: details)
    }

    private func perform(_ request: URLRequest) async throws {
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.cannotParseResponse) }
    }

    private struct RemoteCollection: Decodable {
        let itemID: Int
        let receivedOn: String?
        let purchasePrice: Double?
        let purchasePlatform: String?
        let purchaseDate: String?
        let shippingFee: Double?
        let notes: String?
        enum CodingKeys: String, CodingKey { case itemID = "item_id"; case receivedOn = "received_on"; case purchasePrice = "purchase_price"; case purchasePlatform = "purchase_platform"; case purchaseDate = "purchase_date"; case shippingFee = "shipping_fee"; case notes }
    }
}

struct RemoteCollectionSnapshot {
    let collectedIDs: Set<Int>
    let details: [Int: CollectionDetails]
}

struct CollectionTimelineEntry: Decodable, Identifiable {
    let itemID: Int
    let receivedOn: String?
    let createdAt: String
    let status: String
    var id: String { "\(itemID)-\(createdAt)" }

    enum CodingKeys: String, CodingKey {
        case itemID = "item_id"
        case receivedOn = "received_on"
        case createdAt = "created_at"
        case status
    }

    var dateKey: String {
        if let receivedOn, !receivedOn.isEmpty { return receivedOn }
        return String(createdAt.prefix(10))
    }
}

private extension Date {
    static func usagiDate(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: value)
    }

    var usagiDateString: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
}
