import SwiftUI

/// 单账号刷步：选模式 → 确认 → 就地显示结果。
struct RunSheet: View {
    let account: AccountOut
    let hint: String
    let onDone: () async -> Void

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var mode = "fixed"
    @State private var stepsText = "15000"
    @State private var working = false
    @State private var resultText: String?
    @State private var resultOK: Bool?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    KeyValueRow(title: "账户", value: account.title)
                    KeyValueRow(title: "账号", value: account.account)
                    KeyValueRow(title: "随机范围", value: "\(account.randomMin) ~ \(account.randomMax) 步")
                }

                Section {
                    Picker("模式", selection: $mode) {
                        Text("固定步数").tag("fixed")
                        Text("随机").tag("random")
                    }
                    .pickerStyle(.segmented)
                    if mode == "fixed" {
                        NumberField(placeholder: "目标步数（1000 ~ 98800）", text: $stepsText, suffix: "步")
                    }
                } header: {
                    Text("刷步方式")
                } footer: {
                    Text(mode == "fixed" ? "每次刷固定的步数" : "每次在 \(account.randomMin) ~ \(account.randomMax) 之间随机取一个值")
                }

                Section {
                    Text(hint)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                } header: {
                    Text("积分")
                }

                if let resultText = resultText {
                    Section {
                        HStack(spacing: 10) {
                            if resultOK == true {
                                OkCircleIcon()
                            } else {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(Theme.danger)
                            }
                            Text(resultText)
                                .font(.footnote)
                        }
                    } header: {
                        Text(resultOK == true ? "刷步成功" : "刷步失败")
                    }
                }
            }
            .navigationTitle("刷步")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(resultText == nil ? "取消" : "完成") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if resultText == nil {
                        Button("开始刷步") { run() }
                            .disabled(working)
                    }
                }
            }
            .overlay {
                if working {
                    ProgressOverlay(title: "正在刷步", message: "正在为 \(account.title) 提交步数…")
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
        Task {
            defer { working = false }
            do {
                let token = try session.requireToken()
                let out = try await API.runSingle(token: token, accountId: account.id, mode: mode, steps: steps)
                resultOK = out.ok
                resultText = out.message.isEmpty ? (out.ok ? "已提交 \(out.steps) 步" : "提交失败") : out.message
                await onDone()
            } catch {
                resultOK = false
                resultText = (error as? APIError)?.message ?? "网络错误，请检查网络"
            }
        }
    }
}
