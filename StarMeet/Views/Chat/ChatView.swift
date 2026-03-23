import SwiftUI
import PhotosUI

private struct SmartPrompt: Identifiable {
    let title: String
    let text: String
    let icon: String
    let tint: Color

    var id: String { "\(title)-\(text)" }
}

private struct MemoryCorrectionDraft {
    let type: String
    let content: String
    let note: String?
}

private struct MemoryCorrectionResult {
    let notice: String
    let memoryType: String
}

private struct ChatBackgroundStyle: Codable, Equatable {
    var source: String = "character"
    var assetID: String? = nil
    var dimOpacity: Double = 0.7
    var blurRadius: Double = 24

    static let `default` = ChatBackgroundStyle()
}

private struct ChatBackgroundPreset: Identifiable, Equatable {
    let id: String
    let title: String
    let colors: [Color]
}

private let chatBackgroundPresets: [ChatBackgroundPreset] = [
    ChatBackgroundPreset(
        id: "rose-night",
        title: "玫夜",
        colors: [Color(hex: "1F1026"), Color(hex: "6D214F"), Color(hex: "F472B6")]
    ),
    ChatBackgroundPreset(
        id: "ocean-mist",
        title: "海雾",
        colors: [Color(hex: "071A26"), Color(hex: "0F4C75"), Color(hex: "7DD3FC")]
    ),
    ChatBackgroundPreset(
        id: "sunset-glow",
        title: "落霞",
        colors: [Color(hex: "2A1200"), Color(hex: "C2410C"), Color(hex: "FDBA74")]
    ),
    ChatBackgroundPreset(
        id: "forest-dream",
        title: "林境",
        colors: [Color(hex: "081C15"), Color(hex: "2D6A4F"), Color(hex: "95D5B2")]
    ),
    ChatBackgroundPreset(
        id: "aurora",
        title: "极光",
        colors: [Color(hex: "120F24"), Color(hex: "4338CA"), Color(hex: "2DD4BF")]
    )
]

private enum ChatChrome {
    static let surfaceLight = Color.white.opacity(0.06)
    static let surface = Color.white.opacity(0.09)
    static let surfaceStrong = Color.white.opacity(0.13)
    static let panelRadius: CGFloat = 30
    static let cardRadius: CGFloat = 24
    static let buttonRadius: CGFloat = 18
}

struct ChatView: View {
    let characterID: String
    let characterName: String
    let characterAvatar: String?
    let characterBackground: String?
    let bgImage: String?

    @StateObject private var viewModel = ChatViewModel()
    @ObservedObject private var affectionManager = AffectionManager.shared
    @State private var messageText = ""
    @State private var showQuickReplies = false
    @State private var showConversationTools = false
    @State private var showCompanionModeSheet = false
    @State private var showBackgroundSheet = false
    @State private var characterProfile: AICharacter?
    @FocusState private var focusState: Bool
    @State private var showBackConfirm = false
    @State private var promptShuffleSeed = 0
    @State private var companionSettings = UserSettings()
    @State private var hasLoadedCompanionSettings = false
    @State private var isSavingCompanionSettings = false
    @State private var showMemoryCorrectionSheet = false
    @State private var memoryCorrectionNotice: String?
    @State private var companionModeNotice: String?
    @State private var backgroundNotice: String?
    @State private var showCharacterMemorySheet = false
    @State private var chatBackgroundStyle = ChatBackgroundStyle.default
    @State private var lastCorrectedMemoryType: String?
    @State private var lastSubmittedMessage: String?
    @State private var showBannerDetails = false
    @State private var memoryCorrectionDraft = MemoryCorrectionDraft(
        type: "fact",
        content: "",
        note: nil
    )
    @State private var hasScheduledDebugAutoSend = false
    @State private var hasScheduledDebugAutoStop = false
    @State private var hasScheduledDebugAutoContinue = false
    @State private var hasScheduledDebugAutoRegenerate = false
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var networkMonitor = NetworkMonitor.shared

    private var draftKey: String { "chat_draft_\(characterID)" }
    private var activeConversationKey: String { "last_active_conversation_character_id" }
    private var activeConversationTimeKey: String { "last_active_conversation_at" }
    private var backgroundStyleKey: String { "chat_background_style_\(characterID)" }
    private let apiClient = APIClient.shared
    #if DEBUG
    private let debugLaunchOptions = DebugLaunchOptions.current
    #endif

    private let fallbackQuickReplies = [
        "今天怎么样？",
        "在干嘛呀？",
        "我刚刚想到你了",
        "给我讲个故事吧",
        "我现在情绪有点乱",
        "你会怎么安慰我？",
        "陪我聊一会儿",
        "晚安之前想听你说句话"
    ]

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                chatBackground(width: geometry.size.width, height: geometry.size.height)

