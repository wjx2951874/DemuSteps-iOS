import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var session: Session
    @State private var batchSteps = "20000"
    @State private var showAddAccount = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    profileCard
                    batchCard
                    accountsSection
                    NavigationLink(destination: HistoryView()) {
                        historyRow
                    }
                    Button(action: { session.logout() }) {
                        logoutRow
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Demu 刷步")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showAddAccount = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddAccount) {
                AddAccountView()
                    .environmentObject(session)
            }
            .alert("提示", isPresented: alertBinding) {
                Button("好", role: .cancel) { session.alertText = nil }
            } message: {
                Text(session.alertText ?? "")
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - 卡片

    private var profileCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(0.14))
                    .frame(width: 46, height: 46)
                Text(initial)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(session.me?.displayName ?? "Demu 用户")
                    .font(.system(size: 15, weight: .semibold))
                Text(session.me?.email ?? "加载中…")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(session.points.map { "\($0)" } ?? "—")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Theme.accent)
                Text("积分")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
        .card()
    }

    private var batchCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("批量刷步")
                .font(.system(size: 15, weight: .semibold))
            Text("对全部 Zepp 账号提交同一个步数")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            HStack(spacing: 10) {
                TextField("步数", text: $batchSteps)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                Button {
                    runBatch()
                } label: {
                    Text("全部刷步")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(session.busy || session.accounts.isEmpty)
            }
        }
        .card()
    }

    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Zepp 账号")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Text("\(session.accounts.count)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 4)

            if session.accounts.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 24))
                        .foregroundColor(.secondary)
                    Text("还没有绑定 Zepp 账号")
                        .font(.system(size: 14, weight: .medium))
                    Text("点右上角 + 添加，账号密码只存在服务端")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 16)
                .card()
            } else {
                ForEach(session.accounts) { account in
                    AccountCard(account: account)
                }
            }
        }
    }

    private var historyRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "clock.arrow.circlepath")
                .foregroundColor(Theme.accent)
            Text("刷步记录")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.secondary)
        }
        .card()
    }

    private var logoutRow: some View {
        HStack {
            Image(systemName: "rectangle.portrait.and.arrow.right")
            Text("退出登录")
            Spacer()
        }
        .font(.system(size: 15, weight: .medium))
        .foregroundColor(.red)
        .card()
    }

    // MARK: - 动作

    private var initial: String {
        let name = session.me?.displayName ?? "D"
        return String(name.prefix(1)).uppercased()
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { session.alertText != nil },
            set: { if !$0 { session.alertText = nil } }
        )
    }

    private func runBatch() {
        let steps = Int(batchSteps) ?? 0
        guard steps >= 1000 else {
            session.alertText = "步数至少 1000"
            return
        }
        Task {
            let result = await session.runBatch(steps: steps)
            session.alertText = result
        }
    }
}

struct AccountCard: View {
    let account: AccountOut
    @EnvironmentObject private var session: Session
    @State private var stepsText = "15000"
    @State private var randomMode = false
    @State private var working = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(account.title)
                        .font(.system(size: 15, weight: .semibold))
                    Text(account.account)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(randomMode ? "\(account.randomMin)–\(account.randomMax)" : "固定")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Theme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.accent.opacity(0.12))
                    .clipShape(Capsule())
            }

            Picker("模式", selection: $randomMode) {
                Text("固定步数").tag(false)
                Text("随机").tag(true)
            }
            .pickerStyle(.segmented)

            HStack(spacing: 10) {
                TextField("步数（1000–98800）", text: $stepsText)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .disabled(randomMode)
                    .opacity(randomMode ? 0.45 : 1)

                Button {
                    submit()
                } label: {
                    Group {
                        if working {
                            ProgressView()
                        } else {
                            Text("刷步")
                                .font(.system(size: 14, weight: .semibold))
                        }
                    }
                    .frame(minWidth: 54)
                }
                .buttonStyle(.borderedProminent)
                .disabled(working)
            }
        }
        .card()
    }

    private func submit() {
        working = true
        let steps = Int(stepsText)
        Task {
            let result = await session.runSingle(
                account: account,
                mode: randomMode ? "random" : "fixed",
                steps: randomMode ? nil : steps
            )
            working = false
            session.alertText = result
        }
    }
}
