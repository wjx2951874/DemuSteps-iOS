import Foundation

// MARK: - 账户

struct TokenOut: Decodable {
    let token: String
    let email: String?
    let username: String?
    let nickname: String?
}

struct MeOut: Decodable {
    let id: Int
    let email: String
    let username: String?
    let nickname: String?
    let emailVerified: Bool?
    let isAdmin: Bool?
    let avatar: String?

    var displayName: String {
        if let nickname = nickname, !nickname.isEmpty { return nickname }
        if let username = username, !username.isEmpty { return username }
        return email
    }
}

struct PasswordChangeOut: Decodable {
    let token: String
    let email: String?
    let message: String?
}

// MARK: - Zepp 账号

struct AccountOut: Decodable, Identifiable {
    let id: Int
    let account: String
    let note: String?
    let randomMin: Int
    let randomMax: Int

    var title: String {
        if let note = note, !note.isEmpty { return note }
        return "账号 \(id)"
    }
}

struct AccountListOut: Decodable {
    let items: [AccountOut]
}

// MARK: - 刷步

struct SingleStepOut: Decodable {
    let ok: Bool
    let steps: Int
    let account: String?
    let message: String
}

struct BatchResult: Decodable {
    let accountId: Int
    let account: String
    let ok: Bool
    let steps: Int
    let message: String
}

struct BatchOut: Decodable {
    let okCount: Int
    let failCount: Int
    let results: [BatchResult]
}

struct LogItem: Decodable, Identifiable {
    let id: Int
    let accountId: Int?
    let accountLabel: String?
    let accountName: String?
    let steps: Int
    let success: Bool
    let source: String
    let message: String
    let ruleId: Int?
    let ruleName: String?
    let createdAt: String?
}

struct HistoryOut: Decodable {
    let total: Int
    let page: Int
    let pageSize: Int
    let items: [LogItem]
}

// MARK: - 自动化规则

struct PerAccountStep: Decodable {
    let mode: String?
    let steps: Int?
    let randomMin: Int?
    let randomMax: Int?
}

struct RuleSlot: Decodable {
    let t: String
    let window: Int?
    let stages: Int?
    let gap: Int?
    let steps: Int?
}

struct RuleOut: Decodable, Identifiable {
    let id: Int
    let name: String
    let enabled: Bool
    let frequency: String
    let weekdays: [Int]?
    let dates: [String]?
    let hour: Int
    let minute: Int
    let accountIds: [Int]
    let stepMode: String
    let fixedSteps: Int
    let randomMin: Int
    let randomMax: Int
    let perAccount: [String: PerAccountStep]?
    let slots: [RuleSlot]?
    let retryCount: Int
    let retryGap: Int
    let staggerSeconds: Int
    let skipDone: Bool
    let everyNDays: Int
    let anchorDate: String?
    let monthlyDays: [Int]?
}

struct RuleListOut: Decodable {
    let items: [RuleOut]
}

// MARK: - 积分

struct AccountUsageOut: Decodable, Identifiable {
    let id: Int
    let label: String
    let used: Int
    let nextNo: Int
    let dailyDue: Int
    let tierDue: Int
    let nextDue: Int
    let freeRequests: Int
    let withinFreeDays: Bool
    let dailyFeePaid: Int
}

struct PointsOut: Decodable {
    let points: Int
    let totalRecharged: Int?
    let trialGranted: Bool?
    let usedToday: Int?
    let totalUsed: Int?
    let dailyFeePending: Bool?
    let dailyFeePendingIds: [Int]?
    let dailyFee: Int?
    let accountUsage: [AccountUsageOut]?
    let rechargeCode: String?
    let bindEmail: String?
}

struct PointsRulesOut: Decodable {
    let rules: String?
    let legacyPoints: Int?
    let afdianUrl: String?
}

struct PointLogItem: Decodable, Identifiable {
    var id: String { "\(createdAt ?? "")-\(ref ?? "")-\(delta)" }
    let delta: Int
    let reason: String
    let ref: String?
    let createdAt: String?
}

