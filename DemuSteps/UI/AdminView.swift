import SwiftUI
import UIKit

struct AdminView: View {
    @EnvironmentObject private var session: Session
    @State private var stats: AdminStats?
    @State private var loading = false

    var body: some View {
        List {
            Section {
                if let stats = stats {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        statCell("总用户", "\(stats.totalUsers)")
                        statCell("管理员", "\(stats.adminUsers)")
                        statCell("平台积分", "\(stats.totalPoints)")
                        statCell("累计执行", "\(stats.totalExec)")
                        statCell("今日执行", "\(stats.todayExec)")
                        statCell("成功执行", "\(stats.successExec)")
                    }
                    .padding(.vertical, 4)
                } else if loading {
                    HStack { Spacer(); ProgressView(); Spacer() }
                }
            } header: {
                Text("概览")
            }

            Section {
                NavigationLink(destination: AdminUsersView()) {
                    toolRow(icon: "person.2", title: "用户管理", detail: "角色 / 邮箱 / 密码 / 积分 / 状态")
                }
                NavigationLink(destination: AdminRecordsView()) {
                    toolRow(icon: "list.bullet.rectangle", title: "执行记录", detail: nil)
                }
                NavigationLink(destination: AdminOrdersView()) {
                    toolRow(icon: "checkmark.seal", title: "订单核销", detail: "待核销的爱发电订单")
                }
                NavigationLink(destination: AdminGenCodesView()) {
                    toolRow(icon: "ticket", title: "生成兑换码", detail: "面额 × 数量")
                }
                NavigationLink(destination: AdminLegacyView()) {
                    toolRow(icon: "arrow.uturn.backward.circle", title: "老用户补发", detail: "预览 / 导出全量")
                }
                NavigationLink(destination: AdminPointRulesView()) {
                    toolRow(icon: "text.alignleft", title: "积分规则文案", detail: "含爱发电链接")
                }
            } header: {
                Text("管理")
            } footer: {
                Text("管理操作即时生效，请谨慎使用；所有接口都需要管理员权限")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("管理后台")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .refreshable { await reload() }
    }

    private func statCell(_ title: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func toolRow(icon: String, title: String, detail: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).frame(width: 22).foregroundColor(Theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundColor(.primary)
                if let detail = detail {
                    Text(detail).font(.caption2).foregroundColor(.secondary)
                }
            }
            Spacer()
        }
    }

    private func reload() async {
        guard session.isLoggedIn else { return }
        loading = true
        defer { loading = false }
        do {
            let token = try session.requireToken()
            stats = try await API.adminStats(token: token)
        } catch {
            session.present(error)
        }
    }
}

// MARK: - 执行记录

struct AdminRecordsView: View {
    @EnvironmentObject private var session: Session
    @State private var items: [AdminRecord] = []
    @State private var total = 0
    @State private var page = 1
    @State private var loading = false

    var body: some View {
        List {
            ForEach(items) { record in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(record.email ?? "-")
                            .font(.system(size: 12))
                            .lineLimit(1)
                        Spacer()
                        Text("\(record.steps) 步")
                            .font(.system(size: 13, weight: .semibold))
                        Text(record.success ? "成功" : "失败")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(record.success ? Theme.success : Theme.danger)
                    }
                    HStack(spacing: 6) {
                        Text(record.accountLabel ?? "-")
                        Text(record.source)
                        if let ruleName = record.ruleName, !ruleName.isEmpty { Text(ruleName) }
                        Spacer()
                        Text(Fmt.short(record.createdAt))
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
                .padding(.vertical, 2)
            }
            if items.count < total {
                Button("加载更多") { loadMore() }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("执行记录")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Text("共 \(total)").font(.caption).foregroundColor(.secondary)
            }
        }
        .task { await load(page: 1) }
    }

    private func load(page target: Int) async {
        guard !loading else { return }
        loading = true
        do {
            let token = try session.requireToken()
            let out = try await API.adminRecords(token: token, page: target)
            if target == 1 { items = out.items } else { items.append(contentsOf: out.items) }
            total = out.total
            page = target
        } catch {
            session.present(error)
        }
        loading = false
    }

    private func loadMore() {
        Task { await load(page: page + 1) }
    }
}

// MARK: - 订单核销

struct AdminOrdersView: View {
    @EnvironmentObject private var session: Session
    @State private var orders: [AdminOrder] = []
    @State private var loading = false
    @State private var verifying: AdminOrder?