                VStack(spacing: 0) {
                    LinearGradient(
                        colors: [
                            Color(hex: "120F24").opacity(0.9),
                            Color(hex: "120F24").opacity(0.42),
                            .clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 148)

                    Spacer()

                    LinearGradient(
                        colors: [
                            .clear,
                            Color(hex: "120F24").opacity(0.54),
                            Color(hex: "120F24").opacity(0.96)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: showQuickReplies ? 252 : 212)
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)

                VStack(spacing: 0) {
                    relationshipBanner
                    messageList(width: geometry.size.width)

                    if showQuickReplies {
                        quickRepliesView
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    chatInputBar
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    if !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        showBackConfirm = true
                    } else {
                        dismiss()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                        Text("返回")
                            .font(.system(size: 16))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(ChatChrome.surface)
                    .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous)
                            .stroke(ChatChrome.surfaceLight, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            ToolbarItem(placement: .principal) {
                characterHeader
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showConversationTools = true
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white.opacity(0.78))
                        .frame(width: 38, height: 38)
                        .background(ChatChrome.surfaceLight)
                        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .confirmationDialog("会话工具", isPresented: $showConversationTools, titleVisibility: .visible) {
            Button(showQuickReplies ? "收起建议开场" : "展开建议开场") {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    showQuickReplies.toggle()
                }
            }

            Button("换一组建议") {
                shufflePromptDeck()
            }

            Button("调整陪伴模式") {
                showCompanionModeSheet = true
            }

            Button("聊天背景") {
                showBackgroundSheet = true
            }

            Button("保存草稿") {
                saveDraft()
            }

            Button("纠正或补充记忆") {
                memoryCorrectionDraft = MemoryCorrectionDraft(type: "fact", content: "", note: nil)
                showMemoryCorrectionSheet = true
            }

            Button("清空聊天记录", role: .destructive) {
                viewModel.clearHistory()
            }

            Button("取消", role: .cancel) {}
        } message: {
            Text("把常用动作放到这里，聊天页本身保持更沉浸。")
        }
        .alert("确认返回", isPresented: $showBackConfirm) {
            Button("取消", role: .cancel) {}
            Button("保存草稿并返回") {
                saveDraft()
                dismiss()
            }
            Button("不保存并返回", role: .destructive) {
                clearDraft()
                dismiss()
            }
        } message: {
            Text("您有正在输入的内容，是否保存草稿？")
        }
        .sheet(isPresented: $showMemoryCorrectionSheet) {
            MemoryCorrectionSheet(
                characterID: characterID,
                characterName: characterName,
                initialMemoryType: memoryCorrectionDraft.type,
                initialContent: memoryCorrectionDraft.content,
                contextNote: memoryCorrectionDraft.note
            ) { result in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    memoryCorrectionNotice = result.notice
                    lastCorrectedMemoryType = result.memoryType
                }
            }
        }
        .sheet(isPresented: $showCompanionModeSheet) {
            CompanionModeQuickSheet(initialSettings: companionSettings, isSaving: isSavingCompanionSettings) { updated in
                saveCompanionSettings(updated)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showBackgroundSheet) {
            ChatBackgroundSheet(
                characterName: characterName,
                style: $chatBackgroundStyle,
                remoteBackgroundURL: remoteBackgroundURL,
                effectiveBackgroundURL: effectiveBackgroundURL,
                onImportCustomImage: { data in
                    importCustomBackgroundImage(from: data)
                },
                onResetToDefault: {
                    resetChatBackground()
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showCharacterMemorySheet) {
            MemoryView(
                initialCharacterID: characterID,
                initialMemoryType: lastCorrectedMemoryType
            )
        }
        .onAppear {
            viewModel.loadHistory(characterID: characterID)
            loadCharacterProfile()
            loadDraft()
            loadChatBackgroundStyle()
            markConversationActive()
            if !hasLoadedCompanionSettings {
                loadCompanionSettings()
            }
            runDebugChatAutomationIfNeeded()
        }
        .onDisappear {
            if !messageText.isEmpty {
                saveDraft()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .companionSettingsDidChange)) { notification in
            if let settings = notification.object as? UserSettings {
                companionSettings = settings
                hasLoadedCompanionSettings = true
            } else {
                loadCompanionSettings()
            }
        }
        .onChange(of: chatBackgroundStyle) { _ in
            persistChatBackgroundStyle()
        }
        .onChange(of: viewModel.isLoading) { isLoading in
            if isLoading {
                scheduleDebugAutoStopIfNeeded()
            }
        }
        .onChange(of: viewModel.canContinueGenerating) { canContinue in
            if canContinue {
                scheduleDebugResumeIfNeeded()
            }
        }
    }

    private func saveDraft() {
        UserDefaults.standard.set(messageText, forKey: draftKey)
    }

    private func loadDraft() {
        if let draft = UserDefaults.standard.string(forKey: draftKey) {
            messageText = draft
        }
    }

    private func clearDraft() {
        UserDefaults.standard.removeObject(forKey: draftKey)
    }

    private var displayAvatar: String? {
        characterProfile?.avatar ?? characterAvatar
    }

    private var displayBackgroundImage: String? {
        characterProfile?.bg_image ?? bgImage
    }

    private var remoteBackgroundURL: URL? {
        guard let displayBackgroundImage,
              let url = URL(string: displayBackgroundImage) else {
            return nil
        }
        return url
    }

    private var effectiveBackgroundURL: URL? {
        if chatBackgroundStyle.source == "custom",
           let fileURL = customBackgroundFileURL(filename: chatBackgroundStyle.assetID),
           FileManager.default.fileExists(atPath: fileURL.path) {
            return fileURL
        }

        return remoteBackgroundURL
    }

    private var activeBackgroundPreset: ChatBackgroundPreset? {
        guard chatBackgroundStyle.source == "preset",
              let assetID = chatBackgroundStyle.assetID else {
            return nil
        }

        return chatBackgroundPresets.first(where: { $0.id == assetID })
    }

    private var displayBackgroundCopy: String? {
        let profileCopy = characterProfile?.background?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let profileCopy, !profileCopy.isEmpty {
            return profileCopy
        }

        let initialCopy = characterBackground?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let initialCopy, !initialCopy.isEmpty {
            return initialCopy
        }

        return nil
    }

    private var trimmedMessageText: String {
        messageText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasPreparedOpening: Bool {
        groupedMessages.isEmpty && !trimmedMessageText.isEmpty
    }

    private var inputPlaceholder: String {
        if !networkMonitor.isConnected {
            return "离线中，消息会先在本地陪你继续"
        }
        if viewModel.isLoading {
            return "对方正在回复，先等这句落下来"
        }
        if hasPreparedOpening {
            return "可以直接发送，也可以先改成你的语气"
        }
        if groupedMessages.isEmpty {
            return "先发出第一句，开始今天的对话"
        }
        return "继续聊下去..."
    }

    private var canSendMessage: Bool {
        !trimmedMessageText.isEmpty && !viewModel.isLoading
    }

    private var composerStatusTitle: String {
        if !networkMonitor.isConnected {
            return "离线陪伴中"
        }
        if viewModel.pendingQueueCount > 0 {
            return "正在补发未送达消息"
        }
        if viewModel.isLoading {
            return "\(characterName) 正在回复"
        }
        if hasPreparedOpening {
            return "开场已经就绪"
        }
        return "可以继续发消息"
    }

    private var composerStatusSubtitle: String {
        if !networkMonitor.isConnected {
            return "这句会先走离线模式，联网后再恢复完整体验。"
        }
        if let deliveryNotice = viewModel.deliveryNotice, !deliveryNotice.isEmpty {
            return deliveryNotice
        }
        if viewModel.isLoading {
            return "先等这一轮回复完成，再发下一句会更稳。"
        }
        if hasPreparedOpening {
            return "现在点发送就能把第一轮对话启动起来。"
        }
        return "建议把一句话说完整，对方更容易接得住。"
    }

    private var relationshipValue: String {
        let relation = characterProfile?.relationship.trimmingCharacters(in: .whitespacesAndNewlines)
        return (relation?.isEmpty == false ? relation : nil) ?? "陪伴中"
    }

    private var affectionValue: Int {
        if let affection = characterProfile?.affection {
            return affection
        }
        return affectionManager.affectionExp
    }

    private var latestAssistantEmotion: String? {
        viewModel.messages.last(where: { $0.role == "assistant" })?.reply_emotion
    }

    private var latestAssistantMessage: Message? {
        viewModel.messages.last(where: {
            $0.role == "assistant" && !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        })
    }

    private var latestUserMessage: Message? {
        viewModel.messages.last(where: {
            $0.role == "user" && !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        })
    }

    private var relationshipHeadline: String {
        if affectionValue >= 120 {
            return "\(characterName) 已经进入高热回应区，继续聊更容易形成复聊和依赖感。"
        }
        if affectionValue >= 40 {
            return "\(characterName) 对你已经有明显熟悉感，今天适合把聊天再推进一步。"
        }
        if let copy = displayBackgroundCopy {
            return copy
        }
        return "\(characterName) 正在等你继续这段 \(relationshipValue) 关系。"
    }

    private var relationshipTag: String {
        relationshipValue
    }

    private var energyTag: String {
        if affectionValue > 0 {
            return "好感 \(affectionValue)"
        }
        return affectionManager.currentLevelConfig.title
    }

    private var moodTag: String {
        if let emotion = latestAssistantEmotion {
            return emotionTitle(for: emotion)
        }
        if let style = characterProfile?.interaction_style?.trimmingCharacters(in: .whitespacesAndNewlines),
           !style.isEmpty {
            return style
        }
        return "沉浸聊天"
    }

    private var draftStatusTag: String {
        if messageText.isEmpty {
            return "无草稿"
        }
        return groupedMessages.isEmpty ? "开场已带入" : "有草稿"
    }

    private var backgroundStatusTag: String {
        switch chatBackgroundStyle.source {
        case "preset":
            return activeBackgroundPreset?.title ?? "主题背景"
        case "custom":
            return "自定义背景"
        default:
            return "角色背景"
        }
    }

    private var conversationStageTag: String {
        if !networkMonitor.isConnected {
            return "离线陪伴"
        }
        if viewModel.isLoading {
            return "正在输入"
        }
        if viewModel.pendingQueueCount > 0 {
            return "补发 \(viewModel.pendingQueueCount)"
        }
        if groupedMessages.isEmpty {
            return hasPreparedOpening ? "开场就绪" : "等待第一句"
        }
        return "聊天进行中"
    }

    private var companionPresenceColor: Color {
        if !networkMonitor.isConnected {
            return Color(hex: "FBBF24")
        }
        if viewModel.isLoading {
            return DesignSystem.Colors.pinkLight
        }
        return Color(hex: "34D399")
    }

    private var smartPrompts: [SmartPrompt] {
        var prompts: [SmartPrompt] = []

        if let assistant = latestAssistantMessage,
           let snippet = promptSnippet(from: assistant.content) {
            prompts.append(
                SmartPrompt(
                    title: "接上刚才的话题",
                    text: "你刚才提到“\(snippet)”，我想继续听你说下去。",
                    icon: "text.quote",
                    tint: Color(hex: "F59E0B")
                )
            )
        }

        if let user = latestUserMessage,
           let snippet = promptSnippet(from: user.content) {
            prompts.append(
                SmartPrompt(
                    title: "延续我的上一句",
                    text: "我刚刚那句“\(snippet)”还没说完，我们顺着这个继续吧。",
                    icon: "arrow.turn.down.right",
                    tint: Color(hex: "38BDF8")
                )
            )
        }

        switch latestAssistantEmotion?.lowercased() {
        case "comfort", "apology", "sad", "lonely":
            prompts.append(
                SmartPrompt(
                    title: "继续安抚我",
                    text: "你刚刚那句有安慰到我，再陪我多聊一会儿吧。",
                    icon: "heart.text.square.fill",
                    tint: Color(hex: "FB7185")
                )
            )
        case "happy", "excited", "love", "play":
            prompts.append(
                SmartPrompt(
                    title: "保持这个氛围",
                    text: "你现在这个状态很对，我想顺着这个感觉继续聊。",
                    icon: "sparkles",
                    tint: Color(hex: "A78BFA")
                )
            )
        case "help", "confused":
            prompts.append(
                SmartPrompt(
                    title: "继续展开",
                    text: "你刚刚那个思路我还想继续听，你再详细说说。",
                    icon: "lightbulb.fill",
                    tint: Color(hex: "FBBF24")
                )
            )
        default:
            break
        }

        if affectionValue >= 120 {
            prompts.append(
                SmartPrompt(
                    title: "推进关系",
                    text: "如果今晚只能留一句最偏心的话给我，你会说什么？",
                    icon: "flame.fill",
                    tint: Color(hex: "F472B6")
                )
            )
        } else if affectionValue >= 40 {
            prompts.append(
                SmartPrompt(
                    title: "再靠近一点",
                    text: "你觉得我们现在比刚认识时更靠近了吗？",
                    icon: "heart.circle.fill",
                    tint: Color(hex: "EC4899")
                )
            )
        } else {
            prompts.append(
                SmartPrompt(
                    title: "轻松开启",
                    text: "我今天是专门来找你的，你先陪我打开今晚的话题吧。",
                    icon: "message.circle.fill",
                    tint: Color(hex: "8B5CF6")
                )
            )
        }

        if let occupation = characterProfile?.occupation?.trimmingCharacters(in: .whitespacesAndNewlines),
           !occupation.isEmpty {
            prompts.append(
                SmartPrompt(
                    title: "用角色设定开场",
                    text: "如果你用\(occupation)的视角陪我看现在这件事，你会先说什么？",
                    icon: "person.text.rectangle.fill",
                    tint: Color(hex: "34D399")
                )
            )
        }

        if let style = characterProfile?.interaction_style?.trimmingCharacters(in: .whitespacesAndNewlines),
           !style.isEmpty {
            prompts.append(
                SmartPrompt(
                    title: "切到你的风格",
                    text: "今天就用你最擅长的\(style)方式来陪我聊吧。",
                    icon: "theatermasks.fill",
                    tint: Color(hex: "60A5FA")
                )
            )
        }

        prompts.append(contentsOf: fallbackQuickReplies.map {
            SmartPrompt(
                title: "快速开场",
                text: $0,
                icon: "paperplane.fill",
                tint: Color.white.opacity(0.82)
            )
        })

        var seen = Set<String>()
        let uniquePrompts = prompts.filter { seen.insert($0.text).inserted }

        guard !uniquePrompts.isEmpty else { return [] }
        let rotation = promptShuffleSeed % uniquePrompts.count
        return Array(uniquePrompts[rotation...] + uniquePrompts[..<rotation])
    }

    private func chatBackground(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Color(hex: "120F24")
                .ignoresSafeArea()

            if let activeBackgroundPreset {
                LinearGradient(
                    colors: activeBackgroundPreset.colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(width: width, height: height)
                .overlay(
                    RadialGradient(
                        colors: [Color.white.opacity(0.18), .clear],
                        center: .topTrailing,
                        startRadius: 20,
                        endRadius: width * 0.9
                    )
                )
                .ignoresSafeArea()
            } else if let effectiveBackgroundURL {
                AsyncImage(url: effectiveBackgroundURL) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.clear
                }
                .frame(width: width, height: height)
                .opacity(chatBackgroundStyle.source == "custom" ? 0.34 : 0.22)
                .blur(radius: chatBackgroundStyle.blurRadius)
            }

            RadialGradient(
                colors: [
                    Color(hex: "D8B4FE").opacity(0.16),
                    Color(hex: "F9A8D4").opacity(0.08),
                    .clear
                ],
                center: .topTrailing,
                startRadius: 20,
                endRadius: width * 0.9
            )
            .ignoresSafeArea()

            LinearGradient(
                colors: [
                    Color.black.opacity(max(0.12, chatBackgroundStyle.dimOpacity * 0.36)),
                    Color(hex: "120F24").opacity(chatBackgroundStyle.dimOpacity),
                    Color(hex: "120F24")
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    private var characterHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [DesignSystem.Colors.primary, DesignSystem.Colors.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                )
                    .frame(width: 38, height: 38)

                if let displayAvatar, let url = URL(string: displayAvatar) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Circle().fill(Color.white.opacity(0.15))
                    }
                    .frame(width: 32, height: 32)
                    .clipShape(Circle())
                } else {
                    Text(String(characterName.prefix(1)))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(relationshipTag)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.5))
                        .lineLimit(1)

                    Circle()
                        .fill(companionPresenceColor)
                        .frame(width: 6, height: 6)

                    Text(conversationStageTag)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.56))
                        .lineLimit(1)
                }

                Text(characterName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)

                Text(viewModel.isLoading ? "正在把注意力放在你这边" : "\(moodTag) · 陪伴在线")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(viewModel.isLoading ? DesignSystem.Colors.pinkLight : Color.white.opacity(0.72))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            LinearGradient(
                colors: [ChatChrome.surfaceStrong, ChatChrome.surface],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous)
                .stroke(ChatChrome.surfaceLight, lineWidth: 1)
        )
    }

