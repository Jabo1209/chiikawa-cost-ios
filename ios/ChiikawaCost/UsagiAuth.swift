import AuthenticationServices
import CryptoKit
import Foundation
import Security
import UIKit

@MainActor
final class UsagiAuthStore: NSObject, ObservableObject, ASWebAuthenticationPresentationContextProviding {
    @Published private(set) var accessToken: String?
    @Published private(set) var userID: String?
    @Published var errorMessage: String?
    @Published var isSigningIn = false

    private var authSession: ASWebAuthenticationSession?
    private var expiresAt: Date?
    private let supabaseURL = URL(string: "https://srmozpwnvwvgcjqnblpc.supabase.co")!
    private let publishableKey = "sb_publishable_PZwqT9KsTej4-w9KGhZYMw_CntvG8DS"

    override init() {
        super.init()
        accessToken = KeychainStore.read("usagi-access-token")
        userID = KeychainStore.read("usagi-user-id")
        if let raw = KeychainStore.read("usagi-token-expires-at"), let timestamp = Double(raw) { expiresAt = Date(timeIntervalSince1970: timestamp) }
    }

    var isSignedIn: Bool { accessToken != nil }

    func signIn() {
        guard !isSigningIn else { return }
        isSigningIn = true
        errorMessage = nil
        let verifier = Self.randomVerifier()
        let challenge = Self.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        var components = URLComponents(url: supabaseURL.appendingPathComponent("auth/v1/authorize"), resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: "chiikawacost://auth-callback"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "apikey", value: publishableKey)
        ]
        guard let url = components.url else { isSigningIn = false; return }

