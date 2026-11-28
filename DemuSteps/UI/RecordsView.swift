import SwiftUI

struct RecordsView: View {
    @EnvironmentObject private var session: Session

    init(defaultAccountId: Int? = nil, defaultSource: String = "all") {
        _accountId = State(initialValue: defaultAccountId)
        _source = State(initialValue: defaultSource)
    }

    @State private var items: [LogItem] = []
    @State private var total = 0
    @State private var page = 1
    @State private var loading = false
    @State private var accounts: [AccountOut] = []
    @State private var source = "all"
    @State private var days = 0
    @State private var accountId: Int?
    @State private var selected: LogItem?

    private let sources = [("all", "全部"), ("manual", "手动"), ("batch", "批量"), ("cron", "自动化"), ("shortcut", "快捷"), ("web", "网页")]

    var body: some View {
        List {
            Section {
                Picker("来源", selection: $source) {
                    ForEach(sources, id: \.0) { item in
                        Text(item.1).tag(item.0)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))

                Picker("时间", selection: $days) {
                    Text("全部时间").tag(0)
                    Text("近 7 天").tag(7)
                    Text("近 30 天").tag(30)
                }

                Picker("账户", selection: $accountId) {
                    Text("全部账户").tag(Int?.none)
                    ForEach(accounts) { account in
                        Text(account.title).tag(Int?.some(account.id))
                    }
                }
            } header: {
                Text("筛选")
            }

            Section {
                if items.isEmpty && !loading {
                    EmptyHint(icon: "tray",
                              title: "没有符合条件的记录",
                              subtitle: "换个筛选条件试试，或先刷一次步")
                }
                ForEach(items) { log in
                    row(log)
                        .contentShape(Rectangle())
                        .onTapGesture { selected = log }
                }
                if items.count < total {
                    Button {
                        loadMore()
                    } label: {
                        HStack {
                            Spacer()
                            if loading { ProgressView() } else { Text("加载更早的记录") }
                            Spacer()
                        }
                    }
                }
            } header: {
                HStack {
                    Text("记录")
                    Spacer()
                    Text("共 \(total) 条").font(.caption).foregroundColor(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("刷步记录")
        .navigationBarTitleDisplayMode(.inline)
        .task { await first() }
        .onChange(of: source) { _ in Task { await first() } }
        .onChange(of: days) { _ in Task { await first() } }
        .onChange(of: accountId) { _ in Task { await first() } }
        .sheet(item: $selected) { log in
            RecordDetailView(log: log)
                .environmentObject(session)
        }
    }

    private func row(_ log: LogItem) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(log.success ? Theme.success : Theme.danger)
                .frame(width: 3, height: 36)

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(log.accountLabel ?? log.accountName ?? "账号")
                        .font(.system(size: 15, weight: .medium))
                    Spacer()
                    Text("\(log.steps) 步")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(log.success ? .primary : .secondary)
                }
                HStack(spacing: 6) {
                    Text(sourceName(log.source))
                        .font(.system(size: 10, weight: .medium))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    if let ruleName = log.ruleName, !ruleName.isEmpty {
                        Text(ruleName)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text(Fmt.short(log.createdAt))
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func sourceName(_ source: String) -> String {
        switch source {
        case "manual": return "手动"
        case "batch": return "批量"
        case "shortcut": return "快捷"
        case "cron", "automation": return "自动化"
        case "web": return "网页"
        default: return source
        }
    }

    private func first() async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let token = try session.requireToken()
            if accounts.isEmpty {
                accounts = (try? await API.accounts(token: token))?.items ?? []
            }
            let out = try await API.history(
                token: token,
                page: 1,
                source: source == "all" ? nil : source,
                accountId: accountId,
                days: days == 0 ? nil : days
            )
            items = out.items
            total = out.total
            page = out.page
        } catch {
            session.present(error)
        }
    }

    private func loadMore() {
        guard !loading else { return }
        loading = true
        Task {
            defer { loading = false }
            do {
                let token = try session.requireToken()
                let out = try await API.history(
                    token: token,
                    page: page + 1,
                    source: source == "all" ? nil : source,
                    accountId: accountId,
                    days: days == 0 ? nil : days
                )
                items.append(contentsOf: out.items)
                total = out.total
                page = out.page
            } catch {
                session.present(error)
            }
        }
    }
}

struct RecordDetailView: View {
    let log: LogItem
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section {
                    KeyValueRow(title: "结果", value: log.success ? "刷步成功" : "刷步失败")
                    KeyValueRow(title: "步数", value: "\(log.steps) 步")
                    KeyValueRow(title: "执行时间", value: Fmt.short(log.createdAt))
                    KeyValueRow(title: "来源", value: log.source)
                }
                Section {
                    KeyValueRow(title: "账户名", value: log.accountLabel ?? log.accountName ?? "-")
                    if let ruleName = log.ruleName, !ruleName.isEmpty {
                        KeyValueRow(title: "执行规则", value: ruleName)
                    }
                }
                if !log.message.isEmpty {
                    Section {
                        Text(log.message).font(.footnote)
                    } header: {
                        Text(log.success ? "返回信息" : "失败原因")
                    }
                }
            }
            .navigationTitle("记录明细")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