    var body: some View {
        List {
            if orders.isEmpty && !loading {
                EmptyHint(icon: "checkmark.seal",
                          title: "没有待核销订单",
                          subtitle: "用户提交爱发电订单后会出现在这里")
            }
            ForEach(orders) { order in
                Button {
                    verifying = order
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(order.orderNo)
                                .font(.system(size: 12, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            if let amount = order.amountCny {
                                Text(String(format: "¥%.2f", amount))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        HStack {
                            Text("用户 #\(order.userId ?? 0)")
                            Spacer()
                            Text(Fmt.short(order.createdAt))
                        }
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("订单核销")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .refreshable { await reload() }
        .sheet(item: $verifying) { order in
            AdminVerifyView(order: order) { await reload() }
                .environmentObject(session)
        }
    }

    private func reload() async {
        loading = true
        do {
            let token = try session.requireToken()
            orders = try await API.adminOrders(token: token, status: "pending").items
        } catch {
            session.present(error)
        }
        loading = false
    }
}

private struct AdminVerifyView: View {
    let order: AdminOrder
    let onDone: () async -> Void

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var pointsText = ""
    @State private var working = false

    var body: some View {
        NavigationView {
            Form {
                Section {
                    KeyValueRow(title: "订单号", value: order.orderNo)
                    KeyValueRow(title: "用户", value: "#\(order.userId ?? 0)")
                    KeyValueRow(title: "金额", value: order.amountCny.map { String(format: "¥%.2f", $0) } ?? "-")
                    KeyValueRow(title: "用户申报积分", value: order.points.map { "\($0)" } ?? "-")
                }
                Section {
                    NumberField(placeholder: "实发积分（留空按申报）", text: $pointsText, suffix: "积分")
                } footer: {
                    Text("通过后积分立即到账；驳回后用户订单显示「已驳回」")
                }
            }
            .navigationTitle("核销订单")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    Button(role: .destructive) {
                        verify(approve: false)
                    } label: {
                        Text("驳回").frame(maxWidth: .infinity, minHeight: 42)
                    }
                    .buttonStyle(.bordered)
                    Button {
                        verify(approve: true)
                    } label: {
                        Text("通过").frame(maxWidth: .infinity, minHeight: 42)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .disabled(working)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { pointsText = order.points.map { "\($0)" } ?? "" }
    }

    private func verify(approve: Bool) {
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                let points = approve ? Int(pointsText) : nil
                try await API.adminVerifyOrder(token: token, orderId: order.id, approve: approve, points: points)
                await onDone()
                dismiss()
            } catch {
                session.present(error)
            }
        }
    }
}

// MARK: - 生成兑换码

struct AdminGenCodesView: View {
    @EnvironmentObject private var session: Session
    @State private var pointsText = "30"
    @State private var count = 5
    @State private var note = ""
    @State private var codes: [String] = []
    @State private var working = false

    var body: some View {
        List {
            Section {
                NumberField(placeholder: "面额积分", text: $pointsText, suffix: "积分")
                Stepper("生成数量 \(count) 个", value: $count, in: 1...50)
                TextField("备注（来源 / 批次）", text: $note)
                Button(working ? "生成中…" : "生成") { generate() }
                    .disabled(working || Int(pointsText) == nil || (Int(pointsText) ?? 0) <= 0)
            } header: {
                Text("参数")
            } footer: {
                Text("兑换码为 16 位，一次有效；生成后立即入库")
            }

            if !codes.isEmpty {
                Section {
                    ForEach(codes, id: \.self) { code in
                        HStack {
                            Text(code).font(.system(size: 13, design: .monospaced))
                            Spacer()
                            Button {
                                UIPasteboard.general.string = code
                                session.toast = "已复制"
                            } label: {
                                Image(systemName: "doc.on.doc")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    Button("复制全部") {
                        UIPasteboard.general.string = codes.joined(separator: "\n")
                        session.toast = "已复制 \(codes.count) 个"
                    }
                } header: {
                    Text("本次生成")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("生成兑换码")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func generate() {
        guard let points = Int(pointsText) else { return }
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                let out = try await API.adminGenCodes(token: token, points: points, count: count, note: note)
                codes = out.codes
            } catch {
                session.present(error)
            }
        }
    }
}

// MARK: - 老用户补发

struct AdminLegacyView: View {
    @EnvironmentObject private var session: Session
    @State private var preview: LegacyPreviewOut?
    @State private var otpSent: LegacyOtpOut?
    @State private var code = ""
    @State private var exported: LegacyExportOut?
    @State private var working = false

    var body: some View {
        List {
            Section {
                if let preview = preview {
                    KeyValueRow(title: "订单总数", value: "\(preview.total)")
                    KeyValueRow(title: "已领", value: "\(preview.claimed)")
                    KeyValueRow(title: "未领", value: "\(preview.unclaimed)")
                    KeyValueRow(title: "待发积分", value: "\(preview.pointsPending)")
                    KeyValueRow(title: "已发积分", value: "\(preview.pointsIssued)")
                    if let hint = preview.hint, !hint.isEmpty {
                        Text(hint).font(.caption2).foregroundColor(.secondary)
                    }
                } else {
                    Button("加载预览") { loadPreview() }.disabled(working)
                }
            } header: {
                Text("预览")
            }

            Section {
                Button(otpSent == nil ? "发送验证码到管理员邮箱" : "重新发送验证码") { sendOtp() }
                    .disabled(working)
                if let otp = otpSent {
                    Text("已发送至 \(otp.sentTo ?? "管理员邮箱")，\(otp.expiresIn ?? 600) 秒内有效")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    TextField("邮箱验证码", text: $code)
                        .keyboardType(.numberPad)
                    Button("验证并导出全量单号") { exportAll() }
                        .disabled(working || code.isEmpty)
                }
            } header: {
                Text("全量导出")
            } footer: {
                Text("全量单号含未领订单，属敏感数据，需邮箱验证码换一次性导出")
            }

            if let exported = exported, let items = exported.items {
                Section {
                    ForEach(items) { row in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.orderNo)
                                .font(.system(size: 12, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            HStack {
                                Text(row.amountCny.map { String(format: "¥%.2f", $0) } ?? "-")
                                Text(row.claimed == true ? "已领" : "未领")
                                    .foregroundColor(row.claimed == true ? Theme.success : .secondary)
                                Spacer()
                                Text("\(row.points ?? 0) 积分")
                            }
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        }
                    }
                    Button("复制全部单号") {
                        UIPasteboard.general.string = items.map { $0.orderNo }.joined(separator: "\n")
                        session.toast = "已复制 \(items.count) 条"
                    }
                } header: {
                    Text("全量单号（\(exported.count ?? items.count)）")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("老用户补发")
        .navigationBarTitleDisplayMode(.inline)
        .task { loadPreview() }
    }

    private func loadPreview() {
        Task {
            do {
                let token = try session.requireToken()
                preview = try await API.adminLegacyPreview(token: token)
            } catch {
                session.present(error)
            }
        }
    }

    private func sendOtp() {
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                otpSent = try await API.adminLegacyOtp(token: token)
            } catch {
                session.present(error)
            }
        }
    }

    private func exportAll() {
        working = true
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                exported = try await API.adminLegacyExport(token: token, code: code)
            } catch {
                session.present(error)
            }
        }
    }
}

// MARK: - 积分规则文案

struct AdminPointRulesView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var rules = ""
    @State private var afdianUrl = ""
    @State private var saving = false
    @State private var loading = true

    var body: some View {
        Form {
            Section {
                TextEditor(text: $rules)
                    .frame(minHeight: 220)
                    .font(.system(size: 13))
            } header: {
                Text("规则文案（支持换行，App 内直接展示）")
            }
            Section {
                TextField("爱发电链接 https://afdian.com/a/…", text: $afdianUrl)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
            } footer: {
                Text("留空保存会恢复默认文案与默认链接")
            }
            Section {
                Button("保存") { save() }.disabled(saving || loading)
            }
        }
        .navigationTitle("积分规则文案")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do {
                let token = try session.requireToken()
                let out = try await API.adminPointRules(token: token)
                rules = out.rules ?? ""
                afdianUrl = out.afdianUrl ?? ""
            } catch {
                session.present(error)
            }
            loading = false
        }
    }

    private func save() {
        saving = true
        Task {
            defer { saving = false }
            do {
                let token = try session.requireToken()
                _ = try await API.adminSavePointRules(token: token, rules: rules, afdianUrl: afdianUrl)
                session.toast = "已保存"
            } catch {
                session.present(error)
            }
        }
    }
}
