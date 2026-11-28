import SwiftUI

struct StepTabView: View {
    @EnvironmentObject private var session: Session

    @State private var accounts: [AccountOut] = StepCache.load()
    @State private var points: PointsOut?
    @State private var loading = false
    @State private var route: SheetRoute?
    @State private var pendingDelete: AccountOut?

    /// 一个 enum 管全部弹层：同一视图叠多个 .sheet 在部分系统上会失效。
    private enum SheetRoute: Identifiable {
        case add
        case edit(AccountOut)
        case run(AccountOut)
        case batch
        case record(AccountOut)

        var id: String {
            switch self {
            case .add: return "add"
            case .edit(let account): return "edit-\(account.id)"
            case .run(let account): return "run-\(account.id)"
            case .batch: return "batch"
            case .record(let account): return "record-\(account.id)"
            }
        }
    }

    var body: some View {
        NavigationView {
            List {
                accountsSection
                moreSection
            }
            .listStyle(.insetGrouped)
            .refreshable { await reload() }
            .navigationTitle("刷步")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 14) {
                        NavigationLink(destination: RecordsView()) {
                            Image(systemName: "info.circle")
                        }
                        Button {
                            route = .add
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .alert("删除账号", isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            )) {
                Button("取消", role: .cancel) { pendingDelete = nil }
                Button("删除", role: .destructive) {
                    if let target = pendingDelete { delete(target) }
                    pendingDelete = nil
                }
            } message: {
                Text("删除后该账号的刷步记录一并移除，关联的自动化规则也会失去这个账号。")
            }
            .sheet(item: $route) { sheetRoute in
                switch sheetRoute {
                case .add:
                    AccountEditorView(account: nil) { await reload() }
                        .environmentObject(session)
                case .edit(let account):
                    AccountEditorView(account: account) { await reload() }
                        .environmentObject(session)
                case .run(let account):
                    RunSheet(account: account, hint: singleHint(for: account)) { await reload() }
                        .environmentObject(session)
                case .batch:
                    BatchSheet(accounts: accounts, hint: batchHint) { await reload() }
                        .environmentObject(session)
                case .record(let account):
                    NavigationView {
                        RecordsView(defaultAccountId: account.id)
                            .environmentObject(session)
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("关闭") { route = nil }
                                }
                            }
                    }
                    .navigationViewStyle(StackNavigationViewStyle())
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .task { await reload() }
    }

    // MARK: - 账户区

    private var accountsSection: some View {
        Section {
            if accounts.isEmpty && !loading {
                emptyCard
            }
            ForEach(accounts) { account in
                accountCard(account)
                    // iOS 惯例：从右往左滑出操作；全滑到底直接触发删除（仍会二次确认）
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            pendingDelete = account
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                        Button {
                            route = .record(account)
                        } label: {
                            Label("记录", systemImage: "clock.arrow.circlepath")
                        }
                        .tint(Theme.accent)
                        Button {
                            route = .edit(account)
                        } label: {
                            Label("编辑", systemImage: "square.and.pencil")
                        }
                        .tint(.orange)
                    }
            }
        } header: {
            HStack(spacing: 8) {
                Text("Zepp Life 账户（\(accounts.count)）")
                Spacer()
                if accounts.count > 1 {
                    Button("全部刷步") {
                        route = .batch
                    }
                    .font(.system(size: 13, weight: .medium))
                    .buttonStyle(.borderless)
                }
            }
        } footer: {
            Text("点卡片直接刷这个号；左滑出编辑 / 记录 / 删除，长按同样是这组操作")
        }
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            RunIcon()
                .opacity(0.5)
            Text(session.isLoggedIn ? "还没有 Zepp 账户" : "登录 Demu 账户后即可添加 Zepp 账号并刷步")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("添加账户") { route = .add }
                .font(.system(size: 14, weight: .semibold))
                .disabled(!session.isLoggedIn)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private func accountCard(_ account: AccountOut) -> some View {
        HStack(spacing: 12) {
            avatar(account)

            VStack(alignment: .leading, spacing: 3) {
                Text(displayName(account))
                    .font(.system(size: 16, weight: .medium))
                Text(account.account)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Text(subtitle(account))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary.opacity(0.75))
            }

            Spacer()

            Button {
                startRun(account)
            } label: {
                Text("刷步")
                    .font(.system(size: 13, weight: .medium))
                    .frame(minWidth: 58, minHeight: 30)
                    .foregroundColor(Theme.accent)
                    .background(Theme.accent.opacity(0.12))
                    .clipShape(Capsule())
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture { startRun(account) }
        .contextMenu {
            Button {
                route = .edit(account)
            } label: {
                Label("编辑账户", systemImage: "square.and.pencil")
            }
            Button {
                route = .record(account)
            } label: {
                Label("刷步记录", systemImage: "clock.arrow.circlepath")
            }
            Button(role: .destructive) {
                pendingDelete = account
            } label: {
                Label("删除账号", systemImage: "trash")
            }
        }
    }

    private func avatar(_ account: AccountOut) -> some View {
        Text(String(displayName(account).prefix(1)))
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(.secondary)
            .frame(width: 40, height: 40)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(Circle())
    }

    private func displayName(_ account: AccountOut) -> String {
        if let note = account.note, !note.isEmpty { return note }
        return account.account
    }

    private func subtitle(_ account: AccountOut) -> String {
        var text = "\(account.randomMin)~\(account.randomMax) 步"
        if let used = usage(account)?.used, used > 0 {
            text += " · 今日 \(used) 次"
        }
        return text
    }

    private func usage(_ account: AccountOut) -> AccountUsageOut? {
        points?.accountUsage?.first { $0.id == account.id }
    }

    // MARK: - 更多

    private var moreSection: some View {
        Section {
            NavigationLink(destination: RecordsView()) {
                HStack(spacing: 12) {
                    Image(systemName: "clock.arrow.circlepath")
                        .frame(width: 22)
                        .foregroundColor(Theme.accent)
                    Text("刷步记录")
                    Spacer()
                }
            }
            NavigationLink(destination: PointsView()) {
                HStack(spacing: 12) {
                    PaidIcon(color: Theme.accent).frame(width: 22)
                    Text("积分中心")
                    Spacer()
                    if let points = points {
                        Text("\(points.points)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        } header: {
            Text("更多")
        }
    }

    // MARK: - 动作

    private func startRun(_ account: AccountOut) {
        route = .run(account)
    }

    private func reload() async {
        guard session.isLoggedIn else {
            accounts = []
            StepCache.clear()
            return
        }
        loading = accounts.isEmpty
        do {
            let token = try session.requireToken()
            let out = try await API.accounts(token: token)
            accounts = out.items
            StepCache.save(out.items)
            points = try? await API.points(token: token)
        } catch {
            if let api = error as? APIError, api.isUnauthorized {
                session.handleUnauthorized()
            } else if accounts.isEmpty {
                session.present(error)
            }
            // 有缓存时静默保持展示，不弹网错打扰（对齐安卓）
        }
        loading = false
    }

    private func delete(_ account: AccountOut) {
        Task {
            do {
                let token = try session.requireToken()
                try await API.deleteAccount(token: token, id: account.id)
                await reload()
            } catch {
                session.present(error)
            }
        }
    }

    // MARK: - 积分提示

    private var batchHint: String {
        guard let points = points else { return "每日 25 次免费，超出按积分规则计" }
        let usage = points.accountUsage ?? []
        let suffix = " · 余额 \(points.points)"
        guard !usage.isEmpty else {
            return "今日第 \((points.usedToday ?? 0) + 1) 次" + suffix
        }
        let total = usage.map { $0.nextDue }.reduce(0, +)
        let minNo = usage.map { $0.nextNo }.min() ?? 1
        let maxNo = usage.map { $0.nextNo }.max() ?? 1
        let dueText = total > 0 ? "合计扣 \(total) 积分" : "本次不扣积分"
        return "共 \(usage.count) 个账号，今日第 \(minNo)~\(maxNo) 次 · \(dueText)" + suffix
    }

    private func singleHint(for account: AccountOut) -> String {
        guard let points = points else { return "每日 25 次免费，超出按积分规则计" }
        let suffix = " · 余额 \(points.points)"
        guard let usage = usage(account) else {
            return "今日第 \((points.usedToday ?? 0) + 1) 次" + suffix
        }
        let dueText: String
        if usage.withinFreeDays {
            dueText = "本次扣 \(usage.nextDue) 积分（累计已付 \(usage.dailyFeePaid)/10 积分，满分后免日费）"
        } else if usage.nextNo <= usage.freeRequests {
            dueText = "25 次内免费，本次不扣积分"
        } else if usage.nextDue <= 0 {
            dueText = "本档费用已扣过，本次不扣积分"
        } else {
            dueText = "本次扣 \(usage.nextDue) 积分"
        }
        return "今日第 \(usage.nextNo) 次 · \(dueText)" + suffix
    }
}