        let completion: (URL?, Error?) -> Void = { [weak self] callbackURL, error in
            guard let self else { return }
            Task { @MainActor in
                defer { self.isSigningIn = false; self.authSession = nil }
                do {
                    if let error { throw error }
                    guard let callbackURL else { throw AuthFlowError.missingCallback }
                    let parameters = Self.callbackParameters(from: callbackURL)
                    if let providerError = parameters["error"] {
                        throw AuthFlowError.provider(parameters["error_description"] ?? providerError)
                    }
                    guard let code = parameters["code"] else { throw AuthFlowError.missingCode }
                    try await self.exchange(code: code, verifier: verifier)
                } catch { self.errorMessage = "登入失敗：\(error.localizedDescription)" }
            }
        }
        let session: ASWebAuthenticationSession
        if #available(iOS 17.4, *) {
            session = ASWebAuthenticationSession(url: url, callback: .customScheme("chiikawacost"), completionHandler: completion)
        } else {
            session = ASWebAuthenticationSession(url: url, callbackURLScheme: "chiikawacost", completionHandler: completion)
        }
        session.presentationContextProvider = self
        // Supabase Auth accepts the publishable key on the authorize request.
        // ASWebAuthenticationSession supports custom headers for this initial load.
        if #available(iOS 17.4, *) {
            session.additionalHeaderFields = ["apikey": publishableKey]
        }
        session.prefersEphemeralWebBrowserSession = false
        authSession = session
        guard session.canStart else {
            authSession = nil
            isSigningIn = false
            errorMessage = "登入視窗目前無法開啟，請關閉其他登入視窗後重試。"
            return
        }
        if !session.start() {
            authSession = nil
            isSigningIn = false
            errorMessage = "登入視窗無法啟動，請稍後再試。"
        }
    }

    func signOut() {
        accessToken = nil
        userID = nil
        KeychainStore.delete("usagi-access-token")
        KeychainStore.delete("usagi-user-id")
        KeychainStore.delete("usagi-refresh-token")
        KeychainStore.delete("usagi-token-expires-at")
    }

    func ensureValidAccessToken() async throws -> String {
        if let accessToken, let expiresAt, expiresAt.timeIntervalSinceNow > 60 { return accessToken }
        guard let refreshToken = KeychainStore.read("usagi-refresh-token") else {
            guard let accessToken else { throw URLError(.userAuthenticationRequired) }
            return accessToken
        }
        var request = URLRequest(url: supabaseURL.appendingPathComponent("auth/v1/token?grant_type=refresh_token"))
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["refresh_token": refreshToken])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.userAuthenticationRequired) }
        try store(try JSONDecoder().decode(AuthResponse.self, from: data))
        guard let accessToken else { throw URLError(.userAuthenticationRequired) }
        return accessToken
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow } ?? UIWindow(frame: UIScreen.main.bounds)
    }

    private func exchange(code: String, verifier: String) async throws {
        var request = URLRequest(url: supabaseURL.appendingPathComponent("auth/v1/token?grant_type=pkce"))
        request.httpMethod = "POST"
        request.setValue(publishableKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["auth_code": code, "code_verifier": verifier])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.userAuthenticationRequired) }
        let decoded = try JSONDecoder().decode(AuthResponse.self, from: data)
        try store(decoded)
    }

    private func store(_ response: AuthResponse) throws {
        accessToken = response.accessToken
        userID = response.user?.id ?? userID
        expiresAt = Date(timeIntervalSinceNow: TimeInterval(response.expiresIn ?? 3600))
        KeychainStore.save(response.accessToken, key: "usagi-access-token")
        if let userID { KeychainStore.save(userID, key: "usagi-user-id") }
        if let refreshToken = response.refreshToken { KeychainStore.save(refreshToken, key: "usagi-refresh-token") }
        if let expiresAt { KeychainStore.save(String(expiresAt.timeIntervalSince1970), key: "usagi-token-expires-at") }
    }

    private struct AuthResponse: Decodable {
        let accessToken: String
        let user: AuthUser?
        let refreshToken: String?
        let expiresIn: Int?
        enum CodingKeys: String, CodingKey { case accessToken = "access_token"; case user; case refreshToken = "refresh_token"; case expiresIn = "expires_in" }
    }

    private struct AuthUser: Decodable { let id: String }

    private enum AuthFlowError: LocalizedError {
        case missingCallback
        case missingCode
        case provider(String)

        var errorDescription: String? {
            switch self {
            case .missingCallback: return "沒有收到登入回呼，請確認 App 的 URL Scheme 與 Supabase Redirect URL。"
            case .missingCode: return "登入服務沒有回傳授權碼。請確認 Google OAuth Client 與 Supabase Google Provider 設定。"
            case .provider(let message): return message
            }
        }
    }

    private static func callbackParameters(from url: URL) -> [String: String] {
        var values: [String: String] = [:]
        if let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems {
            for item in items { values[item.name] = item.value ?? "" }
        }
        if let fragment = URLComponents(url: url, resolvingAgainstBaseURL: false)?.fragment,
           let fragmentComponents = URLComponents(string: "?\(fragment)") {
            for item in fragmentComponents.queryItems ?? [] { values[item.name] = item.value ?? "" }
        }
        return values
    }

    private static func randomVerifier() -> String {
        base64URL((0..<32).map { _ in UInt8.random(in: 0...255) })
    }

    private static func base64URL(_ data: Data) -> String {
        data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    private static func base64URL(_ bytes: [UInt8]) -> String { base64URL(Data(bytes)) }
}

private enum KeychainStore {
    static func save(_ value: String, key: String) {
        let data = Data(value.utf8)
        delete(key)
        SecItemAdd([kSecClass: kSecClassGenericPassword, kSecAttrAccount: key, kSecValueData: data] as CFDictionary, nil)
    }

    static func read(_ key: String) -> String? {
        var result: AnyObject?
        let status = SecItemCopyMatching([kSecClass: kSecClassGenericPassword, kSecAttrAccount: key, kSecReturnData: true] as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(_ key: String) {
        SecItemDelete([kSecClass: kSecClassGenericPassword, kSecAttrAccount: key] as CFDictionary)
    }
}
