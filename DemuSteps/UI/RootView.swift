import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: Session
    @AppStorage("demu.theme") private var themeMode = "system"

    var body: some View {
        Group {
            if session.isLoggedIn {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .preferredColorScheme(preferredScheme)
        .alert("提示", isPresented: Binding(
            get: { session.alertText != nil },
            set: { if !$0 { session.alertText = nil } }
        )) {
            Button("好", role: .cancel) { session.alertText = nil }
        } message: {
            Text(session.alertText ?? "")
        }
        .alert("提示", isPresented: Binding(
            get: { session.toast != nil },
            set: { if !$0 { session.toast = nil } }
        )) {
            Button("好", role: .cancel) { session.toast = nil }
        } message: {
            Text(session.toast ?? "")
        }
    }

    private var preferredScheme: ColorScheme? {
        switch themeMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var session: Session
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            StepTabView()
                .tabItem { tabLabel("刷步", image: GlyphImage.run()) }
                .tag(0)

            AutomationTabView()
                .tabItem { Label("自动化", systemImage: "clock") }
                .tag(1)

            SettingsTabView()
                .tabItem { Label("设置", systemImage: "gearshape") }
                .tag(2)
        }
        .tint(Theme.accent)
        .task {
            try? await session.reloadMe()
        }
    }

    private func tabLabel(_ title: String, image: UIImage) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(uiImage: image)
                .renderingMode(.template)
        }
    }
}
