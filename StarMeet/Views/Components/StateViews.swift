import SwiftUI

// MARK: - 骨架屏加载视图
struct SkeletonView: View {
    @State private var isAnimating = false

    let type: SkeletonType

    enum SkeletonType {
        case message
        case card
        case list
        case profile
    }

    var body: some View {
        Group {
            switch type {
            case .message:
                messageSkeleton
            case .card:
                cardSkeleton
            case .list:
                listSkeleton
            case .profile:
                profileSkeleton
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                isAnimating = true
            }
        }
    }

    private var shimmerGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.gray.opacity(0.2),
                Color.gray.opacity(0.3),
                Color.gray.opacity(0.2)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    private var messageSkeleton: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(shimmerGradient)
                    .frame(width: 150, height: 16)

                RoundedRectangle(cornerRadius: 12)
                    .fill(shimmerGradient)
                    .frame(height: 60)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .mask(
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, .white, .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .offset(x: isAnimating ? 300 : -300)
        )
    }

    private var cardSkeleton: some View {
        VStack(spacing: 12) {
            Circle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 80, height: 80)

            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 80, height: 16)

            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.2))
                .frame(width: 50, height: 14)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }

    private var listSkeleton: some View {
        VStack(spacing: 12) {
            ForEach(0..<5, id: \.self) { _ in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 50, height: 50)

                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 120, height: 14)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.gray.opacity(0.2))
                            .frame(width: 180, height: 12)
                    }

                    Spacer()
                }
            }
        }
    }

    private var profileSkeleton: some View {
        VStack(spacing: 20) {
            Circle()
                .fill(Color.gray.opacity(0.2))
                .frame(width: 120, height: 120)

            VStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 100, height: 20)

                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 60, height: 16)
            }
        }
    }
}

// MARK: - 骨架屏列表
struct SkeletonListView: View {
    let count: Int
    let type: SkeletonView.SkeletonType

    init(count: Int = 5, type: SkeletonView.SkeletonType = .list) {
        self.count = count
        self.type = type
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { _ in
                SkeletonView(type: type)
                    .padding()
            }
        }
    }
}