    private var relationshipBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("今晚的陪伴感")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.46))

                    Text(relationshipHeadline)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(showBannerDetails ? 2 : 1)
                }

                Spacer()

                HStack(spacing: 6) {
                    Button {
                        showCompanionModeSheet = true
                    } label: {
                        Image(systemName: "dial.high.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.8))
                            .frame(width: 30, height: 30)
                            .background(ChatChrome.surfaceLight)
                            .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            showBannerDetails.toggle()
                        }
                    } label: {
                        Image(systemName: showBannerDetails ? "chevron.up" : "slider.horizontal.3")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.8))
                            .frame(width: 30, height: 30)
                            .background(ChatChrome.surfaceLight)
                            .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            showQuickReplies.toggle()
                        }
                    } label: {
                        Image(systemName: showQuickReplies ? "keyboard.chevron.compact.down" : "text.bubble.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.8))
                            .frame(width: 30, height: 30)
                            .background(ChatChrome.surfaceLight)
                            .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    bannerChip(text: conversationStageTag, icon: "circle.fill")
                    bannerChip(text: relationshipTag, icon: "heart.fill")
                    bannerChip(text: energyTag, icon: "sparkles")
                    bannerChip(text: moodTag, icon: "waveform.path.ecg")
                    bannerChip(text: backgroundStatusTag, icon: "photo.fill")
                    bannerChip(text: draftStatusTag, icon: "square.and.pencil")
                }
            }

            if showBannerDetails {
                HStack(spacing: 8) {
                    Image(systemName: companionSettings.privacy_mode ? "eye.slash.fill" : "checkmark.shield.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(companionSettings.privacy_mode ? Color(hex: "FBBF24") : Color(hex: "34D399"))

                    Text(memoryTransparencyLine)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.68))
                        .lineLimit(2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(ChatChrome.surfaceLight)
                .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            if let memoryCorrectionNotice {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(hex: "86EFAC"))

                    Text(memoryCorrectionNotice)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.78))
                        .lineSpacing(3)

                    Spacer()

                    Button {
                        showCharacterMemorySheet = true
                    } label: {
                        Text("查看记忆")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.74))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(ChatChrome.surfaceLight)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.memoryCorrectionNotice = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color.white.opacity(0.42))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(ChatChrome.surfaceLight)
                .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
            }

            if let companionModeNoticeText = companionModeNotice {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "dial.high.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(hex: "FDE68A"))

                    Text(companionModeNoticeText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.78))
                        .lineSpacing(3)

                    Spacer()

                    Button("收起") {
                        withAnimation(.easeOut(duration: 0.2)) {
                            companionModeNotice = nil
                        }
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.52))
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(ChatChrome.surfaceLight)
                .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
            }

            if let backgroundNotice {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "photo.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(hex: "93C5FD"))

                    Text(backgroundNotice)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.78))
                        .lineSpacing(3)

                    Spacer()

                    Button("调整") {
                        showBackgroundSheet = true
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.74))
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            self.backgroundNotice = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color.white.opacity(0.42))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(ChatChrome.surfaceLight)
                .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            LinearGradient(
                colors: [ChatChrome.surface, ChatChrome.surfaceLight],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.panelRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ChatChrome.panelRadius, style: .continuous)
                .stroke(ChatChrome.surfaceLight, lineWidth: 1)
        )
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .overlay(alignment: .bottom) {
            Divider()
                .overlay(Color.white.opacity(0.06))
                .padding(.horizontal, 18)
        }
    }

    private var memoryTransparencyLine: String {
        let memory = companionSettings.memory_enabled ? "会参考长期记忆" : "不会参考长期记忆"
        let privacy = companionSettings.privacy_mode ? "隐私模式已开启" : "隐私模式未开启"
        let proactive = companionSettings.proactive_enable ? "回应会更主动" : "回应会更克制"
        return "\(privacy)，\(memory)，\(proactive)。"
    }

    private func loadCompanionSettings() {
        guard AppSession.currentToken?.isEmpty == false else {
            return
        }

        apiClient.getUserSettings { result in
            switch result {
            case .success(let settings):
                companionSettings = settings
                hasLoadedCompanionSettings = true
            case .failure:
                break
            }
        }
    }

    private func saveCompanionSettings(_ settings: UserSettings) {
        guard !isSavingCompanionSettings else { return }

        isSavingCompanionSettings = true
        apiClient.updateUserSettings(settings: settings) { result in
            DispatchQueue.main.async {
                isSavingCompanionSettings = false
                switch result {
                case .success(let savedSettings):
                    companionSettings = savedSettings
                    hasLoadedCompanionSettings = true
                    companionModeNotice = "已切到\(relationshipModeTitle(savedSettings.relationship_mode)) · \(responseStyleTitle(savedSettings.response_style))，后续回复会按新的陪伴模式继续。"
                    NotificationCenter.default.post(name: .companionSettingsDidChange, object: savedSettings)
                    showCompanionModeSheet = false
                case .failure(let error):
                    companionModeNotice = error.localizedDescription
                }
            }
        }
    }

    private func loadChatBackgroundStyle() {
        guard let data = UserDefaults.standard.data(forKey: backgroundStyleKey),
              let style = try? JSONDecoder().decode(ChatBackgroundStyle.self, from: data) else {
            chatBackgroundStyle = .default
            return
        }

        if style.source == "custom",
           customBackgroundFileURL(filename: style.assetID) == nil {
            chatBackgroundStyle = .default
            return
        }

        chatBackgroundStyle = style
    }

    private func persistChatBackgroundStyle() {
        guard let data = try? JSONEncoder().encode(chatBackgroundStyle) else { return }
        UserDefaults.standard.set(data, forKey: backgroundStyleKey)
    }

    private func importCustomBackgroundImage(from data: Data) {
        guard let image = UIImage(data: data),
              let jpegData = image.jpegData(compressionQuality: 0.84) else {
            backgroundNotice = "背景导入失败，请换一张图片再试。"
            return
        }

        do {
            let directoryURL = try ensureBackgroundDirectory()
            let filename = "chat-bg-\(characterID)-\(UUID().uuidString).jpg"
            let fileURL = directoryURL.appendingPathComponent(filename)
            try jpegData.write(to: fileURL, options: .atomic)

            chatBackgroundStyle.source = "custom"
            chatBackgroundStyle.assetID = filename
            backgroundNotice = "已切换成你的自定义聊天背景。"
        } catch {
            backgroundNotice = "背景保存失败，请稍后再试。"
        }
    }

    private func resetChatBackground() {
        chatBackgroundStyle = .default
        backgroundNotice = "已恢复角色默认背景。"
    }

    private func customBackgroundFileURL(filename: String?) -> URL? {
        guard let filename, !filename.isEmpty else { return nil }
        guard let directoryURL = try? ensureBackgroundDirectory() else { return nil }
        let fileURL = directoryURL.appendingPathComponent(filename)
        return FileManager.default.fileExists(atPath: fileURL.path) ? fileURL : nil
    }

    private func ensureBackgroundDirectory() throws -> URL {
        let baseURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directoryURL = baseURL.appendingPathComponent("ChatBackgrounds", isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        return directoryURL
    }

    private func bannerChip(text: String, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(text)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundColor(Color.white.opacity(0.76))
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(ChatChrome.surfaceLight)
        .clipShape(Capsule())
    }

    private func messageList(width: CGFloat) -> some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    if viewModel.hasMoreHistory || viewModel.isLoadingMore {
                        historyLoadControl
                    }

                    if groupedMessages.isEmpty && !viewModel.isLoading {
                        emptyConversationState
                            .padding(.top, 18)
                    }

                    LazyVStack(spacing: 16) {
                        ForEach(groupedMessages, id: \.date) { group in
                            DateSeparatorView(date: group.date)
                                .padding(.vertical, 4)

                            ForEach(group.messages) { message in
                                MessageBubbleView(
                                    message: message,
                                    characterName: characterName,
                                    characterAvatar: displayAvatar,
                                    maxWidth: width - 32,
                                    isLatestAssistantMessage: message.message_id == latestAssistantMessage?.message_id,
                                    isLatestUserMessage: message.message_id == latestUserMessage?.message_id,
                                    memorySourceHint: responseSourceHint(for: message),
                                    onFlagMemoryMismatch: {
                                        presentMemoryCorrection(for: message)
                                    },
                                    onUseAsReply: {
                                        applyPrompt(followUpPrompt(for: message))
                                    },
                                    onReuseAsDraft: {
                                        applyPrompt(message.content)
                                    },
                                    onCopyMessage: {
                                        UIPasteboard.general.string = message.content
                                        ToastManager.shared.success("已复制到剪贴板")
                                    },
                                    onRetryMessage: {
                                        retryMessage(message)
                                    }
                                )
                                .id(message.message_id)
                            }
                        }

                        if viewModel.isLoading && !viewModel.messages.isEmpty {
                            TypingIndicatorView()
                                .padding(.leading, 12)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, 18)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.timelineVersion) { _ in
                if let lastMessage = viewModel.messages.last {
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo(lastMessage.message_id, anchor: .bottom)
                    }
                }
            }
            .onAppear {
                if let lastMessage = viewModel.messages.last {
                    DispatchQueue.main.async {
                        proxy.scrollTo(lastMessage.message_id, anchor: .bottom)
                    }
                }
            }
        }
    }

    private var emptyConversationState: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(hasPreparedOpening ? "开场已经替你准备好了" : "还没有开始今天的对话")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Text(
                hasPreparedOpening
                    ? "输入框里的那句已经可以直接发出，先把第一轮对话启动起来；如果想更像你自己的语气，也可以先改写。"
                    : "高留存陪伴产品通常会在第一次进入时给用户一个更轻松的开场，不让空白聊天窗吞掉情绪。"
            )
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.white.opacity(0.7))
                .lineSpacing(4)

            if hasPreparedOpening {
                HStack(spacing: 10) {
                    Button(action: sendMessage) {
                        HStack(spacing: 8) {
                            Image(systemName: "paperplane.fill")
                            Text("直接发送")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color(hex: "8B5CF6"))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        replacePreparedOpening()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("换一句")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(spacing: 10) {
                ForEach(smartPrompts.prefix(4)) { prompt in
                    Button {
                        applyPrompt(prompt.text)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: prompt.icon)
                                .foregroundColor(prompt.tint)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(prompt.title)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.white.opacity(0.54))

                                Text(prompt.text)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.white)
                                    .lineLimit(2)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var groupedMessages: [MessageGroup] {
        let calendar = Calendar.current
        var groups: [String: [Message]] = [:]

        for message in viewModel.messages {
            let date = Date(timeIntervalSince1970: TimeInterval(message.created_at))
            let dateKey: String

            if calendar.isDateInToday(date) {
                dateKey = "今天"
            } else if calendar.isDateInYesterday(date) {
                dateKey = "昨天"
            } else {
                let formatter = DateFormatter()
                formatter.dateFormat = "MM/dd"
                dateKey = formatter.string(from: date)
            }

            groups[dateKey, default: []].append(message)
        }

        return groups.map { MessageGroup(date: $0.key, messages: $0.value) }
            .sorted { ($0.messages.first?.created_at ?? 0) < ($1.messages.first?.created_at ?? 0) }
    }

    private var quickRepliesView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("轻一点的陪聊建议")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.62))

                    Text(groupedMessages.isEmpty ? "先帮你把第一句说得更自然" : "根据刚才的氛围整理了这些接话方向")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.44))
                }

                Spacer()

                HStack(spacing: 8) {
                    Text("\(min(smartPrompts.count, 6)) 条")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.44))

                    Button("换一组") {
                        shufflePromptDeck()
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.72))

                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            showQuickReplies = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color.white.opacity(0.58))
                            .frame(width: 24, height: 24)
                            .background(ChatChrome.surface)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(smartPrompts.prefix(6)) { prompt in
                        Button {
                            applyPrompt(prompt.text, collapseDeck: true)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    Image(systemName: prompt.icon)
                                        .foregroundColor(prompt.tint)
                                    Text(prompt.title)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(Color.white.opacity(0.58))
                                }

                                Text(prompt.text)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(3)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(width: 224, alignment: .leading)
                            .padding(13)
                            .background(ChatChrome.surfaceLight)
                            .clipShape(RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous)
                                    .stroke(Color.white.opacity(0.06), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(
            RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous)
                .fill(ChatChrome.surfaceLight)
        )
        .overlay(
            RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
        .padding(.horizontal, 12)
        .padding(.top, 6)
    }

    private var chatInputBar: some View {
        VStack(spacing: 10) {
            if let errorMessage = viewModel.errorMessage {
                conversationErrorBar(message: errorMessage)
            } else if hasPreparedOpening {
                preparedOpeningBar
            } else if trimmedMessageText.isEmpty && !showQuickReplies && !smartPrompts.isEmpty {
                promptCoachBar
            }

            composerActionStrip

            HStack(alignment: .bottom, spacing: 10) {
                Button {
                    if focusState {
                        focusState = false
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            showQuickReplies.toggle()
                        }
                    }
                } label: {
                    Image(systemName: focusState ? "keyboard.chevron.compact.down" : (showQuickReplies ? "bubble.left.and.bubble.right.fill" : "plus.message.fill"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.82))
                        .frame(width: 42, height: 42)
                        .background(ChatChrome.surfaceLight)
                        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
                }
                .buttonStyle(.plain)

                TextField(inputPlaceholder, text: $messageText, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundColor(.white)
                    .lineLimit(1...4)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous)
                            .fill(ChatChrome.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous)
                            .stroke(ChatChrome.surfaceLight, lineWidth: 1)
                    )
                    .focused($focusState)
                    .submitLabel(.send)
                    .onSubmit {
                        sendMessage()
                    }
                    .onChange(of: messageText) { _ in
                        if viewModel.errorMessage != nil {
                            viewModel.errorMessage = nil
                        }
                    }

                Button(action: sendMessage) {
                    ZStack {
                        RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: canSendMessage
                                        ? [DesignSystem.Colors.primary, DesignSystem.Colors.secondary]
                                        : [Color.gray.opacity(0.35), Color.gray.opacity(0.24)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 48, height: 48)
                            .shadow(
                                color: canSendMessage ? DesignSystem.Colors.primary.opacity(0.32) : .clear,
                                radius: 8,
                                y: 4
                            )

                        Group {
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white.opacity(0.85))
                            } else {
                                Image(systemName: networkMonitor.isConnected ? "arrow.up" : "wifi.slash")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(canSendMessage ? .white : .white.opacity(0.4))
                            }
                        }
                    }
                }
                .disabled(!canSendMessage)
                .scaleEffect(canSendMessage ? 1 : 0.92)
                .animation(.spring(response: 0.3, dampingFraction: 0.65), value: messageText)
            }

            composerStatusBar
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .background(
            LinearGradient(
                colors: [ChatChrome.surfaceStrong, ChatChrome.surface],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.panelRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ChatChrome.panelRadius, style: .continuous)
                .stroke(ChatChrome.surfaceLight, lineWidth: 1)
        )
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    private var composerActionStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                composerActionPill(
                    icon: showQuickReplies ? "keyboard.chevron.compact.down" : "text.bubble.fill",
                    title: showQuickReplies ? "收起建议" : "推荐开场",
                    tint: Color(hex: "F9A8D4")
                ) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        showQuickReplies.toggle()
                    }
                }

                if let firstPrompt = smartPrompts.first {
                    composerActionPill(
                        icon: "sparkles",
                        title: "替我起一句",
                        tint: firstPrompt.tint
                    ) {
                        applyPrompt(firstPrompt.text)
                    }
                }

                composerActionPill(
                    icon: "dial.high.fill",
                    title: "切换语气",
                    tint: Color(hex: "F6C15A")
                ) {
                    showCompanionModeSheet = true
                }

                composerActionPill(
                    icon: "brain.head.profile",
                    title: "纠正记忆",
                    tint: Color(hex: "86EFAC")
                ) {
                    memoryCorrectionDraft = MemoryCorrectionDraft(type: "fact", content: "", note: nil)
                    showMemoryCorrectionSheet = true
                }

                composerActionPill(
                    icon: "photo.fill",
                    title: "聊天背景",
                    tint: Color(hex: "93C5FD")
                ) {
                    showBackgroundSheet = true
                }

                if hasPreparedOpening {
                    composerActionPill(
                        icon: "paperplane.fill",
                        title: "发出开场",
                        tint: Color(hex: "FDBA74")
                    ) {
                        sendMessage()
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var composerStatusBar: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(composerStatusColor)
                .frame(width: 8, height: 8)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 4) {
                Text(composerStatusTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.78))

                Text(composerStatusSubtitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.54))
                    .lineLimit(2)
            }

            Spacer()

            if viewModel.isLoading {
                Button("停止生成") {
                    viewModel.stopGenerating()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color(hex: "FBBF24"))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(ChatChrome.surfaceLight)
                .clipShape(Capsule())
            } else if !networkMonitor.isConnected {
                statusCapsule(text: "离线", tint: Color(hex: "FBBF24"))
            } else if viewModel.pendingQueueCount > 0 {
                statusCapsule(text: "补发中 \(viewModel.pendingQueueCount)", tint: Color(hex: "60A5FA"))
            } else {
                statusCapsule(text: "在线", tint: Color(hex: "34D399"))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(ChatChrome.surfaceLight)
        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
    }

    private var historyLoadControl: some View {
        HStack(spacing: 12) {
            if viewModel.isLoadingMore {
                ProgressView()
                    .tint(.white)

                Text("正在加载更早的对话")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.68))
            } else {
                Button {
                    viewModel.loadMoreHistory()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                        Text("查看更早对话")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var preparedOpeningBar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("开场已放进输入框")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.72))

                Text("点发送就能开始第一轮对话，也可以先改成你的语气。")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.56))
                    .lineLimit(2)
            }

            Spacer()

            Button("换一句") {
                replacePreparedOpening()
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.72))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(ChatChrome.surfaceLight)
        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
    }

    private func conversationErrorBar(message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(Color(hex: "FBBF24"))

            VStack(alignment: .leading, spacing: 6) {
                Text("刚刚这一步没有成功")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)

                Text(message)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.62))
                    .lineLimit(2)
            }

            Spacer()

            if let failedMessage = viewModel.lastFailedUserMessage {
                Button("重新发送") {
                    retryMessage(failedMessage)
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.76))
            } else if viewModel.canContinueGenerating {
                HStack(spacing: 10) {
                    Button("继续生成") {
                        viewModel.continueGenerating(character: characterProfile)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.76))

                    if viewModel.canRegenerateLastReply {
                        Button("重新生成") {
                            viewModel.regenerateLastReply(character: characterProfile)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.76))
                    }
                }
            } else if let lastSubmittedMessage, !lastSubmittedMessage.isEmpty {
                HStack(spacing: 10) {
                    if viewModel.canRegenerateLastReply {
                        Button("重新生成") {
                            viewModel.regenerateLastReply(character: characterProfile)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.76))
                    }

                    Button("重新编辑") {
                        messageText = lastSubmittedMessage
                        focusState = true
                        viewModel.errorMessage = nil
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.76))
                }
            } else {
                Button("重试") {
                    viewModel.loadHistory(characterID: characterID)
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.76))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(ChatChrome.surfaceLight)
        .clipShape(RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous))
    }

    private var promptCoachBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("不知道怎么开口？")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.62))

                Spacer()

                Button("换一组") {
                    shufflePromptDeck()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.72))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(smartPrompts.prefix(3)) { prompt in
                        Button {
                            applyPrompt(prompt.text)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 6) {
                                    Image(systemName: prompt.icon)
                                        .foregroundColor(prompt.tint)
                                    Text(prompt.title)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(Color.white.opacity(0.54))
                                }

                                Text(prompt.text)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(width: 196, alignment: .leading)
                            .padding(12)
                            .background(ChatChrome.surfaceLight)
                            .clipShape(RoundedRectangle(cornerRadius: ChatChrome.cardRadius, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func composerActionPill(icon: String, title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .foregroundColor(tint.opacity(0.88))
                Text(title)
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.white.opacity(0.76))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: ChatChrome.buttonRadius, style: .continuous)
                    .fill(ChatChrome.surfaceLight)
            )
        }
        .buttonStyle(.plain)
    }

    private func sendMessage() {
        let trimmed = trimmedMessageText
        guard !trimmed.isEmpty else { return }

        markConversationActive()
        lastSubmittedMessage = trimmed
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        viewModel.sendMessage(trimmed, character: characterProfile)
        messageText = ""
        clearDraft()
    }

    private func applyPrompt(_ prompt: String, collapseDeck: Bool = false) {
        messageText = prompt
        focusState = true
        UISelectionFeedbackGenerator().selectionChanged()

        if collapseDeck {
            showQuickReplies = false
        }
    }

    private func shufflePromptDeck() {
        promptShuffleSeed += 1
    }

    private func replacePreparedOpening() {
        let previous = trimmedMessageText
        shufflePromptDeck()

        if let replacement = smartPrompts.first(where: { $0.text != previous }) ?? smartPrompts.first {
            applyPrompt(replacement.text)
        } else {
            messageText = ""
            focusState = true
        }
    }

    private func markConversationActive() {
        UserDefaults.standard.set(characterID, forKey: activeConversationKey)
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: activeConversationTimeKey)
        NotificationCenter.default.post(name: .activeConversationDidChange, object: nil)
    }

    private var composerStatusColor: Color {
        if !networkMonitor.isConnected {
            return Color(hex: "FBBF24")
        }
        if viewModel.pendingQueueCount > 0 {
            return Color(hex: "60A5FA")
        }
        if viewModel.isLoading {
            return Color(hex: "F472B6")
        }
        return Color(hex: "34D399")
    }

    private func statusCapsule(text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(ChatChrome.surfaceLight)
            .clipShape(Capsule())
    }

    private func promptSnippet(from text: String) -> String? {
        let normalized = text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalized.isEmpty else { return nil }
        return String(normalized.prefix(20))
    }

    private func followUpPrompt(for message: Message) -> String {
        if let snippet = promptSnippet(from: message.content) {
            return "你刚刚说的“\(snippet)”我还想继续听。"
        }

        if let emotion = message.reply_emotion {
            switch emotion.lowercased() {
            case "comfort", "apology":
                return "你刚才那句有安慰到我，再陪我说一会儿。"
            case "happy", "excited", "love":
                return "你现在这个状态我很喜欢，继续这样跟我聊。"
            default:
                break
            }
        }

        return "顺着你刚才那句继续聊下去吧。"
    }

    private func loadCharacterProfile() {
        APIClient.shared.getCharacterDetail(characterID: characterID) { result in
            switch result {
            case .success(let profile):
                characterProfile = profile
            case .failure:
                break
            }
        }
    }

    private func runDebugChatAutomationIfNeeded() {
        #if DEBUG
        guard !hasScheduledDebugAutoSend,
              let message = debugLaunchOptions.autoSendMessage?.trimmingCharacters(in: .whitespacesAndNewlines),
              !message.isEmpty else {
            return
        }

        hasScheduledDebugAutoSend = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            guard trimmedMessageText.isEmpty, !viewModel.isLoading else { return }
            messageText = message
            sendMessage()
        }
        #endif
    }

    private func scheduleDebugAutoStopIfNeeded() {
        #if DEBUG
        guard !hasScheduledDebugAutoStop,
              let seconds = debugLaunchOptions.autoStopAfterSeconds else {
            return
        }

        hasScheduledDebugAutoStop = true
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            if viewModel.isLoading {
                viewModel.stopGenerating()
            }
        }
        #endif
    }

    private func scheduleDebugResumeIfNeeded() {
        #if DEBUG
        if !hasScheduledDebugAutoContinue,
           let seconds = debugLaunchOptions.autoContinueAfterSeconds {
            hasScheduledDebugAutoContinue = true
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
                if viewModel.canContinueGenerating {
                    viewModel.continueGenerating(character: characterProfile)
                }
            }
            return
        }

        if !hasScheduledDebugAutoRegenerate,
           let seconds = debugLaunchOptions.autoRegenerateAfterSeconds {
            hasScheduledDebugAutoRegenerate = true
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
                if viewModel.canRegenerateLastReply {
                    viewModel.regenerateLastReply(character: characterProfile)
                }
            }
        }
        #endif
    }

    private func emotionTitle(for emotion: String) -> String {
        switch emotion.lowercased() {
        case "happy":
            return "开心"
        case "comfort":
            return "安抚"
        case "apology":
            return "安抚"
        case "love":
            return "心动"
        case "neutral":
            return "轻松"
        case "excited":
            return "兴奋"
        case "help":
            return "解答"
        case "play":
            return "找乐子"
        case "sad":
            return "低落"
        case "angry":
            return "生气"
        case "fear":
            return "担心"
        case "lonely":
            return "陪伴"
        case "confused":
            return "困惑"
        case "bored":
            return "无聊"
        default:
            return emotion
        }
    }

    private func relationshipModeTitle(_ value: String) -> String {
        switch value {
        case "friend":
            return "朋友模式"
        case "supportive":
            return "治愈模式"
        default:
            return "恋人模式"
        }
    }

    private func responseStyleTitle(_ value: String) -> String {
        switch value {
        case "gentle":
            return "温柔"
        case "playful":
            return "俏皮"
        case "intense":
            return "高浓度"
        default:
            return "平衡"
        }
    }

    private func responseSourceHint(for message: Message) -> String? {
        guard message.role == "assistant" else { return nil }

        if companionSettings.privacy_mode {
            return "隐私模式中，本次仅参考当前会话"
        }

        if let context = message.memory_context?.trimmingCharacters(in: .whitespacesAndNewlines),
           !context.isEmpty {
            let normalized = context.lowercased()
            if normalized.contains("偏好") || normalized.contains("preference") {
                return "这条回复参考了你之前的偏好"
            }
            if normalized.contains("情绪") || normalized.contains("emotion") {
                return "这条回复参考了你最近的情绪线索"
            }
            if normalized.contains("记忆") || normalized.contains("memory") {
                return "这条回复参考了你们之前的长期记忆"
            }
            return "这条回复参考了你们之前的聊天上下文"
        }

        if companionSettings.memory_enabled {
            return "这条回复主要基于当前对话，也可能参考长期偏好"
        }

        return "这条回复主要基于当前对话"
    }

    private func presentMemoryCorrection(for message: Message) {
        let normalized = message.memory_context?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        let type: String
        let template: String

        if normalized.contains("偏好") || normalized.contains("preference") {
            type = "preference"
            template = "刚才你对我偏好的理解不太对，正确的是："
        } else if normalized.contains("情绪") || normalized.contains("emotion") || message.reply_emotion != nil {
            type = "emotion"
            template = "刚才你对我情绪状态的理解有偏差，实际是："
        } else if normalized.contains("event") || normalized.contains("事件") {
            type = "event"
            template = "关于刚才提到的这件事，补充一下更准确的情况："
        } else {
            type = "fact"
            template = "刚才这条对我的理解不太准确，正确的是："
        }

        let note = promptSnippet(from: message.content).map { "针对这条回复：\($0)" }
        memoryCorrectionDraft = MemoryCorrectionDraft(type: type, content: template, note: note)
        showMemoryCorrectionSheet = true
    }

    private func retryMessage(_ message: Message) {
        viewModel.retryMessage(message.message_id, character: characterProfile)
        lastSubmittedMessage = message.content
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}

