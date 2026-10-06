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
                request.httpBody = try JSONSerialization.data(withJSONObject: ["user_id": userID, "item_id": change.itemID, "status": "collected"])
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
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "select", value: "item_id,status"), URLQueryItem(name: "status", value: "eq.collected")]
        var request = URLRequest(url: components.url!)
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
        return Set(try JSONDecoder().decode([RemoteCollection].self, from: data).map(\.itemID))
    }

    private func perform(_ request: URLRequest) async throws {
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.cannotParseResponse) }
    }

    private struct RemoteCollection: Decodable {
        let itemID: Int
        enum CodingKeys: String, CodingKey { case itemID = "item_id" }
    }
}
