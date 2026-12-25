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
        case "刷卡": cardTotal + shipping
        case "匯款+到付": transferred + codAmount + shipping
        default: productPrice + shipping
        }
    }

    var unpaid: Double {
        guard status != "已收到", payment != "刷卡" else { return 0 }
        return payment == "匯款+到付" ? codAmount + shipping : productPrice + shipping
    }
}

struct DeletedPurchaseRecord: Identifiable, Codable, Equatable {
    var record: PurchaseRecord
    var deletedAt: Date

    var id: UUID { record.id }

    var expiresAt: Date {
        Calendar.current.date(byAdding: .day, value: 30, to: deletedAt) ?? deletedAt.addingTimeInterval(30 * 24 * 60 * 60)
    }

    var daysRemaining: Int {
        max(1, Calendar.current.dateComponents([.day], from: Date(), to: expiresAt).day.map { $0 + 1 } ?? 1)
    }
}

struct PurchaseSpendingAttribution {
    let orderMonth: Date
    let arrivalMonth: Date
    let cardAmount: Double
    let transferAmount: Double
    let cashOnDeliveryAmount: Double
}

func spendingAttribution(for record: PurchaseRecord, calendar: Calendar) -> PurchaseSpendingAttribution? {
    guard record.status != "未購買" else { return nil }
    guard let orderMonth = calendar.dateInterval(of: .month, for: record.orderDate)?.start else { return nil }
    let orderMonthNumber = calendar.component(.month, from: orderMonth)
    let arrivalMonthNumber = record.arrivalMonth
    guard (1...12).contains(arrivalMonthNumber) else { return nil }
    let monthOffset = arrivalMonthNumber - orderMonthNumber + (arrivalMonthNumber < orderMonthNumber ? 12 : 0)
    guard let arrivalMonth = calendar.date(byAdding: .month, value: monthOffset, to: orderMonth) else { return nil }
    switch record.payment {
    case "刷卡":
        return PurchaseSpendingAttribution(
            orderMonth: orderMonth, arrivalMonth: arrivalMonth,
            cardAmount: record.cardTotal, transferAmount: 0, cashOnDeliveryAmount: record.shipping
        )
    case "到付":
        return PurchaseSpendingAttribution(
            orderMonth: orderMonth, arrivalMonth: arrivalMonth,
            cardAmount: 0, transferAmount: 0, cashOnDeliveryAmount: record.productPrice + record.shipping
        )
    case "匯款+到付":
        return PurchaseSpendingAttribution(
            orderMonth: orderMonth, arrivalMonth: arrivalMonth,
            cardAmount: 0, transferAmount: record.transferred,
            cashOnDeliveryAmount: record.codAmount + record.shipping
        )
    default:
        return nil
    }
}

struct CalendarOrders {
    var counts: [Date: Int] = [:]
    var totals: [Date: Double] = [:]

    init(records: [PurchaseRecord], calendar: Calendar) {
        for record in records {
            let day = calendar.startOfDay(for: record.orderDate)
            counts[day, default: 0] += 1
            guard let spending = spendingAttribution(for: record, calendar: calendar) else { continue }
            switch record.payment {
            case "刷卡":
                totals[spending.orderMonth, default: 0] += spending.cardAmount
                if record.shipping != 0 {
                    totals[spending.arrivalMonth, default: 0] += spending.cashOnDeliveryAmount
                }
            case "到付":
                totals[spending.arrivalMonth, default: 0] += spending.cashOnDeliveryAmount
            case "匯款+到付":
                totals[spending.orderMonth, default: 0] += spending.transferAmount
                totals[spending.arrivalMonth, default: 0] += spending.cashOnDeliveryAmount
            default:
                break
            }
        }
    }
}

@MainActor
final class PurchaseStore: ObservableObject {
    @Published private(set) var records: [PurchaseRecord] = [] {
        didSet { cachedOrders = nil }
    }

    private var cachedOrders: (calendar: Calendar, orders: CalendarOrders)?

    func calendarOrders(for calendar: Calendar) -> CalendarOrders {
        if let cachedOrders, cachedOrders.calendar == calendar { return cachedOrders.orders }
        let orders = CalendarOrders(records: records, calendar: calendar)
        cachedOrders = (calendar, orders)
        return orders
    }

    @Published private(set) var deletedRecords: [DeletedPurchaseRecord] = []
    @Published var lastError: String?

    private var dataURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("purchases.json")
    }

    private var deletedDataURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("deleted-purchases.json")
    }

    init() {
        load()
        loadDeleted()
        purgeExpiredDeletedRecords()
    }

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
        deletedRecords.removeAll { $0.id == record.id }
        deletedRecords.append(DeletedPurchaseRecord(record: record, deletedAt: Date()))
        persist()
        persistDeleted()
    }

    func restore(_ deletedRecord: DeletedPurchaseRecord) {
        deletedRecords.removeAll { $0.id == deletedRecord.id }
        upsert(deletedRecord.record)
        persistDeleted()
    }

    func restore(recordID: UUID) {
        guard let deletedRecord = deletedRecords.first(where: { $0.id == recordID }) else { return }
        restore(deletedRecord)
    }

    func permanentlyDelete(_ deletedRecord: DeletedPurchaseRecord) {
        deletedRecords.removeAll { $0.id == deletedRecord.id }
        persistDeleted()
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

    private func loadDeleted() {
        do {
            guard FileManager.default.fileExists(atPath: deletedDataURL.path) else { return }
            deletedRecords = try JSONDecoder().decode([DeletedPurchaseRecord].self, from: Data(contentsOf: deletedDataURL))
        } catch {
            lastError = "讀取最近刪除資料失敗：\(error.localizedDescription)"
        }
    }

    func purgeExpiredDeletedRecords() {
        let now = Date()
        let originalCount = deletedRecords.count
        deletedRecords.removeAll { $0.expiresAt <= now }
        if deletedRecords.count != originalCount { persistDeleted() }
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

    private func persistDeleted() {
        do {
            try FileManager.default.createDirectory(
                at: deletedDataURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(deletedRecords).write(to: deletedDataURL, options: .atomic)
        } catch {
            lastError = "儲存最近刪除資料失敗：\(error.localizedDescription)"
        }
    }
}
