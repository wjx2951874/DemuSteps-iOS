import SwiftUI

struct AddAccountView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var zeppUser = ""
    @State private var zeppPassword = ""
    @State private var note = ""
    @State private var minSteps = "18000"
    @State private var maxSteps = "25000"
    @State private var saving = false
    @State private var errorText: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("邮箱 / 手机号", text: $zeppUser)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.emailAddress)
                    SecureField("密码", text: $zeppPassword)
                    TextField("备注（可选）", text: $note)
                    Text("凭据加密后存在 Demu 服务端，手机本地不留存")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                } header: {
                    Text("Zepp Life 账号")
                }

                Section {
                    TextField("下限", text: $minSteps)
                        .keyboardType(.numberPad)
                    TextField("上限", text: $maxSteps)
                        .keyboardType(.numberPad)
                    Text("仅「随机」模式使用，范围 1000–98800")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                } header: {
                    Text("随机步数范围")
                }

                if let errorText = errorText {
                    Section {
                        Text(errorText)
                            .font(.system(size: 13))
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("添加账号")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(saving || zeppUser.isEmpty || zeppPassword.isEmpty)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        saving = true
        let minStepsValue = Int(minSteps) ?? 18000
        let maxStepsValue = Int(maxSteps) ?? 25000
        Task {
            let message = await session.addAccount(
                user: zeppUser.trimmingCharacters(in: .whitespacesAndNewlines),
                password: zeppPassword,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                minSteps: minStepsValue,
                maxSteps: maxStepsValue
            )
            saving = false
            if let message = message {
                errorText = message
            } else {
                dismiss()
            }
        }
    }
}
