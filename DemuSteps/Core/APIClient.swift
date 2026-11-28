import Foundation

struct APIError: LocalizedError {
    let message: String
    let status: Int

    var errorDescription: String? { message }
    var isUnauthorized: Bool { status == 401 }
    var isPaymentRequired: Bool { status == 402 }
}

final class APIClient {
    static let shared = APIClient()
    static let authHost = "https://account.handemu.com"
    static let stepHost = "https://step.handemu.com"

    private let session: URLSession
    private let decoder: JSONDecoder

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 70
        config.httpAdditionalHeaders = ["Accept": "application/json"]
        session = URLSession(configuration: config)

        decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
    }

    func get<T: Decodable>(_ path: String, query: [String: String]? = nil, token: String? = nil, auth: Bool = false) async throws -> T {
        try await send(path: path, method: "GET", query: query, body: nil, token: token, auth: auth)
    }

    func post<T: Decodable>(_ path: String, body: [String: Any]? = nil, token: String? = nil, auth: Bool = false) async throws -> T {
        try await send(path: path, method: "POST", query: nil, body: body, token: token, auth: auth)
    }

    func put<T: Decodable>(_ path: String, body: [String: Any]? = nil, token: String? = nil) async throws -> T {
        try await send(path: path, method: "PUT", query: nil, body: body, token: token, auth: false)
    }

    func patch<T: Decodable>(_ path: String, body: [String: Any]? = nil, token: String? = nil, auth: Bool = false) async throws -> T {
        try await send(path: path, method: "PATCH", query: nil, body: body, token: token, auth: auth)
    }

    func delete<T: Decodable>(_ path: String, token: String? = nil) async throws -> T {
        try await send(path: path, method: "DELETE", query: nil, body: nil, token: token, auth: false)
    }

    private func send<T: Decodable>(
        path: String,
        method: String,
        query: [String: String]?,
        body: [String: Any]?,
        token: String?,
        auth: Bool
    ) async throws -> T {
        let host = auth ? APIClient.authHost : APIClient.stepHost
        guard var components = URLComponents(string: host) else {
            throw APIError(message: "请求地址无效", status: 0)
        }
        components.path = path
        if let query = query, !query.isEmpty {
            components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        guard let url = components.url else {
            throw APIError(message: "请求地址无效", status: 0)
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("ios", forHTTPHeaderField: "X-Client")
        if let token = token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body = body {
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError(message: "网络错误，请检查网络后重试", status: 0)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError(message: "无响应", status: 0)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError(message: APIClient.errorMessage(from: data, status: http.statusCode), status: http.statusCode)
        }

        if T.self == MessageOut.self, data.isEmpty {
            throw APIError(message: "空响应", status: http.statusCode)
        }
        let payload = data.isEmpty ? Data("{}".utf8) : data
        do {
            return try decoder.decode(T.self, from: payload)
        } catch {
            throw APIError(message: "返回数据解析失败", status: http.statusCode)
        }
    }

    static func errorMessage(from data: Data, status: Int) -> String {
        if status == 402 { return "积分不足，请先充值" }
        guard let raw = try? JSONSerialization.jsonObject(with: data),
              let object = raw as? [String: Any],
              let detail = object["detail"] else {
            return status == 401 ? "登录已过期，请重新登录" : "请求失败（\(status)）"
        }
        if let text = detail as? String, !text.isEmpty {
            return text
        }
        if let list = detail as? [[String: Any]], let first = list.first {
            let msg = (first["msg"] as? String) ?? ""
            if msg.contains("at least"), let n = firstNumber(in: msg, after: "at least ") {
                return "内容太短，至少需要 \(n) 位"
            }
            if msg.contains("at most"), let n = firstNumber(in: msg, after: "at most ") {
                return "内容太长，最多 \(n) 位"
            }
            if msg.contains("Field required") { return "有必填项没填" }
            if msg.contains("valid integer") { return "需要填写数字" }
            if msg.contains("valid email") { return "邮箱格式不正确" }
            if msg.contains("greater than") { return "数值超出允许范围" }
            if !msg.isEmpty { return msg }
        }
        return "请求失败（\(status)）"
    }

    private static func firstNumber(in text: String, after keyword: String) -> Int? {
        guard let range = text.range(of: keyword) else { return nil }
        let digits = text[range.upperBound...].prefix { $0.isNumber }
        return Int(digits)
    }
}
