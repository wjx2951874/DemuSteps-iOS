import SwiftUI

private struct DraftSlot: Identifiable, Equatable {
    var id = UUID()
    var t: String
    var window: Int
    var stages: Int
    var gap: Int
}

private struct DraftPerAccount: Equatable {
    var mode = "fixed"
    var stepsText = "15000"
    var minText = "18000"
    var maxText = "25000"
}

struct RuleEditorView: View {
    let rule: RuleOut?
    let accounts: [AccountOut]
    let onSaved: () async -> Void

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var enabled = true
    @State private var frequency = "daily"
    @State private var weekdays: Set<Int> = [1, 2, 3, 4, 5]
    @State private var dates: [String] = []
    @State private var newDate = Date()
    @State private var everyN = 3
    @State private var anchorEnabled = false
    @State private var anchorDate = Date()
    @State private var monthlyDays: Set<Int> = [1, 15]
    @State private var slots: [DraftSlot] = []
    @State private var legacyTime = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var stepMode = "fixed"
    @State private var fixedStepsText = "15000"
    @State private var randomMinText = "18000"
    @State private var randomMaxText = "25000"
    @State private var accountIds: Set<Int> = []
    @State private var perAccount: [Int: DraftPerAccount] = [:]
    @State private var retryCount = 0
    @State private var retryGap = 10
    @State private var staggerSeconds = 0
    @State private var skipDone = false
    @State private var saving = false
    @State private var errorText: String?
    @State private var editingSlot: DraftSlot?