struct PointLogsOut: Decodable {
    let items: [PointLogItem]
}

struct RedeemOut: Decodable {
    let ok: Bool?
    let message: String?
    let points: Int?
}

struct OrderSubmitOut: Decodable {
    let ok: Bool?
    let message: String?
    let orderId: Int?
    let status: String?
}

struct MyOrder: Decodable, Identifiable {
    let id: Int
    let orderNo: String
    let platform: String?
    let amountCny: Double?
    let points: Int?
    let status: String?
    let remark: String?
    let createdAt: String?
}

struct MyOrdersOut: Decodable {
    let items: [MyOrder]
}

struct LegacyClaimOut: Decodable {
    let ok: Bool?
    let points: Int?
    let balance: Int?
    let message: String?
}

struct LegacyClaimItem: Decodable, Identifiable {
    var id: String { orderNo }
    let orderNo: String
    let points: Int?
    let claimedAt: String?
    let code: String?
}

struct LegacyMineOut: Decodable {
    let items: [LegacyClaimItem]
}

// MARK: - 管理后台

struct AdminStats: Decodable {
    let totalUsers: Int
    let adminUsers: Int
    let totalExec: Int
    let todayExec: Int
    let successExec: Int
    let totalPoints: Int
}

struct AdminUser: Decodable, Identifiable {
    let id: Int
    let email: String
    let nickname: String?
    let isAdmin: Bool?
    let status: String?
    let points: Int?
    let execCount: Int?
    let createdAt: String?
}

struct AdminUsersOut: Decodable {
    let items: [AdminUser]
    let total: Int
}

struct AdminRecord: Decodable, Identifiable {
    let id: Int
    let email: String?
    let accountLabel: String?
    let steps: Int
    let success: Bool
    let source: String
    let ruleName: String?
    let message: String?
    let createdAt: String?
}

struct AdminRecordsOut: Decodable {
    let items: [AdminRecord]
    let total: Int
}

struct CodeGenOut: Decodable {
    let codes: [String]
    let points: Int
}

struct AdminOrder: Decodable, Identifiable {
    let id: Int
    let orderNo: String
    let userId: Int?
    let platform: String?
    let amountCny: Double?
    let points: Int?
    let status: String?
    let createdAt: String?
}

struct AdminOrdersOut: Decodable {
    let items: [AdminOrder]
}

struct LegacyAdminRow: Decodable, Identifiable {
    var id: String { orderNo }
    let orderNo: String
    let amountCny: Double?
    let points: Int?
    let claimed: Bool?
    let claimedBy: Int?
    let claimedAt: String?
}

struct LegacyPreviewOut: Decodable {
    let total: Int
    let claimed: Int
    let unclaimed: Int
    let pointsPending: Int
    let pointsIssued: Int
    let sample: [LegacyAdminRow]?
    let hint: String?
}

struct LegacyOtpOut: Decodable {
    let ok: Bool?
    let sentTo: String?
    let expiresIn: Int?
}

struct LegacyExportOut: Decodable {
    let ok: Bool?
    let count: Int?
    let items: [LegacyAdminRow]?
}

struct AdminPointLog: Decodable, Identifiable {
    var id: String { "\(createdAt ?? "")-\(ref ?? "")" }
    let delta: Int
    let reason: String
    let ref: String?
    let createdAt: String?
}

struct AdminRedeemLog: Decodable, Identifiable {
    var id: String { code }
    let code: String
    let points: Int
    let note: String?
    let usedAt: String?
}

struct AdminOrderLog: Decodable, Identifiable {
    var id: String { orderNo }
    let orderNo: String
    let points: Int
    let status: String
    let amountCny: Double?
    let createdAt: String?
}

struct AdminUserPoints: Decodable {
    let points: Int
    let totalRecharged: Int?
    let logs: [AdminPointLog]?
    let codes: [AdminRedeemLog]?
    let orders: [AdminOrderLog]?
}

struct AdminPointsResult: Decodable {
    let points: Int
    let delta: Int
}

struct MessageOut: Decodable {
    let message: String?
}