struct MessageBubbleView: View {
    let message: Message
    let characterName: String
    let characterAvatar: String?
    let maxWidth: CGFloat
    let isLatestAssistantMessage: Bool
    let isLatestUserMessage: Bool
    let memorySourceHint: String?
    let onFlagMemoryMismatch: () -> Void
    let onUseAsReply: () -> Void
    let onReuseAsDraft: () -> Void
    let onCopyMessage: () -> Void
    let onRetryMessage: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            if message.role == "assistant" {
                aiAvatar

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(characterName)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.45))

                        if let emotionTitle = assistantEmotionTitle {
                            Text(emotionTitle)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Color(hex: "FDE68A"))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(Color(hex: "F59E0B").opacity(0.2))
                                .clipShape(Capsule())
                        }
                    }

                    Text(message.content)
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.12))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.white.opacity(0.06), lineWidth: 1)
                        )

                    if message.status == .failed {
                        interruptedReplyBar
                    }

                    if let memorySourceHint {
                        HStack(alignment: .top, spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: "brain.head.profile")
                                Text(memorySourceHint)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Button {
                                onFlagMemoryMismatch()
                            } label: {
                                Text("这条理解不对")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(Color(hex: "F9A8D4"))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 6)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.58))
                        .padding(.horizontal, 2)
                    }

                    if isLatestAssistantMessage {
                        assistantActionBar
                    }

                    Text(formatTime(message.created_at))
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.35))
                }
                .contextMenu {
                    Button {
                        onUseAsReply()
                    } label: {
                        Label("顺着这句继续", systemImage: "arrowshape.turn.up.left.fill")
                    }

                    Button {
                        onCopyMessage()
                    } label: {
                        Label("复制", systemImage: "doc.on.doc")
                    }
                }

                Spacer(minLength: 54)
            } else {
                Spacer(minLength: 54)

                VStack(alignment: .trailing, spacing: 6) {
                    Text(message.content)
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [DesignSystem.Colors.primary, DesignSystem.Colors.secondary],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                        .shadow(color: DesignSystem.Colors.primary.opacity(0.18), radius: 10, y: 4)

                    if let deliveryStatusText {
                        userDeliveryBar(statusText: deliveryStatusText)
                    }

                    if isLatestUserMessage {
                        userActionBar
                    }

                    Text(formatTime(message.created_at))
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.35))
                }
                .contextMenu {
                    Button {
                        onReuseAsDraft()
                    } label: {
                        Label("重新编辑为草稿", systemImage: "square.and.pencil")
                    }

                    Button {
                        onCopyMessage()
                    } label: {
                        Label("复制", systemImage: "doc.on.doc")
                    }
                }
            }
        }
        .frame(maxWidth: maxWidth, alignment: message.role == "user" ? .trailing : .leading)
    }

    private var assistantActionBar: some View {
        HStack(spacing: 8) {
            bubbleActionChip(
                title: "继续聊",
                icon: "arrowshape.turn.up.left.fill",
                tint: Color(hex: "F9A8D4"),
                action: onUseAsReply
            )

            bubbleActionChip(
                title: "复制",
                icon: "doc.on.doc",
                tint: Color.white.opacity(0.8),
                action: onCopyMessage
            )
        }
        .padding(.horizontal, 2)
    }

    private var userActionBar: some View {
        HStack(spacing: 8) {
            bubbleActionChip(
                title: "改写",
                icon: "square.and.pencil",
                tint: Color.white.opacity(0.88),
                action: onReuseAsDraft
            )

            bubbleActionChip(
                title: "复制",
                icon: "doc.on.doc",
                tint: Color.white.opacity(0.88),
                action: onCopyMessage
            )
        }
    }

    private func userDeliveryBar(statusText: String) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(deliveryStatusColor)
                    .frame(width: 6, height: 6)

                Text(statusText)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(deliveryStatusColor)
            }

            if message.status == .failed {
                bubbleActionChip(
                    title: "重发",
                    icon: "arrow.clockwise",
                    tint: deliveryStatusColor,
                    action: onRetryMessage
                )
            }
        }
    }

    private var interruptedReplyBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color(hex: "FBBF24"))

            Text("这条回复中途断开了，可以直接重发上一句。")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.62))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func bubbleActionChip(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(tint)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.08))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var aiAvatar: some View {
        ZStack {
            Circle()
                .fill(DesignSystem.Colors.primary.opacity(0.4))
                .frame(width: 36, height: 36)

            if let characterAvatar, let url = URL(string: characterAvatar) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle().fill(Color.white.opacity(0.16))
                }
                .frame(width: 30, height: 30)
                .clipShape(Circle())
            } else {
                Image(systemName: "person.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.white)
            }
        }
    }

    private func formatTime(_ timestamp: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private var deliveryStatusText: String? {
        switch message.status {
        case .sending:
            return "发送中"
        case .failed:
            return "发送失败"
        default:
            return nil
        }
    }

    private var deliveryStatusColor: Color {
        switch message.status {
        case .failed:
            return Color(hex: "FDE68A")
        case .sending:
            return Color.white.opacity(0.78)
        default:
            return Color.clear
        }
    }

    private var assistantEmotionTitle: String? {
        guard let emotion = message.reply_emotion?.lowercased() else { return nil }

        switch emotion {
        case "happy":
            return "开心"
        case "comfort":
            return "安抚"
        case "apology":
            return "哄你"
        case "love":
            return "心动"
        case "neutral":
            return "轻松"
        case "excited":
            return "兴奋"
        case "help":
            return "解答"
        case "play":
            return "逗你"
        default:
            return emotion
        }
    }
}