// MARK: - 空状态视图
struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    let buttonTitle: String?
    let buttonIcon: String?
    let action: (() -> Void)?

    init(
        icon: String,
        title: String,
        message: String,
        buttonTitle: String? = nil,
        buttonIcon: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.buttonTitle = buttonTitle
        self.buttonIcon = buttonIcon
        self.action = action
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // 图标
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [DesignSystem.Colors.primary.opacity(0.15), DesignSystem.Colors.secondary.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: icon)
                    .font(.system(size: 50))
                    .foregroundColor(DesignSystem.Colors.primary)
            }

            // 文字
            VStack(spacing: 12) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text(message)
                    .font(.body)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            // 按钮 - 增大点击区域
            if let buttonTitle = buttonTitle, let action = action {
                Button(action: action) {
                    HStack(spacing: 8) {
                        if let buttonIcon = buttonIcon {
                            Image(systemName: buttonIcon)
                        }
                        Text(buttonTitle)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .frame(minWidth: 160)  // 最小宽度
                    .background(
                        LinearGradient(
                            colors: [DesignSystem.Colors.primary, DesignSystem.Colors.secondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(25)
                    .shadow(color: DesignSystem.Colors.primary.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .buttonStyle(PlainButtonStyle())  // 确保点击区域完整
                .contentShape(Rectangle())  // 增大点击区域
                .padding(.top, 10)
                .padding(.horizontal, 20)  // 增加水平padding增大点击区域
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 错误状态视图
struct ErrorStateView: View {
    let message: String
    let retryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(.orange)

            VStack(spacing: 8) {
                Text("出错了")
                    .font(.title3)
                    .fontWeight(.semibold)

                Text(message)
                    .font(.body)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            if let retryAction = retryAction {
                Button(action: retryAction) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("重试")
                    }
                    .font(.headline)
                    .foregroundColor(DesignSystem.Colors.primary)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(DesignSystem.Colors.primary.opacity(0.1))
                    .cornerRadius(20)
                }
                .padding(.top, 10)
            }

            Spacer()
        }
    }
}

// MARK: - 网络状态视图
struct NetworkStatusView: View {
    let isOffline: Bool

    var body: some View {
        if isOffline {
            HStack {
                Image(systemName: "wifi.slash")
                Text("网络不可用")
                    .font(.subheadline)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.orange)
            .cornerRadius(20)
            .padding(.top, 8)
        }
    }
}

private struct CompanionOptionDescriptor: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
}

struct CompanionModeQuickSheet: View {
    let initialSettings: UserSettings
    let isSaving: Bool
    let onSave: (UserSettings) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draftSettings: UserSettings

    init(initialSettings: UserSettings, isSaving: Bool = false, onSave: @escaping (UserSettings) -> Void) {
        self.initialSettings = initialSettings
        self.isSaving = isSaving
        self.onSave = onSave
        _draftSettings = State(initialValue: initialSettings)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    heroCard
                    optionGroup(
                        title: "关系模式",
                        subtitle: "决定亲密边界和情绪温度",
                        options: relationshipOptions,
                        selection: draftSettings.relationship_mode
                    ) { draftSettings.relationship_mode = $0 }

                    optionGroup(
                        title: "回复风格",
                        subtitle: "决定语气和陪伴节奏",
                        options: styleOptions,
                        selection: draftSettings.response_style
                    ) { draftSettings.response_style = $0 }

                    optionGroup(
                        title: "回复长度",
                        subtitle: "控制回复密度，适配当下精力",
                        options: lengthOptions,
                        selection: draftSettings.response_length
                    ) { draftSettings.response_length = $0 }

                    toggleCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 120)
            }
            .background(
                LinearGradient(
                    colors: [Color(hex: "130F24"), Color(hex: "1E1634"), DesignSystem.Colors.background],
                    startPoint: .topLeading,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            )
            .navigationTitle("陪伴模式")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { dismiss() }
                        .foregroundColor(.white)
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        onSave(draftSettings)
                    } label: {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("保存")
                                .fontWeight(.bold)
                        }
                    }
                    .disabled(isSaving)
                    .foregroundColor(.white)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("把陪伴感调到当下最需要的状态")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text("适合在首页决定今天的陪伴方向，也适合在聊天中临时切换成更温柔、更主动，或者更注重隐私的模式。")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.white.opacity(0.72))
                .lineSpacing(4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var toggleCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("即时开关")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            toggleRow(
                title: "长期记忆",
                subtitle: "让对话连续，角色会记住你的长期偏好",
                icon: "brain.head.profile",
                isOn: Binding(
                    get: { draftSettings.memory_enabled },
                    set: { draftSettings.memory_enabled = $0 }
                )
            )

            toggleRow(
                title: "主动陪伴",
                subtitle: "角色会更主动接话、推进关系",
                icon: "bolt.heart.fill",
                isOn: Binding(
                    get: { draftSettings.proactive_enable },
                    set: { draftSettings.proactive_enable = $0 }
                )
            )

            toggleRow(
                title: "隐私模式",
                subtitle: "当前聊天不调用长期记忆，更适合敏感话题",
                icon: "lock.shield.fill",
                isOn: Binding(
                    get: { draftSettings.privacy_mode },
                    set: { draftSettings.privacy_mode = $0 }
                )
            )
        }
        .padding(18)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func optionGroup(
        title: String,
        subtitle: String,
        options: [CompanionOptionDescriptor],
        selection: String,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.65))

            VStack(spacing: 10) {
                ForEach(options) { option in
                    Button {
                        onSelect(option.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: option.icon)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(selection == option.id ? .white : Color.white.opacity(0.55))
                                .frame(width: 34, height: 34)
                                .background(
                                    Circle()
                                        .fill(selection == option.id ? Color.white.opacity(0.18) : Color.white.opacity(0.08))
                                )

                            VStack(alignment: .leading, spacing: 4) {
                                Text(option.title)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                Text(option.subtitle)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Color.white.opacity(0.65))
                            }

                            Spacer()

                            Image(systemName: selection == option.id ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(selection == option.id ? Color(hex: "F9A8D4") : Color.white.opacity(0.35))
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(selection == option.id ? 0.12 : 0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func toggleRow(title: String, subtitle: String, icon: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(0.1))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.65))
            }

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(Color(hex: "F25EA9"))
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var relationshipOptions: [CompanionOptionDescriptor] {
        [
            .init(id: "romantic", title: "恋人感", subtitle: "更亲密，更有偏爱和情绪回应", icon: "heart.fill"),
            .init(id: "friend", title: "朋友感", subtitle: "轻松自然，边界更清晰", icon: "person.2.fill"),
            .init(id: "supportive", title: "治愈感", subtitle: "更稳定，更擅长安抚情绪", icon: "cross.case.fill")
        ]
    }

    private var styleOptions: [CompanionOptionDescriptor] {
        [
            .init(id: "balanced", title: "平衡", subtitle: "自然稳定，适合日常长期聊天", icon: "circle.lefthalf.filled"),
            .init(id: "gentle", title: "温柔", subtitle: "更会安抚和接情绪", icon: "wind"),
            .init(id: "playful", title: "俏皮", subtitle: "更灵动，更有互动感", icon: "sparkles"),
            .init(id: "intense", title: "高浓度", subtitle: "更主动，更黏人，更有推进感", icon: "flame.fill")
        ]
    }

    private var lengthOptions: [CompanionOptionDescriptor] {
        [
            .init(id: "short", title: "简短", subtitle: "更像即时聊天，回应利落", icon: "text.alignleft"),
            .init(id: "medium", title: "自然", subtitle: "兼顾效率和情绪表达", icon: "text.justify"),
            .init(id: "long", title: "细腻", subtitle: "更完整，更适合深聊", icon: "doc.text")
        ]
    }
}
