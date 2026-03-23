import SwiftUI

struct SettingsView: View {
    @AppStorage(AppConfig.StorageKey.notificationEnabled) private var notificationsEnabled = true
    @AppStorage(AppConfig.StorageKey.voiceEnabled) private var voiceEnabled = true
    @AppStorage(AppConfig.StorageKey.darkModeEnabled) private var darkModeEnabled = false

    @StateObject private var membershipManager = MembershipManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var localization = LocalizationManager.shared

    @State private var userID = ""
    @State private var userNickname = ""
    @State private var userAvatar = ""
    @State private var userGender = "unknown"
    @State private var userAge = 0
    @State private var userLanguage = "zh-Hant"
    @State private var userRegion = "TW"

    @State private var companionSettings = UserSettings()

    @State private var isEditingProfile = false
    @State private var editNickname = ""
    @State private var editGender = "unknown"
    @State private var editAge = ""
    @State private var editLanguage = "zh-Hant"
    @State private var editRegion = "TW"

    @State private var isSavingSettings = false
    @State private var showLogoutAlert = false
    @State private var feedbackMessage = ""
    @State private var feedbackColor = Color.green
    @State private var savedSettingsSnapshot = SettingsSnapshot()

    private let apiClient = APIClient.shared

    var body: some View {
        NavigationStack {
            ZStack {
                settingsBackground
                    .ignoresSafeArea()

                decorativeBackground

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        heroCard
                        modeSnapshotCard
                        companionDNASection
                        privacySection
                        experienceSection
                        accountSection
                        bottomActionBar
                        footerSection
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
            }
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isEditingProfile) {
                profileEditorSheet
            }
            .alert("退出登录", isPresented: $showLogoutAlert) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) { logout() }
            } message: {
                Text("聊天记录会保留在服务器，下次登录仍可继续。")
            }
            .onAppear {
                themeManager.isDarkMode = darkModeEnabled
                loadProfile()
                loadSettings()
            }
            .onChange(of: darkModeEnabled) { value in
                themeManager.isDarkMode = value
                feedbackMessage = value ? "已切换为深色模式" : "已切换为浅色模式"
                feedbackColor = themeManager.currentPrimaryColor
            }
        }
    }

    private var currentSettingsSnapshot: SettingsSnapshot {
        SettingsSnapshot(
            relationshipMode: companionSettings.relationship_mode,
            responseStyle: companionSettings.response_style,
            responseLength: companionSettings.response_length,
            memoryEnabled: companionSettings.memory_enabled,
            voiceAutoPlay: voiceEnabled,
            pushEnabled: notificationsEnabled,
            proactiveEnabled: companionSettings.proactive_enable,
            privacyMode: companionSettings.privacy_mode
        )
    }

    private var hasUnsavedSettingsChanges: Bool {
        currentSettingsSnapshot != savedSettingsSnapshot
    }

    private var settingsStatusTitle: String {
        if isSavingSettings {
            return "正在同步"
        }
        if hasUnsavedSettingsChanges {
            return "有未保存更改"
        }
        return "已同步"
    }

    private var settingsStatusSubtitle: String {
        if isSavingSettings {
            return "新的陪伴设定正在写回账号。"
        }
        if hasUnsavedSettingsChanges {
            return "当前改动只在本地预览，点保存后才会影响后续对话。"
        }
        return "当前陪伴设定已经和账号保持一致。"
    }

    private var settingsBackground: some View {
        LinearGradient(
            colors: darkModeEnabled
                ? [Color(hex: "15111F"), Color(hex: "1E1829"), Color(hex: "251E33"), Color(hex: "17131F")]
                : [Color(hex: "FFF8F4"), Color(hex: "FCF4F0"), Color(hex: "F8F1F4"), Color(hex: "F6F2F8")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var decorativeBackground: some View {
        ZStack {
            Circle()
                .fill((darkModeEnabled ? Color(hex: "E8A8BA") : Color(hex: "E9B8C7")).opacity(0.16))
                .frame(width: 240, height: 240)
                .blur(radius: 36)
                .offset(x: -150, y: -250)

            Circle()
                .fill((darkModeEnabled ? Color(hex: "E7C79A") : Color(hex: "FFF5E9")).opacity(darkModeEnabled ? 0.12 : 0.9))
                .frame(width: 190, height: 190)
                .blur(radius: 28)
                .offset(x: 150, y: -150)
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                avatarView(size: 74)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text(userNickname.isEmpty ? "欢迎回来" : userNickname)
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        if membershipManager.isVIP {
                            Label("VIP", systemImage: "crown.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.18))
                                .clipShape(Capsule())
                                .foregroundColor(.white)
                        }
                    }

                    Text(companionHeadline)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.84))

                    HStack(spacing: 8) {
                        profileTag(icon: "person.fill", title: genderDisplay(userGender))
                        if userAge > 0 {
                            profileTag(icon: "birthday.cake.fill", title: "\(userAge) 岁")
                        }
                        profileTag(icon: "globe.asia.australia.fill", title: userRegion)
                    }
                }

                Spacer()
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("当前陪伴设定")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.75))

                HStack(spacing: 10) {
                    summaryChip(title: relationshipTitle(companionSettings.relationship_mode), icon: "heart.fill")
                    summaryChip(title: styleTitle(companionSettings.response_style), icon: "sparkles")
                    summaryChip(title: lengthTitle(companionSettings.response_length), icon: "text.alignleft")
                }
            }

            Button {
                openProfileEditor()
            } label: {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                    Text("编辑资料")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                }
                .font(.system(size: 14, weight: .semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white.opacity(themeManager.isDarkMode ? 0.10 : 0.16))
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: darkModeEnabled
                    ? [Color(hex: "342536"), Color(hex: "4B374A"), Color(hex: "665066")]
                    : [Color(hex: "EFB7C4"), Color(hex: "E5BED1"), Color(hex: "D7C5E9")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: Color(hex: "C792A7").opacity(darkModeEnabled ? 0.2 : 0.14), radius: 22, y: 12)
    }

    private var modeSnapshotCard: some View {
        settingsCard(
            title: "现在这段关系会怎么回应你",
            subtitle: nil
        ) {
            VStack(alignment: .leading, spacing: 14) {
                Text(modeSnapshotTitle)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(primaryTextColor)

                HStack(spacing: 10) {
                    summaryMetric(icon: "brain.head.profile", title: companionSettings.memory_enabled ? "会延续记忆" : "不调用记忆")
                    summaryMetric(icon: "bolt.heart.fill", title: companionSettings.proactive_enable ? "互动更主动" : "互动更克制")
                    summaryMetric(icon: "lock.shield.fill", title: companionSettings.privacy_mode ? "隐私优先" : "连续陪伴")
                }
            }
        }
    }

    private var companionDNASection: some View {
        settingsCard(title: "陪伴个性", subtitle: nil) {
            VStack(spacing: 18) {
                optionGroup(
                    title: "关系模式",
                    options: [
                        SettingsOption(id: "romantic", title: "恋人感", subtitle: nil, icon: "heart.circle.fill"),
                        SettingsOption(id: "friend", title: "朋友感", subtitle: nil, icon: "person.2.circle.fill"),
                        SettingsOption(id: "supportive", title: "治愈感", subtitle: nil, icon: "cross.case.circle.fill")
                    ],
                    selection: companionSettings.relationship_mode
                ) { selected in
                    companionSettings.relationship_mode = selected
                    feedbackMessage = ""
                }

                optionGroup(
                    title: "回复风格",
                    options: [
                        SettingsOption(id: "balanced", title: "平衡", subtitle: nil, icon: "circle.lefthalf.filled"),
                        SettingsOption(id: "gentle", title: "温柔", subtitle: nil, icon: "wind"),
                        SettingsOption(id: "playful", title: "俏皮", subtitle: nil, icon: "sparkles"),
                        SettingsOption(id: "intense", title: "高浓度", subtitle: nil, icon: "flame.fill")
                    ],
                    selection: companionSettings.response_style
                ) { selected in
                    companionSettings.response_style = selected
                    feedbackMessage = ""
                }

                optionGroup(
                    title: "回复长度",
                    options: [
                        SettingsOption(id: "short", title: "简短", subtitle: nil, icon: "text.line.first.and.arrowtriangle.forward"),
                        SettingsOption(id: "medium", title: "自然", subtitle: nil, icon: "text.alignleft"),
                        SettingsOption(id: "long", title: "细腻", subtitle: nil, icon: "text.justify")
                    ],
                    selection: companionSettings.response_length
                ) { selected in
                    companionSettings.response_length = selected
                    feedbackMessage = ""
                }
            }
        }
    }

    private var privacySection: some View {
        settingsCard(title: "记忆与边界", subtitle: nil) {
            VStack(spacing: 14) {
                toggleRow(
                    icon: "brain.head.profile",
                    title: "长期记忆",
                    subtitle: nil,
                    isOn: Binding(
                        get: { companionSettings.memory_enabled },
                        set: { newValue in
                            companionSettings.memory_enabled = newValue
                            feedbackMessage = ""
                        }
                    )
                )

                toggleRow(
                    icon: "bolt.heart.fill",
                    title: "主动陪伴",
                    subtitle: nil,
                    isOn: Binding(
                        get: { companionSettings.proactive_enable },
                        set: { newValue in
                            companionSettings.proactive_enable = newValue
                            feedbackMessage = ""
                        }
                    )
                )

                toggleRow(
                    icon: "lock.shield.fill",
                    title: "隐私模式",
                    subtitle: nil,
                    isOn: Binding(
                        get: { companionSettings.privacy_mode },
                        set: { newValue in
                            companionSettings.privacy_mode = newValue
                            feedbackMessage = ""
                        }
                    )
                )

                if companionSettings.privacy_mode {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "eye.slash.fill")
                            .foregroundColor(Color(hex: "C2410C"))
                        Text("开启后，聊天不会调用长期记忆。")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color(hex: "9A3412"))
                    }
                    .padding(14)
                    .background(Color(hex: "FFF7ED"))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    private var experienceSection: some View {
        settingsCard(title: "体验偏好", subtitle: nil) {
            VStack(spacing: 14) {
                toggleRow(
                    icon: "bell.badge.fill",
                    title: "消息通知",
                    subtitle: nil,
                    isOn: Binding(
                        get: { notificationsEnabled },
                        set: { newValue in
                            notificationsEnabled = newValue
                            companionSettings.push_enabled = newValue
                            feedbackMessage = ""
                        }
                    )
                )

                toggleRow(
                    icon: "waveform.circle.fill",
                    title: "语音自动播放",
                    subtitle: nil,
                    isOn: Binding(
                        get: { voiceEnabled },
                        set: { newValue in
                            voiceEnabled = newValue
                            companionSettings.voice_auto_play = newValue
                            feedbackMessage = ""
                        }
                    )
                )

                toggleRow(
                    icon: "moon.stars.fill",
                    title: "深色模式",
                    subtitle: nil,
                    isOn: Binding(
                        get: { darkModeEnabled },
                        set: { newValue in
                            darkModeEnabled = newValue
                            feedbackMessage = ""
                        }
                    )
                )
            }
        }
    }

    private var accountSection: some View {
        settingsCard(title: "账户", subtitle: nil) {
            VStack(spacing: 12) {
                NavigationLink {
                    MembershipView()
                } label: {
                    actionRow(
                        title: "会员中心",
                        value: membershipManager.isVIP ? "VIP 已开通" : "查看方案",
                        icon: "crown.fill"
                    )
                }
                .buttonStyle(.plain)

                NavigationLink {
                    RechargeView()
                } label: {
                    actionRow(
                        title: "充值余额",
                        value: "查看星星 / 月亮 / 太阳",
                        icon: "sparkles"
                    )
                }
                .buttonStyle(.plain)

                infoRow(title: "语言", value: languageDisplay(userLanguage), icon: "globe")
                infoRow(title: "地区", value: regionDisplay(userRegion), icon: "location")
                infoRow(title: "会员状态", value: membershipManager.isVIP ? "VIP 已开通" : "免费版", icon: "crown.fill")

                Button {
                    showLogoutAlert = true
                } label: {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("退出登录")
                        Spacer()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(hex: "DC2626"))
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(Color(hex: "FEF2F2"))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var footerSection: some View {
        VStack(spacing: 8) {
            if !feedbackMessage.isEmpty {
                Text(feedbackMessage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(feedbackColor)
                    .multilineTextAlignment(.center)
            }

            Text("星遇 v\(AppConfig.App.version)")
                .font(.system(size: 12))
                .foregroundColor(secondaryTextColor.opacity(0.88))
        }
        .padding(.top, 8)
    }

    private var bottomActionBar: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(settingsStatusTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(primaryTextColor)

                Text(settingsStatusSubtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(secondaryTextColor)
                    .lineLimit(2)
            }

            Spacer()

            Button {
                saveCompanionSettings()
            } label: {
                HStack(spacing: 7) {
                    if isSavingSettings {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.up.circle.fill")
                    }
                    Text(isSavingSettings ? "保存中" : (hasUnsavedSettingsChanges ? "保存" : "已保存"))
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    LinearGradient(
                        colors: hasUnsavedSettingsChanges
                            ? [Color(hex: "E89DB4"), Color(hex: "D98CAE")]
                            : [Color.gray.opacity(0.32), Color.gray.opacity(0.24)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isSavingSettings || !hasUnsavedSettingsChanges)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(cardColor.opacity(darkModeEnabled ? 0.97 : 0.93))
                .shadow(color: Color.black.opacity(darkModeEnabled ? 0.16 : 0.05), radius: 14, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(darkModeEnabled ? 0.08 : 0.7), lineWidth: 1)
        )
        .padding(.horizontal, 18)
        .padding(.top, 4)
    }

    private var profileEditorSheet: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    avatarView(size: 92)

                    VStack(spacing: 14) {
                        editorField(title: "昵称", text: $editNickname, placeholder: "给自己起一个名字")

                        VStack(alignment: .leading, spacing: 10) {
                            sectionLabel("性别")
                            HStack(spacing: 10) {
                                genderButton(id: "female", title: "女生", icon: "sparkles")
                                genderButton(id: "male", title: "男生", icon: "flame")
                                genderButton(id: "unknown", title: "保留", icon: "circle.dashed")
                            }
                        }

                        editorField(title: "年龄", text: $editAge, placeholder: "例如 24", keyboard: .numberPad)

                        VStack(alignment: .leading, spacing: 10) {
                            sectionLabel("语言")
                            pickerCapsule(
                                title: languageDisplay(editLanguage),
                                icon: "globe",
                                options: SupportedLanguage.allCases.map { ($0.rawValue, "\($0.flag) \($0.displayName)") },
                                selection: $editLanguage
                            )
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            sectionLabel("地区")
                            pickerCapsule(
                                title: regionDisplay(editRegion),
                                icon: "location.fill",
                                options: RegionLanguage.allRegions.map { ($0.code, $0.region) },
                                selection: $editRegion
                            )
                        }
                    }
                }
                .padding(22)
            }
            .background(themeManager.currentBackgroundGradient.ignoresSafeArea())
            .navigationTitle("编辑资料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { isEditingProfile = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveProfile()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    private func settingsCard<Content: View>(title: String, subtitle: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundColor(primaryTextColor)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(secondaryTextColor)
                }
            }

            content()
        }
        .padding(18)
        .background(cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(darkModeEnabled ? 0.06 : 0.8), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(darkModeEnabled ? 0.18 : 0.06), radius: 22, y: 8)
    }

    private func optionGroup(title: String, options: [SettingsOption], selection: String, onSelect: @escaping (String) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(secondaryTextColor)

            VStack(spacing: 10) {
                ForEach(options) { option in
                    Button {
                        onSelect(option.id)
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(option.id == selection ? themeManager.currentPrimaryColor.opacity(0.18) : Color.white.opacity(themeManager.isDarkMode ? 0.04 : 0.7))
                                    .frame(width: 48, height: 48)
                                Image(systemName: option.icon)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(option.id == selection ? themeManager.currentPrimaryColor : secondaryTextColor)
                            }

                            VStack(alignment: .leading, spacing: option.subtitle == nil ? 0 : 4) {
                                Text(option.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(primaryTextColor)
                                if let subtitle = option.subtitle, !subtitle.isEmpty {
                                    Text(subtitle)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(secondaryTextColor)
                                        .multilineTextAlignment(.leading)
                                }
                            }

                            Spacer()

                            Image(systemName: option.id == selection ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(option.id == selection ? themeManager.currentPrimaryColor : Color.secondary.opacity(0.4))
                        }
                        .padding(14)
                        .background(option.id == selection ? themeManager.currentPrimaryColor.opacity(0.08) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func toggleRow(icon: String, title: String, subtitle: String?, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(themeManager.currentPrimaryColor.opacity(0.12))
                    .frame(width: 46, height: 46)
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(themeManager.currentPrimaryColor)
            }

            VStack(alignment: .leading, spacing: subtitle == nil ? 0 : 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(primaryTextColor)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(secondaryTextColor)
                        .multilineTextAlignment(.leading)
                }
            }

            Spacer()

            Toggle("", isOn: isOn)
                .tint(themeManager.currentPrimaryColor)
                .labelsHidden()
        }
        .padding(14)
        .background(Color.white.opacity(themeManager.isDarkMode ? 0.04 : 0.6))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func infoRow(title: String, value: String, icon: String) -> some View {
        HStack {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(secondaryTextColor)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(primaryTextColor)
        }
        .padding(.vertical, 6)
    }

    private func actionRow(title: String, value: String, icon: String) -> some View {
        HStack {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(primaryTextColor)

            Spacer()

            HStack(spacing: 8) {
                Text(value)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(secondaryTextColor)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(secondaryTextColor.opacity(0.7))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(Color.white.opacity(darkModeEnabled ? 0.04 : 0.6))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func summaryMetric(icon: String, title: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(primaryTextColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(darkModeEnabled ? 0.06 : 0.72))
        .clipShape(Capsule())
    }

    private func editorField(title: String, text: Binding<String>, placeholder: String, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel(title)
            TextField(placeholder, text: text)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(primaryTextColor)
                .keyboardType(keyboard)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(secondaryTextColor)
    }

    private func pickerCapsule(title: String, icon: String, options: [(String, String)], selection: Binding<String>) -> some View {
        Menu {
            ForEach(options, id: \.0) { option in
                Button(option.1) {
                    selection.wrappedValue = option.0
                }
            }
        } label: {
            HStack {
                Label(title, systemImage: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(primaryTextColor)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(secondaryTextColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func genderButton(id: String, title: String, icon: String) -> some View {
        Button {
            editGender = id
        } label: {
            HStack {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(editGender == id ? .white : primaryTextColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(editGender == id ? themeManager.currentPrimaryColor : cardColor)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func avatarView(size: CGFloat) -> some View {
        ZStack {
            if !userAvatar.isEmpty, let url = URL(string: userAvatar) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Circle()
                        .fill(Color.white.opacity(0.18))
                }
                .frame(width: size, height: size)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.92), Color.white.opacity(0.32)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(
                        Text(String((userNickname.isEmpty ? "星" : userNickname).prefix(1)).uppercased())
                            .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                            .foregroundColor(themeManager.currentPrimaryColor)
                    )
            }
        }
        .overlay(
            Circle()
                .stroke(Color.white.opacity(0.42), lineWidth: 2)
        )
        .shadow(color: Color.black.opacity(0.18), radius: 12, y: 8)
    }

    private func profileTag(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 11, weight: .bold))
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.16))
        .clipShape(Capsule())
    }

    private func summaryChip(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .bold))
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.14))
        .clipShape(Capsule())
    }

    private func loadProfile() {
        userID = UserDefaults.standard.string(forKey: AppConfig.StorageKey.userID) ?? ""
        userNickname = UserDefaults.standard.string(forKey: "userNickname") ?? ""
        userAvatar = UserDefaults.standard.string(forKey: "userAvatar") ?? ""
        userGender = UserDefaults.standard.string(forKey: "userGender") ?? "unknown"
        userAge = UserDefaults.standard.integer(forKey: "userAge")

        apiClient.getUserInfo { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let user):
                    userNickname = user.nickname ?? ""
                    userAvatar = user.avatar ?? ""
                    userGender = user.gender
                    userAge = user.age
                    userLanguage = user.language
                    userRegion = user.region
                    persistUser(user)
                case .failure:
                    break
                }
            }
        }
    }

    private func loadSettings() {
        apiClient.getUserSettings { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let settings):
                    companionSettings = settings
                    notificationsEnabled = settings.push_enabled
                    voiceEnabled = settings.voice_auto_play
                    savedSettingsSnapshot = currentSettingsSnapshot
                case .failure:
                    companionSettings.push_enabled = notificationsEnabled
                    companionSettings.voice_auto_play = voiceEnabled
                    savedSettingsSnapshot = currentSettingsSnapshot
                }
            }
        }
    }

    private func saveCompanionSettings() {
        isSavingSettings = true
        companionSettings.push_enabled = notificationsEnabled
        companionSettings.voice_auto_play = voiceEnabled

        apiClient.updateUserSettings(settings: companionSettings) { result in
            DispatchQueue.main.async {
                isSavingSettings = false
                switch result {
                case .success(let settings):
                    companionSettings = settings
                    notificationsEnabled = settings.push_enabled
                    voiceEnabled = settings.voice_auto_play
                    savedSettingsSnapshot = currentSettingsSnapshot
                    NotificationCenter.default.post(name: .companionSettingsDidChange, object: settings)
                    feedbackMessage = "陪伴偏好已更新，新的聊天风格会从下一条消息开始生效。"
                    feedbackColor = themeManager.currentPrimaryColor
                case .failure(let error):
                    feedbackMessage = error.localizedDescription
                    feedbackColor = Color.red
                }
            }
        }
    }

    private func openProfileEditor() {
        editNickname = userNickname
        editGender = userGender
        editAge = userAge > 0 ? "\(userAge)" : ""
        editLanguage = userLanguage
        editRegion = userRegion
        isEditingProfile = true
    }

    private func saveProfile() {
        let parsedAge = Int(editAge)

        apiClient.updateUserInfo(
            nickname: editNickname.isEmpty ? nil : editNickname,
            language: editLanguage,
            region: editRegion,
            gender: editGender,
            age: parsedAge
        ) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let user):
                    userNickname = user.nickname ?? ""
                    userAvatar = user.avatar ?? ""
                    userGender = user.gender
                    userAge = user.age
                    userLanguage = user.language
                    userRegion = user.region
                    localization.setLanguage(SupportedLanguage(rawValue: user.language) ?? .traditionalChinese)
                    localization.currentRegion = user.region
                    persistUser(user)
                    feedbackMessage = "资料已更新"
                    feedbackColor = themeManager.currentPrimaryColor
                    isEditingProfile = false
                case .failure(let error):
                    feedbackMessage = error.localizedDescription
                    feedbackColor = Color.red
                }
            }
        }
    }

    private func persistUser(_ user: User) {
        UserDefaults.standard.set(user.nickname, forKey: "userNickname")
        UserDefaults.standard.set(user.avatar, forKey: "userAvatar")
        UserDefaults.standard.set(user.gender, forKey: "userGender")
        UserDefaults.standard.set(user.age, forKey: "userAge")
        UserDefaults.standard.set(user.language, forKey: "selected_language")
        UserDefaults.standard.set(user.region, forKey: "selected_region")
    }

    private func logout() {
        AppSession.clearLogin(notify: true)
    }

    private var cardColor: Color {
        darkModeEnabled ? Color.white.opacity(0.08) : Color.white.opacity(0.88)
    }

    private var primaryTextColor: Color {
        darkModeEnabled ? Color.white : Color(hex: "111827")
    }

    private var secondaryTextColor: Color {
        darkModeEnabled ? Color.white.opacity(0.68) : Color(hex: "6B7280")
    }

    private var companionHeadline: String {
        "\(relationshipTitle(companionSettings.relationship_mode)) · \(styleTitle(companionSettings.response_style)) · \(lengthTitle(companionSettings.response_length))"
    }

    private var modeSnapshotTitle: String {
        "\(relationshipTitle(companionSettings.relationship_mode))，偏\(styleTitle(companionSettings.response_style))的\(lengthTitle(companionSettings.response_length))回应"
    }

    private func relationshipTitle(_ value: String) -> String {
        switch value {
        case "friend": return "朋友模式"
        case "supportive": return "治愈模式"
        default: return "恋人模式"
        }
    }

    private func styleTitle(_ value: String) -> String {
        switch value {
        case "gentle": return "温柔"
        case "playful": return "俏皮"
        case "intense": return "高浓度"
        default: return "平衡"
        }
    }

    private func lengthTitle(_ value: String) -> String {
        switch value {
        case "short": return "简短"
        case "long": return "细腻"
        default: return "自然"
        }
    }

    private func genderDisplay(_ value: String) -> String {
        switch value {
        case "male": return "男生"
        case "female": return "女生"
        default: return "保留"
        }
    }

    private func languageDisplay(_ value: String) -> String {
        SupportedLanguage(rawValue: value)?.displayName ?? value
    }

    private func regionDisplay(_ value: String) -> String {
        RegionLanguage.allRegions.first(where: { $0.code == value })?.region ?? value
    }
}

private struct SettingsOption: Identifiable {
    let id: String
    let title: String
    let subtitle: String?
    let icon: String
}

private struct SettingsSnapshot: Equatable {
    var relationshipMode: String = "romantic"
    var responseStyle: String = "balanced"
    var responseLength: String = "medium"
    var memoryEnabled = true
    var voiceAutoPlay = true
    var pushEnabled = true
    var proactiveEnabled = true
    var privacyMode = false
}