struct TypingIndicatorView: View {
    @State private var dots: [CGFloat] = [0, 0, 0]

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            Circle()
                .fill(DesignSystem.Colors.primary.opacity(0.4))
                .frame(width: 36, height: 36)

            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(Color.white.opacity(0.7))
                        .frame(width: 8, height: 8)
                        .offset(y: dots[index])
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.1))
            )
            .onAppear {
                for index in 0..<3 {
                    withAnimation(.easeInOut(duration: 0.4).repeatForever(autoreverses: true).delay(Double(index) * 0.15)) {
                        dots[index] = -6
                    }
                }
            }

            Spacer()
        }
    }
}

struct MessageGroup: Identifiable {
    let id = UUID()
    let date: String
    let messages: [Message]
}

struct DateSeparatorView: View {
    let date: String

    var body: some View {
        HStack {
            VStack {
                Divider()
                    .overlay(Color.white.opacity(0.08))
            }
            Text(date)
                .font(.caption)
                .foregroundColor(.white.opacity(0.55))
                .padding(.horizontal, 8)
            VStack {
                Divider()
                    .overlay(Color.white.opacity(0.08))
            }
        }
    }
}

private struct ChatBackgroundSheet: View {
    let characterName: String
    @Binding var style: ChatBackgroundStyle
    let remoteBackgroundURL: URL?
    let effectiveBackgroundURL: URL?
    let onImportCustomImage: (Data) -> Void
    let onResetToDefault: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isImporting = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    ChatBackgroundPreviewCard(
                        characterName: characterName,
                        style: style,
                        remoteBackgroundURL: remoteBackgroundURL,
                        effectiveBackgroundURL: effectiveBackgroundURL
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        sectionTitle("背景来源")

                        HStack(spacing: 10) {
                            sourceButton(title: "角色默认", icon: "sparkles", isSelected: style.source == "character") {
                                style.source = "character"
                                style.assetID = nil
                            }

                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                HStack(spacing: 8) {
                                    Image(systemName: isImporting ? "arrow.triangle.2.circlepath" : "photo.on.rectangle")
                                    Text(isImporting ? "导入中" : "上传图片")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                .background(Color.white.opacity(style.source == "custom" ? 0.16 : 0.08))
                                .clipShape(Capsule())
                            }
                            .disabled(isImporting)
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        sectionTitle("预设主题")

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(chatBackgroundPresets) { preset in
                                    Button {
                                        style.source = "preset"
                                        style.assetID = preset.id
                                    } label: {
                                        VStack(alignment: .leading, spacing: 10) {
                                            LinearGradient(
                                                colors: preset.colors,
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                            .frame(width: 116, height: 88)
                                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                    .stroke(style.source == "preset" && style.assetID == preset.id ? Color.white.opacity(0.9) : Color.clear, lineWidth: 2)
                                            )

                                            Text(preset.title)
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                        .padding(12)
                                        .background(Color.white.opacity(0.06))
                                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        sectionTitle("显示强度")

                        VStack(alignment: .leading, spacing: 10) {
                            sliderHeader("暗化强度", value: style.dimOpacity * 100, formatter: "%.0f%%")
                            Slider(value: $style.dimOpacity, in: 0.45...0.9)
                                .tint(Color(hex: "F472B6"))
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            sliderHeader("模糊程度", value: style.blurRadius, formatter: "%.0f")
                            Slider(value: $style.blurRadius, in: 0...32)
                                .tint(Color(hex: "60A5FA"))
                        }
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                    Button(role: .destructive) {
                        onResetToDefault()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.counterclockwise")
                            Text("恢复角色默认背景")
                        }
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.red.opacity(0.22))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Text("背景只保存在当前设备，本轮先不走服务端同步。")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color.white.opacity(0.56))
                }
                .padding(18)
            }
            .background(Color(hex: "120F24").ignoresSafeArea())
            .navigationTitle("聊天背景")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let newItem else { return }
            importBackground(from: newItem)
        }
    }

    private func importBackground(from item: PhotosPickerItem) {
        isImporting = true

        Task {
            defer {
                Task { @MainActor in
                    isImporting = false
                    selectedPhotoItem = nil
                }
            }

            guard let data = try? await item.loadTransferable(type: Data.self) else { return }
            await MainActor.run {
                onImportCustomImage(data)
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(.white)
    }

    private func sourceButton(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.white.opacity(isSelected ? 0.16 : 0.08))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func sliderHeader(_ title: String, value: Double, formatter: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)

            Spacer()

            Text(String(format: formatter, value))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Color.white.opacity(0.6))
        }
    }
}

