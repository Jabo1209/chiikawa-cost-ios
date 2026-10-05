import Foundation
import UniformTypeIdentifiers
import SwiftUI

extension UTType {
    static let xlsxWorkbook = UTType(filenameExtension: "xlsx")!
}

struct ExcelFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.xlsxWorkbook] }
    let data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum ExcelCodec {
    static func decode(_ data: Data) throws -> [PurchaseRecord] {
        let files = try ZipContainer.read(data)
        guard let sheet = files["xl/worksheets/sheet1.xml"] else {
            throw CodecError.message("找不到 Excel 的第一個工作表。")
        }
        let shared = files["xl/sharedStrings.xml"].map(parseSharedStrings) ?? []
        let cells = try parseCells(sheet, sharedStrings: shared)
        let rowNumbers = Set(cells.keys.compactMap { Int($0.drop { $0.isLetter }) }).filter { $0 > 1 }.sorted()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        return rowNumbers.compactMap { row in
            func text(_ column: String) -> String { cells["\(column)\(row)"] ?? "" }
            guard !text("E").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            let payment = text("I").isEmpty ? "到付" : text("I")
            let legacyPrice = Double(text("K")) ?? 0
            var record = PurchaseRecord(
                platform: text("A"),
                status: text("B").isEmpty ? "未購買" : text("B"),
                orderDate: excelDate(text("C"), formatter: formatter),
                arrivalMonth: Int(Double(text("D")) ?? 0),
                product: text("E"),
                productLink: text("F"),
                image1: text("G"),
                image2: text("H"),
                payment: payment,
                quantity: max(1, Int(Double(text("J")) ?? 1)),
                cardTotal: Double(text("N")) ?? 0,
                productPrice: Double(text("O")) ?? 0,
                transferred: Double(text("P")) ?? 0,
                codAmount: Double(text("Q")) ?? 0,
                shipping: Double(text("R")) ?? 0,
                shippingGroup: text("S"),
                originalShipping: Double(text("T")) ?? 0,
                sharedShipping: Double(text("U")) ?? 0,
                sourceRecordsJSON: text("V")
            )
            if record.arrivalMonth < 1 || record.arrivalMonth > 12 {
                record.arrivalMonth = Calendar.current.component(.month, from: record.orderDate)
            }
            if record.cardTotal == 0 && record.productPrice == 0 && record.transferred == 0 && record.codAmount == 0 {
                if payment == "刷卡" { record.cardTotal = legacyPrice }
                else if payment == "匯款+到付" { record.transferred = legacyPrice }
                else { record.productPrice = legacyPrice }
            }
            return record
        }
    }

    static func encode(_ records: [PurchaseRecord]) throws -> Data {
        let headers = ["平台","貨物狀態","下單日","到貨時間(月)","商品內容","商品連結","商品圖1","商品圖2","付款方式","數量","價格"]
        let detailHeaders = ["刷卡總價","商品價格","已匯款金額","到付金額","運費","合併運費群組","原運費","合併後運費","合併前紀錄"]
        let columns = ["A","B","C","D","E","F","G","H","I","J","K"]
        let detailColumns = ["N","O","P","Q","R","S","T","U","V"]
        let headerCells = zip(columns, headers).map { inlineCell($0, row: 1, value: $1) }.joined()
        let detailCells = zip(detailColumns, detailHeaders).map { inlineCell($0, row: 1, value: $1) }.joined()
        let rows = records.enumerated().map { offset, record -> String in
            let row = offset + 2
            let values: [(String, String?, Bool, Int?)] = [
                ("A",record.platform,false,nil),("B",record.status,false,nil),
                ("C",String(excelSerial(record.orderDate)),true,1),("D",String(record.arrivalMonth),true,nil),
                ("E",record.product,false,nil),("F",record.productLink,false,nil),("G",record.image1,false,nil),("H",record.image2,false,nil),
                ("I",record.payment,false,nil),("J",String(record.quantity),true,nil),("K",number(record.total),true,2),
                ("N",number(record.cardTotal),true,2),("O",number(record.productPrice),true,2),("P",number(record.transferred),true,2),
                ("Q",number(record.codAmount),true,2),("R",number(record.shipping),true,2),("S",record.shippingGroup,false,nil),
                ("T",number(record.originalShipping),true,2),("U",number(record.sharedShipping),true,2),("V",record.sourceRecordsJSON,false,nil)
            ]
            let cells = values.compactMap { column, value, numeric, style -> String? in
                guard let value, !value.isEmpty else { return nil }
                return numeric ? numberCell(column, row: row, value: value, style: style) : inlineCell(column, row: row, value: value)
            }.joined()
            return "<row r=\"\(row)\">\(cells)</row>"
        }.joined()
        let lastRow = max(1, records.count + 1)
        let worksheet = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><dimension ref="A1:V\(lastRow)"/><sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><sheetFormatPr defaultRowHeight="15"/><cols><col min="1" max="11" width="16" customWidth="1"/><col min="5" max="5" width="32" customWidth="1"/><col min="6" max="8" width="28" customWidth="1"/><col min="14" max="22" width="15" customWidth="1"/></cols><sheetData><row r="1">\(headerCells)\(detailCells)</row>\(rows)</sheetData><autoFilter ref="A1:V\(lastRow)"/></worksheet>
        """
        let entries: [(String, Data)] = [
            ("[Content_Types].xml", xml(#"<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>"#)),
            ("_rels/.rels", xml(#"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>"#)),
            ("xl/workbook.xml", xml(#"<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="敗家紀錄" sheetId="1" r:id="rId1"/></sheets><calcPr calcMode="auto"/></workbook>"#)),
            ("xl/_rels/workbook.xml.rels", xml(#"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>"#)),
            ("xl/worksheets/sheet1.xml", Data(worksheet.utf8)),
            ("xl/styles.xml", xml(#"<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="1"><numFmt numFmtId="164" formatCode="[$NT$-zh-TW]#,##0"/></numFmts><fonts count="1"><font><sz val="11"/><name val="Aptos"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0"/></cellStyleXfs><cellXfs count="3"><xf numFmtId="0"/><xf numFmtId="14" applyNumberFormat="1"/><xf numFmtId="164" applyNumberFormat="1"/></cellXfs></styleSheet>"#))
        ]
        return ZipContainer.write(entries)
    }

    private static func xml(_ body: String) -> Data { Data(("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>" + body).utf8) }
    private static func number(_ value: Double) -> String { String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value) }
    private static func inlineCell(_ column: String, row: Int, value: String) -> String { "<c r=\"\(column)\(row)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(escape(value))</t></is></c>" }
    private static func numberCell(_ column: String, row: Int, value: String, style: Int?) -> String { "<c r=\"\(column)\(row)\"\(style.map { " s=\"\($0)\"" } ?? "")><v>\(value)</v></c>" }
    private static func escape(_ value: String) -> String { value.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;") }
    private static func excelSerial(_ date: Date) -> Int { Calendar(identifier: .gregorian).dateComponents([.day], from: DateComponents(calendar: Calendar(identifier: .gregorian), year: 1899, month: 12, day: 30).date!, to: date).day ?? 0 }
    private static func excelDate(_ value: String, formatter: DateFormatter) -> Date {
        if let serial = Double(value), let epoch = DateComponents(calendar: Calendar(identifier: .gregorian), year: 1899, month: 12, day: 30).date { return Calendar(identifier: .gregorian).date(byAdding: .day, value: Int(serial), to: epoch) ?? Date() }
        return formatter.date(from: value) ?? Date()
    }

    private static func parseSharedStrings(_ data: Data) -> [String] {
        let delegate = SharedStringsParser(); let parser = XMLParser(data: data); parser.shouldProcessNamespaces = true; parser.delegate = delegate; parser.parse(); return delegate.values
    }
    private static func parseCells(_ data: Data, sharedStrings: [String]) throws -> [String: String] {
        let delegate = WorksheetParser(sharedStrings: sharedStrings); let parser = XMLParser(data: data); parser.shouldProcessNamespaces = true; parser.delegate = delegate
        guard parser.parse() else { throw parser.parserError ?? CodecError.message("無法解析 Excel 工作表。") }
        return delegate.cells
    }
}

private final class SharedStringsParser: NSObject, XMLParserDelegate {
    var values: [String] = []; private var insideItem = false; private var insideText = false; private var current = ""
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) { if elementName == "si" { insideItem = true; current = "" }; if insideItem && elementName == "t" { insideText = true } }
    func parser(_ parser: XMLParser, foundCharacters string: String) { if insideText { current += string } }
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) { if elementName == "t" { insideText = false }; if elementName == "si" { values.append(current); insideItem = false } }
}

private final class WorksheetParser: NSObject, XMLParserDelegate {
    let sharedStrings: [String]; var cells: [String: String] = [:]
    private var reference = ""; private var type = ""; private var readingValue = false; private var readingText = false; private var value = ""; private var inline = ""
    init(sharedStrings: [String]) { self.sharedStrings = sharedStrings }
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        if elementName == "c" { reference = attributeDict["r"] ?? ""; type = attributeDict["t"] ?? ""; value = ""; inline = "" }
        if elementName == "v" { readingValue = true }; if elementName == "t" { readingText = true }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) { if readingValue { value += string }; if readingText { inline += string } }
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "v" { readingValue = false }; if elementName == "t" { readingText = false }
        if elementName == "c", !reference.isEmpty { cells[reference] = type == "s" ? (Int(value).flatMap { sharedStrings.indices.contains($0) ? sharedStrings[$0] : nil } ?? "") : (type == "inlineStr" ? inline : value) }
    }
}

private enum CodecError: LocalizedError { case message(String); var errorDescription: String? { if case .message(let value) = self { value } else { nil } } }

private enum ZipContainer {
    static func read(_ data: Data) throws -> [String: Data] {
        guard let eocd = findSignature(data, signature: 0x06054B50, backwards: true) else { throw CodecError.message("這不是有效的 XLSX 檔案。") }
        let count = Int(data.u16(eocd + 10)), centralOffset = Int(data.u32(eocd + 16)); var cursor = centralOffset; var result: [String: Data] = [:]
        for _ in 0..<count {
            guard data.u32(cursor) == 0x02014B50 else { throw CodecError.message("Excel ZIP 目錄損毀。") }
            let method = data.u16(cursor + 10), compressedSize = Int(data.u32(cursor + 20)), uncompressedSize = Int(data.u32(cursor + 24))
            let nameLength = Int(data.u16(cursor + 28)), extraLength = Int(data.u16(cursor + 30)), commentLength = Int(data.u16(cursor + 32)), localOffset = Int(data.u32(cursor + 42))
            let name = String(data: data.subdata(in: cursor + 46..<cursor + 46 + nameLength), encoding: .utf8) ?? ""
            let localNameLength = Int(data.u16(localOffset + 26)), localExtraLength = Int(data.u16(localOffset + 28)), start = localOffset + 30 + localNameLength + localExtraLength
            let compressed = data.subdata(in: start..<start + compressedSize)
            if !name.hasSuffix("/") { result[name] = method == 0 ? compressed : try inflate(compressed, expected: uncompressedSize) }
            cursor += 46 + nameLength + extraLength + commentLength
        }
        return result
    }

    static func write(_ entries: [(String, Data)]) -> Data {
        var output = Data(), central = Data(); var offsets: [UInt32] = []
        for (name, contents) in entries {
            let nameData = Data(name.utf8), crc = crc32(contents); offsets.append(UInt32(output.count))
            output.appendLE(0x04034B50 as UInt32); output.appendLE(20 as UInt16); output.appendLE(0 as UInt16); output.appendLE(0 as UInt16); output.appendLE(0 as UInt16); output.appendLE(0 as UInt16); output.appendLE(crc); output.appendLE(UInt32(contents.count)); output.appendLE(UInt32(contents.count)); output.appendLE(UInt16(nameData.count)); output.appendLE(0 as UInt16); output.append(nameData); output.append(contents)
        }
        let centralOffset = UInt32(output.count)
        for (index, entry) in entries.enumerated() {
            let nameData = Data(entry.0.utf8), contents = entry.1, crc = crc32(contents)
            central.appendLE(0x02014B50 as UInt32); central.appendLE(20 as UInt16); central.appendLE(20 as UInt16); central.appendLE(0 as UInt16); central.appendLE(0 as UInt16); central.appendLE(0 as UInt16); central.appendLE(0 as UInt16); central.appendLE(crc); central.appendLE(UInt32(contents.count)); central.appendLE(UInt32(contents.count)); central.appendLE(UInt16(nameData.count)); central.appendLE(0 as UInt16); central.appendLE(0 as UInt16); central.appendLE(0 as UInt16); central.appendLE(0 as UInt16); central.appendLE(0 as UInt32); central.appendLE(offsets[index]); central.append(nameData)
        }
        output.append(central); output.appendLE(0x06054B50 as UInt32); output.appendLE(0 as UInt16); output.appendLE(0 as UInt16); output.appendLE(UInt16(entries.count)); output.appendLE(UInt16(entries.count)); output.appendLE(UInt32(central.count)); output.appendLE(centralOffset); output.appendLE(0 as UInt16)
        return output
    }

    private static func inflate(_ source: Data, expected: Int) throws -> Data {
        let destinationCapacity = max(expected, 1)
        var destination = Data(count: destinationCapacity), decodedLength = 0
        let status = destination.withUnsafeMutableBytes { destinationBytes in
            source.withUnsafeBytes { sourceBytes in
                cc_inflate_raw(
                    sourceBytes.bindMemory(to: UInt8.self).baseAddress,
                    source.count,
                    destinationBytes.bindMemory(to: UInt8.self).baseAddress,
                    destinationCapacity,
                    &decodedLength
                )
            }
        }
        guard status == 0 else { throw CodecError.message("無法解壓縮 Excel 工作表。") }
        destination.count = decodedLength
        return destination
    }
    private static func findSignature(_ data: Data, signature: UInt32, backwards: Bool) -> Int? {
        guard data.count >= 4 else { return nil }; let range = 0...(data.count - 4)
        return backwards ? range.reversed().first(where: { data.u32($0) == signature }) : range.first(where: { data.u32($0) == signature })
    }
    private static func crc32(_ data: Data) -> UInt32 { var crc: UInt32 = 0xFFFFFFFF; for byte in data { var value = (crc ^ UInt32(byte)) & 0xFF; for _ in 0..<8 { value = value & 1 == 1 ? (value >> 1) ^ 0xEDB88320 : value >> 1 }; crc = (crc >> 8) ^ value }; return crc ^ 0xFFFFFFFF }
}

private extension Data {
    func u16(_ offset: Int) -> UInt16 { UInt16(self[offset]) | UInt16(self[offset + 1]) << 8 }
    func u32(_ offset: Int) -> UInt32 { UInt32(self[offset]) | UInt32(self[offset + 1]) << 8 | UInt32(self[offset + 2]) << 16 | UInt32(self[offset + 3]) << 24 }
    mutating func appendLE(_ value: UInt16) { append(UInt8(value & 0xFF)); append(UInt8(value >> 8)) }
    mutating func appendLE(_ value: UInt32) { append(UInt8(value & 0xFF)); append(UInt8((value >> 8) & 0xFF)); append(UInt8((value >> 16) & 0xFF)); append(UInt8((value >> 24) & 0xFF)) }
}
