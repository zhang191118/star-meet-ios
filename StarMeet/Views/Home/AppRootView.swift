import SwiftUI

public struct AppRootView: View {
    @State private var isLoggedIn: Bool = false
    @State private var showSplash: Bool = true
    @State private var didAttemptDebugAutoLogin = false

    #if DEBUG
    private let debugLaunchOptions = DebugLaunchOptions.current
    #endif
    
    public init() {
        _isLoggedIn = State(initialValue: AppSession.isLoggedIn)
    }
    
    public var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "171320"),
                    Color(hex: "22192D"),
                    Color(hex: "18141F")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if showSplash {
                SplashScreenView()
                    .transition(.opacity)
            } else {
                if isLoggedIn {
                    loggedInRoot
                } else {
                    LoginView(isLoggedIn: $isLoggedIn)
                }
            }
        }
        .animation(.easeInOut(duration: 0.28), value: showSplash)
        .animation(.spring(response: 0.38, dampingFraction: 0.9), value: isLoggedIn)
        .onAppear {
            dismissSplashIfNeeded()
            runDebugAutoLoginIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .userDidLogout)) { _ in
            withAnimation {
                isLoggedIn = false
                AppSession.clearLogin()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .userDidLogin)) { _ in
            withAnimation {
                isLoggedIn = true
            }
        }
    }

    @ViewBuilder
    private var loggedInRoot: some View {
        #if DEBUG
        if let route = debugLaunchOptions.chatRoute {
            NavigationStack {
                ChatView(
                    characterID: route.characterID,
                    characterName: route.characterName,
                    characterAvatar: route.characterAvatar,
                    characterBackground: route.characterBackground,
                    bgImage: route.backgroundImage
                )
            }
        } else {
            MainTabBarView()
        }
        #else
        MainTabBarView()
        #endif
    }

    private func dismissSplashIfNeeded() {
        #if DEBUG
        if debugLaunchOptions.skipSplash {
            showSplash = false
            return
        }
        #endif

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.3)) {
                showSplash = false
            }
        }
    }

    private func runDebugAutoLoginIfNeeded() {
        #if DEBUG
        guard !didAttemptDebugAutoLogin,
              !AppSession.isLoggedIn,
              let email = debugLaunchOptions.autoLoginEmail,
              let password = debugLaunchOptions.autoLoginPassword else {
            return
        }

        didAttemptDebugAutoLogin = true
        APIClient.shared.login(email: email, password: password) { result in
            DispatchQueue.main.async {
                guard case .success(let response) = result else { return }
                AppSession.saveLogin(userID: response.user_id, token: response.token, notify: false)
                isLoggedIn = true
                NotificationCenter.default.post(name: .userDidLogin, object: nil)
            }
        }
        #endif
    }
}
