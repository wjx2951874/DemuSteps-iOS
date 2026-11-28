import Foundation
import SwiftUI

/// 只保存登录态和当前用户；各页面自己拉自己的数据。
final class Session: ObservableObject {
    static let shared = Session()

    @Published var token: String?
    @Published var me: MeOut?
    @Published var alertText: String?
    @Published var toast: String?

    private init() {
        token = Keychain.read(key: "demu.token")
    }

    var isLoggedIn: Bool { token != nil }
    var isAdmin: Bool { me?.isAdmin == true }

    func login(identifier: String, password: String) async throws {
        let out = try await API.login(identifier: identifier, password: password)
        Keychain.save(out.token, key: "demu.token")
        token = out.token
        try? await reloadMe()
    }

    func register(email: String, password: String, username: String, code: String) async throws {
        let out = try await API.register(email: email, password: password, username: username, code: code)
        Keychain.save(out.token, key: "demu.token")
        token = out.token
        try? await reloadMe()
    }

    func reloadMe() async throws {
        guard let token = token else { return }
        me = try await API.me(token: token)
    }

    func applyNewToken(_ newToken: String) {
        Keychain.save(newToken, key: "demu.token")
        token = newToken
        Task { try? await reloadMe() }
    }

    func logout() {
        Keychain.delete(key: "demu.token")
        token = nil
        me = nil
    }

    func requireToken() throws -> String {
        guard let token = token else { throw APIError(message: "请先登录", status: 401) }
        return token
    }

    func present(_ error: Error) {
        alertText = (error as? APIError)?.message ?? "请求失败，请稍后重试"
    }

    func handleUnauthorized() {
        if isLoggedIn {
            logout()
            alertText = "登录已过期，请重新登录"
        }
    }
}
