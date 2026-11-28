import SwiftUI

struct PointsView: View {
    @EnvironmentObject private var session: Session

    @State private var points: PointsOut?
    @State private var rules: PointsRulesOut?
    @State private var orders: [MyOrder] = []
    @State private var logs: [PointLogItem] = []
    @State private var legacy: [LegacyClaimItem] = []
    @State private var loading = false

    @State private var redeemCode = ""
    @State private var orderNo = ""
    @State private var legacyNo = ""

    var body: some View {
        List {
            balanceSection
            redeemSection
            orderSection
            myOrdersSection
            logsSection
            rulesSection
            legacySection
        }
        .listStyle(.insetGrouped)
        .navigationTitle("积分中心")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .refreshable { await reload() }
    }

    // MARK: - 余额

    private var balanceSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 2) {
                Text("积分余额")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("\(points?.points ?? 0)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
            }
            .padding(.vertical, 6)

            HStack(spacing: 0) {
                metric("今日合计", points?.usedToday.map { "\($0) 次" } ?? "—")
                Divider()
                metric("累计已用", points?.totalUsed.map { "\($0) 次" } ?? "—")
                Divider()
                metric("累计充值", points?.totalRecharged.map { "\($0) 积分" } ?? "—")
            }
            .padding(.vertical, 4)

            if let usage = points?.accountUsage, !usage.isEmpty {
                ForEach(usage) { item in
                    HStack {
                        Text(item.label)
                            .font(.system(size: 13))
                        Spacer()
                        Text("\(item.used) / \(item.freeRequests) 次")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
                Text("额度按每个 Zepp 号单独算，互不占用")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            if let pending = points?.dailyFeePendingIds, !pending.isEmpty {
                Label("有账号存在未扣的日费，下次刷步时会补扣", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        } header: {
            Text("余额")
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 14, weight: .semibold, design: .rounded))
            Text(title).font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 兑换码

    private var redeemSection: some View {
        Section {
            TextField("兑换码", text: $redeemCode)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled(true)
            Button("兑换") { redeem() }
                .disabled(redeemCode.trimmingCharacters(in: .whitespaces).count < 16)
        } header: {
            Text("兑换码")
        } footer: {
            Text("16 位字母数字，一个码只能用一次")
        }
    }

    // MARK: - 爱发电订单

    private var orderSection: some View {
        Section {
            Text("付款后把 33 位订单号填在这里认领，金额和积分由后端按真实订单换算，不用自己填。")
                .font(.caption)
                .foregroundColor(.secondary)
            TextField("爱发电订单号（33 位数字）", text: $orderNo)
                .keyboardType(.numberPad)
            Button("认领订单") { submitOrder() }
                .disabled(orderNo.trimmingCharacters(in: .whitespaces).count < 33)
            if let url = rules?.afdianUrl, let link = URL(string: url) {
                Link("去爱发电主页赞助", destination: link)
                    .font(.footnote)
            }
        } header: {
            Text("爱发电订单")
        }
    }

    // MARK: - 我的订单

    private var myOrdersSection: some View {
        Section {
            if orders.isEmpty {
                Text("暂无订单")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            ForEach(orders.prefix(5)) { order in
                VStack(alignment: .leading, spacing: 3) {
                    Text(order.orderNo)
                        .font(.system(size: 13, design: .monospaced))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    HStack {
                        Text(metaLine(order))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(orderStatusText(order))
                            .font(.caption2)
                            .foregroundColor(order.status == "verified" ? Theme.accent : .secondary)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text("我的订单")
        }
    }

    private func metaLine(_ order: MyOrder) -> String {
        var text = Fmt.short(order.createdAt)
        if let amount = order.amountCny, amount > 0 {
            text += " · \(amount) 元"
        }
        return text
    }

    private func orderStatusText(_ order: MyOrder) -> String {
        switch order.status {
        case "pending": return "待核销"
        case "verified": return "已到账 \(order.points ?? 0) 积分"
        case "void": return "已驳回"
        default: return order.status ?? "未知"
        }
    }

    // MARK: - 积分流水

    private var logsSection: some View {
        Section {
            if logs.isEmpty {
                Text("暂无积分流水")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            ForEach(logs.prefix(20)) { log in
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(reasonLabel(log.reason))
                            .font(.system(size: 14))
                        if let ref = log.ref, !ref.isEmpty {
                            Text(ref)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(log.delta >= 0 ? "+\(log.delta)" : "\(log.delta)")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(log.delta >= 0 ? Theme.accent : Theme.danger)
                        Text(Fmt.short(log.createdAt))
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            HStack {
                Text("积分流水")
                Spacer()
                if !logs.isEmpty {
                    Text("\(logs.count) 条").font(.caption).foregroundColor(.secondary)
                }
            }
        }
    }

    private func reasonLabel(_ reason: String) -> String {
        switch reason {
        case "trial": return "注册试用赠送"
        case "bind": return "绑定账号"
        case "daily": return "每日额度"
        case "overuse": return "超额请求"
        case "redeem": return "兑换码兑换"
        case "order": return "订单充值"
        case "admin": return "管理员调整"
        case "legacy": return "老用户补发"
        default: return reason.isEmpty ? "积分变动" : reason
        }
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

    // MARK: - 老用户补发

    private var legacySection: some View {
        Section {
            TextField("原微信 / 支付宝订单号", text: $legacyNo)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
            Button("兑换 30 积分") { claimLegacy() }
                .disabled(legacyNo.trimmingCharacters(in: .whitespaces).isEmpty)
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
            Text("2 元旧单按 6 元档补发 30 积分，一单一次，兑后锁死")
        }
    }

    // MARK: - 动作

    private func reload() async {
        guard session.isLoggedIn else { return }
        loading = points == nil
        do {
            let token = try session.requireToken()
            points = try await API.points(token: token)
            logs = (try? await API.pointLogs(token: token))?.items ?? logs
            orders = (try? await API.myOrders(token: token))?.items ?? orders
            legacy = (try? await API.legacyMine(token: token))?.items ?? legacy
            if let fresh = try? await API.pointsRules() { rules = fresh }
        } catch {
            if let api = error as? APIError, api.isUnauthorized {
                session.handleUnauthorized()
            } else if points == nil {
                session.present(error)
            }
        }
        loading = false
    }

    private func redeem() {
        let code = redeemCode.trimmingCharacters(in: .whitespaces)
        guard code.count == 16 else {
            session.alertText = "兑换码是 16 位字母数字，请检查是否复制完整"
            return
        }
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.redeem(token: token, code: code)
                session.alertText = out.message ?? (out.ok == true ? "已到账 \(out.points ?? 0) 积分" : "兑换失败")
                redeemCode = ""
                await reload()
            } catch {
                session.present(error)
            }
        }
    }

    private func submitOrder() {
        let no = orderNo.trimmingCharacters(in: .whitespaces)
        guard no.count == 33, no.allSatisfy({ $0.isNumber }) else {
            session.alertText = "爱发电订单号是 33 位数字，请检查是否复制完整"
            return
        }
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.submitOrder(token: token, orderNo: no, amountCny: 0)
                session.alertText = out.message ?? "订单已提交"
                orderNo = ""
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
