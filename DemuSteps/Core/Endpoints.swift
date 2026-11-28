import Foundation

/// 后端全部接口的集中入口，与 DemuSteps 的 Api.kt 一一对应。
enum API {
    // MARK: - 认证（account.handemu.com）

    static func login(identifier: String, password: String) async throws -> TokenOut {
        try await APIClient.shared.post("/api/auth/login", body: ["identifier": identifier, "password": password], auth: true)
    }

    static func sendCode(email: String) async throws -> MessageOut {
        try await APIClient.shared.post("/api/auth/send-code", body: ["email": email], auth: true)
    }

    static func register(email: String, password: String, username: String, code: String) async throws -> TokenOut {
        try await APIClient.shared.post("/api/auth/register", body: ["email": email, "password": password, "username": username, "code": code], auth: true)
    }

    static func me(token: String) async throws -> MeOut {
        try await APIClient.shared.get("/api/auth/me", token: token, auth: true)
    }

    static func sendChangeEmailCode(token: String, target: String, newEmail: String) async throws -> MessageOut {
        var body: [String: Any] = ["target": target]
        if !newEmail.isEmpty { body["email"] = newEmail }
        return try await APIClient.shared.post("/api/auth/change-email/send-code", body: body, token: token, auth: true)
    }

    static func changeEmail(token: String, oldCode: String, newCode: String, newEmail: String) async throws -> MeOut {
        try await APIClient.shared.post("/api/auth/change-email", body: ["oldCode": oldCode, "newCode": newCode, "newEmail": newEmail], token: token, auth: true)
    }

    static func changePassword(token: String, oldPassword: String, newPassword: String) async throws -> PasswordChangeOut {
        try await APIClient.shared.post("/api/auth/change-password", body: ["oldPassword": oldPassword, "newPassword": newPassword], token: token, auth: true)
    }

    static func updateNickname(token: String, nickname: String) async throws -> MeOut {
        try await APIClient.shared.patch("/api/auth/profile", body: ["nickname": nickname], token: token, auth: true)
    }

    static func updateAvatar(token: String, dataUrl: String?) async throws -> MeOut {
        try await APIClient.shared.patch("/api/auth/profile", body: ["avatar": dataUrl ?? NSNull()], token: token, auth: true)
    }

    static func forgotCode(identifier: String) async throws -> MessageOut {
        try await APIClient.shared.post("/api/auth/forgot-code", body: ["identifier": identifier], auth: true)
    }

    static func resetPassword(identifier: String, code: String, password: String) async throws -> TokenOut {
        try await APIClient.shared.post("/api/auth/reset-password", body: ["identifier": identifier, "code": code, "password": password], auth: true)
    }

    // MARK: - Zepp 账号

    static func accounts(token: String) async throws -> AccountListOut {
        try await APIClient.shared.get("/api/accounts", token: token)
    }

    static func createAccount(token: String, user: String, password: String, note: String, min: Int, max: Int) async throws -> AccountOut {
        var body: [String: Any] = ["zepp_user": user, "zepp_password": password, "random_min": min, "random_max": max]
        if !note.isEmpty { body["note"] = note }
        return try await APIClient.shared.post("/api/accounts", body: body, token: token)
    }

    static func updateAccount(token: String, id: Int, note: String?, password: String?, min: Int?, max: Int?) async throws -> AccountOut {
        var body: [String: Any] = [:]
        if let note = note { body["note"] = note }
        if let password = password, !password.isEmpty { body["zepp_password"] = password }
        if let min = min { body["random_min"] = min }
        if let max = max { body["random_max"] = max }
        return try await APIClient.shared.put("/api/accounts/\(id)", body: body, token: token)
    }

    static func deleteAccount(token: String, id: Int) async throws {
        let _: MessageOut = try await APIClient.shared.delete("/api/accounts/\(id)", token: token)
    }

    // MARK: - 刷步

    static func runSingle(token: String, accountId: Int, mode: String, steps: Int?) async throws -> SingleStepOut {
        var body: [String: Any] = ["mode": mode]
        if let steps = steps { body["steps"] = steps }
        return try await APIClient.shared.post("/api/accounts/\(accountId)/steps", body: body, token: token)
    }

    static func runBatch(token: String, steps: Int) async throws -> BatchOut {
        try await APIClient.shared.post("/api/steps/batch", body: ["steps": steps], token: token)
    }

    static func history(token: String, page: Int, pageSize: Int = 20, source: String? = nil, accountId: Int? = nil, days: Int? = nil) async throws -> HistoryOut {
        var query = ["page": "\(page)", "page_size": "\(pageSize)"]
        if let source = source, !source.isEmpty { query["source"] = source }
        if let accountId = accountId { query["account_id"] = "\(accountId)" }
        if let days = days { query["days"] = "\(days)" }
        return try await APIClient.shared.get("/api/steps/history", query: query, token: token)
    }

    // MARK: - 自动化规则

    static func rules(token: String) async throws -> RuleListOut {
        try await APIClient.shared.get("/api/automation/rules", token: token)
    }

    static func createRule(token: String, body: [String: Any]) async throws -> RuleOut {
        try await APIClient.shared.post("/api/automation/rules", body: body, token: token)
    }

