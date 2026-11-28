import SwiftUI

/// 统一刷步弹层（对齐安卓「全部刷步」：账号头像群 + 步数 + 积分提示 + 进度 + 结果）。
struct BatchSheet: View {
    let accounts: [AccountOut]
    let hint: String
    let onDone: () async -> Void

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var stepsText = "15000"
    @State private var working = false
    @State private var progress: Double = 0
    @State private var doneText: String?
    @State private var doneOK = true

    var body: some View {
        NavigationView {
            Form {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(accounts) { account in
                                Text(String((account.note?.isEmpty == false ? account.note! : account.account).prefix(1)))
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.secondary)
                                    .frame(width: 34, height: 34)
                                    .background(Color(.tertiarySystemGroupedBackground))
                                    .clipShape(Circle())
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    Text("共 \(accounts.count) 个账号，逐个提交，单账号失败不影响其他账号")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("账号")
                }

                Section {
                    NumberField(placeholder: "目标步数（1000 ~ 98800）", text: $stepsText, suffix: "步")
                } header: {
                    Text("步数")
                } footer: {
                    Text(hint)
                }

                if working || progress > 0 {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            ProgressView(value: progress)
                                .tint(Theme.accent)
                            Text(working ? "正在逐账号同步步数…" : "已完成")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if let doneText = doneText {
                    Section {
                        HStack(spacing: 10) {
                            if doneOK {
                                OkCircleIcon()
                            } else {
                                Image(systemName: "xmark.circle.fill").foregroundColor(Theme.danger)
                            }
                            Text(doneText).font(.footnote)
                        }
                    } header: {
                        Text(doneOK ? "统一刷步完成" : "统一刷步失败")
                    }
                }
            }
            .navigationTitle("为全部 \(accounts.count) 个账号刷步")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(doneText == nil ? "取消" : "完成") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if doneText == nil {
                        Button("开始刷步") { run() }
                            .disabled(working)
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func run() {
        guard let steps = Int(stepsText), steps >= 1000, steps <= 98800 else {
            session.alertText = "请输入 1000 ~ 98800 之间的步数"
            return
        }
        working = true
        progress = 0
        doneText = nil
        startRamp()
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.runBatch(token: token, steps: steps)
                progress = 1
                doneOK = out.failCount == 0
                doneText = out.failCount == 0
                    ? "\(out.okCount) 个账号 · 各 \(steps) 步"
                    : "成功 \(out.okCount) · 失败 \(out.failCount) · 各 \(steps) 步"
                await onDone()
            } catch {
                progress = 0
                doneOK = false
                doneText = "统一刷步失败：" + ((error as? APIError)?.message ?? "网络异常，请检查网络")
            }
            working = false
        }
    }

    /// 单次 HTTP 拿不到真实进度：爬坡到 90%，完成瞬间 100%（与安卓观感一致）。
    private func startRamp() {
        Task {
            while progress < 0.9 && working {
                try? await Task.sleep(nanoseconds: 70_000_000)
                if !working { break }
                progress = min(0.9, progress + 0.035)
            }
        }
    }
}
