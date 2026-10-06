import Foundation

enum UsagiPassportEncoder {
    static func makeURL(catalog: SiteCatalog, collectedIDs: Set<Int>, nickname: String, bio: String) -> URL? {
        var bytes: [UInt8] = [1]
        var globalIndex = 0
        var featured: [Int] = []
        for tab in catalog.tabs {
            let keys = tab.items.map(itemKey)
            let count = min(keys.count, 0xFFFF)
            let fingerprint = fnv1a(Array(keys.prefix(count)).joined(separator: "\n")) & 0xFFFF
            bytes += [UInt8(count >> 8), UInt8(count & 0xFF), UInt8(fingerprint >> 8), UInt8(fingerprint & 0xFF)]
            let maskCount = (count + 7) / 8
            var mask = Array(repeating: UInt8(0), count: maskCount)
            for (index, item) in tab.items.prefix(count).enumerated() where collectedIDs.contains(item.id) {
                mask[index >> 3] |= UInt8(1 << (index & 7))
                if featured.count < 3 { featured.append(globalIndex + index) }
            }
            bytes += mask
            globalIndex += tab.items.count
        }
        let code = base64URL(bytes)
        var fragment = "view=share&s=\(code)"
        let trimmedName = String(nickname.trimmingCharacters(in: .whitespacesAndNewlines).prefix(20))
        let trimmedBio = String(bio.trimmingCharacters(in: .whitespacesAndNewlines).prefix(50))
        if let encoded = trimmedName.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed), !encoded.isEmpty { fragment += "&n=\(encoded)" }
        if let encoded = trimmedBio.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed), !encoded.isEmpty { fragment += "&bio=\(encoded)" }
        if !featured.isEmpty { fragment += "&f=\(featured.map(String.init).joined(separator: ","))" }
        var components = URLComponents(string: "https://usagi-dex.vercel.app/")
        components?.fragment = fragment
        return components?.url
    }

    private static func itemKey(_ item: CatalogItem) -> String { "\(item.type ?? "無類型")|\(item.name)" }

    private static func fnv1a(_ value: String) -> UInt32 {
        var hash: UInt32 = 0x811C9DC5
        for unit in value.utf16 {
            hash ^= UInt32(unit)
            hash = hash &* 0x01000193
        }
        return hash
    }

    private static func base64URL(_ bytes: [UInt8]) -> String {
        Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

