import SwiftUI

/// 单账号刷步：选模式 → 确认 → 进度爬坡 → 就地显示结果。
struct RunSheet: View {
    let account: AccountOut
    let hint: String
    let onDone: () async -> Void

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var mode = "fixed"
    @State private var stepsText = "15000"
    @State private var working = false
    @State private var progress: Double = 0
    @State private var resultText: String?
    @State private var resultOK: Bool?
    @State private var resultSteps: Int?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Text(String((account.note?.isEmpty == false ? account.note! : account.account).prefix(1)))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                            .frame(width: 40, height: 40)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(account.note?.isEmpty == false ? account.note! : "Zepp Life 账号")
                                .font(.system(size: 15, weight: .medium))
                            Text(account.account)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 2)
                }

                if resultText == nil && !working {
                    Section {
                        Picker("模式", selection: $mode) {
                            Text("固定步数").tag("fixed")
                            Text("随机步数").tag("random")
                        }
                        .pickerStyle(.segmented)
                        if mode == "fixed" {
                            NumberField(placeholder: "目标步数（1000 ~ 98800）", text: $stepsText, suffix: "步")
                        } else {
                            Text("每次在 \(account.randomMin) ~ \(account.randomMax) 之间随机取一个步数")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    } header: {
                        Text("刷步方式")
                    }
                }

                if working {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            ProgressView(value: progress).tint(Theme.accent)
                            Text("正在同步步数，请稍候…")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }

                if resultText == nil && !working {
                    Section {
                        Text(hint)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    } header: {
                        Text("积分")
                    }
                }

                if let resultText = resultText {
                    Section {
                        HStack(spacing: 10) {
                            if resultOK == true {
                                OkCircleIcon()
                            } else {
                                Image(systemName: "xmark.circle.fill").foregroundColor(Theme.danger)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(resultOK == true ? "已同步 \(resultSteps ?? 0) 步" : "未同步")
                                    .font(.system(size: 14, weight: .medium))
                                Text(resultText)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    } header: {
                        Text(resultOK == true ? "刷步完成" : "刷步失败")
                    }
                }
            }
            .navigationTitle(resultText == nil ? "为账户刷步" : (resultOK == true ? "刷步完成" : "刷步失败"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !working {
                        Button(resultText == nil ? "取消" : "完成") { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if resultText == nil && !working {
                        Button("确认刷步") { run() }
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func run() {
        var steps: Int?
        if mode == "fixed" {
            guard let value = Int(stepsText), value >= 1000, value <= 98800 else {
                session.alertText = "请输入 1000 ~ 98800 之间的步数"
                return
            }
            steps = value
        }
        working = true
        progress = 0
        startRamp()
        Task {
            do {
                let token = try session.requireToken()
                let out = try await API.runSingle(token: token, accountId: account.id, mode: mode, steps: steps)
                progress = 1
                resultOK = out.ok
                resultSteps = out.steps
                resultText = out.message.isEmpty ? (out.ok ? "已提交到 Zepp Life" : "提交失败") : out.message
                await onDone()
            } catch {
                progress = 0
                resultOK = false
                resultText = (error as? APIError)?.message ?? "网络错误，请检查网络"
            }
            working = false
        }
    }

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
