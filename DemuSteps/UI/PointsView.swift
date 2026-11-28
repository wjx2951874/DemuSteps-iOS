import SwiftUI

struct PointsView: View {
    @EnvironmentObject private var session: Session

    @State private var points: PointsOut?
    @State private var rules: PointsRulesOut?
    @State private var orders: [MyOrder] = []
    @State private var legacy: [LegacyClaimItem] = []
    @State private var loading = false

    @State private var redeemCode = ""
    @State private var orderNo = ""
    @State private var orderAmount = ""
    @State private var legacyNo = ""

    var body: some View {
        List {
            balanceSection
            rulesSection
            redeemSection
            orderSection
            myOrdersSection
            legacySection
        }
        .listStyle(.insetGrouped)
        .navigationTitle("积分中心")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .overlay {
            if loading { ProgressOverlay(title: "加载中…", message: "正在拉取积分与订单") }
        }
    }

    // MARK: - 余额

    private var balanceSection: some View {
        Section {
            HStack(alignment: .center, spacing: 14) {
                PaidIcon(color: Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(points?.points ?? 0)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("当前积分")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(.vertical, 6)

            HStack(spacing: 0) {
                metric("累计充值", points?.totalRecharged.map { "\($0)" } ?? "-")
                Divider()
                metric("今日已用", points?.usedToday.map { "\($0)" } ?? "0")
                Divider()
                metric("累计已用", points?.totalUsed.map { "\($0)" } ?? "-")
            }
            .padding(.vertical, 4)

            if let usage = points?.accountUsage, !usage.isEmpty {
                ForEach(usage) { item in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(item.label).font(.system(size: 14, weight: .medium))
                            Spacer()
                            Text("今日第 \(item.nextNo) 次")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Text("已用 \(item.used) 次 · 本次预计扣 \(item.nextDue) 积分")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }

            if let pending = points?.dailyFeePendingIds, !pending.isEmpty {
                Label("有账号存在未扣的日费，下次刷步时会补扣", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        } header: {
            Text("积分")
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 15, weight: .semibold, design: .rounded))
            Text(title).font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 规则

    private var rulesSection: some View {
        Section {
            Text(rules?.rules ?? "每日前 25 次刷步免费；超出后按账号当日次数分档扣积分，账号日费累计满 10 积分后当天不再计费。")
                .font(.footnote)
                .foregroundColor(.secondary)
        } header: {
            Text("积分规则")
        }
    }

    // MARK: - 兑换码

    private var redeemSection: some View {
        Section {
            TextField("16 位兑换码", text: $redeemCode)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled(true)
            Button("兑换") { redeem() }
                .disabled(redeemCode.trimmingCharacters(in: .whitespaces).count < 16)
        } header: {
            Text("兑换码")
        } footer: {
            Text("管理后台生成的兑换码，一个码只能用一次")
        }
    }

    // MARK: - 爱发电订单

    private var orderSection: some View {
        Section {
            TextField("爱发电订单号（33 位）", text: $orderNo)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
            TextField("实付金额（元）", text: $orderAmount)
                .keyboardType(.decimalPad)
            Button("提交认领") { submitOrder() }
                .disabled(orderNo.trimmingCharacters(in: .whitespaces).count < 20 || Double(orderAmount) == nil)
            if let url = rules?.afdianUrl, let link = URL(string: url) {
                Link("去爱发电支持作者", destination: link)
                    .font(.footnote)
            }
        } header: {
            Text("爱发电订单")
        } footer: {
            Text("提交后进入待核销，管理员核对到账后发放积分")
        }
    }

    // MARK: - 我的订单

    private var myOrdersSection: some View {
        Section {
            if orders.isEmpty {
                EmptyHint(icon: "doc.text",
                          title: "还没有订单",
                          subtitle: "爱发电赞助后在这里提交订单号")
            }
            ForEach(orders) { order in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(order.orderNo)
                            .font(.system(size: 12, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        StateBadge(text: orderStatusText(order.status), color: orderStatusColor(order.status))
                    }
                    HStack {
                        Text(Fmt.short(order.createdAt))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        if let amount = order.amountCny {
                            Text(String(format: "¥%.2f", amount))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        if let points = order.points {
                            Text("+\(points) 积分")
                                .font(.caption2)
                                .foregroundColor(Theme.success)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            HStack {
                Text("我的订单")
                Spacer()
                Text("\(orders.count) 笔").font(.caption).foregroundColor(.secondary)
            }
        }
    }

    private func orderStatusText(_ status: String?) -> String {
        switch status {
        case "pending": return "待核销"
        case "approved", "done": return "已到账"
        case "rejected": return "已驳回"
        default: return status ?? "未知"
        }
    }

    private func orderStatusColor(_ status: String?) -> Color {
        switch status {
        case "pending": return .orange
        case "approved", "done": return Theme.success
        case "rejected": return Theme.danger
        default: return .secondary
        }
    }

    // MARK: - 老用户补发

    private var legacySection: some View {
        Section {
            TextField("原微信 / 支付宝订单号", text: $legacyNo)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
            Button("直接兑 30 积分") { claimLegacy() }
                .disabled(legacyNo.trimmingCharacters(in: .whitespaces).count < 10)
            ForEach(legacy) { item in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.orderNo)
                            .font(.system(size: 12, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(Fmt.short(item.claimedAt))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Text("+\(item.points ?? 0)")
                        .font(.caption)
                        .foregroundColor(Theme.success)
                }
            }
        } header: {
            Text("老用户补发")
        } footer: {
            Text("老版本通过微信 / 支付宝直接赞助的用户，用原订单号可一次性兑换 30 积分")
        }
    }

    // MARK: - 动作

    private func reload() async {
        guard session.isLoggedIn else { return }
        loading = true
        defer { loading = false }
        do {
            let token = try session.requireToken()
            points = try await API.points(token: token)
            orders = (try? await API.myOrders(token: token))?.items ?? []
            legacy = (try? await API.legacyMine(token: token))?.items ?? []
            rules = try? await API.pointsRules()
        } catch {
            session.present(error)
        }
    }

    private func redeem() {
        let code = redeemCode.trimmingCharacters(in: .whitespaces)
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.redeem(token: token, code: code)
                session.alertText = out.message ?? (out.ok == true ? "兑换成功，+\(out.points ?? 0) 积分" : "兑换失败")
                redeemCode = ""
                await reload()
            } catch {
                session.present(error)
            }
        }
    }

    private func submitOrder() {
        guard let amount = Double(orderAmount) else {
            session.alertText = "请输入正确的金额"
            return
        }
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.submitOrder(
                    token: token,
                    orderNo: orderNo.trimmingCharacters(in: .whitespaces),
                    amountCny: amount
                )
                session.alertText = out.message ?? "已提交，等待管理员核销"
                orderNo = ""
                orderAmount = ""
                await reload()
            } catch {
                session.present(error)
            }
        }
    }

    private func claimLegacy() {
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.legacyClaim(token: token, orderNo: legacyNo.trimmingCharacters(in: .whitespaces))
                session.alertText = out.message ?? "已补发 +\(out.points ?? 30) 积分"
                legacyNo = ""
                await reload()
            } catch {
                session.present(error)
            }
        }
    }
}
