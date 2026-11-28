import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var session: Session

    @State private var items: [LogItem] = []
    @State private var total = 0
    @State private var page = 1
    @State private var loading = false

    var body: some View {
        List {
            if items.isEmpty {
                if loading {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .padding(.vertical, 12)
                } else {
                    Text("还没有刷步记录")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
            }

            ForEach(items) { log in
                row(log)
            }

            if items.count < total {
                HStack {
                    Spacer()
                    ProgressView()
                        .onAppear { Task { await loadNext() } }
                    Spacer()
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("刷步记录")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadFirst() }
    }

    private func row(_ log: LogItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(log.accountLabel ?? log.accountName ?? "账号")
                    .font(.system(size: 14, weight: .medium))
                Spacer()
                Text(log.success ? "成功" : "失败")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(log.success ? .green : .red)
            }
            HStack(spacing: 8) {
                Text("\(log.steps) 步")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Text(sourceName(log.source))
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(Capsule())
                Spacer()
                Text(shortTime(log.createdAt))
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            if !log.message.isEmpty {
                Text(log.message)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 3)
    }

    private func sourceName(_ source: String) -> String {
        switch source {
        case "manual": return "手动"
        case "batch": return "批量"
        case "shortcut": return "快捷指令"
        case "cron", "automation": return "自动"
        case "web": return "网页"
        default: return source
        }
    }

    private func shortTime(_ raw: String?) -> String {
        guard let raw = raw else { return "" }
        return String(raw.prefix(16)).replacingOccurrences(of: "T", with: " ")
    }

    private func loadFirst() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let out = try await session.loadHistory(page: 1)
            items = out.items
            total = out.total
            page = out.page
        } catch {
            session.alertText = (error as? APIError)?.message ?? "加载失败"
        }
    }

    private func loadNext() async {
        guard !loading, items.count < total else { return }
        loading = true
        defer { loading = false }
        do {
            let out = try await session.loadHistory(page: page + 1)
            items.append(contentsOf: out.items)
            total = out.total
            page = out.page
        } catch {
            session.alertText = (error as? APIError)?.message ?? "加载失败"
        }
    }
}
