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
    private let supabaseURL = URL(string: "https://srmozpwnvwvgcjqnblpc.supabase.co")!
    private let publishableKey = "sb_publishable_PZwqT9KsTej4-w9KGhZYMw_CntvG8DS"

    override init() {
        super.init()
        accessToken = KeychainStore.read("usagi-access-token")
        userID = KeychainStore.read("usagi-user-id")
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
            URLQueryItem(name: "code_challenge_method", value: "S256")
        ]
        guard let url = components.url else { isSigningIn = false; return }

        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: "chiikawacost") { [weak self] callbackURL, error in
            guard let self else { return }
            Task { @MainActor in
                defer { self.isSigningIn = false; self.authSession = nil }
                do {
                    if let error { throw error }
                    guard let callbackURL, let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "code" })?.value else {
                        throw URLError(.userAuthenticationRequired)
                    }
                    try await self.exchange(code: code, verifier: verifier)
                } catch { self.errorMessage = "登入失敗：\(error.localizedDescription)" }
            }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        authSession = session
        session.start()
    }

    func signOut() {
        accessToken = nil
        userID = nil
        KeychainStore.delete("usagi-access-token")
        KeychainStore.delete("usagi-user-id")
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
        accessToken = decoded.accessToken
        userID = decoded.user?.id
        KeychainStore.save(decoded.accessToken, key: "usagi-access-token")
        if let userID { KeychainStore.save(userID, key: "usagi-user-id") }
    }

    private struct AuthResponse: Decodable {
        let accessToken: String
        let user: AuthUser?
        enum CodingKeys: String, CodingKey { case accessToken = "access_token"; case user }
    }

    private struct AuthUser: Decodable { let id: String }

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
