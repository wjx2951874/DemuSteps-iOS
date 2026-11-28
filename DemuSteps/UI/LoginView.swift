import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: Session
    @State private var identifier = ""
    @State private var password = ""
    @FocusState private var focused: Field?

    private enum Field {
        case identifier
        case password
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    header
                    form
                    footnote
                }
                .padding(.horizontal, 20)
                .padding(.top, 48)
                .padding(.bottom, 32)
            }
        }
        .alert("提示", isPresented: alertBinding) {
            Button("好", role: .cancel) { session.alertText = nil }
        } message: {
            Text(session.alertText ?? "")
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Theme.accent)
                    .frame(width: 76, height: 76)
                Image(systemName: "figure.walk")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(.white)
            }
            Text("Demu 刷步")
                .font(.system(size: 25, weight: .bold))
            Text("登录 Demu 账户，步数由服务端提交")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
        .padding(.bottom, 8)
    }

    private var form: some View {
        VStack(spacing: 14) {
            TextField("邮箱 / 用户名", text: $identifier)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.asciiCapable)
                .textFieldStyle(.roundedBorder)
                .focused($focused, equals: .identifier)
                .onSubmit { focused = .password }

            SecureField("密码", text: $password)
                .textFieldStyle(.roundedBorder)
                .focused($focused, equals: .password)
                .onSubmit { submit() }

            Button(action: submit) {
                ZStack {
                    if session.busy {
                        ProgressView()
                    } else {
                        Text("登录")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(session.busy || identifier.isEmpty || password.isEmpty)
        }
        .card()
    }

    private var footnote: some View {
        Text("账号、Zepp 凭据与刷步记录都在 Demu 服务端，客户端只保存登录 token")
            .font(.system(size: 11))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { session.alertText != nil },
            set: { if !$0 { session.alertText = nil } }
        )
    }

    private func submit() {
        focused = nil
        let id = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            await session.login(identifier: id, password: password)
        }
    }
}
