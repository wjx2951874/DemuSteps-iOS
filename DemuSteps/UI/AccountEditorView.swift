import SwiftUI

/// 添加 / 编辑 Zepp 账户。添加时后端会先验证一次账号密码。
struct AccountEditorView: View {
    let account: AccountOut?
    let onSaved: () async -> Void

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var zeppUser = ""
    @State private var password = ""
    @State private var note = ""
    @State private var minText = "12000"
    @State private var maxText = "20000"
    @State private var randomOn = true
    @State private var saving = false
    @State private var errorText: String?

    private var isNew: Bool { account == nil }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    if let account = account {
                        KeyValueRow(title: "Zepp 账号", value: account.account)
                        Text("账号不可修改，需要换号请删除后重新添加")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else {
                        TextField("Zepp Life 账号（手机号 / 邮箱）", text: $zeppUser)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                    }
                    SecureField(isNew ? "Zepp Life 密码" : "新密码（留空不改）", text: $password)
                } header: {
                    Text("账户")
                } footer: {
                    Text(isNew
                         ? "添加前会验证 Zepp Life 账号与密码，验证通过才保存；凭据加密后仅存服务端"
                         : "填了密码会先登录 Zepp Life 验证，验证不过不会保存")
                }

                Section {
                    TextField("备注（可不填）", text: $note)
                } header: {
                    Text("显示")
                }

                Section {
                    Toggle("随机步数", isOn: $randomOn)
                    if randomOn {
                        NumberField(placeholder: "下限", text: $minText, suffix: "步")
                        NumberField(placeholder: "上限", text: $maxText, suffix: "步")
                    } else {
                        NumberField(placeholder: "固定步数", text: $minText, suffix: "步")
                    }
                } header: {
                    Text("步数")
                } footer: {
                    Text(randomOn
                         ? "每次在 \(minText) ~ \(maxText) 之间取一个值（1000 ~ 98800）"
                         : "关掉随机后，每次刷固定的 \(minText) 步")
                }

                if let errorText = errorText {
                    Section {
                        Label(errorText, systemImage: "exclamationmark.circle.fill")
                            .font(.footnote)
                            .foregroundColor(Theme.danger)
                    }
                }
            }
            .navigationTitle(isNew ? "添加 Zepp 账户" : "编辑账户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "验证并添加" : "保存") { save() }
                        .disabled(saving || !canSave)
                }
            }
            .overlay {
                if saving {
                    ProgressOverlay(title: isNew ? "验证中…" : "保存中…", message: "正在向 Zepp Life 校验账号")
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard let account = account else { return }
            note = account.note ?? ""
            randomOn = account.randomMin != account.randomMax
            minText = "\(account.randomMin)"
            maxText = "\(account.randomMax)"
        }
    }

    private var canSave: Bool {
        let minValue = Int(minText) ?? 0
        let maxValue = randomOn ? (Int(maxText) ?? 0) : minValue
        guard minValue >= 1000, maxValue <= 98800, minValue <= maxValue else { return false }
        if isNew {
            return zeppUser.trimmingCharacters(in: .whitespaces).count >= 3 && !password.isEmpty
        }
        return true
    }

    private func save() {
        let minValue = Int(minText) ?? 12000
        let maxValue = randomOn ? (Int(maxText) ?? 20000) : minValue
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let user = zeppUser.trimmingCharacters(in: .whitespacesAndNewlines)
        saving = true
        errorText = nil
        Task {
            defer { saving = false }
            do {
                let token = try session.requireToken()
                if let account = account {
                    _ = try await API.updateAccount(
                        token: token,
                        id: account.id,
                        note: trimmedNote,
                        password: password,
                        min: minValue,
                        max: maxValue
                    )
                } else {
                    _ = try await API.createAccount(
                        token: token,
                        user: user,
                        password: password,
                        note: trimmedNote,
                        min: minValue,
                        max: maxValue
                    )
                }
                await onSaved()
                dismiss()
            } catch {
                errorText = (error as? APIError)?.message ?? "保存失败，请稍后重试"
            }
        }
    }
}
