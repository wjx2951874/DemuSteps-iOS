import SwiftUI

struct StepTabView: View {
    @EnvironmentObject private var session: Session

    @State private var accounts: [AccountOut] = []
    @State private var points: PointsOut?
    @State private var batchSteps = "15000"
    @State private var loading = false
    @State private var busyMessage: String?
    @State private var errorText: String?
    @State private var runTarget: AccountOut?
    @State private var editing: AccountOut?
    @State private var showAdd = false

    var body: some View {
        NavigationView {
            List {
                if !session.isLoggedIn {
                    Section {
                        EmptyHint(icon: "person.crop.circle.badge.exclamationmark",
                                  title: "未登录",
                                  subtitle: "回到登录页登录 Demu 账户后可添加 Zepp 账号并刷步")
                    }
                } else {
                    batchSection
                    accountsSection
                    recordsSection
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("刷步")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) {
                AccountEditorView(account: nil) { await reload() }
                    .environmentObject(session)
            }
            .sheet(item: $editing) { account in
                AccountEditorView(account: account) { await reload() }
                    .environmentObject(session)
            }
            .sheet(item: $runTarget) { account in
                RunSheet(account: account, hint: singleHint(for: account)) { await reload() }
                    .environmentObject(session)
            }
            .overlay {
                if let message = busyMessage {
                    ProgressOverlay(title: "正在刷步", message: message)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .task { await reload() }
    }

    // MARK: - 分区

    private var batchSection: some View {
        Section {
            HStack {
                TextField("目标步数（1000 ~ 98800）", text: $batchSteps)
                    .keyboardType(.numberPad)
                Text("步").font(.footnote).foregroundColor(.secondary)
            }
            Button {
                runBatch()
            } label: {
                HStack {
                    Spacer()
                    Text("全部刷步").fontWeight(.semibold)
                    Spacer()
                }
            }
            .disabled(accounts.isEmpty || busyMessage != nil)
        } header: {
            Text("批量刷步")
        } footer: {
            Text(accounts.isEmpty ? "先添加 Zepp 账户" : batchHint)
        }
    }

    private var accountsSection: some View {
        Section {
            if accounts.isEmpty {
                EmptyHint(icon: "person.badge.plus",
                          title: "还没有 Zepp 账户",
                          subtitle: "点右上角 + 添加，添加前会验证一次账号密码")
            }
            ForEach(accounts) { account in
                accountRow(account)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            delete(account)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                        Button {
                            editing = account
                        } label: {
                            Label("编辑", systemImage: "square.and.pencil")
                        }
                        .tint(Theme.accent)
                    }
            }
        } header: {
            HStack {
                Text("Zepp 账户")
                Spacer()
                Text("\(accounts.count) 个")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
        } footer: {
            Text("点卡片编辑备注与随机范围；右侧「刷步」按当前模式提交")
        }
    }

    private var recordsSection: some View {
        Section {
            NavigationLink(destination: RecordsView()) {
                HStack(spacing: 12) {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundColor(Theme.accent)
                    Text("刷步记录")
                    Spacer()
                }
            }
            NavigationLink(destination: PointsView()) {
                HStack(spacing: 12) {
                    PaidIcon(color: Theme.accent)
                    Text("积分中心")
                    Spacer()
                    if let points = points {
                        Text("\(points.points)")
                            .foregroundColor(.secondary)
                    }
                }
            }
        } header: {
            Text("更多")
        }
    }

    private func accountRow(_ account: AccountOut) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(account.title)
                    .font(.system(size: 16, weight: .medium))
                Text("\(account.account) · 随机 \(account.randomMin)~\(account.randomMax)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture { editing = account }

            Spacer()

            Button {
                runTarget = account
            } label: {
                Text("刷步")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .foregroundColor(Theme.accent)
                    .background(Theme.accent.opacity(0.12))
                    .clipShape(Capsule())
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 2)
    }

    // MARK: - 数据

    private func reload() async {
        guard session.isLoggedIn else { return }
        loading = true
        defer { loading = false }
        do {
            let token = try session.requireToken()
            let accountOut = try await API.accounts(token: token)
            accounts = accountOut.items
            points = try? await API.points(token: token)
        } catch {
            if let api = error as? APIError, api.isUnauthorized {
                session.handleUnauthorized()
            } else {
                errorText = (error as? APIError)?.message
            }
        }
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

    private func runBatch() {
        guard let steps = Int(batchSteps), steps >= 1000, steps <= 98800 else {
            session.alertText = "请输入 1000 ~ 98800 之间的步数"
            return
        }
        busyMessage = "正在为 \(accounts.count) 个账号刷步…"
        Task {
            defer { busyMessage = nil }
            do {
                let token = try session.requireToken()
                let out = try await API.runBatch(token: token, steps: steps)
                session.alertText = "成功 \(out.okCount) 个 · 失败 \(out.failCount) 个 · 各 \(steps) 步"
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
        guard let usage = (points.accountUsage ?? []).first(where: { $0.id == account.id }) else {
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
