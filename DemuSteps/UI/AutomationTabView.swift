import SwiftUI

struct AutomationTabView: View {
    @EnvironmentObject private var session: Session

    @State private var rules: [RuleOut] = []
    @State private var accounts: [AccountOut] = []
    @State private var loading = false
    @State private var route: Route?

    private enum Route: Identifiable {
        case create
        case edit(RuleOut)
        var id: String {
            switch self {
            case .create: return "create"
            case .edit(let rule): return "edit-\(rule.id)"
            }
        }
    }
    @State private var pendingDelete: RuleOut?

    var body: some View {
        NavigationView {
            List {
                Section {
                    if rules.isEmpty && !loading {
                        EmptyHint(icon: "clock.badge.questionmark",
                                  title: "还没有自动化规则",
                                  subtitle: "点右上角 + 新建，到点由服务端自动刷步")
                    }
                    ForEach(rules) { rule in
                        ruleRow(rule)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { pendingDelete = rule } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button { route = .edit(rule) } label: {
                                    Label("编辑", systemImage: "square.and.pencil")
                                }
                                .tint(Theme.accent)
                            }
                    }
                } header: {
                    HStack {
                        Text("规则")
                        Spacer()
                        Text("\(rules.count) 条").font(.caption).foregroundColor(.secondary)
                    }
                } footer: {
                    Text("规则由服务端 scheduler 执行，关掉 App 也会按时刷；时区为中国标准时间")
                }

                Section {
                    NavigationLink(destination: RecordsView()) {
                        HStack(spacing: 12) {
                            Image(systemName: "info.circle")
                                .foregroundColor(Theme.accent)
                            Text("自动化执行记录")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("自动化")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 14) {
                        NavigationLink(destination: RecordsView(defaultSource: "cron")) {
                            Image(systemName: "info.circle")
                        }
                        Button { route = .create } label: { Image(systemName: "plus") }
                    }
                }
            }
            .sheet(item: $route) { route in
                switch route {
                case .create:
                    RuleEditorView(rule: nil, accounts: accounts) { await reload() }
                        .environmentObject(session)
                case .edit(let rule):
                    RuleEditorView(rule: rule, accounts: accounts) { await reload() }
                        .environmentObject(session)
                }
            }
            .alert("删除规则", isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            )) {
                Button("取消", role: .cancel) { pendingDelete = nil }
                Button("删除", role: .destructive) { deletePending() }
            } message: {
                Text("「\(pendingDelete?.name ?? "")」删除后将不再执行，且无法恢复。")
            }
        }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .task { await reload() }
    }

    private func ruleRow(_ rule: RuleOut) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(rule.name.isEmpty ? "未命名规则" : rule.name)
                    .font(.system(size: 16, weight: .medium))
                Text(summary(rule))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                if !rule.enabled {
                    Text("已停用")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { route = .edit(rule) }

            Spacer()

            Toggle("", isOn: Binding(
                get: { rule.enabled },
                set: { toggle(rule, $0) }
            ))
            .labelsHidden()
            .disabled(loading)
        }
        .padding(.vertical, 2)
    }

    // MARK: - 摘要文案

    private func summary(_ rule: RuleOut) -> String {
        var parts: [String] = []
        parts.append(freqText(rule))
        let slots = rule.slots ?? []
        if slots.isEmpty {
            parts.append(String(format: "%02d:%02d", rule.hour, rule.minute))
        } else if slots.count == 1, let slot = slots.first {
            parts.append(slot.t)
        } else {
            parts.append("共 \(slots.count) 个时段")
        }
        parts.append(stepText(rule))
        parts.append("\(rule.accountIds.count) 个账号")
        return parts.joined(separator: " · ")
    }

    private func freqText(_ rule: RuleOut) -> String {
        switch rule.frequency {
        case "daily": return "每天"
        case "weekday": return "工作日"
        case "weekend": return "周末"
        case "custom_weekdays":
            let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
            let list = (rule.weekdays ?? []).map { names[min(max($0, 0), 6)] }
            return list.joined(separator: "、")
        case "date_list": return "指定日期（\((rule.dates ?? []).count) 天）"
        case "every_n_days": return "每 \(rule.everyNDays) 天"
        case "monthly": return "每月 \((rule.monthlyDays ?? []).count) 天"
        default: return rule.frequency
        }
    }

    private func stepText(_ rule: RuleOut) -> String {
        switch rule.stepMode {
        case "fixed": return "固定 \(rule.fixedSteps) 步"
        case "random_global": return "随机 \(rule.randomMin)~\(rule.randomMax)"
        case "per_account": return "分账号策略"
        default: return rule.stepMode
        }
    }

    // MARK: - 数据

    private func reload() async {
        guard session.isLoggedIn else { return }
        loading = true
        defer { loading = false }
        do {
            let token = try session.requireToken()
            rules = try await API.rules(token: token).items
            accounts = try await API.accounts(token: token).items
        } catch {
            session.present(error)
        }
    }

    /// 后端 PUT 是全量替换，开关必须整条回传，否则其他字段会被重置为默认值。
    private func fullBody(_ rule: RuleOut, enabled: Bool? = nil) -> [String: Any] {
        var body: [String: Any] = [
            "name": rule.name,
            "enabled": enabled ?? rule.enabled,
            "frequency": rule.frequency,
            "weekdays": rule.weekdays ?? [],
            "dates": rule.dates ?? [],
            "hour": rule.hour,
            "minute": rule.minute,
            "account_ids": rule.accountIds,
            "step_mode": rule.stepMode,
            "fixed_steps": rule.fixedSteps,
            "random_min": rule.randomMin,
            "random_max": rule.randomMax,
            "retry_count": rule.retryCount,
            "retry_gap": rule.retryGap,
            "stagger_seconds": rule.staggerSeconds,
            "skip_done": rule.skipDone,
            "every_n_days": rule.everyNDays,
            "monthly_days": rule.monthlyDays ?? [],
            "slots": (rule.slots ?? []).map {
                ["t": $0.t, "window": $0.window ?? 0, "stages": $0.stages ?? 1, "gap": $0.gap ?? 5]
            }
        ]
        body["anchor_date"] = rule.anchorDate ?? NSNull()
        var perAccount: [String: Any] = [:]
        for (key, entry) in rule.perAccount ?? [:] {
            var payload: [String: Any] = ["mode": entry.mode ?? "fixed"]
            if let steps = entry.steps { payload["steps"] = steps }
            if let min = entry.randomMin { payload["random_min"] = min }
            if let max = entry.randomMax { payload["random_max"] = max }
            perAccount[key] = payload
        }
        body["per_account"] = perAccount
        return body
    }

    private func toggle(_ rule: RuleOut, _ on: Bool) {
        Task {
            do {
                let token = try session.requireToken()
                _ = try await API.updateRule(token: token, id: rule.id, body: fullBody(rule, enabled: on))
                await reload()
            } catch {
                session.present(error)
                await reload()
            }
        }
    }

    private func deletePending() {
        guard let rule = pendingDelete else { return }
        pendingDelete = nil
        Task {
            do {
                let token = try session.requireToken()
                try await API.deleteRule(token: token, id: rule.id)
                await reload()
            } catch {
                session.present(error)
            }
        }
    }
}
