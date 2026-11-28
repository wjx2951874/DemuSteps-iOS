import Foundation
import SwiftUI

/// 全局状态：token（Keychain）、账户信息、Zepp 账号列表、积分。
/// 所有网络调用都走服务端，客户端只负责展示与触发。
final class Session: ObservableObject {
    static let shared = Session()

    @Published var token: String?
    @Published var me: MeOut?
    @Published var accounts: [AccountOut] = []
    @Published var points: Int?
    @Published var busy = false
    @Published var alertText: String?

    private init() {
        token = Keychain.read(key: "demu.token")
    }

    var isLoggedIn: Bool { token != nil }

    // MARK: - 登录 / 登出

    func bootstrap() async {
        guard isLoggedIn else { return }
        await refresh()
    }

    func login(identifier: String, password: String) async {
        busy = true
        defer { busy = false }
        do {
            let out: TokenOut = try await APIClient.shared.post(
                "/api/auth/login",
                body: ["identifier": identifier, "password": password],
                auth: true
            )
            Keychain.save(out.token, key: "demu.token")
            token = out.token
            await refresh()
        } catch {
            handle(error)
        }
    }

    func logout() {
        Keychain.delete(key: "demu.token")
        token = nil
        me = nil
        accounts = []
        points = nil
    }

    // MARK: - 数据刷新

    func refresh() async {
        guard let token = token else { return }
        busy = true
        defer { busy = false }
        do {
            let meOut: MeOut = try await APIClient.shared.get("/api/auth/me", token: token, auth: true)
            let accountOut: AccountListOut = try await APIClient.shared.get("/api/accounts", token: token)
            let pointsOut: PointsOut = try await APIClient.shared.get("/api/points/balance", token: token)
            me = meOut
            accounts = accountOut.items
            points = pointsOut.points
        } catch {
            handle(error)
        }
    }

    func refreshPoints() async {
        guard let token = token else { return }
        if let out: PointsOut = try? await APIClient.shared.get("/api/points/balance", token: token) {
            points = out.points
        }
    }

    // MARK: - 刷步

    func runSingle(account: AccountOut, mode: String, steps: Int?) async -> String {
        guard let token = token else { return "请先登录" }
        var body: [String: Any] = ["mode": mode]
        if mode == "fixed", let steps = steps {
            body["steps"] = steps
        }
        do {
            let out: SingleStepOut = try await APIClient.shared.post(
                "/api/accounts/\(account.id)/steps",
                body: body,
                token: token
            )
            await refreshPoints()
            if !out.message.isEmpty { return out.message }
            return out.ok ? "已提交 \(out.steps) 步" : "提交失败"
        } catch {
            return message(of: error)
        }
    }

    func runBatch(steps: Int) async -> String {
        guard let token = token else { return "请先登录" }
        do {
            let out: BatchOut = try await APIClient.shared.post(
                "/api/steps/batch",
                body: ["steps": steps],
                token: token
            )
            await refreshPoints()
            return "成功 \(out.okCount) 个，失败 \(out.failCount) 个"
        } catch {
            return message(of: error)
        }
    }

    // MARK: - 账号管理

    func addAccount(user: String, password: String, note: String, minSteps: Int, maxSteps: Int) async -> String? {
        guard let token = token else { return "请先登录" }
        var body: [String: Any] = [
            "zepp_user": user,
            "zepp_password": password,
            "random_min": minSteps,
            "random_max": maxSteps
        ]
        if !note.isEmpty { body["note"] = note }
        do {
            let _: AccountOut = try await APIClient.shared.post("/api/accounts", body: body, token: token)
            let list: AccountListOut = try await APIClient.shared.get("/api/accounts", token: token)
            accounts = list.items
            return nil
        } catch {
            return message(of: error)
        }
    }

    // MARK: - 历史

    func loadHistory(page: Int) async throws -> HistoryOut {
        guard let token = token else {
            throw APIError(message: "请先登录", status: 401)
        }
        return try await APIClient.shared.get("/api/steps/history?page=\(page)&page_size=20", token: token)
    }

    // MARK: - 错误

    private func handle(_ error: Error) {
        if let api = error as? APIError, api.isUnauthorized {
            logout()
            alertText = "登录已过期，请重新登录"
            return
        }
        alertText = message(of: error)
    }

    private func message(of error: Error) -> String {
        (error as? APIError)?.message ?? "请求失败，请稍后重试"
    }
}
