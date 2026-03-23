import SwiftUI

struct LoginView: View {
    @Binding var isLoggedIn: Bool
    
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showRegister = false
    @State private var showForgotPassword = false
    @AppStorage("rememberMe") private var rememberMe = false
    @AppStorage("savedEmail") private var savedEmail = ""
    
    // 错误类型枚举
    enum LoginErrorType {
        case none
        case empty
        case invalidEmail
        case weakPassword
        case wrongCredentials
        case userNotFound
        case networkError
        case serverError
        case unknown
    }
    @State private var errorType: LoginErrorType = .none
    @State private var shakeEmailField = false
    @State private var shakePasswordField = false
    @State private var showLoginSuccess = false
    @State private var successScale: CGFloat = 0.5
    
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(hex: "171320"),
                        Color(hex: "22192D"),
                        Color(hex: "2A1F34"),
                        Color(hex: "18141F")
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                Circle()
                    .fill(Color(hex: "E8B3C3").opacity(0.24))
                    .frame(width: 280, height: 280)
                    .blur(radius: 44)
                    .offset(x: -120, y: -300)

                Circle()
                    .fill(Color(hex: "E8C89C").opacity(0.18))
                    .frame(width: 220, height: 220)
                    .blur(radius: 42)
                    .offset(x: 150, y: -240)

                Circle()
                    .fill(Color(hex: "7C8DFF").opacity(0.16))
                    .frame(width: 220, height: 220)
                    .blur(radius: 50)
                    .offset(x: 140, y: 260)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        loginHeroSection
                        loginFormSection
                        loginSupportSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, max(proxy.safeAreaInsets.top, 18) + 8)
                    .padding(.bottom, max(proxy.safeAreaInsets.bottom, 24) + 28)
                }
            }
        }
        .sheet(isPresented: $showRegister) {
            RegisterView(isLoggedIn: $isLoggedIn)
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView(showDismiss: $showForgotPassword)
        }
        .overlay {
            if showLoginSuccess {
                ZStack {
                    Color.black.opacity(0.7)
                        .ignoresSafeArea()
                        .transition(.opacity)
                    
                    VStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [Color.green.opacity(0.3), Color.green.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 100, height: 100)
                                .scaleEffect(successScale)
                            
                            Circle()
                                .fill(DesignSystem.Colors.primaryGradient)
                                .frame(width: 80, height: 80)
                                .scaleEffect(successScale)
                            
                            Image(systemName: "checkmark")
                                .font(.system(size: 40, weight: .bold))
                                .foregroundColor(.white)
                                .scaleEffect(successScale)
                        }
                        
                        Text("登入成功")
                            .font(.title2.bold())
                            .foregroundColor(.white)
                    }
                }
                .transition(.opacity)
                .onAppear {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                        successScale = 1.0
                    }
                }
            }
        }
    }

    private var loginHeroSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "F0BCC8"), Color(hex: "E4A9B7")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 82, height: 82)
                    .shadow(color: Color(hex: "E4A9B7").opacity(0.26), radius: 16, y: 10)

                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("星遇")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("讓熟悉的陪伴，回到你手邊。")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.76))
                    .lineSpacing(4)
            }

            HStack(spacing: 10) {
                loginFeatureChip(icon: "envelope.badge.fill", title: "電子郵件登入")
                loginFeatureChip(icon: "brain.head.profile", title: "延續陪伴記憶")
            }
        }
    }

    private var loginFormSection: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                Text("歡迎回來")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(hex: "FFD6A1"))

                Text("登入後繼續對話")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("目前支援電子郵件登入。登入後會保留你的既有會話、陪伴設定與個人偏好。")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.7))
                    .lineSpacing(4)
            }

            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    fieldLabel("電子郵件")
                    customTextField(placeholder: "name@example.com", text: $email, icon: "envelope.fill")
                }

                VStack(alignment: .leading, spacing: 8) {
                    fieldLabel("密碼")
                    customSecureField(placeholder: "請輸入密碼", text: $password, icon: "lock.fill")
                }
            }
            .onAppear {
                if rememberMe && !savedEmail.isEmpty {
                    email = savedEmail
                }
            }

            HStack(alignment: .center) {
                Toggle(isOn: $rememberMe) {
                    Text("記住電子郵件")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.74))
                }
                .toggleStyle(RememberMeToggleStyle())
                .onChange(of: rememberMe) { newValue in
                    if newValue && !savedEmail.isEmpty {
                        email = savedEmail
                    }
                }

                Spacer()

                Button(action: { showForgotPassword = true }) {
                    Text("忘記密碼？")
                        .font(.subheadline)
                        .foregroundColor(Color(hex: "FFD6A1"))
                }
                .accessibilityIdentifier("forgotPasswordButton")
            }

            VStack(spacing: 16) {
                if let error = errorMessage {
                    LoginErrorView(message: error, errorType: errorType)
                }

                Button(action: login) {
                    Group {
                        if isLoading {
                            ProgressView().tint(.white)
                        } else {
                            HStack(spacing: 8) {
                                Text("登入並繼續")
                                Image(systemName: "arrow.right")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                        }
                    }
                    .background(
                        LinearGradient(
                            colors: [Color(hex: "EEB6C4"), Color(hex: "E4A0B4"), Color(hex: "E6C39C")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: Color(hex: "E4A9B7").opacity(0.2), radius: 14, y: 8)
                }
                .disabled(isLoading || email.isEmpty || password.isEmpty)
                .accessibilityIdentifier("loginButton")

                HStack(spacing: 6) {
                    Text("還沒有帳號？")
                        .foregroundColor(.white.opacity(0.58))
                    Button(action: { showRegister = true }) {
                        Text("立即註冊")
                            .foregroundColor(.white)
                            .fontWeight(.bold)
                    }
                    .accessibilityIdentifier("registerButton")
                }
                .font(.subheadline)
            }
        }
        .padding(24)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var loginSupportSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("登入方式")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text("目前提供電子郵件與密碼登入。其他方式開放後，會在這裡顯示。")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.68))
                .lineSpacing(3)

            HStack(spacing: 12) {
                socialLoginBadge(icon: "envelope.fill", title: "Email")
                socialLoginBadge(icon: "lock.shield.fill", title: "密碼保護")
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.72))
    }
    
    @ViewBuilder
    private func customTextField(placeholder: String, text: Binding<String>, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(Color(hex: "FFD6A1"))
            ZStack(alignment: .leading) {
                if text.wrappedValue.isEmpty {
                    Text(placeholder)
                        .foregroundColor(Color.white.opacity(0.34))
                }

                TextField("", text: text)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.09))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .accessibilityIdentifier("emailTextField")
    }
    
    @ViewBuilder
    private func customSecureField(placeholder: String, text: Binding<String>, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(Color(hex: "FFD6A1"))
            ZStack(alignment: .leading) {
                if text.wrappedValue.isEmpty {
                    Text(placeholder)
                        .foregroundColor(Color.white.opacity(0.34))
                }

                SecureField("", text: text)
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.09))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .accessibilityIdentifier("passwordSecureField")
    }

    private func loginFeatureChip(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(.white.opacity(0.84))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private func socialLoginBadge(icon: String, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
            Text(title)
                .font(.system(size: 14, weight: .semibold))
        }
        .foregroundColor(.white.opacity(0.74))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
    
    private func login() {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "請輸入電子郵件和密碼"
            errorType = .empty
            return
        }
        
        if !isValidEmail(email) {
            errorMessage = "請輸入有效的電子郵件地址"
            errorType = .invalidEmail
            shakeEmailField = true
            return
        }
        
        if password.count < 6 {
            errorMessage = "密碼至少需要 6 碼"
            errorType = .weakPassword
            shakePasswordField = true
            return
        }
        
        isLoading = true
        errorMessage = nil
        errorType = .none
        
        Task {
            do {
                let response = try await APIClient.shared.login(email: email, password: password)
                await MainActor.run {
                    AppSession.saveLogin(userID: response.user_id, token: response.token, notify: false)
                    
                    if rememberMe {
                        savedEmail = email
                    }
                    
                    showLoginSuccess = true
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        withAnimation(.easeOut(duration: 0.3)) {
                            isLoggedIn = true
                            NotificationCenter.default.post(name: .userDidLogin, object: nil)
                        }
                    }
                }
            } catch let error as APIError {
                await MainActor.run {
                    switch error {
                    case .serverError(let code, _):
                        if code == 401 || code == 403 {
                            errorMessage = "電子郵件或密碼錯誤，請重新輸入"
                            errorType = .wrongCredentials
                        } else if code == 404 {
                            errorMessage = "找不到帳號，請先註冊"
                            errorType = .userNotFound
                        } else {
                            errorMessage = "伺服器暫時忙碌，請稍後再試"
                            errorType = .serverError
                        }
                    case .networkError:
                        errorMessage = "網路連線失敗，請檢查網路狀態"
                        errorType = .networkError
                    default:
                        errorMessage = error.localizedDescription
                        errorType = .unknown
                    }
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = "登入失敗，請稍後再試"
                    errorType = .unknown
                    isLoading = false
                }
            }
        }
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: email)
    }
}

