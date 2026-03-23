import SwiftUI
// MARK: - Design System
enum DesignSystem {

    // MARK: - Colors
    enum Colors {
        // 主色调 (粉色浪漫系)
        static let primary = Color(hex: "FF69B4")
        static let primaryDark = Color(hex: "C51162")
        static let primaryLight = Color(hex: "FF80AB")

        // 辅助色
        static let secondary = Color(hex: "7B1FA2")
        static let accent = Color(hex: "00E5FF")

        // ===== 新增: 紫色浪漫系 (Z世代审美) =====
        static let purple = Color(hex: "8B5CF6")
        static let purpleLight = Color(hex: "A78BFA")
        static let purpleDark = Color(hex: "6D28D9")
        
        static let pink = Color(hex: "EC4899")
        static let pinkLight = Color(hex: "F472B6")
        
        static let blue = Color(hex: "3B82F6")
        static let blueLight = Color(hex: "60A5FA")
        
        // 渐变紫色系
        static let purpleGradient = LinearGradient(
            colors: [Color(hex: "8B5CF6"), Color(hex: "D946EF")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        
        static let romanticGradient = LinearGradient(
            colors: [Color(hex: "8B5CF6"), Color(hex: "EC4899"), Color(hex: "F472B6")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        
        static let dreamGradient = LinearGradient(
            colors: [Color(hex: "6366F1"), Color(hex: "8B5CF6"), Color(hex: "D946EF")],
            startPoint: .leading,
            endPoint: .trailing
        )
        
        // ===== 新增: 星光与夜空 =====
        static let starlightGold = Color(hex: "FCD34D")
        static let starlightGoldLight = Color(hex: "FDE68A")
        static let nightBlue = Color(hex: "1E3A8A")
        static let nightBlueLight = Color(hex: "1E40AF")
        
        // 星光渐变
        static let starlightGradient = LinearGradient(
            colors: [starlightGold, starlightGoldLight],
            startPoint: .top,
            endPoint: .bottom
        )
        
        // 夜空渐变
        static let nightGradient = LinearGradient(
            colors: [nightBlue, Color(hex: "172554")],
            startPoint: .top,
            endPoint: .bottom
        )
        
        static let night = Color(hex: "0F172A")

        // 情绪色
        enum Emotion {
            static let happy = Color(hex: "FFD700")
            static let sad = Color(hex: "5C6BC0")
            static let angry = Color(hex: "F44336")
            static let love = Color(hex: "E91E63")
            static let lonely = Color(hex: "795548")
            static let neutral = Color(hex: "9E9E9E")
            static let shy = Color(hex: "FF69B4")
            static let excited = Color(hex: "FF9800")
        }

        // 中性色
        static let background = Color(.systemBackground)
        static let backgroundSecondary = Color(.secondarySystemBackground)
        static let backgroundTertiary = Color(.tertiarySystemBackground)

        static let textPrimary = Color(.label)
        static let textSecondary = Color(.secondaryLabel)
        static let textTertiary = Color(.tertiaryLabel)

        static let separator = Color(.separator)
        static let border = Color(.systemGray4)

        // 渐变
        static let primaryGradient = LinearGradient(
            colors: [primary, Color(hex: "FF4D94")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let immersiveGradient = LinearGradient(
            colors: [Color(hex: "0F0C29"), Color(hex: "302B63"), Color(hex: "24243E")],
            startPoint: .top,
            endPoint: .bottom
        )

        // 新版沉浸式渐变 (紫色系)
        static let immersiveGradientV2 = LinearGradient(
            colors: [Color(hex: "1E1B4B"), Color(hex: "312E81"), Color(hex: "4C1D95")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        
        static let premiumGradient = LinearGradient(
            colors: [Color(hex: "F279B3"), Color(hex: "9C27B0")],
            startPoint: .leading,
            endPoint: .trailing
        )

        static let darkCardGradient = LinearGradient(
            colors: [Color.white.opacity(0.1), Color.white.opacity(0.05)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        static let avatarGradient = LinearGradient(
            colors: [primary, secondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        
        // ===== 新增: 聊天相关渐变 =====
        static let userBubbleGradient = LinearGradient(
            colors: [primary, primaryDark],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        
        static let aiBubbleGradient = LinearGradient(
            colors: [Color.white.opacity(0.15), Color.white.opacity(0.08)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - Typography (优化行高)
    enum Typography {
        // 大标题
        static let largeTitle = Font.system(size: 34, weight: .bold, design: .rounded)
        static let title1 = Font.system(size: 28, weight: .bold, design: .rounded)
        static let title2 = Font.system(size: 22, weight: .semibold, design: .rounded)
        static let title3 = Font.system(size: 20, weight: .semibold, design: .rounded)

        // 正文 (行高 1.6-1.8)
        static let headline = Font.system(size: 17, weight: .semibold)
        static let body = Font.system(size: 17, weight: .regular)
        static let bodyLineHeight: CGFloat = 1.6
        
        static let callout = Font.system(size: 16, weight: .regular)
        static let calloutLineHeight: CGFloat = 1.6
        
        static let subheadline = Font.system(size: 15, weight: .regular)
        static let subheadlineLineHeight: CGFloat = 1.6
        
        static let footnote = Font.system(size: 13, weight: .regular)
        static let footnoteLineHeight: CGFloat = 1.5
        
        static let caption1 = Font.system(size: 12, weight: .regular)
        static let caption2 = Font.system(size: 11, weight: .regular)

        // 特殊
        static let messageText = Font.system(size: 16, weight: .regular)
        static let messageTextLineHeight: CGFloat = 1.7  // 聊天消息更易读的行高
        static let timestamp = Font.system(size: 11, weight: .medium)
    }

    // MARK: - Spacing
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 48
    }

    // MARK: - Corner Radius
    enum CornerRadius {
        static let small: CGFloat = 10
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let xlarge: CGFloat = 32
        static let xxlarge: CGFloat = 40
        static let capsule: CGFloat = 9999
    }

    // MARK: - Shadows
    enum Shadow {
        static let small = ShadowStyle(
            color: Color.black.opacity(0.08),
            radius: 4,
            x: 0,
            y: 2
        )

        static let medium = ShadowStyle(
            color: Color.black.opacity(0.12),
            radius: 8,
            x: 0,
            y: 4
        )

        static let large = ShadowStyle(
            color: Color.black.opacity(0.16),
            radius: 16,
            x: 0,
            y: 8
        )

        static let glow = ShadowStyle(
            color: Colors.primary.opacity(0.3),
            radius: 12,
            x: 0,
            y: 4
        )
    }

    // MARK: - Animation
    enum Animation {
        static let quick = SwiftUI.Animation.spring(response: 0.25, dampingFraction: 0.8)
        static let standard = SwiftUI.Animation.spring(response: 0.35, dampingFraction: 0.7)
        static let slow = SwiftUI.Animation.spring(response: 0.5, dampingFraction: 0.6)
        static let bouncy = SwiftUI.Animation.spring(response: 0.4, dampingFraction: 0.5)

        static let easeInOut = SwiftUI.Animation.easeInOut(duration: 0.3)
        static let easeOut = SwiftUI.Animation.easeOut(duration: 0.25)
    }
    // MARK: - Glassmorphism
    struct GlassView: ViewModifier {
        let cornerRadius: CGFloat
        
        func body(content: Content) -> some View {
            content
                .background(Material.ultraThinMaterial)
                .cornerRadius(cornerRadius)
                .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
        }
    }
}

extension View {
    func glass(cornerRadius: CGFloat = DesignSystem.CornerRadius.large) -> some View {
        modifier(DesignSystem.GlassView(cornerRadius: cornerRadius))
    }
}

// MARK: - Shadow Style
struct ShadowStyle {
    let color: Color
    let radius: CGFloat
    let x: CGFloat
    let y: CGFloat
}

// MARK: - View Modifiers

// 卡片样式
struct CardModifier: ViewModifier {
    let padding: CGFloat
    let cornerRadius: CGFloat
    let shadow: ShadowStyle

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color(UIColor.systemBackground))
            .cornerRadius(cornerRadius)
            .shadow(
                color: shadow.color,
                radius: shadow.radius,
                x: shadow.x,
                y: shadow.y
            )
    }
}

extension View {
    func card(
        padding: CGFloat = DesignSystem.Spacing.md,
        cornerRadius: CGFloat = DesignSystem.CornerRadius.large,
        shadow: ShadowStyle = DesignSystem.Shadow.medium
    ) -> some View {
        modifier(CardModifier(padding: padding, cornerRadius: cornerRadius, shadow: shadow))
    }

    func primaryButtonStyle() -> some View {
        self
            .font(DesignSystem.Typography.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignSystem.Spacing.sm + 4)
            .background(DesignSystem.Colors.primaryGradient)
            .cornerRadius(DesignSystem.CornerRadius.medium)
            .shadow(color: DesignSystem.Colors.primary.opacity(0.3), radius: 8, y: 4)
    }

    func secondaryButtonStyle() -> some View {
        self
            .font(DesignSystem.Typography.headline)
            .foregroundColor(DesignSystem.Colors.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignSystem.Spacing.sm + 4)
            .background(DesignSystem.Colors.primary.opacity(0.1))
            .cornerRadius(DesignSystem.CornerRadius.medium)
    }

    func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) -> some View {
        self.simultaneousGesture(
            TapGesture().onEnded { _ in
                UIImpactFeedbackGenerator(style: style).impactOccurred()
            }
        )
    }
}

// MARK: - Primary Button
struct PrimaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    @State private var isPressed = false

    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            action()
        }) {
            HStack(spacing: DesignSystem.Spacing.xs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(title)
                    .font(DesignSystem.Typography.headline)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignSystem.Spacing.sm + 4)
            .background(
                LinearGradient(
                    colors: [DesignSystem.Colors.primary, DesignSystem.Colors.primaryDark],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(DesignSystem.CornerRadius.medium)
            .shadow(color: DesignSystem.Colors.primary.opacity(0.4), radius: 8, y: 4)
            .scaleEffect(isPressed ? 0.96 : 1.0)
            .animation(DesignSystem.Animation.quick, value: isPressed)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - Secondary Button
struct SecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: DesignSystem.Spacing.xs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(title)
                    .font(DesignSystem.Typography.headline)
            }
            .foregroundColor(DesignSystem.Colors.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DesignSystem.Spacing.sm + 4)
            .background(DesignSystem.Colors.primary.opacity(0.1))
            .cornerRadius(DesignSystem.CornerRadius.medium)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Icon Button
struct IconButton: View {
    let icon: String
    let size: CGFloat
    let action: () -> Void

    init(_ icon: String, size: CGFloat = 44, action: @escaping () -> Void) {
        self.icon = icon
        self.size = size
        self.action = action
    }

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            Image(systemName: icon)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundColor(DesignSystem.Colors.primary)
                .frame(width: size, height: size)
                .background(DesignSystem.Colors.primary.opacity(0.1))
                .clipShape(Circle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Badge View
struct BadgeView: View {
    let count: Int
    let color: Color

    init(_ count: Int, color: Color = DesignSystem.Colors.primary) {
        self.count = count
        self.color = color
    }

    var body: some View {
        if count > 0 {
            Text(count > 99 ? "99+" : "\(count)")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(color)
                .clipShape(Capsule())
                .shadow(color: color.opacity(0.5), radius: 2, y: 1)
        }
    }
}

// MARK: - Avatar View
struct AvatarView: View {
    let url: String?
    let name: String
    let size: CGFloat

    init(url: String?, name: String, size: CGFloat = 50) {
        self.url = url
        self.name = name
        self.size = size
    }

    var body: some View {
        Group {
            if let urlString = url, let imageURL = URL(string: urlString) {
                // KFImage(imageURL)
                AsyncImage(url: imageURL) { image in
                    image.resizable()
                } placeholder: {
                    placeholderView
                }
                    // .resizable()
                    // .placeholder {
                    //     placeholderView
                    // }
                    // .cancelOnDisappear(true)
                    // .aspectRatio(contentMode: .fill)
            } else {
                placeholderView
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(color: DesignSystem.Colors.primary.opacity(0.2), radius: 4, y: 2)
    }

    private var placeholderView: some View {
        ZStack {
            Circle()
                .fill(DesignSystem.Colors.avatarGradient)
            Text(String(name.prefix(1)).uppercased())
                .font(.system(size: size * 0.4, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
    }
}

// MARK: - Status Indicator
struct StatusIndicator: View {
    enum Status {
        case online
        case offline
        case typing

        var color: Color {
            switch self {
            case .online: return Color.green
            case .offline: return Color.gray
            case .typing: return DesignSystem.Colors.primary
            }
        }

        var text: String {
            switch self {
            case .online: return "在线"
            case .offline: return "离线"
            case .typing: return "输入中"
            }
        }
    }

    let status: Status

    init(status: Status) {
        self.status = status
    }

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(status.color)
                .frame(width: 8, height: 8)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 1.5)
                )

            if status == .typing {
                TypingIndicator()
            } else {
                Text(status.text)
                    .font(DesignSystem.Typography.caption2)
                    .foregroundColor(DesignSystem.Colors.textSecondary)
            }
        }
    }
}

// MARK: - Typing Indicator
struct TypingIndicator: View {
    @State private var animationOffset: CGFloat = 0

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3) { index in
                Circle()
                    .fill(DesignSystem.Colors.primary)
                    .frame(width: 6, height: 6)
                    .offset(y: animationOffset(for: index))
            }
        }
        .onAppear {
            withAnimation(Animation.easeInOut(duration: 0.6).repeatForever()) {
                animationOffset = -4
            }
        }
    }

    private func animationOffset(for index: Int) -> CGFloat {
        let delay = Double(index) * 0.15
        return animationOffset + sin(delay * .pi) * 4
    }
}

// MARK: - Progress Bar
struct ProgressBar: View {
    let value: Double
    let height: CGFloat
    let gradient: LinearGradient?

    init(value: Double, height: CGFloat = 8, gradient: LinearGradient? = nil) {
        self.value = min(max(value, 0), 1)
        self.height = height
        self.gradient = gradient
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: height)

                RoundedRectangle(cornerRadius: height / 2)
                    .fill(gradient ?? LinearGradient(
                        colors: [DesignSystem.Colors.primary, DesignSystem.Colors.primaryDark],
                        startPoint: .leading,
                        endPoint: .trailing
                    ))
                    .frame(width: geometry.size.width * value, height: height)
                    .animation(DesignSystem.Animation.standard, value: value)
            }
        }
        .frame(height: height)
    }
}

// MARK: - Input Field
struct InputField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String?
    var isSecure: Bool = false

    init(placeholder: String, text: Binding<String>, icon: String? = nil, isSecure: Bool = false) {
        self.placeholder = placeholder
        self._text = text
        self.icon = icon
        self.isSecure = isSecure
    }

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundColor(DesignSystem.Colors.textTertiary)
                    .frame(width: 20)
            }

            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.backgroundSecondary)
        .cornerRadius(DesignSystem.CornerRadius.medium)
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.medium)
                .stroke(DesignSystem.Colors.border, lineWidth: 1)
        )
    }
}

// MARK: - Section Header
struct SectionHeader: View {
    let title: String
    var icon: String?

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(DesignSystem.Colors.primary)
            }
            Text(title)
                .font(DesignSystem.Typography.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(DesignSystem.Colors.textSecondary)
            Spacer()
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.top, DesignSystem.Spacing.md)
    }
}

// MARK: - Preview
