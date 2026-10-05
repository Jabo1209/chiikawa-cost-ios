import UIKit
import WebKit
import UniformTypeIdentifiers

final class ViewController: UIViewController, WKScriptMessageHandler, UIDocumentPickerDelegate {
    private var webView: WKWebView!
    private var importRequestID: String?
    private let storedFileName = "app-data.xlsx"
    private let displayNameKey = "localWorkbookDisplayName"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(self, name: "nativeFile")
        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.allowsBackForwardNavigationGestures = false
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        guard let url = Bundle.main.url(forResource: "index", withExtension: "html") else {
            assertionFailure("index.html is missing from the app bundle")
            return
        }
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    deinit {
        webView?.configuration.userContentController.removeScriptMessageHandler(forName: "nativeFile")
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard
            let body = message.body as? [String: Any],
            let id = body["id"] as? String,
            let action = body["action"] as? String
        else { return }

        switch action {
        case "loadLocal":
            loadLocal(requestID: id)
        case "save":
            save(body: body, requestID: id)
        case "import":
            presentImporter(requestID: id)
        case "export":
            export(body: body, requestID: id)
        default:
            reply(id: id, ok: false, error: "不支援的操作：\(action)")
        }
    }

    private var storedURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(storedFileName)
    }

    private func loadLocal(requestID: String) {
        guard FileManager.default.fileExists(atPath: storedURL.path) else {
            reply(id: requestID, ok: true, result: NSNull())
            return
        }
        do {
            let data = try Data(contentsOf: storedURL)
            let name = UserDefaults.standard.string(forKey: displayNameKey) ?? "敗家紀錄.xlsx"
            reply(id: requestID, ok: true, result: ["name": name, "data": data.base64EncodedString()])
        } catch {
            reply(id: requestID, ok: false, error: error.localizedDescription)
        }
    }

    private func save(body: [String: Any], requestID: String) {
        guard let encoded = body["data"] as? String, let data = Data(base64Encoded: encoded) else {
            reply(id: requestID, ok: false, error: "收到的 Excel 資料格式不正確。")
            return
        }
        do {
            try data.write(to: storedURL, options: .atomic)
            if let name = body["name"] as? String {
                UserDefaults.standard.set(name, forKey: displayNameKey)
            }
            reply(id: requestID, ok: true, result: true)
        } catch {
            reply(id: requestID, ok: false, error: error.localizedDescription)
        }
    }

    private func presentImporter(requestID: String) {
        let xlsx = UTType(filenameExtension: "xlsx") ?? .spreadsheet
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [xlsx], asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        importRequestID = requestID
        present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let id = importRequestID, let source = urls.first else { return }
        importRequestID = nil
        let accessing = source.startAccessingSecurityScopedResource()
        defer { if accessing { source.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: source)
            try data.write(to: storedURL, options: .atomic)
            UserDefaults.standard.set(source.lastPathComponent, forKey: displayNameKey)
            reply(id: id, ok: true, result: ["name": source.lastPathComponent, "data": data.base64EncodedString()])
        } catch {
            reply(id: id, ok: false, error: error.localizedDescription)
        }
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        guard let id = importRequestID else { return }
        importRequestID = nil
        reply(id: id, ok: false, error: "cancelled")
    }

    private func export(body: [String: Any], requestID: String) {
        guard let encoded = body["data"] as? String, let data = Data(base64Encoded: encoded) else {
            reply(id: requestID, ok: false, error: "沒有可匯出的 Excel 資料。")
            return
        }
        let requestedName = (body["name"] as? String) ?? "敗家紀錄_備份.xlsx"
        let safeName = requestedName.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
        do {
            try data.write(to: url, options: .atomic)
            let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            if let popover = activity.popoverPresentationController {
                popover.sourceView = view
                popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.maxY - 40, width: 1, height: 1)
            }
            present(activity, animated: true)
            reply(id: requestID, ok: true, result: true)
        } catch {
            reply(id: requestID, ok: false, error: error.localizedDescription)
        }
    }

    private func reply(id: String, ok: Bool, result: Any = NSNull(), error: String? = nil) {
        let arguments: [Any] = [id, ok, result, error ?? NSNull()]
        guard
            let json = try? JSONSerialization.data(withJSONObject: arguments),
            let encoded = String(data: json, encoding: .utf8),
            encoded.count >= 2
        else { return }
        let values = String(encoded.dropFirst().dropLast())
        DispatchQueue.main.async { [weak self] in
            self?.webView.evaluateJavaScript("window.iosBridgeResolve(\(values));")
        }
    }
}
