import SwiftUI

struct SettingsTabView: View {
    @EnvironmentObject private var session: Session
    @AppStorage("demu.theme") private var themeMode = "system"

    @State private var pointsBalance: Int?
    @State private var pointsUsedToday: Int?
    @State private var showProfile = false
    @State private var showEmail = false
    @State private var showPassword = false
    @State private var showPrivacy = false
    @State private var confirmLogout = false

    var body: some View {
        NavigationView {
            List {
                accountSection
                if session.isAdmin { adminSection }
                generalSection
                aboutSection
                logoutSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("设置")
            .sheet(isPresented: $showProfile) {
                ProfileEditorView()
                    .environmentObject(session)
            }
            .sheet(isPresented: $showEmail) {
                EmailRebindView()
                    .environmentObject(session)
            }
            .sheet(isPresented: $showPassword) {
                PasswordChangeView()
                    .environmentObject(session)
            }
            .sheet(isPresented: $showPrivacy) {
                PrivacyView()
            }
            .alert("退出登录", isPresented: $confirmLogout) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) { session.logout() }
            } message: {
                Text("退出后需要重新登录；服务端的自动化规则仍会继续执行。")
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .task {
            guard let token = session.token else { return }
            if let out = try? await API.points(token: token) {
                pointsBalance = out.points
                pointsUsedToday = out.usedToday
            }
        }
    }

    // MARK: - 账户

    private var accountSection: some View {
        Section {
            HStack(spacing: 14) {
                avatar
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.me?.displayName ?? "未登录")
                        .font(.system(size: 17, weight: .semibold))
                    Text(session.me?.email ?? "登录后可同步账户信息")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(.vertical, 4)

            Button {
                showProfile = true
            } label: {
                settingRow(icon: "person.crop.circle", title: "编辑资料", detail: "昵称 / 头像")
            }
            Button {
                showEmail = true
            } label: {
                settingRow(icon: "envelope", title: "换绑邮箱", detail: "双重验证码确认")
            }
            Button {
                showPassword = true
            } label: {
                settingRow(icon: "lock.rotation", title: "修改密码", detail: nil)
            }
        } header: {
            Text("账户")
        } footer: {
            Text(session.me?.emailVerified == true ? "邮箱已验证" : "邮箱未验证，换绑后需重新验证")
        }
    }

    private var avatar: some View {
        Group {
            if let urlText = session.me?.avatar, let url = URL(string: urlText) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    avatarPlaceholder
                }
            } else {
                avatarPlaceholder
            }
        }
        .frame(width: 52, height: 52)
        .clipShape(Circle())
    }

    private var avatarPlaceholder: some View {
        ZStack {
            Circle().fill(Theme.accent.opacity(0.15))
            Text(String((session.me?.displayName ?? "D").prefix(1)))
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(Theme.accent)
        }
    }

    // MARK: - 管理

    private var adminSection: some View {
        Section {
            NavigationLink(destination: AdminView()) {
                settingRow(icon: "shield.lefthalf.filled", title: "管理后台", detail: "用户 / 积分 / 核销")
            }
        } header: {
            Text("管理员")
        }
    }

    // MARK: - 通用

    private var generalSection: some View {
        Section {
            Picker(selection: $themeMode) {
                Text("跟随系统").tag("system")
                Text("浅色").tag("light")
                Text("深色").tag("dark")
            } label: {
                Label("主题", systemImage: "circle.lefthalf.filled")
            }

            NavigationLink(destination: PointsView()) {
                HStack(spacing: 12) {
                    PaidIcon(color: Theme.accent)
                    Text("积分中心")
                    Spacer()
                    if let balance = pointsBalance {
                        Text(pointsUsedToday.map { "\(balance) 积分 · 今日 \($0) 次" } ?? "\(balance) 积分")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        } header: {
            Text("通用")
        } footer: {
            Text("主题会立即生效；积分中心可查余额、兑换码与订单")
        }
    }

    // MARK: - 关于

    private var aboutSection: some View {
        Section {
            Button {
                showPrivacy = true
            } label: {
                settingRow(icon: "hand.raised", title: "隐私说明", detail: nil)
            }
            KeyValueRow(title: "版本", value: Bundle.main.appVersion)
            Link(destination: URL(string: "https://github.com/wjx2951874/DemuSteps")!) {
                settingRow(icon: "chevron.left.forwardslash.chevron.right", title: "GitHub 源码", detail: "DemuSteps")
            }
            KeyValueRow(title: "作者", value: "酷安 @翰德姆")
        } header: {
            Text("关于")
        } footer: {
            Text("Demu 刷步 iOS 版是 DemuSteps 的客户端，步数由服务端账号级提交，不读写本机健康数据。")
        }
    }

    private var logoutSection: some View {
        Section {
            Button(role: .destructive) {
                confirmLogout = true
            } label: {
                HStack {
                    Spacer()
                    Text("退出登录")
                    Spacer()
                }
            }
            .disabled(!session.isLoggedIn)
        }
    }

    private func settingRow(icon: String, title: String, detail: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .frame(width: 22)
                .foregroundColor(Theme.accent)
            Text(title).foregroundColor(.primary)
            Spacer()
            if let detail = detail {
                Text(detail).font(.caption).foregroundColor(.secondary)
            }
            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - 编辑资料

struct ProfileEditorView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @State private var avatar = ""
    @State private var saving = false
    @State private var errorText: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("昵称", text: $nickname)
                } header: {
                    Text("昵称")
                } footer: {
                    Text("最多 20 个字符，留空则显示邮箱前缀")
                }
                Section {
                    TextField("头像图片直链（https://…）", text: $avatar)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                    if let url = URL(string: avatar), !avatar.isEmpty {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            Text("图片加载中…").font(.caption).foregroundColor(.secondary)
                        }
                        .frame(maxHeight: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                } header: {
                    Text("头像")
                } footer: {
                    Text("iOS 端只支持图片直链；留空保存即清除头像")
                }
                if let errorText = errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundColor(Theme.danger)
                    }
                }
            }
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }.disabled(saving)
                }
            }
            .onAppear {
                nickname = session.me?.nickname ?? ""
                avatar = session.me?.avatar ?? ""
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        saving = true
        errorText = nil
        Task {
            defer { saving = false }
            do {
                let token = try session.requireToken()
                let trimmedAvatar = avatar.trimmingCharacters(in: .whitespacesAndNewlines)
                _ = try await API.updateAvatar(token: token, dataUrl: trimmedAvatar.isEmpty ? nil : trimmedAvatar)
                let name = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
                let me = try await API.updateNickname(token: token, nickname: name)
                session.me = me
                dismiss()
            } catch {
                errorText = (error as? APIError)?.message ?? "保存失败"
            }
        }
    }
}

