import Foundation

struct APIError: LocalizedError {
    let message: String
    let status: Int

    var errorDescription: String? { message }
    var isUnauthorized: Bool { status == 401 }
}

/// 极薄的 HTTP 层：拼 URL、发请求、把 FastAPI 的错误体翻成人话。
/// 业务全在后端（step.handemu.com），Zepp 凭据永远不进客户端。
final class APIClient {
    static let shared = APIClient()

    private let authHost = "https://account.handemu.com"
    private let stepHost = "https://step.handemu.com"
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

    func get<T: Decodable>(_ path: String, token: String? = nil, auth: Bool = false) async throws -> T {
        try await send(path: path, method: "GET", body: nil, token: token, auth: auth)
    }

    func post<T: Decodable>(_ path: String, body: [String: Any]? = nil, token: String? = nil, auth: Bool = false) async throws -> T {
        try await send(path: path, method: "POST", body: body, token: token, auth: auth)
    }

    private func send<T: Decodable>(
        path: String,
        method: String,
        body: [String: Any]?,
        token: String?,
        auth: Bool
    ) async throws -> T {
        let host = auth ? authHost : stepHost
        guard let url = URL(string: path, relativeTo: URL(string: host)) else {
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
            throw APIError(message: APIClient.errorMessage(from: data), status: http.statusCode)
        }

        let payload = data.isEmpty ? Data("{}".utf8) : data
        do {
            return try decoder.decode(T.self, from: payload)
        } catch {
            throw APIError(message: "返回数据解析失败", status: http.statusCode)
        }
    }

    /// FastAPI 的 detail 可能是字符串，也可能是 [{msg, loc}] 数组。
    static func errorMessage(from data: Data) -> String {
        guard let raw = try? JSONSerialization.jsonObject(with: data),
              let object = raw as? [String: Any],
              let detail = object["detail"] else {
            return "请求失败"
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
            if msg.contains("greater than") { return "数值超出允许范围" }
            if !msg.isEmpty { return msg }
        }
        return "请求失败"
    }

    private static func firstNumber(in text: String, after keyword: String) -> Int? {
        guard let range = text.range(of: keyword) else { return nil }
        let digits = text[range.upperBound...].prefix { $0.isNumber }
        return Int(digits)
    }
}