    private var isNew: Bool { rule == nil }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("规则名称（如「每天 22 点刷步」）", text: $name)
                    Toggle("启用", isOn: $enabled)
                } header: {
                    Text("基本")
                }

                frequencySection

                slotsSection

                stepSection

                accountsSection

                optionsSection

                if let errorText = errorText {
                    Section {
                        Label(errorText, systemImage: "exclamationmark.circle.fill")
                            .font(.footnote)
                            .foregroundColor(Theme.danger)
                    }
                }
            }
            .navigationTitle(isNew ? "新建规则" : "编辑规则")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(saving || (!isNew ? false : accountIds.isEmpty))
                }
            }
            .overlay {
                if saving {
                    ProgressOverlay(title: "保存中…", message: "正在写入自动化规则")
                }
            }
            .sheet(item: $editingSlot) { slot in
                SlotEditorView(slot: slot) { updated in
                    if let index = slots.firstIndex(where: { $0.id == updated.id }) {
                        slots[index] = updated
                    } else {
                        slots.append(updated)
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear(perform: load)
    }

    // MARK: - 频率

    @ViewBuilder
    private var frequencySection: some View {
        Section {
            Picker("频率", selection: $frequency) {
                Text("每天").tag("daily")
                Text("工作日").tag("weekday")
                Text("周末").tag("weekend")
                Text("自定义星期").tag("custom_weekdays")
                Text("指定日期").tag("date_list")
                Text("每 N 天").tag("every_n_days")
                Text("每月指定日").tag("monthly")
            }

            switch frequency {
            case "custom_weekdays":
                chips(values: Array(0...6), onTap: { day in
                    toggleWeekday(day)
                }, label: { day in
                    ["日", "一", "二", "三", "四", "五", "六"][day]
                })
            case "monthly":
                chips(values: Array(1...31), onTap: { day in
                    toggleMonthly(day)
                }, label: { day in
                    "\(day)"
                })
            case "every_n_days":
                Stepper("每 \(everyN) 天执行一次", value: $everyN, in: 1...30)
                Toggle("指定起始日期", isOn: $anchorEnabled)
                if anchorEnabled {
                    DatePicker("起始日期", selection: $anchorDate, displayedComponents: .date)
                }
            case "date_list":
                DatePicker("添加日期", selection: $newDate, displayedComponents: .date)
                Button("加入日期列表") {
                    let text = Fmt.day(newDate)
                    if !dates.contains(text) { dates.append(text) }
                }
                ForEach(dates, id: \.self) { date in
                    HStack {
                        Text(date)
                        Spacer()
                        Button {
                            dates.removeAll { $0 == date }
                        } label: {
                            Image(systemName: "minus.circle.fill").foregroundColor(Theme.danger)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            default:
                EmptyView()
            }
        } header: {
            Text("执行频率")
        } footer: {
            Text(frequencyFooter)
        }
    }

    private var frequencyFooter: String {
        switch frequency {
        case "date_list": return "只在列出的日期执行，共 \(dates.count) 天"
        case "custom_weekdays": return "每周在选中的 \(weekdays.count) 天执行"
        case "monthly": return "每月在选中的 \(monthlyDays.count) 天执行"
        case "every_n_days": return "从起始日期（默认今天）算起，每 \(everyN) 天执行一次"
        default: return "按中国标准时间（UTC+8）判断日期"
        }
    }

    // MARK: - 时段

    private var slotsSection: some View {
        Section {
            if slots.isEmpty {
                DatePicker("执行时间", selection: $legacyTime, displayedComponents: .hourAndMinute)
                Text("当前使用单一时间点；添加时段后可设置多个时段、随机窗口与分段提交")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            ForEach(slots) { slot in
                Button {
                    editingSlot = slot
                } label: {
                    HStack {
                        Text(slot.t)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.primary)
                        Text(slotSummary(slot))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        slots.removeAll { $0.id == slot.id }
                    } label: {
                        Label("移除", systemImage: "trash")
                    }
                }
            }
            Button {
                let minutes = Calendar.current.component(.minute, from: legacyTime)
                let hour = Calendar.current.component(.hour, from: legacyTime)
                let text = String(format: "%02d:%02d", hour, minutes)
                if slots.contains(where: { $0.t == text }) {
                    session.alertText = "时段 \(text) 已存在"
                } else {
                    editingSlot = DraftSlot(id: UUID(), t: text, window: 0, stages: 1, gap: 5)
                }
            } label: {
                Label("添加时段", systemImage: "plus.circle")
            }
        } header: {
            Text("时段")
        } footer: {
            Text("随机窗口：在该时段后 0~N 分钟内随机开刷；分段：一个时段拆成几次提交；间隔：分段之间相隔的分钟数")
        }
    }

    private func slotSummary(_ slot: DraftSlot) -> String {
        var parts: [String] = []
        if slot.window > 0 { parts.append("随机窗口 \(slot.window) 分钟") }
        if slot.stages > 1 { parts.append("分 \(slot.stages) 次，间隔 \(slot.gap) 分钟") }
        if parts.isEmpty { parts.append("准点执行") }
        return " · " + parts.joined(separator: " · ")
    }

    // MARK: - 步数策略

    @ViewBuilder
    private var stepSection: some View {
        Section {
            Picker("策略", selection: $stepMode) {
                Text("固定").tag("fixed")
                Text("全局随机").tag("random_global")
                Text("分账号").tag("per_account")
            }
            .pickerStyle(.segmented)

            if stepMode == "fixed" {
                NumberField(placeholder: "固定步数", text: $fixedStepsText, suffix: "步")
            } else if stepMode == "random_global" {
                NumberField(placeholder: "随机下限", text: $randomMinText, suffix: "步")
                NumberField(placeholder: "随机上限", text: $randomMaxText, suffix: "步")
            } else {
                let selected = accounts.filter { accountIds.contains($0.id) }
                if selected.isEmpty {
                    Text("先在上方选择账号，再为每个账号设置步数")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                ForEach(selected) { account in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(account.title).font(.system(size: 14, weight: .medium))
                            Spacer()
                            Picker("", selection: perAccountBinding(account.id, \.mode)) {
                                Text("固定").tag("fixed")
                                Text("随机").tag("random")
                            }
                            .labelsHidden()
                            .pickerStyle(.segmented)
                            .frame(width: 120)
                        }
                        if perAccountValue(account.id).mode == "fixed" {
                            NumberField(placeholder: "固定步数", text: perAccountBinding(account.id, \.stepsText), suffix: "步")
                        } else {
                            HStack {
                                NumberField(placeholder: "下限", text: perAccountBinding(account.id, \.minText), suffix: nil)
                                Text("~").foregroundColor(.secondary)
                                NumberField(placeholder: "上限", text: perAccountBinding(account.id, \.maxText), suffix: nil)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text("步数策略")
        } footer: {
            Text("「分账号」可以给每个 Zepp 账号单独指定固定值或随机区间")
        }
    }

    private func perAccountValue(_ id: Int) -> DraftPerAccount {
        perAccount[id] ?? DraftPerAccount()
    }

    private func perAccountBinding(_ id: Int, _ keyPath: WritableKeyPath<DraftPerAccount, String>) -> Binding<String> {
        Binding(
            get: { (perAccount[id] ?? DraftPerAccount())[keyPath: keyPath] },
            set: { newValue in
                var entry = perAccount[id] ?? DraftPerAccount()
                entry[keyPath: keyPath] = newValue
                perAccount[id] = entry
            }
        )
    }

    // MARK: - 账号

    private var accountsSection: some View {
        Section {
            if accounts.isEmpty {
                Text("还没有 Zepp 账户，先去「刷步」页添加")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            ForEach(accounts) { account in
                Button {
                    if accountIds.contains(account.id) {
                        accountIds.remove(account.id)
                    } else {
                        accountIds.insert(account.id)
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(account.title).foregroundColor(.primary)
                            Text(account.account)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: accountIds.contains(account.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(accountIds.contains(account.id) ? Theme.accent : .secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        } header: {
            HStack {
                Text("执行账号")
                Spacer()
                Text("已选 \(accountIds.count)").font(.caption).foregroundColor(.secondary)
            }
        }
    }

    // MARK: - 执行选项

    private var optionsSection: some View {
        Section {
            Stepper("失败重试 \(retryCount) 次", value: $retryCount, in: 0...3)
            if retryCount > 0 {
                Stepper("重试间隔 \(retryGap) 分钟", value: $retryGap, in: 5...60, step: 5)
            }
            Stepper("账号错峰 \(staggerSeconds) 秒", value: $staggerSeconds, in: 0...60, step: 5)
            Toggle("今日已成功的账号跳过", isOn: $skipDone)
        } header: {
            Text("执行选项")
        } footer: {
            Text("错峰：多账号依次间隔提交，避免 Zepp 风控；跳过：同一天不重复刷同一个账号")
        }
    }

    // MARK: - chips

    private func chips(values: [Int], onTap: @escaping (Int) -> Void, label: @escaping (Int) -> String) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
            ForEach(values, id: \.self) { value in
                let selected = chipsSelected(value)
                Button {
                    onTap(value)
                } label: {
                    Text(label(value))
                        .font(.system(size: 12, weight: .medium))
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .background(selected ? Theme.accent.opacity(0.15) : Color(.tertiarySystemGroupedBackground))
                        .foregroundColor(selected ? Theme.accent : .secondary)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private func chipsSelected(_ value: Int) -> Bool {
        if frequency == "monthly" { return monthlyDays.contains(value) }
        return weekdays.contains(value)
    }

    private func toggleWeekday(_ value: Int) {
        if weekdays.contains(value) { weekdays.remove(value) } else { weekdays.insert(value) }
    }

    private func toggleMonthly(_ value: Int) {
        if monthlyDays.contains(value) { monthlyDays.remove(value) } else { monthlyDays.insert(value) }
    }

    // MARK: - 载入

    private func load() {
        guard let rule = rule else {
            accountIds = Set(accounts.map { $0.id })
            return
        }
        name = rule.name
        enabled = rule.enabled
        frequency = rule.frequency
        weekdays = Set(rule.weekdays ?? [])
        dates = rule.dates ?? []
        everyN = rule.everyNDays
        monthlyDays = Set(rule.monthlyDays ?? [])
        if let anchor = rule.anchorDate, let date = Fmt.parseDay(anchor) {
            anchorEnabled = true
            anchorDate = date
        }
        slots = (rule.slots ?? []).map { DraftSlot(id: UUID(), t: $0.t, window: $0.window ?? 0, stages: $0.stages ?? 1, gap: $0.gap ?? 5) }
        if let date = Calendar.current.date(bySettingHour: rule.hour, minute: rule.minute, second: 0, of: Date()) {
            legacyTime = date
        }
        stepMode = rule.stepMode
        fixedStepsText = "\(rule.fixedSteps)"
        randomMinText = "\(rule.randomMin)"
        randomMaxText = "\(rule.randomMax)"
        accountIds = Set(rule.accountIds)
        perAccount = [:]
        for (key, value) in rule.perAccount ?? [:] {
            guard let id = Int(key) else { continue }
            var draft = DraftPerAccount()
            draft.mode = value.mode ?? "fixed"
            draft.stepsText = "\(value.steps ?? 15000)"
            draft.minText = "\(value.randomMin ?? 18000)"
            draft.maxText = "\(value.randomMax ?? 25000)"
            perAccount[id] = draft
        }
        if randomMinText > randomMaxText {
            randomMinText = "18000"
            randomMaxText = "25000"
        }
    }

    // MARK: - 保存

    private func save() {
        let hour = Calendar.current.component(.hour, from: legacyTime)
        let minute = Calendar.current.component(.minute, from: legacyTime)
        var body: [String: Any] = [
            "name": name.trimmingCharacters(in: .whitespacesAndNewlines),
            "enabled": enabled,
            "frequency": frequency,
            "weekdays": Array(weekdays).sorted(),
            "dates": dates,
            "hour": hour,
            "minute": minute,
            "account_ids": Array(accountIds).sorted(),
            "step_mode": stepMode,
            "fixed_steps": Int(fixedStepsText) ?? 15000,
            "random_min": Int(randomMinText) ?? 18000,
            "random_max": Int(randomMaxText) ?? 25000,
            "retry_count": retryCount,
            "retry_gap": retryGap,
            "stagger_seconds": staggerSeconds,
            "skip_done": skipDone,
            "every_n_days": everyN,
            "monthly_days": Array(monthlyDays).sorted(),
            "slots": slots.map { ["t": $0.t, "window": $0.window, "stages": $0.stages, "gap": $0.gap] }
        ]

        if anchorEnabled {
            body["anchor_date"] = Fmt.day(anchorDate)
        } else {
            body["anchor_date"] = NSNull()
        }

        if stepMode == "per_account" {
            var payload: [String: Any] = [:]
            for id in accountIds {
                let entry = perAccountValue(id)
                if entry.mode == "fixed" {
                    payload["\(id)"] = ["mode": "fixed", "steps": Int(entry.stepsText) ?? 15000]
                } else {
                    payload["\(id)"] = [
                        "mode": "random",
                        "random_min": Int(entry.minText) ?? 18000,
                        "random_max": Int(entry.maxText) ?? 25000
                    ]
                }
            }
            body["per_account"] = payload
        } else {
            body["per_account"] = [String: Any]()
        }

        if stepMode == "random_global", (body["random_min"] as? Int ?? 0) > (body["random_max"] as? Int ?? 0) {
            errorText = "随机步数下限不能大于上限"
            return
        }

        saving = true
        errorText = nil
        Task {
            defer { saving = false }
            do {
                let token = try session.requireToken()
                if let rule = rule {
                    _ = try await API.updateRule(token: token, id: rule.id, body: body)
                } else {
                    _ = try await API.createRule(token: token, body: body)
                }
                await onSaved()
                dismiss()
            } catch {
                errorText = (error as? APIError)?.message ?? "保存失败，请稍后重试"
            }
        }
    }
}

// MARK: - 时段编辑

private struct SlotEditorView: View {
    let slot: DraftSlot
    let onDone: (DraftSlot) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var time: Date = Date()
    @State private var window = 0
    @State private var stages = 1
    @State private var gap = 5

    var body: some View {
        NavigationView {
            Form {
                Section {
                    DatePicker("执行时间", selection: $time, displayedComponents: .hourAndMinute)
                } header: {
                    Text("时间点")
                }
                Section {
                    Stepper("随机窗口 \(window) 分钟", value: $window, in: 0...180, step: 5)
                } footer: {
                    Text("到点后在该窗口内随机挑选一个分钟开刷，避开整点风控；0 表示准点")
                }
                Section {
                    Stepper("分 \(stages) 次提交", value: $stages, in: 1...3)
                    if stages > 1 {
                        Stepper("间隔 \(gap) 分钟", value: $gap, in: 1...10)
                    }
                } footer: {
                    Text("分段用于「早上先刷一部分、晚上再补」这类需求；单时段总量仍按步数策略生成")
                }
            }
            .navigationTitle("时段设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        let hour = Calendar.current.component(.hour, from: time)
                        let minute = Calendar.current.component(.minute, from: time)
                        var updated = slot
                        updated.t = String(format: "%02d:%02d", hour, minute)
                        updated.window = window
                        updated.stages = stages
                        updated.gap = gap
                        onDone(updated)
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            let parts = slot.t.split(separator: ":")
            let hour = Int(parts.first ?? "22") ?? 22
            let minute = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
            time = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
            window = slot.window
            stages = slot.stages
            gap = slot.gap
        }
    }
}