private struct ChatBackgroundPreviewCard: View {
    let characterName: String
    let style: ChatBackgroundStyle
    let remoteBackgroundURL: URL?
    let effectiveBackgroundURL: URL?

    private var activePreset: ChatBackgroundPreset? {
        guard style.source == "preset",
              let assetID = style.assetID else { return nil }
        return chatBackgroundPresets.first(where: { $0.id == assetID })
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            previewBackground

            LinearGradient(
                colors: [Color.black.opacity(0.78), .clear],
                startPoint: .bottom,
                endPoint: .top
            )

            VStack(alignment: .leading, spacing: 8) {
                Text(characterName)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(previewLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.82))

                HStack(spacing: 8) {
                    previewChip("暗化 \(Int(style.dimOpacity * 100))%")
                    previewChip("模糊 \(Int(style.blurRadius))")
                }
            }
            .padding(18)
        }
        .frame(height: 210)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var previewBackground: some View {
        ZStack {
            Color(hex: "120F24")

            if let activePreset {
                LinearGradient(
                    colors: activePreset.colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(
                    RadialGradient(
                        colors: [Color.white.opacity(0.18), .clear],
                        center: .topTrailing,
                        startRadius: 10,
                        endRadius: 260
                    )
                )
            } else if let previewURL = effectiveBackgroundURL ?? remoteBackgroundURL {
                AsyncImage(url: previewURL) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.clear
                }
                .opacity(style.source == "custom" ? 0.42 : 0.28)
                .blur(radius: style.blurRadius)
            }

            Color.black.opacity(style.dimOpacity * 0.42)
        }
    }

    private var previewLabel: String {
        switch style.source {
        case "preset":
            return activePreset?.title ?? "预设主题"
        case "custom":
            return "自定义背景"
        default:
            return "角色默认背景"
        }
    }

    private func previewChip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.82))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.08))
            .clipShape(Capsule())
    }
}

