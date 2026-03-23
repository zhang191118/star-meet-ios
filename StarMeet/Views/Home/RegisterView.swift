import SwiftUI

struct RegisterView: View {
    @Binding var isLoggedIn: Bool
    @Environment(\.dismiss) private var dismiss

    @State private var email: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var nickname: String = ""
    @State private var verifyCode: String = ""
    @State private var selectedGender: String = "unknown"
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var countdown: Int = 0
    @State private var showCodeSentSuccess: Bool = false

    var body: some View {
        NavigationStack {
            ZStack {
                authBackground

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        heroSection
                        accountBasicsCard
                        profileCard
                        passwordCard
                        errorView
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
        }
    }

    private var authBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "130F24"),
                    Color(hex: "1A1230"),
                    Color(hex: "211735"),
                    Color(hex: "100C1E")
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "FF8FB8").opacity(0.25))
                .frame(width: 280, height: 280)
                .blur(radius: 48)
                .offset(x: -120, y: -280)

            Circle()
                .fill(Color(hex: "F6C15A").opacity(0.18))
                .frame(width: 220, height: 220)
                .blur(radius: 44)
                .offset(x: 140, y: -220)

            Circle()
                .fill(Color(hex: "7C8DFF").opacity(0.16))
                .frame(width: 240, height: 240)
                .blur(radius: 54)
                .offset(x: 150, y: 260)
        }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "FF8FB8"), Color(hex: "FF6B8A"), Color(hex: "F6A950")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 78, height: 78)
                    .shadow(color: Color(hex: "FF8FB8").opacity(0.35), radius: 18, y: 10)

                Image(systemName: "person.crop.circle.badge.plus")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("创建你的陪伴账号")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("先把账号建好，后面的聊天记录、关系进度和偏好设定都会稳稳留下来。")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.72))
                    .lineSpacing(4)
            }

            HStack(spacing: 10) {
                heroChip(icon: "sparkles", title: "快速开始")
                heroChip(icon: "heart.fill", title: "关系保留")
                heroChip(icon: "brain.head.profile", title: "长期记忆")
            }
        }
        .padding(.top, 6)
    }

    private var accountBasicsCard: some View {
        authCard(
            eyebrow: "Step 1",
            title: "先完成邮箱验证",
            subtitle: "验证码只发到你的注册邮箱，后续登录和找回密码也会更顺。"
        ) {
            VStack(spacing: 16) {
                inputBlock(title: "邮箱") {
                    TextField("输入邮箱地址", text: $email)
                        .textContentType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .foregroundColor(.white)
                        .accessibilityIdentifier("emailTextField")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("验证码")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.76))

                    HStack(spacing: 12) {
                        TextField("输入 6 位验证码", text: $verifyCode)
                            .foregroundColor(.white)
                            .accessibilityIdentifier("verifyCodeTextField")

                        VerifyCodeButton(
                            countdown: countdown,
                            isEmailValid: isValidEmail(email),
                            showSuccess: showCodeSentSuccess,
                            action: sendVerifyCode
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 15)
                    .background(inputBackground)
                }

                HStack(spacing: 8) {
                    Image(systemName: "envelope.badge")
                        .foregroundColor(Color(hex: "FFD79C"))
                    Text("如果收件箱没看到验证码，记得顺手看一下垃圾邮件。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.58))
                    Spacer()
                }
            }
        }
    }

    private var profileCard: some View {
        authCard(
            eyebrow: "Step 2",
            title: "补充一个舒服的起点",
            subtitle: "这些信息不会让页面变复杂，只是为了帮系统更快给到合适的角色氛围。"
        ) {
            VStack(spacing: 16) {
                inputBlock(title: "昵称（可选）") {
                    TextField("给自己起个喜欢的名字", text: $nickname)
                        .foregroundColor(.white)
                        .accessibilityIdentifier("nicknameTextField")
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("性别偏好")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.76))

                    HStack(spacing: 12) {
                        GenderButton(title: "男生", icon: "person.fill", isSelected: selectedGender == "male") {
                            selectedGender = "male"
                        }
                        .accessibilityIdentifier("maleGenderButton")

                        GenderButton(title: "女生", icon: "person.fill", isSelected: selectedGender == "female") {
                            selectedGender = "female"
                        }
                        .accessibilityIdentifier("femaleGenderButton")

                        GenderButton(title: "保密", icon: "sparkles", isSelected: selectedGender == "unknown") {
                            selectedGender = "unknown"
                        }
                        .accessibilityIdentifier("unknownGenderButton")
                    }
                }
            }
        }
    }

    private var passwordCard: some View {
        authCard(
            eyebrow: "Step 3",
            title: "设好密码就能进入",
            subtitle: "建议至少 6 位，最好混合字母和数字，这样后续更省心。"
        ) {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("密码")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.76))
                        Spacer()
                        if !password.isEmpty {
                            PasswordStrengthIndicator(password: password)
                        }
                    }

                    SecureField("输入密码（至少 6 位）", text: $password)
                        .textContentType(.newPassword)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 15)
                        .background(inputBackground)
                        .accessibilityIdentifier("passwordSecureField")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("确认密码")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.76))

                    HStack(spacing: 12) {
                        SecureField("再次输入密码", text: $confirmPassword)
                            .textContentType(.newPassword)
                            .foregroundColor(.white)
                            .accessibilityIdentifier("confirmPasswordSecureField")

                        if !confirmPassword.isEmpty {
                            Image(systemName: password == confirmPassword ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(password == confirmPassword ? Color(hex: "86EFAC") : Color(hex: "FCA5A5"))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 15)
                    .background(inputBackground)
                }
            }
        }
    }

    private var errorView: some View {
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
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(response: 0.3, dampingFraction: 0.75), value: errorMessage)
            }
        }
    }

    private var actionSection: some View {
        VStack(spacing: 16) {
            Button(action: register) {
                Group {
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                    } else {
                        HStack(spacing: 8) {
                            Text("创建并进入")
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                    }
                }
                .background(
                    LinearGradient(
                        colors: [Color(hex: "FF8FB8"), Color(hex: "FF6B8A"), Color(hex: "F6A950")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Color(hex: "FF8FB8").opacity(0.3), radius: 18, y: 10)
            }
            .disabled(!isFormValid || isLoading)
            .opacity(isFormValid ? 1 : 0.72)
            .accessibilityIdentifier("registerButton")

            VStack(spacing: 8) {
                Text("注册即表示你同意使用基础账号能力，聊天记录和偏好设置会自动同步。")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.52))
                    .multilineTextAlignment(.center)

                HStack(spacing: 6) {
                    Text("已经有账号？")
                        .foregroundColor(.white.opacity(0.6))
                    Button(action: { dismiss() }) {
                        Text("返回登录")
                            .foregroundColor(.white)
                            .fontWeight(.bold)
                    }
                    .accessibilityIdentifier("loginButton")
                }
                .font(.subheadline)
            }
        }
    }

    private var inputBackground: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
            )
    }

    private func authCard<Content: View>(
        eyebrow: String,
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text(eyebrow.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.46))
                Text(title)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.62))
                    .lineSpacing(3)
            }

            content()
        }
        .padding(20)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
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

    private func heroChip(icon: String, title: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08))
        .clipShape(Capsule())
    }

    private var isFormValid: Bool {
        !email.isEmpty &&
        !verifyCode.isEmpty &&
        password.count >= 6 &&
        password == confirmPassword &&
        isValidEmail(email)
    }

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: email)
    }

    private func sendVerifyCode() {
        guard isValidEmail(email) else {
            errorMessage = "请输入有效的邮箱地址"
            return
        }

        guard countdown == 0 else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                try await APIClient.shared.sendVerifyCode(email: email, type: "register")
                await MainActor.run {
                    isLoading = false
                    countdown = 60
                    showCodeSentSuccess = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        showCodeSentSuccess = false
                    }
                    startCountdown()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = "发送失败：\(error.localizedDescription)"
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

    private func register() {
        guard isFormValid else { return }

        isLoading = true
        errorMessage = nil

        Task {
            do {
                let response = try await APIClient.shared.register(
                    email: email,
                    password: password,
                    nickname: nickname.isEmpty ? nil : nickname,
                    verifyCode: verifyCode,
                    gender: selectedGender
                )
                await MainActor.run {
                    AppSession.saveLogin(userID: response.user_id, token: response.token)
                    isLoggedIn = true
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

struct GenderButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        isSelected
                            ? LinearGradient(
                                colors: [Color(hex: "FF8FB8"), Color(hex: "C084FC")],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            : LinearGradient(
                                colors: [Color.white.opacity(0.08), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? Color.white.opacity(0.22) : Color.white.opacity(0.05), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct VerifyCodeButton: View {
    let countdown: Int
    let isEmailValid: Bool
    let showSuccess: Bool
    let action: () -> Void

    @State private var isPressed = false

    private var isCounting: Bool { countdown > 0 }
    private var isDisabled: Bool { isCounting || !isEmailValid }

    var body: some View {
        Button(action: {
            if !isDisabled {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                action()
            }
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(buttonBackground)

                if isCounting {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                        .frame(width: buttonWidth)
                }

                if isCounting {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.16))
                        .frame(width: buttonWidth * CGFloat(countdown) / 60.0)
                        .animation(.linear(duration: 1), value: countdown)
                }

                HStack(spacing: 6) {
                    if showSuccess {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                    } else if isCounting {
                        ZStack {
                            Circle()
                                .stroke(Color.white.opacity(0.25), lineWidth: 2)
                                .frame(width: 20, height: 20)
                            Circle()
                                .trim(from: 0, to: CGFloat(countdown) / 60.0)
                                .stroke(Color.white, lineWidth: 2)
                                .frame(width: 20, height: 20)
                                .rotationEffect(.degrees(-90))
                                .animation(.linear(duration: 1), value: countdown)
                        }
                    }

                    Text(buttonText)
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(buttonTextColor)
            }
            .frame(width: buttonWidth, height: 42)
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.65), value: isPressed)
        }
        .disabled(isDisabled)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
        .accessibilityIdentifier("sendVerifyCodeButton")
        .accessibilityLabel(isCounting ? "重新发送验证码，还剩 \(countdown) 秒" : "发送验证码")
    }

    private var buttonText: String {
        if isCounting {
            return "\(countdown)s"
        }
        return showSuccess ? "已发送" : "发送验证码"
    }

    private var buttonWidth: CGFloat { 108 }

    private var buttonBackground: LinearGradient {
        if isCounting {
            return LinearGradient(
                colors: [Color.white.opacity(0.12), Color.white.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        if isEmailValid {
            return LinearGradient(
                colors: [Color(hex: "FF8FB8"), Color(hex: "FF6B8A")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        return LinearGradient(
            colors: [Color.white.opacity(0.08), Color.white.opacity(0.05)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var buttonTextColor: Color {
        if isCounting || isEmailValid {
            return .white
        }
        return .gray
    }
}

struct PasswordStrengthIndicator: View {
    let password: String

    enum Strength {
        case weak, medium, strong

        var color: Color {
            switch self {
            case .weak:
                return Color(hex: "FCA5A5")
            case .medium:
                return Color(hex: "FCD34D")
            case .strong:
                return Color(hex: "86EFAC")
            }
        }

        var text: String {
            switch self {
            case .weak:
                return "弱"
            case .medium:
                return "中"
            case .strong:
                return "强"
            }
        }
    }

    private var strength: Strength {
        let length = password.count
        let hasLetter = password.range(of: "[A-Za-z]", options: .regularExpression) != nil
        let hasNumber = password.range(of: "[0-9]", options: .regularExpression) != nil
        let hasSpecial = password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil

        let score = [length >= 6, length >= 8, length >= 12, hasLetter, hasNumber, hasSpecial].filter { $0 }.count

        if score <= 2 { return .weak }
        if score <= 4 { return .medium }
        return .strong
    }

    private var progressWidth: CGFloat {
        switch strength {
        case .weak:
            return 0.33
        case .medium:
            return 0.66
        case .strong:
            return 1.0
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.white.opacity(0.18))
                        .frame(height: 4)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(strength.color)
                        .frame(width: geometry.size.width * progressWidth, height: 4)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: progressWidth)
                }
            }
            .frame(width: 60, height: 4)

            Text(strength.text)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(strength.color)
        }
    }
}
