import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: Session

    @State private var mode = 0
    @State private var identifier = ""
    @State private var password = ""
    @State private var email = ""
    @State private var username = ""
    @State private var code = ""
    @State private var busy = false
    @State private var sending = false
    @State private var cooldown = 0
    @State private var errorText: String?
    @State private var infoText: String?
    @FocusState private var focused: Int?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    Picker("模式", selection: $mode) {
                        Text("登录").tag(0)
                        Text("注册").tag(1)
                        Text("找回密码").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                }

                if mode == 0 { loginSection }
                if mode == 1 { registerSection }
                if mode == 2 { resetSection }

                Section {
                    if let errorText = errorText {
                        Label(errorText, systemImage: "exclamationmark.circle.fill")
                            .font(.footnote)
                            .foregroundColor(Theme.danger)
                    }
                    if let infoText = infoText {
                        Label(infoText, systemImage: "checkmark.circle.fill")
                            .font(.footnote)
                            .foregroundColor(Theme.success)
                    }
                    Text("账号、Zepp 凭据和刷步记录都在 Demu 服务端，本机只保存登录 token")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Demu 刷步")
            .task { }
            .alert("提示", isPresented: Binding(
                get: { session.alertText != nil },
                set: { if !$0 { session.alertText = nil } }
            )) {
                Button("好", role: .cancel) { session.alertText = nil }
            } message: {
                Text(session.alertText ?? "")
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - 三种表单

    private var loginSection: some View {
        Section(header: Text("Demu 账户")) {
            TextField("邮箱 / 用户名", text: $identifier)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.asciiCapable)
                .focused($focused, equals: 0)
            SecureField("密码", text: $password)
                .focused($focused, equals: 1)
                .onSubmit(runLogin)

            Button(action: runLogin) {
                HStack {
                    Spacer()
                    if busy { ProgressView() } else { Text("登录").fontWeight(.semibold) }
                    Spacer()
                }
            }
            .disabled(busy || identifier.isEmpty || password.isEmpty)
        }
    }

    private var registerSection: some View {
        Section(header: Text("注册 Demu 账户"), footer: Text("验证码会发到邮箱，6 位数字，10 分钟内有效")) {
            TextField("邮箱", text: $email)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
            HStack {
                TextField("验证码", text: $code)
                    .keyboardType(.numberPad)
                Button(cooldown > 0 ? "\(cooldown)s" : "发送") { sendCode() }
                    .disabled(sending || cooldown > 0 || email.isEmpty)
            }
            TextField("用户名（可选）", text: $username)
                .textInputAutocapitalization(.never)
            SecureField("密码（至少 6 位）", text: $password)

            Button(action: runRegister) {
                HStack {
                    Spacer()
                    if busy { ProgressView() } else { Text("注册并登录").fontWeight(.semibold) }
                    Spacer()
                }
            }
            .disabled(busy || email.isEmpty || code.isEmpty || password.isEmpty)
        }
    }

    private var resetSection: some View {
        Section(header: Text("找回密码"), footer: Text("验证码会发到账号绑定邮箱")) {
            TextField("邮箱 / 用户名", text: $identifier)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
            HStack {
                TextField("验证码", text: $code)
                    .keyboardType(.numberPad)
                Button(cooldown > 0 ? "\(cooldown)s" : "发送") { sendResetCode() }
                    .disabled(sending || cooldown > 0 || identifier.isEmpty)
            }
            SecureField("新密码", text: $password)

            Button(action: runReset) {
                HStack {
                    Spacer()
                    if busy { ProgressView() } else { Text("重置并登录").fontWeight(.semibold) }
                    Spacer()
                }
            }
            .disabled(busy || identifier.isEmpty || code.isEmpty || password.isEmpty)
        }
    }

    // MARK: - 动作

    private func runLogin() {
        focused = nil
        busy = true
        errorText = nil
        let id = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            defer { busy = false }
            do {
                try await session.login(identifier: id, password: password)
            } catch {
                handle(error)
            }
        }
    }

    private func runRegister() {
        focused = nil
        busy = true
        errorText = nil
        let mail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            defer { busy = false }
            do {
                try await session.register(email: mail, password: password, username: username, code: code)
            } catch {
                handle(error)
            }
        }
    }

    private func runReset() {
        focused = nil
        busy = true
        errorText = nil
        let id = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            defer { busy = false }
            do {
                let out = try await API.resetPassword(identifier: id, code: code, password: password)
                session.applyNewToken(out.token)
            } catch {
                handle(error)
            }
        }
    }

    private func sendCode() {
        sending = true
        errorText = nil
        let mail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            defer { sending = false }
            do {
                _ = try await API.sendCode(email: mail)
                infoText = "验证码已发送到 \(mail)"
                startCooldown()
            } catch {
                handle(error)
            }
        }
    }

    private func sendResetCode() {
        sending = true
        errorText = nil
        let id = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            defer { sending = false }
            do {
                _ = try await API.forgotCode(identifier: id)
                infoText = "验证码已发送，请查收邮箱"
                startCooldown()
            } catch {
                handle(error)
            }
        }
    }

    private func startCooldown() {
        cooldown = 60
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            DispatchQueue.main.async {
                if cooldown <= 1 {
                    cooldown = 0
                    timer.invalidate()
                } else {
                    cooldown -= 1
                }
            }
        }
    }

    private func handle(_ error: Error) {
        errorText = (error as? APIError)?.message ?? "请求失败，请稍后重试"
    }
}