private struct MemoryCorrectionSheet: View {
    let characterID: String
    let characterName: String
    let initialMemoryType: String
    let initialContent: String
    let contextNote: String?
    let onSaved: (MemoryCorrectionResult) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var memoryType: String
    @State private var content: String
    @State private var isSaving = false
    @State private var feedbackMessage = ""

    private let apiClient = APIClient.shared

    private let memoryTypes: [(String, String, String)] = [
        ("fact", "事实", "例如：我在上海工作，周末常加班。"),
        ("preference", "偏好", "例如：我不喜欢说教，更喜欢被温柔接住。"),
        ("emotion", "情绪", "例如：我最近容易焦虑，晚上更需要安抚。"),
        ("event", "事件", "例如：我今天刚和家里人吵了一架。")
    ]

    init(
        characterID: String,
        characterName: String,
        initialMemoryType: String,
        initialContent: String,
        contextNote: String?,
        onSaved: @escaping (MemoryCorrectionResult) -> Void
    ) {
        self.characterID = characterID
        self.characterName = characterName
        self.initialMemoryType = initialMemoryType
        self.initialContent = initialContent
        self.contextNote = contextNote
        self.onSaved = onSaved
        _memoryType = State(initialValue: initialMemoryType)
        _content = State(initialValue: initialContent)
    }

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("纠正 \(characterName) 对你的理解")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                        Text("当她记错你、忽略了你的偏好，或者你想主动补充新的事实时，直接在这里告诉她。")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineSpacing(4)