// MARK: - 换绑邮箱

struct EmailRebindView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var newEmail = ""
    @State private var oldCode = ""
    @State private var newCode = ""
    @State private var oldSent = false
    @State private var newSent = false
    @State private var cooldownOld = 0
    @State private var cooldownNew = 0
    @State private var saving = false
    @State private var errorText: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("新邮箱", text: $newEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                } header: {
                    Text("新邮箱")
                } footer: {
                    Text("需要同时通过原邮箱与新邮箱的验证码校验")
                }

                Section {
                    HStack {
                        TextField("原邮箱验证码", text: $oldCode)
                            .keyboardType(.numberPad)
                        Button(cooldownOld > 0 ? "\(cooldownOld)s" : "发送") {
                            sendOld()
                        }
                        .disabled(cooldownOld > 0 || saving)
                    }
                    HStack {
                        TextField("新邮箱验证码", text: $newCode)
                            .keyboardType(.numberPad)
                        Button(cooldownNew > 0 ? "\(cooldownNew)s" : "发送") {
                            sendNew()
                        }
                        .disabled(cooldownNew > 0 || saving || newEmail.isEmpty)
                    }
                } header: {
                    Text("验证码")
                } footer: {
                    Text(oldSent || newSent ? "验证码 10 分钟内有效，注意查收垃圾箱" : "先分别发送两侧验证码")
                }

                if let errorText = errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundColor(Theme.danger)
                    }
                }
            }
            .navigationTitle("换绑邮箱")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确认换绑") { submit() }
                        .disabled(saving || oldCode.count < 4 || newCode.count < 4 || newEmail.isEmpty)
                }
            }
            .overlay {
                if saving { ProgressOverlay(title: "换绑中…", message: "正在校验两侧验证码") }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func sendOld() {
        Task {
            do {
                let token = try session.requireToken()
                _ = try await API.sendChangeEmailCode(token: token, target: "old", newEmail: "")
                oldSent = true
                countdown(for: true)
            } catch {
                errorText = (error as? APIError)?.message
            }
        }
    }

    private func sendNew() {
        Task {
            do {
                let token = try session.requireToken()
                _ = try await API.sendChangeEmailCode(token: token, target: "new", newEmail: newEmail.trimmingCharacters(in: .whitespaces))
                newSent = true
                countdown(for: false)
            } catch {
                errorText = (error as? APIError)?.message
            }
        }
    }

    private func countdown(for old: Bool) {
        Task { @MainActor in
            for tick in stride(from: 60, through: 1, by: -1) {
                if old { cooldownOld = tick } else { cooldownNew = tick }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            if old { cooldownOld = 0 } else { cooldownNew = 0 }
        }
    }

    private func submit() {
        saving = true
        errorText = nil
        Task {
            defer { saving = false }
            do {
                let token = try session.requireToken()
                let me = try await API.changeEmail(
                    token: token,
                    oldCode: oldCode.trimmingCharacters(in: .whitespaces),
                    newCode: newCode.trimmingCharacters(in: .whitespaces),
                    newEmail: newEmail.trimmingCharacters(in: .whitespaces)
                )
                session.me = me
                session.toast = "邮箱已换绑"
                dismiss()
            } catch {
                errorText = (error as? APIError)?.message ?? "换绑失败"
            }
        }
    }
}

// MARK: - 修改密码

struct PasswordChangeView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss

    @State private var oldPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var saving = false
    @State private var errorText: String?

    var body: some View {
        NavigationView {
            Form {
                Section {
                    SecureField("当前密码", text: $oldPassword)
                    SecureField("新密码", text: $newPassword)
                    SecureField("再次输入新密码", text: $confirmPassword)
                } footer: {
                    Text("新密码至少 6 位；修改后当前设备登录态会保留")
                }
                if let errorText = errorText {
                    Section {
                        Text(errorText).font(.footnote).foregroundColor(Theme.danger)
                    }
                }
            }
            .navigationTitle("修改密码")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(saving || oldPassword.isEmpty || newPassword.count < 6 || newPassword != confirmPassword)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        saving = true
        errorText = nil
        Task {
            defer { saving = false }
            do {
                let token = try session.requireToken()
                _ = try await API.changePassword(token: token, oldPassword: oldPassword, newPassword: newPassword)
                session.toast = "密码已修改"
                dismiss()
            } catch {
                errorText = (error as? APIError)?.message ?? "修改失败"
            }
        }
    }
}

// MARK: - 隐私说明

struct PrivacyView: View {
    @Environment(\.dismiss) private var dismiss

    private let items: [(String, String)] = [
        ("步数如何生效", "App 把步数提交到 Demu 服务端，由服务端以你的 Zepp Life 账号登录后写入云端；微信运动读取绑定设备的步数，因此需先在微信里把数据来源绑到 Zepp 设备。"),
        ("本机健康数据", "iOS 版不申请 HealthKit 权限，也不读写本机「健康」里的步数，所有数据走网络接口。"),
        ("账号凭据", "Zepp 账号与密码在服务端加密保存，App 本地只存登录 token（钥匙串）；卸载 App 不会清除服务端数据。"),
        ("自动化规则", "规则保存在服务端并由服务端定时执行，即使 App 未打开也能按时刷步。"),
        ("数据删除", "删除 Zepp 账户会一并删除其历史执行记录；注销账号请联系作者。")
    ]

    var body: some View {
        NavigationView {
            List {
                ForEach(items, id: \.0) { item in
                    Section {
                        Text(item.1).font(.footnote)
                    } header: {
                        Text(item.0)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("隐私说明")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
