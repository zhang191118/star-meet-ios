import SwiftUI

struct CharacterDetailView: View {
    @State private var character: AICharacter?
    let characterID: String?
    let isFromDiscovery: Bool

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var navigateToChat = false

    var onStartChat: ((AICharacter) -> Void)?
    var onEncounter: ((AICharacter) -> Void)?

    init(
        character: AICharacter,
        isFromDiscovery: Bool = true,
        onStartChat: ((AICharacter) -> Void)? = nil,
        onEncounter: ((AICharacter) -> Void)? = nil
    ) {
        _character = State(initialValue: character)
        characterID = character.character_id
        self.isFromDiscovery = isFromDiscovery
        self.onStartChat = onStartChat
        self.onEncounter = onEncounter
    }

    init(
        characterID: String,
        isFromDiscovery: Bool = true,
        onStartChat: ((AICharacter) -> Void)? = nil,
        onEncounter: ((AICharacter) -> Void)? = nil
    ) {
        self.characterID = characterID
        _character = State(initialValue: nil)
        self.isFromDiscovery = isFromDiscovery
        self.onStartChat = onStartChat
        self.onEncounter = onEncounter
    }

    var body: some View {
        ZStack {
            backgroundLayer

            if let character {
                content(for: character)
            } else if isLoading {
                ProgressView("正在进入角色档案...")
                    .tint(.white)
            } else if let errorMessage {
                VStack(spacing: 14) {
                    Text(errorMessage)
                        .foregroundColor(.white)
                    Button("重试") {
                        loadCharacter()
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color(hex: "DB2777"))
                    .clipShape(Capsule())
                }
            }
        }
        .navigationTitle("角色档案")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $navigateToChat) {
            if let character {
                chatDestination(for: character)
            }
        }
        .onAppear {
            if character == nil {
                loadCharacter()
            }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: "120D20"),
                    Color(hex: "1A1230"),
                    DesignSystem.Colors.background
                ],
                startPoint: .topLeading,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: "EC4899").opacity(0.18))
                .frame(width: 260, height: 260)
                .blur(radius: 50)
                .offset(x: -140, y: -280)

            Circle()
                .fill(Color(hex: "7C3AED").opacity(0.2))
                .frame(width: 220, height: 220)
                .blur(radius: 48)
                .offset(x: 150, y: -160)
        }
    }

    private func content(for character: AICharacter) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                heroCard(for: character)
                chemistrySection(for: character)
                fitSection(for: character)
                storySection(for: character)
                promptSection(for: character)
                actionCard(for: character)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 40)
        }
    }

    private func heroCard(for character: AICharacter) -> some View {
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: URL(string: character.bg_image ?? character.avatar ?? "")) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                LinearGradient(
                    colors: heroGradient(for: character),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .frame(height: 420)
            .clipped()

            LinearGradient(
                colors: [.black.opacity(0.9), .black.opacity(0.18), .clear],
                startPoint: .bottom,
                endPoint: .top
            )

            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    detailCapsule(title: character.relationship, icon: "heart.fill")
                    detailCapsule(title: character.interaction_style ?? "高互动", icon: "sparkles")
                    if let category = character.category, !category.isEmpty {
                        detailCapsule(title: category, icon: "square.grid.2x2.fill")
                    }
                }

                HStack(alignment: .bottom, spacing: 14) {
                    AvatarView(url: character.avatar, name: character.name, size: 82)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.16), lineWidth: 2)
                        )

                    VStack(alignment: .leading, spacing: 6) {
                        Text(character.name)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundColor(.white)

                        Text(roleLine(for: character))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.76))
                    }
                }

                Text(character.description ?? character.background ?? "这是一个适合长期聊天、培养情绪温度和关系浓度的陪伴角色。")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.82))
                    .lineSpacing(4)
                    .lineLimit(4)

                HStack(spacing: 12) {
                    metricTile(title: "聊天", value: "\(character.chat_count)")
                    metricTile(title: "喜欢", value: "\(character.favorite_count)")
                    metricTile(title: "好感", value: "\(character.affection ?? 0)")
                }
            }
            .padding(22)
        }
        .frame(height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private func chemistrySection(for character: AICharacter) -> some View {
        detailCard(
            eyebrow: "Chemistry",
            title: "相处感受",
            subtitle: "把用户最关心的关系氛围、互动浓度和基本设定集中展示。"
        ) {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    chemistryBlock(icon: "person.fill", title: "性别", value: genderText(for: character.gender))
                    chemistryBlock(icon: "calendar", title: "年龄", value: ageText(for: character.age))
                    chemistryBlock(icon: "briefcase.fill", title: "职业", value: character.occupation ?? "自由职业")
                }

                if !character.personality.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 10)], spacing: 10) {
                        ForEach(character.personality, id: \.self) { trait in
                            Text(trait)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .frame(maxWidth: .infinity)
                                .background(Color.white.opacity(0.08))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
    }

    private func fitSection(for character: AICharacter) -> some View {
        detailCard(
            eyebrow: "Why This One",
            title: "为什么她适合你",
            subtitle: "把推荐逻辑翻译成人话，减少用户只看脸、不知道为什么该点开的犹豫。"
        ) {
            VStack(spacing: 12) {
                fitReasonRow(
                    icon: "heart.text.square.fill",
                    title: "关系氛围",
                    value: fitReasonRelationship(for: character)
                )

                fitReasonRow(
                    icon: "sparkles",
                    title: "互动预期",
                    value: fitReasonInteraction(for: character)
                )

                fitReasonRow(
                    icon: "clock.badge.fill",
                    title: "适合进入的时机",
                    value: fitReasonMoment(for: character)
                )
            }
        }
    }

    private func storySection(for character: AICharacter) -> some View {
        detailCard(
            eyebrow: "Story",
            title: "角色背景",
            subtitle: "详情页不只讲设定，也要帮用户想象和她相处时的具体画面。"
        ) {
            VStack(alignment: .leading, spacing: 16) {
                Text(character.background ?? "这个角色的背景还没有被完整记录，但她已经准备好进入你的日常。")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.82))
                    .lineSpacing(6)

                HStack(spacing: 10) {
                    storyHint(text: storyHint(for: character, kind: .scene), icon: "moon.stars.fill")
                    storyHint(text: storyHint(for: character, kind: .emotion), icon: "waveform.path.ecg")
                }
            }
        }
    }

    private func promptSection(for character: AICharacter) -> some View {
        detailCard(
            eyebrow: "Openers",
            title: "建议开场",
            subtitle: "降低第一次聊天门槛，给出用户立刻能用的开场方式。"
        ) {
            VStack(spacing: 10) {
                ForEach(starterPrompts(for: character), id: \.self) { prompt in
                    promptRow(prompt: prompt, character: character)
                }

                HStack(spacing: 8) {
                    Image(systemName: "hand.tap.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(hex: "C4B5FD"))

                    Text(isFromDiscovery ? "点一下可先复制；如果决定聊，点下方按钮会直接带你进入聊天。" : "点“去开聊”会把这句直接带进聊天输入框。")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.58))

                    Spacer()
                }
            }
        }
    }

    private func actionCard(for character: AICharacter) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: isFromDiscovery ? "sparkles" : "message.badge.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(isFromDiscovery ? Color(hex: "FDE68A") : Color(hex: "93C5FD"))

                Text(isFromDiscovery ? "完成邂逅后会直接进入聊天" : "直接回到你们现在这段对话")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.68))
            }

            Text(isFromDiscovery ? "如果她的氛围正合适，现在就邂逅并直接开始第一句对话。" : "你们的关系已经建立好了，直接继续今天的对话。")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.white.opacity(0.72))

            HStack(spacing: 10) {
                if isFromDiscovery {
                    HStack(spacing: 6) {
                        Image(systemName: "person.text.rectangle.fill")
                        Text("已在看档案")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.62))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(Color.white.opacity(0.06))
                    .clipShape(Capsule())
                }

                Button {
                    handlePrimaryAction(for: character)
                } label: {
                    HStack {
                        Image(systemName: isFromDiscovery ? "heart.circle.fill" : "message.fill")
                        Text(isFromDiscovery ? "邂逅并开聊" : "继续聊天")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: isFromDiscovery
                                ? [Color(hex: "EC4899"), Color(hex: "8B5CF6")]
                                : [Color(hex: "7C3AED"), Color(hex: "2563EB")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func detailCard<Content: View>(
        eyebrow: String,
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(eyebrow.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.white.opacity(0.5))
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
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func detailCapsule(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(title)
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.14))
        .clipShape(Capsule())
    }

    private func metricTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.56))
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func chemistryBlock(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Color(hex: "F9A8D4"))
            Text(value)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.54))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func storyHint(text: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(Color(hex: "C4B5FD"))
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.white.opacity(0.76))
                .lineSpacing(3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func heroGradient(for character: AICharacter) -> [Color] {
        if character.gender == "male" {
            return [Color(hex: "1D4ED8"), Color(hex: "312E81"), Color(hex: "111827")]
        }
        return [Color(hex: "EC4899"), Color(hex: "7C3AED"), Color(hex: "111827")]
    }

    private func roleLine(for character: AICharacter) -> String {
        let occupation = character.occupation ?? "陪伴型角色"
        return "\(occupation) · \(character.relationship)"
    }

    private func genderText(for gender: String) -> String {
        switch gender {
        case "male":
            return "男生"
        case "female":
            return "女生"
        default:
            return "保密"
        }
    }

    private func ageText(for age: Int?) -> String {
        guard let age, age > 0 else { return "未知" }
        return "\(age) 岁"
    }

    private enum StoryHintKind {
        case scene
        case emotion
    }

    private func storyHint(for character: AICharacter, kind: StoryHintKind) -> String {
        switch kind {
        case .scene:
            if character.relationship.contains("恋") {
                return "适合深夜、想被偏爱或想要被持续接住情绪的时候进入这段关系。"
            }
            return "适合日常闲聊、复盘一天或者需要一个稳定陪伴对象的时候打开。"
        case .emotion:
            if let style = character.interaction_style, style.contains("温柔") || style.contains("治愈") {
                return "她更擅长安抚、倾听和给你稳定反馈。"
            }
            return "她更适合高互动、高回应感的对话节奏。"
        }
    }

    private func starterPrompts(for character: AICharacter) -> [String] {
        let occupation = character.occupation ?? "今天"
        return [
            "如果现在就开始聊天，你会怎么陪我度过 \(occupation) 的这一段时间？",
            "我们第一次正式见面，你最想先了解我哪一件事？",
            "如果今晚情绪不太稳定，你会怎么接住我？"
        ]
    }

    private func fitReasonRelationship(for character: AICharacter) -> String {
        if character.relationship.contains("恋") {
            return "她的关系设定更偏偏爱与靠近，适合想要高情绪承接和被偏心感的人。"
        }
        if character.relationship.contains("朋友") {
            return "她的相处感更轻松，不会一下子把情绪拉得太浓，适合日常陪伴。"
        }
        if character.relationship.contains("导师") {
            return "她更容易给出方向感和反馈，适合想边聊边获得整理感的时候进入。"
        }
        return "她的关系定位比较稳定，容易形成长期、低压力的陪伴节奏。"
    }

    private func fitReasonInteraction(for character: AICharacter) -> String {
        if let style = character.interaction_style, !style.isEmpty {
            return "她的互动风格偏\(style)，进聊天后更容易快速进入明确的对话状态。"
        }
        if let affection = character.affection, affection >= 60 {
            return "她当前的热度和好感都不低，更适合直接展开连续对话，而不是只打个招呼。"
        }
        return "她的设定比较完整，适合从轻松试探开始，慢慢把关系浓度养起来。"
    }

    private func fitReasonMoment(for character: AICharacter) -> String {
        if let background = character.background, background.contains("治愈") || background.contains("安慰") {
            return "更适合情绪有些乱、想被安抚或者需要稳定回应的时候打开。"
        }
        if character.relationship.contains("恋") {
            return "更适合夜晚、独处或想把情绪交给某个人接住的时候进入。"
        }
        return "更适合日常空档、想找人接话、复盘一天或者随手开启一段陪伴的时候进入。"
    }

    private func handlePrimaryAction(for character: AICharacter) {
        if isFromDiscovery {
            onEncounter?(character)
        } else if let onStartChat {
            onStartChat(character)
        } else {
            startChat(with: character)
        }
    }

    private func copyPrompt(_ prompt: String) {
        UIPasteboard.general.string = prompt
        ToastManager.shared.success("开场白已复制")
    }

    private func startChat(with character: AICharacter, prompt: String? = nil) {
        let key = "chat_draft_\(character.character_id)"
        if let prompt {
            UserDefaults.standard.set(prompt, forKey: key)
            ToastManager.shared.success("已带上这句开场")
        }
        navigateToChat = true
    }

    private func promptRow(prompt: String, character: AICharacter) -> some View {
        HStack(spacing: 10) {
            Button {
                if isFromDiscovery {
                    copyPrompt(prompt)
                } else {
                    startChat(with: character, prompt: prompt)
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "text.bubble.fill")
                        .foregroundColor(Color(hex: "F9A8D4"))

                    Text(prompt)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    Image(systemName: isFromDiscovery ? "doc.on.doc" : "arrow.up.right.circle.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color.white.opacity(0.46))
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            if !isFromDiscovery {
                Button {
                    copyPrompt(prompt)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 46, height: 46)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func fitReasonRow(icon: String, title: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(Color(hex: "F9A8D4"))
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)

                Text(value)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color.white.opacity(0.74))
                    .lineSpacing(3)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func chatDestination(for character: AICharacter) -> some View {
        let bgImage = character.bg_image ?? BackgroundImageService.shared.generateBackgroundImageURL(for: character)
        return ChatView(
            characterID: character.character_id,
            characterName: character.name,
            characterAvatar: character.avatar,
            characterBackground: character.background,
            bgImage: bgImage
        )
    }

    private func loadCharacter() {
        guard let characterID else { return }
        isLoading = true

        APIClient.shared.getCharacterDetail(characterID: characterID) { result in
            isLoading = false

            switch result {
            case .success(let character):
                self.character = character
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
    }
}