                        if let contextNote, !contextNote.isEmpty {
                            Text(contextNote)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color(hex: "9A3412"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(Color(hex: "FFF7ED"))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("记忆类型")
                            .font(.system(size: 14, weight: .semibold))

                        ForEach(memoryTypes, id: \.0) { option in
                            Button {
                                memoryType = option.0
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    Image(systemName: memoryType == option.0 ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(memoryType == option.0 ? Color(hex: "F25EA9") : .secondary)
                                        .font(.system(size: 18, weight: .bold))

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(option.1)
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(.primary)
                                        Text(option.2)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.secondary)
                                            .multilineTextAlignment(.leading)
                                    }

                                    Spacer()
                                }
                                .padding(14)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("具体要纠正什么")
                            .font(.system(size: 14, weight: .semibold))

                        TextEditor(text: $content)
                            .frame(minHeight: 160)
                            .padding(10)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                        Text(helperText)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineSpacing(3)

                        if !feedbackMessage.isEmpty {
                            Text(feedbackMessage)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color(hex: "C2410C"))
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("记忆纠正")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "保存中" : "保存") {
                        saveMemoryCorrection()
                    }
                    .fontWeight(.bold)
                    .disabled(isSaving || trimmedContent.isEmpty)
                }
            }
        }
    }

    private var trimmedContent: String {
        content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var helperText: String {
        switch memoryType {
        case "preference":
            return "写得越具体越好，例如“我不喜欢被教育式安慰，更希望你先共情我。”"
        case "emotion":
            return "适合补充你最近的情绪状态或容易被触发的点。"
        case "event":
            return "适合记录今天刚发生、之后聊天可能还会提到的事。"
        default:
            return "适合纠正身份、经历、关系状态等容易被记错的事实。"
        }
    }

    private func saveMemoryCorrection() {
        let userID = UserDefaults.standard.string(forKey: AppConfig.StorageKey.userID) ?? ""
        guard !userID.isEmpty else {
            feedbackMessage = "当前登录状态异常，无法保存记忆。"
            return
        }

        isSaving = true
        feedbackMessage = ""

        apiClient.addMemory(characterID: characterID, content: trimmedContent, memoryType: memoryType) { result in
            isSaving = false

            switch result {
            case .success:
                ToastManager.shared.success("已补充到长期记忆")
                onSaved(
                    MemoryCorrectionResult(
                        notice: successNotice,
                        memoryType: memoryType
                    )
                )
                dismiss()
            case .failure(let error):
                feedbackMessage = error.localizedDescription
            }
        }
    }

    private var successNotice: String {
        switch memoryType {
        case "preference":
            return "已记下你的偏好，后续会优先按这个方式理解你。"
        case "emotion":
            return "已补充你的情绪线索，后续回应会更贴近你当前状态。"
        case "event":
            return "已记下这件事，后续聊天会把它当作近期上下文。"
        default:
            return "已纠正这条事实，后续会按这个信息继续理解你。"
        }
    }
}
