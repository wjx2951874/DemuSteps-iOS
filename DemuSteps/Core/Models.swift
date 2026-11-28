import Foundation

// 字段命名跟后端 snake_case 对齐，解码器统一用 .convertFromSnakeCase。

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
    let ruleName: String?
    let createdAt: String?
}

struct HistoryOut: Decodable {
    let total: Int
    let page: Int
    let pageSize: Int
    let items: [LogItem]
}

struct PointsOut: Decodable {
    let points: Int
    let totalRecharged: Int?
    let usedToday: Int?
    let dailyFee: Int?
}