struct RememberMeToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: {
            configuration.isOn.toggle()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(configuration.isOn ? DesignSystem.Colors.primary : Color.white.opacity(0.5), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    
                    if configuration.isOn {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(DesignSystem.Colors.primaryGradient)
                            .frame(width: 22, height: 22)
                        
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                
                configuration.label
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct LoginErrorView: View {
    let message: String
    let errorType: LoginView.LoginErrorType
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 16, weight: .semibold))
            
            Text(message)
                .font(.subheadline)
                .lineLimit(2)
            
            Spacer()
            
            if showFixButton {
                Button(action: {}) {
                    Text(fixButtonText)
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(backgroundColor.opacity(0.9))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor.opacity(0.5), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
        .transition(.move(edge: .top).combined(with: .opacity))
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: message)
    }
    
    private var iconName: String {
        switch errorType {
        case .networkError:
            return "wifi.slash"
        case .wrongCredentials, .userNotFound:
            return "exclamationmark.lock.fill"
        case .invalidEmail:
            return "envelope.badge.fill"
        default:
            return "exclamationmark.triangle.fill"
        }
    }
    
    private var backgroundColor: Color {
        switch errorType {
        case .networkError:
            return Color.orange
        case .wrongCredentials, .userNotFound:
            return Color.red
        default:
            return Color.red.opacity(0.8)
        }
    }
    
    private var borderColor: Color {
        switch errorType {
        case .networkError:
            return Color.orange
        case .wrongCredentials, .userNotFound:
            return Color.red
        default:
            return Color.red.opacity(0.5)
        }
    }
    
    private var showFixButton: Bool {
        switch errorType {
        case .wrongCredentials:
            return true
        case .userNotFound:
            return true
        case .networkError:
            return false
        default:
            return false
        }
    }
    
    private var fixButtonText: String {
        switch errorType {
        case .wrongCredentials:
            return "重設密碼"
        case .userNotFound:
            return "立即註冊"
        default:
            return "重試"
        }
    }
}

#Preview {
    LoginView(isLoggedIn: .constant(false))
}