    static func updateRule(token: String, id: Int, body: [String: Any]) async throws -> RuleOut {
        try await APIClient.shared.put("/api/automation/rules/\(id)", body: body, token: token)
    }

    static func deleteRule(token: String, id: Int) async throws {
        let _: MessageOut = try await APIClient.shared.delete("/api/automation/rules/\(id)", token: token)
    }

    // MARK: - 积分

    static func points(token: String) async throws -> PointsOut {
        try await APIClient.shared.get("/api/points/balance", token: token)
    }

    static func pointLogs(token: String, limit: Int = 50) async throws -> PointLogsOut {
        try await APIClient.shared.get("/api/points/logs", query: ["limit": "\(limit)"], token: token)
    }

    static func pointsRules() async throws -> PointsRulesOut {
        try await APIClient.shared.get("/api/points/rules")
    }

    static func redeem(token: String, code: String) async throws -> RedeemOut {
        try await APIClient.shared.post("/api/points/redeem", body: ["code": code.uppercased()], token: token)
    }

    static func submitOrder(token: String, orderNo: String, amountCny: Double) async throws -> OrderSubmitOut {
        try await APIClient.shared.post("/api/points/order", body: ["order_no": orderNo, "platform": "afdian", "amount_cny": amountCny], token: token)
    }

    static func myOrders(token: String) async throws -> MyOrdersOut {
        try await APIClient.shared.get("/api/points/orders", token: token)
    }

    static func legacyClaim(token: String, orderNo: String) async throws -> LegacyClaimOut {
        try await APIClient.shared.post("/api/points/legacy/claim", body: ["order_no": orderNo], token: token)
    }

    static func legacyMine(token: String) async throws -> LegacyMineOut {
        try await APIClient.shared.get("/api/points/legacy/mine", token: token)
    }

    // MARK: - 管理后台

    static func adminStats(token: String) async throws -> AdminStats {
        try await APIClient.shared.get("/api/admin/stats", token: token)
    }

    static func adminUsers(token: String, query: String, page: Int) async throws -> AdminUsersOut {
        try await APIClient.shared.get("/api/admin/users", query: ["q": query, "page": "\(page)", "page_size": "20"], token: token)
    }

    static func adminSetRole(token: String, userId: Int, isAdmin: Bool) async throws -> AdminUser {
        try await APIClient.shared.post("/api/admin/users/\(userId)/role", body: ["is_admin": isAdmin], token: token)
    }

    static func adminSetEmail(token: String, userId: Int, email: String) async throws -> AdminUser {
        try await APIClient.shared.post("/api/admin/users/\(userId)/email", body: ["email": email], token: token)
    }

    static func adminSetPassword(token: String, userId: Int, password: String) async throws {
        let _: MessageOut = try await APIClient.shared.post("/api/admin/users/\(userId)/password", body: ["password": password], token: token)
    }

    static func adminUserPoints(token: String, userId: Int) async throws -> AdminUserPoints {
        try await APIClient.shared.get("/api/admin/users/\(userId)/points", token: token)
    }

    static func adminAdjustPoints(token: String, userId: Int, delta: Int, note: String) async throws -> AdminPointsResult {
        try await APIClient.shared.post("/api/admin/users/\(userId)/points", body: ["delta": delta, "note": note], token: token)
    }

    static func adminSetStatus(token: String, userId: Int, status: String) async throws -> AdminUser {
        try await APIClient.shared.post("/api/admin/users/\(userId)/status", body: ["status": status], token: token)
    }

    static func adminRecords(token: String, page: Int) async throws -> AdminRecordsOut {
        try await APIClient.shared.get("/api/admin/records", query: ["page": "\(page)", "page_size": "30"], token: token)
    }

    static func adminGenCodes(token: String, points: Int, count: Int, note: String) async throws -> CodeGenOut {
        try await APIClient.shared.post("/api/admin/points/codes", body: ["points": points, "count": count, "note": note], token: token)
    }

    static func adminOrders(token: String, status: String) async throws -> AdminOrdersOut {
        try await APIClient.shared.get("/api/admin/points/orders", query: ["status": status], token: token)
    }

    static func adminVerifyOrder(token: String, orderId: Int, approve: Bool, points: Int?) async throws {
        var body: [String: Any] = ["approve": approve]
        if let points = points { body["points"] = points }
        let _: MessageOut = try await APIClient.shared.post("/api/admin/points/orders/\(orderId)/verify", body: body, token: token)
    }

    static func adminLegacyPreview(token: String) async throws -> LegacyPreviewOut {
        try await APIClient.shared.get("/api/admin/legacy/preview", token: token)
    }

    static func adminLegacyOtp(token: String) async throws -> LegacyOtpOut {
        try await APIClient.shared.post("/api/admin/legacy/otp", body: [:], token: token)
    }

    static func adminLegacyExport(token: String, code: String) async throws -> LegacyExportOut {
        try await APIClient.shared.post("/api/admin/legacy/export", body: ["code": code], token: token)
    }

    static func adminPointRules(token: String) async throws -> PointsRulesOut {
        try await APIClient.shared.get("/api/admin/points/rules", token: token)
    }

    static func adminSavePointRules(token: String, rules: String, afdianUrl: String) async throws -> PointsRulesOut {
        try await APIClient.shared.post("/api/admin/points/rules", body: ["rules": rules, "afdian_url": afdianUrl], token: token)
    }
}
