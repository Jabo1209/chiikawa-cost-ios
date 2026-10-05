import Foundation
import Combine

struct PurchaseRecord: Identifiable, Codable, Equatable {
    var id = UUID()
    var platform = ""
    var status = "未購買"
    var orderDate = Date()
    var arrivalMonth = Calendar.current.component(.month, from: Date())
    var product = ""
    var productLink = ""
    var image1 = ""
    var image2 = ""
    var payment = "到付"
    var quantity = 1
    var cardTotal = 0.0
    var productPrice = 0.0
    var transferred = 0.0
    var codAmount = 0.0
    var shipping = 0.0
    var shippingGroup = ""
    var originalShipping = 0.0
    var sharedShipping = 0.0
    var sourceRecordsJSON = ""

    var total: Double {
        switch payment {
        case "刷卡": cardTotal
        case "匯款+到付": transferred + codAmount + shipping
        default: productPrice + shipping
        }
    }

    var unpaid: Double {
        guard status != "已收到", payment != "刷卡" else { return 0 }
        return payment == "匯款+到付" ? codAmount + shipping : productPrice + shipping
    }
}

@MainActor
final class PurchaseStore: ObservableObject {
    @Published private(set) var records: [PurchaseRecord] = []
    @Published var lastError: String?

    private var dataURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("purchases.json")
    }

    init() { load() }

    func upsert(_ record: PurchaseRecord) {
        if let index = records.firstIndex(where: { $0.id == record.id }) {
            records[index] = record
        } else {
            records.append(record)
        }
        persist()
    }

    func delete(_ record: PurchaseRecord) {
        records.removeAll { $0.id == record.id }
        persist()
    }

    func replace(with imported: [PurchaseRecord]) {
        records = imported
        persist()
    }

    private func load() {
        do {
            guard FileManager.default.fileExists(atPath: dataURL.path) else { return }
            records = try JSONDecoder().decode([PurchaseRecord].self, from: Data(contentsOf: dataURL))
        } catch {
            lastError = "讀取手機資料失敗：\(error.localizedDescription)"
        }
    }

    private func persist() {
        do {
            try FileManager.default.createDirectory(
                at: dataURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(records).write(to: dataURL, options: .atomic)
        } catch {
            lastError = "儲存手機資料失敗：\(error.localizedDescription)"
        }
    }
}
