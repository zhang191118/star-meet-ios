import SwiftUI

struct ForgotPasswordView: View {
    @Binding var showDismiss: Bool
    @Environment(\.dismiss) private var dismiss

    @State private var email: String = ""
    @State private var verifyCode: String = ""
    @State private var newPassword: String = ""
    @State private var confirmPassword: String = ""
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var showVerifyCodeSent: Bool = false
    @State private var showSuccess: Bool = false
    @State private var countdown: Int = 0
    @State private var step: ResetStep = .inputEmail

    enum ResetStep {
        case inputEmail
        case resetPassword
    }

    var body: some View {
        NavigationStack {
            ZStack {
                resetBackground

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        heroSection
                        progressSection
                        contentCard
                        statusBanner
                        actionSection
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .accessibilityIdentifier("dismissButton")
                }
            }
            .alert("验证码已发送", isPresented: $showVerifyCodeSent) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text("请到邮箱里查看验证码，再回来继续。")
            }
            .alert("密码已重置", isPresented: $showSuccess) {
                Button("去登录", role: .cancel) {
                    showDismiss = false
                    dismiss()
                }
            } message: {
                Text("可以直接用新密码继续登录。")
            }
        }
    }

    private var resetBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "120F23"),
                    Color(hex: "1A132D"),
                    Color(hex: "241A38"),
                    Color(hex: "0F0B1B")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "FF8FB8").opacity(0.22))
                .frame(width: 260, height: 260)
                .blur(radius: 50)
                .offset(x: -130, y: -260)

            Circle()
                .fill(Color(hex: "93C5FD").opacity(0.14))
                .frame(width: 220, height: 220)
                .blur(radius: 48)
                .offset(x: 160, y: 260)
        }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "FFD39A"), Color(hex: "FF8FB8"), Color(hex: "A78BFA")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 76, height: 76)
                    .shadow(color: Color(hex: "FF8FB8").opacity(0.28), radius: 16, y: 10)

                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(step == .inputEmail ? "找回你的账号入口" : "设置一个新的密码")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(step == .inputEmail
                     ? "先确认邮箱和验证码，我们尽量把流程做得短一点，不让你来回兜圈。"
                     : "重置成功后就能直接回到聊天，不会影响角色关系和历史记录。")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.72))
                    .lineSpacing(4)
            }
        }
        .padding(.top, 6)
    }

    private var progressSection: some View {
        HStack(spacing: 12) {
            stepChip(index: 1, title: "验证邮箱", isActive: true, isComplete: step == .resetPassword)
            stepChip(index: 2, title: "设置新密码", isActive: step == .resetPassword, isComplete: false)
        }
    }

    private var contentCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text(step == .inputEmail ? "Step 1" : "Step 2")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.46))

                Text(step == .inputEmail ? "确认邮箱身份" : "创建新密码")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(step == .inputEmail
                     ? "验证码会发到你注册时使用的邮箱。"
                     : "密码至少 6 位，建议和旧密码拉开差异。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.62))
                    .lineSpacing(3)
            }

            if step == .inputEmail {
                VStack(spacing: 16) {
                    inputBlock(title: "邮箱") {
                        HStack(spacing: 10) {
                            Image(systemName: "envelope.fill")
                                .foregroundColor(Color.white.opacity(0.46))
                            TextField("输入邮箱地址", text: $email)
                                .textContentType(.emailAddress)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                                .foregroundColor(.white)
                                .accessibilityIdentifier("emailTextField")
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("验证码")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.76))

                        HStack(spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: "number")
                                    .foregroundColor(Color.white.opacity(0.46))
                                TextField("输入验证码", text: $verifyCode)
                                    .foregroundColor(.white)
                                    .accessibilityIdentifier("verifyCodeTextField")
                            }

                            VerifyCodeButton(
                                countdown: countdown,
                                isEmailValid: isValidEmail(email),
                                showSuccess: false,
                                action: sendVerifyCode
                            )
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 15)
                        .background(inputBackground)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "clock.badge")
                            .foregroundColor(Color(hex: "FFD79C"))
                        Text("通常几秒内就会收到验证码，未收到时可以 60 秒后重新发送。")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.58))
                        Spacer()
                    }
                }
            } else {
                VStack(spacing: 16) {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(Color(hex: "86EFAC"))
                        Text(email)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white.opacity(0.78))
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("新密码")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.white.opacity(0.76))
                            Spacer()
                            if !newPassword.isEmpty {
                                PasswordStrengthIndicator(password: newPassword)
                            }
                        }

                        SecureField("输入新密码（至少 6 位）", text: $newPassword)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 15)
                            .background(inputBackground)
                            .accessibilityIdentifier("newPasswordSecureField")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("确认密码")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.76))

                        SecureField("再次输入新密码", text: $confirmPassword)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 15)
                            .background(inputBackground)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var statusBanner: some View {
        Group {
            if let error = errorMessage {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.white)
                    Text(error)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                        .lineSpacing(3)
                    Spacer(minLength: 0)
                }
                .padding(16)
                .background(Color(hex: "D9465F").opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private var actionSection: some View {
        VStack(spacing: 14) {
            if step == .inputEmail {
                Button(action: verifyCodeAndProceed) {
                    Group {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                        } else {
                            HStack(spacing: 8) {
                                Text("验证并继续")
                                Image(systemName: "arrow.right")
                            }
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                        }
                    }
                    .background(primaryGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: Color(hex: "FF8FB8").opacity(0.3), radius: 18, y: 10)
                }
                .disabled(email.isEmpty || verifyCode.isEmpty || isLoading)
                .opacity(email.isEmpty || verifyCode.isEmpty ? 0.72 : 1)
            } else {
                Button(action: resetPassword) {
                    Group {
                        if isLoading {
                            ProgressView()
                                .tint(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                        } else {
                            Text("确认重置密码")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                        }
                    }
                    .background(primaryGradient)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: Color(hex: "FF8FB8").opacity(0.3), radius: 18, y: 10)
                }
                .disabled(!isPasswordValid || isLoading)
                .opacity(isPasswordValid ? 1 : 0.72)

                Button(action: { step = .inputEmail }) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("返回上一步")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.76))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var primaryGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "FF8FB8"), Color(hex: "FF6B8A"), Color(hex: "F6A950")],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var inputBackground: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
    }

    private func stepChip(index: Int, title: String, isActive: Bool, isComplete: Bool) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(isComplete ? Color(hex: "86EFAC") : (isActive ? Color.white : Color.white.opacity(0.1)))
                    .frame(width: 28, height: 28)

                Image(systemName: isComplete ? "checkmark" : "\(index).circle.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(isActive || isComplete ? Color(hex: "130F24") : .white.opacity(0.6))
            }

            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white.opacity(isActive || isComplete ? 0.9 : 0.56))

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color.white.opacity(isActive || isComplete ? 0.10 : 0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func inputBlock<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.76))

            content()
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
                .background(inputBackground)
        }
    }

    private var isPasswordValid: Bool {
        newPassword.count >= 6 && newPassword == confirmPassword
    }

    private func sendVerifyCode() {
        guard isValidEmail(email) else {
            errorMessage = "请输入有效的邮箱地址"
            return
        }

        Task {
            do {
                try await APIClient.shared.sendVerifyCode(email: email, type: "reset-password")
                await MainActor.run {
                    showVerifyCodeSent = true
                    errorMessage = nil
                    countdown = 60
                    startCountdown()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func startCountdown() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            if countdown > 0 {
                countdown -= 1
            } else {
                timer.invalidate()
            }
        }
    }

    private func verifyCodeAndProceed() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                try await APIClient.shared.verifyCode(email: email, code: verifyCode, type: "reset-password")
                await MainActor.run {
                    step = .resetPassword
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }

    private func resetPassword() {
        guard isPasswordValid else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                try await APIClient.shared.resetPassword(email: email, code: verifyCode, password: newPassword)
                await MainActor.run {
                    showSuccess = true
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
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
