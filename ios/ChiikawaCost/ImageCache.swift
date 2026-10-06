import Foundation
import SwiftUI
import UIKit
import CryptoKit
import ImageIO

enum CatalogImageURL {
    static let storageBase = "https://srmozpwnvwvgcjqnblpc.supabase.co/storage/v1/object/public/usagi-dex/"

    static func resolve(_ path: String) -> URL? {
        if path.hasPrefix("http://") || path.hasPrefix("https://") { return URL(string: path) }
        if path.hasPrefix("images/") { return URL(string: storageBase + path) }
        return URL(string: path)
    }
}

actor ImageDiskCache {
    static let shared = ImageDiskCache()
    private let memory = NSCache<NSURL, UIImage>()
    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.httpMaximumConnectionsPerHost = 6
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: configuration)
    }()

    private var directory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("usagi-images", isDirectory: true)
    }

    func image(for url: URL) async -> UIImage? {
        if let cached = memory.object(forKey: url as NSURL) { return cached }
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
        let file = directory.appendingPathComponent(digest)
        if let data = try? Data(contentsOf: file), let image = Self.decodeThumbnail(data) {
            memory.setObject(image, forKey: url as NSURL)
            return image
        }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), let image = Self.decodeThumbnail(data) else { return nil }
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
            memory.setObject(image, forKey: url as NSURL)
            return image
        } catch { return nil }
    }

    private static func decodeThumbnail(_ data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 700
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

struct CachedCatalogImage: View {
    let path: String
    let contentMode: ContentMode
    @State private var image: UIImage?

    init(path: String, contentMode: ContentMode = .fit) {
        self.path = path
        self.contentMode = contentMode
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: contentMode)
            } else {
                Image(systemName: "photo").font(.title2).foregroundColor(UsagiTheme.mutedText)
            }
        }
        .task(id: path) {
            guard let url = CatalogImageURL.resolve(path) else { return }
            image = await ImageDiskCache.shared.image(for: url)
        }
    }
}
