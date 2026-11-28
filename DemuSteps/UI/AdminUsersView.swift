import SwiftUI

struct AdminUsersView: View {
    @EnvironmentObject private var session: Session

    @State private var users: [AdminUser] = []
    @State private var total = 0
    @State private var page = 1
    @State private var query = ""
    @State private var loading = false

    var body: some View {
        List {
            Section {
                TextField("搜索邮箱 / 昵称", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .onSubmit { Task { await search(page: 1) } }
            }

            Section {
                if users.isEmpty && !loading {
                    EmptyHint(icon: "person.2",
                              title: query.isEmpty ? "没有用户" : "没有匹配的用户",
                              subtitle: "换个关键词试试")
                }
                ForEach(users) { user in
                    NavigationLink(destination: AdminUserDetailView(user: user, onChanged: { await search(page: 1) })) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(user.nickname?.isEmpty == false ? user.nickname! : user.email)
                                    .font(.system(size: 15, weight: .medium))
                                    .lineLimit(1)
                                if user.isAdmin == true {
                                    StateBadge(text: "管理员", color: Theme.accent)
                                }
                                if user.status == "banned" {
                                    StateBadge(text: "已封禁", color: Theme.danger)
                                }
                            }
                            Text(user.email)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            HStack {
                                Text("积分 \(user.points ?? 0)")
                                Text("执行 \(user.execCount ?? 0)")
                                Spacer()
                                Text("ID \(user.id)")
                            }
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
                if users.count < total {
                    Button("加载更多") { Task { await search(page: page + 1) } }
                }
            } header: {
                HStack {
                    Text("用户")
                    Spacer()
                    Text("共 \(total)").font(.caption).foregroundColor(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("用户管理")
        .navigationBarTitleDisplayMode(.inline)
        .task { await search(page: 1) }
        .refreshable { await search(page: 1) }
    }

    private func search(page target: Int) async {
        guard !loading else { return }
        loading = true
        do {
            let token = try session.requireToken()
            let out = try await API.adminUsers(token: token, query: query, page: target)
            if target == 1 { users = out.items } else { users.append(contentsOf: out.items) }
            total = out.total
            page = target
        } catch {
            session.present(error)
        }
        loading = false
    }
}

struct AdminUserDetailView: View {
    let user: AdminUser
    let onChanged: () async -> Void

    @EnvironmentObject private var session: Session
    @State private var email = ""
    @State private var password = ""
    @State private var delta = ""
    @State private var note = ""
    @State private var role = false
    @State private var status = "active"
    @State private var points: AdminUserPoints?
    @State private var working = false
    @State private var ready = false

    var body: some View {
        Form {
            Section {
                KeyValueRow(title: "用户 ID", value: "\(user.id)")
                KeyValueRow(title: "邮箱", value: user.email)
                KeyValueRow(title: "昵称", value: user.nickname ?? "-")
                KeyValueRow(title: "注册时间", value: Fmt.short(user.createdAt))
                KeyValueRow(title: "执行次数", value: "\(user.execCount ?? 0)")
                KeyValueRow(title: "当前积分", value: "\(points?.points ?? user.points ?? 0)")
            } header: {
                Text("基本信息")
            }

            Section {
                Toggle("管理员权限", isOn: $role)
                    .onChange(of: role) { value in if ready { setRole(value) } }
                Picker("账号状态", selection: $status) {
                    Text("正常").tag("active")
                    Text("封禁").tag("banned")
                }
                .onChange(of: status) { value in if ready { setStatus(value) } }
            } header: {
                Text("权限与状态")
            } footer: {
                Text("封禁后用户无法登录与调用接口，已执行的自动化规则也会跳过")
            }

            Section {
                TextField("新邮箱", text: $email)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                Button("更新邮箱") { setEmail() }
                    .disabled(email.isEmpty || working)
            } header: {
                Text("改邮箱")
            }

            Section {
                SecureField("新密码（至少 6 位）", text: $password)
                Button("重置密码") { setPassword() }
                    .disabled(password.count < 6 || working)
            } header: {
                Text("重置密码")
            } footer: {
                Text("重置后用户旧密码立即失效，可用新密码登录")
            }

            Section {
                TextField("调整数量（正数增加，负数扣减）", text: $delta)
                    .keyboardType(.numbersAndPunctuation)
                TextField("备注（写进积分流水）", text: $note)
                Button("调整积分") { adjustPoints() }
                    .disabled(Int(delta) == nil || working)
            } header: {
                Text("调积分")
            }

            Section {
                if let logs = points?.logs, !logs.isEmpty {
                    ForEach(logs) { log in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(log.reason).font(.caption)
                                Text(Fmt.short(log.createdAt))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text(log.delta >= 0 ? "+\(log.delta)" : "\(log.delta)")
                                .font(.caption)
                                .foregroundColor(log.delta >= 0 ? Theme.success : Theme.danger)
                        }
                    }
                } else {
                    Text("暂无积分流水").font(.caption).foregroundColor(.secondary)
                }
            } header: {
                HStack {
                    Text("积分流水")
                    Spacer()
                    Button("刷新") { loadPoints() }.font(.caption)
                }
            }

            if let orders = points?.orders, !orders.isEmpty {
                Section {
                    ForEach(orders) { order in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(order.orderNo)
                                    .font(.system(size: 12, design: .monospaced))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(Fmt.short(order.createdAt))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("+\(order.points)")
                                    .font(.caption)
                                    .foregroundColor(Theme.success)
                                Text(order.status)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("充值订单")
                }
            }

            if let codes = points?.codes, !codes.isEmpty {
                Section {
                    ForEach(codes) { code in
                        HStack {
                            Text(code.code).font(.system(size: 12, design: .monospaced))
                            Spacer()
                            Text("+\(code.points)")
                                .font(.caption2)
                                .foregroundColor(Theme.success)
                            Text(Fmt.short(code.usedAt))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("兑换记录")
                }
            }
        }
        .navigationTitle("用户详情")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            role = user.isAdmin == true
            status = user.status ?? "active"
            email = user.email
            loadPoints()
            try? await Task.sleep(nanoseconds: 300_000_000)
            ready = true
        }
    }

    private func loadPoints() {
        Task {
            do {
                let token = try session.requireToken()
                points = try await API.adminUserPoints(token: token, userId: user.id)
            } catch {
                session.present(error)
            }
        }
    }

    private func setRole(_ isAdmin: Bool) {
        Task {
            do {
                let token = try session.requireToken()
                _ = try await API.adminSetRole(token: token, userId: user.id, isAdmin: isAdmin)
                session.toast = isAdmin ? "已设为管理员" : "已取消管理员"
                await onChanged()
            } catch {
                session.present(error)
                role = !isAdmin
            }
        }
    }

    private func setStatus(_ value: String) {
        Task {
            do {
                let token = try session.requireToken()
                _ = try await API.adminSetStatus(token: token, userId: user.id, status: value)
                session.toast = value == "banned" ? "已封禁" : "已恢复"
                await onChanged()
            } catch {
                session.present(error)
            }
        }
    }

    private func setEmail() {
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                let out = try await API.adminSetEmail(token: token, userId: user.id, email: email)
                session.toast = "邮箱已更新为 \(out.email)"
                await onChanged()
            } catch {
                session.present(error)
            }
        }
    }

    private func setPassword() {
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                try await API.adminSetPassword(token: token, userId: user.id, password: password)
                password = ""
                session.toast = "密码已重置"
            } catch {
                session.present(error)
            }
        }
    }

    private func adjustPoints() {
        guard let value = Int(delta) else { return }
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                let out = try await API.adminAdjustPoints(token: token, userId: user.id, delta: value, note: note)
                session.toast = "已调整，当前 \(out.points) 积分"
                delta = ""
                note = ""
                loadPoints()
                await onChanged()
            } catch {
                session.present(error)
            }
        }
    }
}
