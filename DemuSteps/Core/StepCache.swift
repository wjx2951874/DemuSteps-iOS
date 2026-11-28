import Foundation

/// 账号列表本地缓存：切 Tab 重建时先渲染上次数据，避免"闪空"（对齐安卓 Store.accountsCache）。
enum StepCache {
    private static let key = "demu.accounts.cache"

    static func load() -> [AccountOut] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([AccountOut].self, from: data)) ?? []
    }

    static func save(_ accounts: [AccountOut]) {
        guard let data = try? JSONEncoder().encode(accounts) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
