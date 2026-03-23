import Foundation
import Combine
import SwiftUI

// MARK: - 聊天 ViewModel
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var isLoading: Bool = false
    @Published var isLoadingMore: Bool = false
    @Published var errorMessage: String?
    @Published var currentUserID: String = ""
    @Published var currentCharacterID: String = ""
    @Published var hasMoreHistory: Bool = true
    @Published var currentPage: Int = 1
    @Published private(set) var timelineVersion = UUID()
    @Published var pendingQueueCount: Int = 0
    @Published var deliveryNotice: String?
    @Published var canContinueGenerating = false
    @Published var canRegenerateLastReply = false

    private let apiClient = APIClient.shared
    private let pageSize = 50
    private var cancellables = Set<AnyCancellable>()
    private var currentStreamRequest: APIClient.StreamRequest?
    private var activeUserMessageID: String?
    private var activeAssistantMessageID: String?
    private var lastInterruptedUserMessageID: String?
    private var lastInterruptedAssistantMessageID: String?
    private var lastInterruptedPrompt: String?

    init() {
        pendingQueueCount = MessageQueueManager.shared.pendingMessages.count

        MessageQueueManager.shared.$pendingMessages
            .receive(on: DispatchQueue.main)
            .sink { [weak self] messages in
                self?.pendingQueueCount = messages.count
                if messages.isEmpty, self?.deliveryNotice == "未送达消息已补发完成，可以继续正常聊天。" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        if self?.pendingQueueCount == 0 {
                            self?.deliveryNotice = nil
                        }
                    }
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .messageQueued)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.deliveryNotice = "已切到离线模式，这句会在网络恢复后自动补发。"
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .queuedMessagesSyncStarted)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] notification in
                let count = notification.userInfo?["count"] as? Int ?? 0
                self?.deliveryNotice = count > 0 ? "网络已恢复，正在补发 \(count) 条未送达消息。" : nil
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .queuedMessageDelivered)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.deliveryNotice = "未送达消息已补发完成，可以继续正常聊天。"
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .messageSendFailed)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.deliveryNotice = "有离线消息补发失败了，建议检查网络后手动重发。"
                self?.errorMessage = "有一条离线消息多次补发失败，建议重新发送。"
            }
            .store(in: &cancellables)
    }

    // MARK: - 加载聊天历史
    func loadHistory(characterID: String) {
        currentCharacterID = characterID
        currentUserID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""
        loadCachedHistory(characterID: characterID)

        if !NetworkMonitor.shared.isConnected {
            if messages.isEmpty {
                errorMessage = "当前离线，暂时无法拉取云端消息。"
            } else {
                errorMessage = "当前离线，已先展示本地聊天记录。"
            }
            return
        }

        if currentUserID.isEmpty {
            apiClient.getOrCreateUser { [weak self] result in
                switch result {
                case .success(let user):
                    self?.currentUserID = user.user_id
                    UserDefaults.standard.set(user.user_id, forKey: "currentUserID")
                    self?.fetchHistory(characterID: characterID)
                case .failure(let error):
                    if self?.messages.isEmpty == true {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            }
        } else {
            fetchHistory(characterID: characterID)
        }
    }

    private func fetchHistory(characterID: String, page: Int = 1) {
        isLoading = page == 1
        isLoadingMore = page > 1
        errorMessage = nil

        apiClient.getChatHistory(characterID: characterID, page: page) { [weak self] result in
            guard let self = self else { return }
            self.isLoading = false
            self.isLoadingMore = false

            switch result {
            case .success(let response):
                let newMessages = Array(response.list.reversed())
                let cachedMessages = LocalMessageManager.shared.getLocalMessages(sessionID: characterID)
                let baseMessages = page == 1 ? [] : self.messages
                self.messages = self.mergeMessages(baseMessages + newMessages + cachedMessages)
                self.hasMoreHistory = response.list.count >= self.pageSize
                self.currentPage = page
                self.deliveryNotice = nil
                self.persistMessages()
                self.touchTimeline()
            case .failure(let error):
                if self.messages.isEmpty {
                    self.loadCachedHistory(characterID: characterID)
                }
                self.errorMessage = self.messages.isEmpty
                    ? error.localizedDescription
                    : "云端消息刷新失败，已保留本地记录。"
            }
        }
    }

    // MARK: - 加载更多历史
    func loadMoreHistory() {
        guard !isLoadingMore, hasMoreHistory else { return }
        fetchHistory(characterID: currentCharacterID, page: currentPage + 1)
    }

    // MARK: - 清空聊天历史
    func clearHistory() {
        apiClient.clearChatHistory(characterID: currentCharacterID) { [weak self] result in
            switch result {
            case .success:
                DispatchQueue.main.async {
                    self?.messages = []
                    self?.persistMessages()
                    self?.touchTimeline()
                    NotificationCenter.default.post(name: .conversationDidChange, object: nil)
                }
            case .failure(let error):
                self?.errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - 删除会话
    func deleteSession(completion: @escaping (Bool) -> Void) {
        apiClient.deleteSession(sessionID: currentCharacterID) { result in
            switch result {
            case .success:
                completion(true)
            case .failure:
                completion(false)
            }
        }
    }

    // MARK: - Message Actions
    func recallMessage(_ message: Message) {
        guard message.role == "user" else { return }
        deleteMessage(message)
    }
    
    func deleteMessage(_ message: Message) {
        if let index = messages.firstIndex(where: { $0.message_id == message.message_id }) {
            messages.remove(at: index)
            persistMessages()
            touchTimeline()
        }
    }
    
    func updateCharacterBackground(_ url: String) {
        apiClient.updateCharacter(characterID: currentCharacterID, bg_image: url) { [weak self] result in
            if case .failure(let error) = result {
                self?.errorMessage = "Background update failed: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - 发送消息
    func sendMessage(_ text: String, character: AICharacter? = nil) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        syncCurrentUserID()

        let userMessage = Message(
            message_id: UUID().uuidString,
            role: "user",
            content: text,
            created_at: Int64(Date().timeIntervalSince1970)
        )
        userMessage.status = .sending
        messages = mergeMessages(messages + [userMessage])
        persistMessages()
        touchTimeline()

        if !NetworkMonitor.shared.isConnected {
            handleOfflineMessage(text: text, userMessage: userMessage, character: character)
            return
        }

        guard !currentUserID.isEmpty else {
            markMessageFailed(userMessage.message_id, errorMessage: "会话还在初始化，请稍后再试。")
            return
        }

        startStreamingReply(for: userMessage, text: text, character: character)
    }

    func retryMessage(_ messageID: String, character: AICharacter? = nil) {
        guard !isLoading else { return }
        syncCurrentUserID()
        guard let index = messages.firstIndex(where: { $0.message_id == messageID && $0.role == "user" }) else { return }

        let targetMessage = messages[index]
        let trimmedContent = targetMessage.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else { return }

        let updatedMessage = targetMessage
        updatedMessage.status = .sending
        messages[index] = updatedMessage
        errorMessage = nil
        persistMessages()
        touchTimeline()

        if !NetworkMonitor.shared.isConnected {
            handleOfflineMessage(text: trimmedContent, userMessage: updatedMessage, character: character)
            return
        }

        guard !currentUserID.isEmpty else {
            markMessageFailed(updatedMessage.message_id, errorMessage: "会话还在初始化，请稍后再试。")
            return
        }

        startStreamingReply(for: updatedMessage, text: trimmedContent, character: character)
    }

    var lastFailedUserMessage: Message? {
        messages.last(where: { $0.role == "user" && $0.status == .failed })
    }

    private func startStreamingReply(for userMessage: Message, text: String, character: AICharacter?) {
        isLoading = true
        errorMessage = nil
        deliveryNotice = nil
        resetInterruptedState()

        let aiMessageID = UUID().uuidString
        let aiMessage = Message(
            message_id: aiMessageID,
            role: "assistant",
            content: "", 
            created_at: Int64(Date().timeIntervalSince1970)
        )
        aiMessage.status = .sending
        messages = mergeMessages(messages + [aiMessage])
        touchTimeline()
        activeUserMessageID = userMessage.message_id
        activeAssistantMessageID = aiMessageID

        currentStreamRequest = apiClient.streamSendMessage(
            characterID: currentCharacterID,
            message: text,
            userMessageID: userMessage.message_id,
            replyMessageID: aiMessageID,
            onReceive: { [weak self] content in
                guard let self = self else { return }
                if let index = self.messages.firstIndex(where: { $0.message_id == aiMessageID }) {
                    let updatedMessage = self.messages[index]
                    updatedMessage.content += content
                    updatedMessage.status = .sending
                    self.messages[index] = updatedMessage
                    self.touchTimeline()
                }
            },
            onMeta: { [weak self] meta in
                guard let self = self else { return }
                if let index = self.messages.firstIndex(where: { $0.message_id == aiMessageID }) {
                    let updatedMessage = self.messages[index]
                    updatedMessage.reply_emotion = meta.reply_emotion
                    self.messages[index] = updatedMessage
                    self.touchTimeline()
                }
            },
            completion: { [weak self] result in
                guard let self = self else { return }
                self.isLoading = false
                self.currentStreamRequest = nil
                switch result {
                case .success:
                    if let userIndex = self.messages.firstIndex(where: { $0.message_id == userMessage.message_id }) {
                        let updatedUserMessage = self.messages[userIndex]
                        updatedUserMessage.status = .sent
                        self.messages[userIndex] = updatedUserMessage
                    }
                    if let index = self.messages.firstIndex(where: { $0.message_id == aiMessageID }) {
                        let finalMessage = self.messages[index]
                        finalMessage.status = .sent
                        self.messages[index] = finalMessage
                    }
                    self.persistMessages()
                    self.touchTimeline()
                    self.resetInterruptedState()
                    AffectionManager.shared.addChatExp(characterID: self.currentCharacterID)
                    NotificationCenter.default.post(name: .conversationDidChange, object: nil)
                case .failure(let error):
                    let hasPartialReply = self.messages.contains(where: { $0.message_id == aiMessageID && !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
                    self.errorMessage = self.friendlySendErrorMessage(error, hasPartialReply: hasPartialReply)
                    let wasCancelled = self.isCancelledError(error)
                    if let userIndex = self.messages.firstIndex(where: { $0.message_id == userMessage.message_id }) {
                        let failedUserMessage = self.messages[userIndex]
                        failedUserMessage.status = wasCancelled ? .sent : .failed
                        self.messages[userIndex] = failedUserMessage
                    }
                    if let index = self.messages.firstIndex(where: { $0.message_id == aiMessageID }) {
                        if self.messages[index].content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            self.messages.remove(at: index)
                        } else {
                            let interruptedMessage = self.messages[index]
                            interruptedMessage.status = wasCancelled ? .sent : .failed
                            self.messages[index] = interruptedMessage
                        }
                    }
                    if hasPartialReply || wasCancelled {
                        self.lastInterruptedUserMessageID = userMessage.message_id
                        self.lastInterruptedAssistantMessageID = aiMessageID
                        self.lastInterruptedPrompt = text
                        self.canContinueGenerating = true
                        self.canRegenerateLastReply = true
                    } else {
                        self.canContinueGenerating = false
                        self.canRegenerateLastReply = true
                        self.lastInterruptedUserMessageID = userMessage.message_id
                        self.lastInterruptedAssistantMessageID = nil
                        self.lastInterruptedPrompt = text
                    }
                    self.persistMessages()
                    self.touchTimeline()
                    if wasCancelled {
                        self.deliveryNotice = "本轮回复已停止，你可以继续生成剩余内容，或重新来一版。"
                        ToastManager.shared.info("已停止生成")
                    } else {
                        ToastManager.shared.warning(self.errorMessage ?? "消息发送失败")
                    }
                }
                self.activeUserMessageID = nil
                self.activeAssistantMessageID = nil
            }
        )
    }

    func stopGenerating() {
        guard isLoading else { return }
        currentStreamRequest?.cancel()
    }

    func continueGenerating(character: AICharacter? = nil) {
        guard let userMessageID = lastInterruptedUserMessageID,
              let assistantMessageID = lastInterruptedAssistantMessageID,
              let prompt = lastInterruptedPrompt,
              let userIndex = messages.firstIndex(where: { $0.message_id == userMessageID }) else {
            return
        }

        syncCurrentUserID()
        guard !currentUserID.isEmpty else {
            errorMessage = "会话还在初始化，请稍后再试。"
            return
        }

        let userMessage = messages[userIndex]
        userMessage.status = .sending
        messages[userIndex] = userMessage

        if let assistantIndex = messages.firstIndex(where: { $0.message_id == assistantMessageID }) {
            let assistantMessage = messages[assistantIndex]
            assistantMessage.status = .sending
            messages[assistantIndex] = assistantMessage
        }

        isLoading = true
        errorMessage = nil
        deliveryNotice = "继续补全刚刚中断的回复..."
        canContinueGenerating = false
        canRegenerateLastReply = false
        activeUserMessageID = userMessageID
        activeAssistantMessageID = assistantMessageID

        currentStreamRequest = apiClient.streamSendMessage(
            characterID: currentCharacterID,
            message: prompt,
            userMessageID: userMessageID,
            replyMessageID: assistantMessageID,
            onReceive: { [weak self] content in
                guard let self = self else { return }
                if let index = self.messages.firstIndex(where: { $0.message_id == assistantMessageID }) {
                    let updatedMessage = self.messages[index]
                    updatedMessage.content += content
                    updatedMessage.status = .sending
                    self.messages[index] = updatedMessage
                    self.touchTimeline()
                }
            },
            onMeta: { [weak self] meta in
                guard let self = self else { return }
                if let index = self.messages.firstIndex(where: { $0.message_id == meta.message_id || $0.message_id == assistantMessageID }) {
                    let updatedMessage = self.messages[index]
                    updatedMessage.reply_emotion = meta.reply_emotion
                    self.messages[index] = updatedMessage
                    self.touchTimeline()
                }
            },
            completion: { [weak self] result in
                guard let self = self else { return }
                self.isLoading = false
                self.currentStreamRequest = nil
                switch result {
                case .success:
                    if let userIndex = self.messages.firstIndex(where: { $0.message_id == userMessageID }) {
                        let updatedUserMessage = self.messages[userIndex]
                        updatedUserMessage.status = .sent
                        self.messages[userIndex] = updatedUserMessage
                    }
                    if let assistantIndex = self.messages.firstIndex(where: { $0.message_id == assistantMessageID }) {
                        let updatedAssistant = self.messages[assistantIndex]
                        updatedAssistant.status = .sent
                        self.messages[assistantIndex] = updatedAssistant
                    }
                    self.persistMessages()
                    self.touchTimeline()
                    self.resetInterruptedState()
                    self.deliveryNotice = "回复已经补全。"
                case .failure(let error):
                    let hasPartialReply = self.messages.contains(where: { $0.message_id == assistantMessageID && !$0.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
                    self.errorMessage = self.friendlySendErrorMessage(error, hasPartialReply: hasPartialReply)
                    self.canContinueGenerating = hasPartialReply || self.isCancelledError(error)
                    self.canRegenerateLastReply = true
                    self.persistMessages()
                    self.touchTimeline()
                }
                self.activeUserMessageID = nil
                self.activeAssistantMessageID = nil
            }
        )
    }

    func regenerateLastReply(character: AICharacter? = nil) {
        guard let userMessageID = lastInterruptedUserMessageID,
              let prompt = lastInterruptedPrompt,
              let userIndex = messages.firstIndex(where: { $0.message_id == userMessageID }) else {
            return
        }

        if let assistantMessageID = lastInterruptedAssistantMessageID {
            messages.removeAll { $0.message_id == assistantMessageID }
        }

        let userMessage = messages[userIndex]
        userMessage.status = .sending
        messages[userIndex] = userMessage
        touchTimeline()
        startStreamingReply(for: userMessage, text: prompt, character: character)
    }

    private func handleOfflineMessage(text: String, userMessage: Message, character: AICharacter?) {
        let pending = MessageQueueManager.PendingMessage(
            id: UUID().uuidString,
            userID: currentUserID,
            characterID: currentCharacterID,
            content: text,
            messageType: "text",
            createdAt: Date()
        )
        MessageQueueManager.shared.addPendingMessage(pending)
        userMessage.status = .sending
        LocalMessageManager.shared.saveLocalMessage(userMessage, sessionID: currentCharacterID)
        let offlineResponse = OfflineChatManager.shared.getOfflineResponse(for: text, character: character)
        let offlineMessage = Message(
            message_id: UUID().uuidString,
            role: "assistant",
            content: "【离线模式】\(offlineResponse)",
            created_at: Int64(Date().timeIntervalSince1970)
        )
        offlineMessage.status = .sent
        messages = mergeMessages(messages + [offlineMessage])
        deliveryNotice = "已先用离线模式接住这句，联网后会自动补发原消息。"
        ToastManager.shared.warning("当前离线，这条消息会在恢复网络后自动补发")
        persistMessages()
        touchTimeline()
        NotificationCenter.default.post(name: .conversationDidChange, object: nil)
    }

    private func loadCachedHistory(characterID: String) {
        let cachedMessages = LocalMessageManager.shared.getLocalMessages(sessionID: characterID)
        guard !cachedMessages.isEmpty else { return }
        messages = mergeMessages(messages + cachedMessages)
        touchTimeline()
    }

    private func mergeMessages(_ source: [Message]) -> [Message] {
        var map: [String: Message] = [:]

        for message in source {
            if let existing = map[message.message_id] {
                map[message.message_id] = preferredMessage(existing: existing, incoming: message)
            } else {
                map[message.message_id] = message
            }
        }

        return map.values.sorted { lhs, rhs in
            if lhs.created_at == rhs.created_at {
                return lhs.message_id < rhs.message_id
            }
            return lhs.created_at < rhs.created_at
        }
    }

    private func preferredMessage(existing: Message, incoming: Message) -> Message {
        let incomingContent = incoming.content.trimmingCharacters(in: .whitespacesAndNewlines)
        let existingContent = existing.content.trimmingCharacters(in: .whitespacesAndNewlines)

        if incomingContent.count > existingContent.count {
            return incoming
        }
        if existingContent.count > incomingContent.count {
            return existing
        }

        if existing.status == .failed && incoming.status != .failed {
            return incoming
        }
        if incoming.status == .failed && existing.status != .failed {
            return existing
        }

        let mergedMessage = incoming
        if mergedMessage.reply_emotion == nil {
            mergedMessage.reply_emotion = existing.reply_emotion
        }
        if mergedMessage.memory_context == nil {
            mergedMessage.memory_context = existing.memory_context
        }
        if mergedMessage.status == nil {
            mergedMessage.status = existing.status
        }

        return mergedMessage
    }

    private func persistMessages() {
        guard !currentCharacterID.isEmpty else { return }
        LocalMessageManager.shared.replaceLocalMessages(messages, sessionID: currentCharacterID)
    }

    private func touchTimeline() {
        timelineVersion = UUID()
    }

    private func syncCurrentUserID() {
        if currentUserID.isEmpty {
            currentUserID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""
        }
    }

    private func markMessageFailed(_ messageID: String, errorMessage: String) {
        if let index = messages.firstIndex(where: { $0.message_id == messageID }) {
            let failedMessage = messages[index]
            failedMessage.status = .failed
            messages[index] = failedMessage
        }
        self.errorMessage = errorMessage
        persistMessages()
        touchTimeline()
    }

    private func resetInterruptedState() {
        canContinueGenerating = false
        canRegenerateLastReply = false
        lastInterruptedUserMessageID = nil
        lastInterruptedAssistantMessageID = nil
        lastInterruptedPrompt = nil
    }

    private func isCancelledError(_ error: Error) -> Bool {
        if let apiError = error as? APIError, case .cancelled = apiError {
            return true
        }
        return false
    }

    private func friendlySendErrorMessage(_ error: Error, hasPartialReply: Bool) -> String {
        let description = error.localizedDescription
        if hasPartialReply {
            return "回复中途断开了，已保留已生成内容。你可以直接继续聊，或点重发补一轮。"
        }
        if description.localizedCaseInsensitiveContains("Unauthorized") {
            return "登录状态已经失效，请重新登录后再继续发送。"
        }
        if description.localizedCaseInsensitiveContains("timed out") || description.localizedCaseInsensitiveContains("网络错误") {
            return "这次发送超时了，建议确认网络后重试。"
        }
        return "发送失败：\(description)"
    }
}

// MARK: - 角色列表 ViewModel
class CharacterListViewModel: ObservableObject {
    @Published var characters: [AICharacter] = []  // 公开角色 (发现页)
    @Published var myCharacters: [AICharacter] = []  // 用户私有角色 (我的页)
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var currentUserID: String = ""
    @Published var selectedTab: Int = 0  // 0=发现, 1=我的
    @Published var isEncountering: Bool = false  // 邂逅中状态

    private let apiClient = APIClient.shared

    func loadCharacters() {
        currentUserID = UserDefaults.standard.string(forKey: "currentUserID") ?? ""
        if currentUserID.isEmpty {
            apiClient.getOrCreateUser { [weak self] result in
                switch result {
                case .success(let user):
                    self?.currentUserID = user.user_id
                    UserDefaults.standard.set(user.user_id, forKey: "currentUserID")
                    self?.fetchCharactersWithPresets()
                case .failure(let error):
                    self?.errorMessage = error.localizedDescription
                }
            }
        } else {
            fetchCharactersWithPresets()
        }
    }

    private func fetchCharactersWithPresets() {
        // 获取公开角色 (发现页)
        fetchCharacters()
        
        // 获取用户的私有角色 (我的页)
        loadMyCharacters()
    }
    
    private func loadPresetCharacters() {
        // 已禁用：不再自动加载预设角色
        // 用户需要通过"邂逅"按钮来获取角色
    }

    private func initPresetCharactersIfNeeded() {
        // 已禁用：不再自动同步公共角色给用户
        // 用户需要通过"邂逅"按钮来获取角色
        // 保留此方法仅供调试使用
    }

    private func fetchCharacters() {
        isLoading = true
        errorMessage = nil
        apiClient.getPublicCharacterList { [weak self] result in
            switch result {
            case .success(let response):
                self?.characters = response.list
            case .failure(let error):
                self?.errorMessage = "加载失败: \(error.localizedDescription)"
            }
            self?.isLoading = false
        }
    }

    // MARK: - 我的角色

    /// 加载用户的私有角色列表
    func loadMyCharacters() {
        guard !currentUserID.isEmpty else { return }

        isLoading = true
        errorMessage = nil
        apiClient.getMyCharacters() { [weak self] result in
            switch result {
            case .success(let response):
                self?.myCharacters = response.list
            case .failure(let error):
                self?.errorMessage = "加载失败: \(error.localizedDescription)"
            }
            self?.isLoading = false
        }
    }

    /// 邂逅角色（将公开角色复制为用户私有角色）
    func encounterCharacter(
        _ character: AICharacter,
        switchToMyTabOnSuccess: Bool = true,
        completion: @escaping (Bool, String?) -> Void
    ) {
        guard !currentUserID.isEmpty else {
            completion(false, "用户未登录")
            return
        }

        isEncountering = true
        apiClient.encounterCharacter(characterID: character.character_id) { [weak self] result in
            self?.isEncountering = false
            switch result {
            case .success:
                // 刷新我的角色列表
                self?.loadMyCharacters()
                if switchToMyTabOnSuccess {
                    self?.selectedTab = 1
                }
                completion(true, nil)
            case .failure(let error):
                completion(false, error.localizedDescription)
            }
        }
    }

    // MARK: - 刷新

    /// 刷新所有角色数据
    func refreshAll() {
        fetchCharacters()
        loadMyCharacters()
    }

    func createDefaultCharacter(completion: @escaping (Bool) -> Void) {
        apiClient.initDefaultCharacter() { [weak self] result in
            switch result {
            case .success(let character):
                self?.characters.insert(character, at: 0)
                completion(true)
            case .failure(let error):
                self?.errorMessage = error.localizedDescription
                completion(false)
            }
        }
    }

    func createCharacter(
        name: String,
        avatar: String? = nil,
        gender: String,
        age: Int,
        personality: [String],
        occupation: String?,
        background: String?,
        relationship: String,
        interactionStyle: String
    ) {
        apiClient.createCharacter(
            name: name,
            avatar: avatar,
            gender: gender,
            age: age,
            personality: personality,
            occupation: occupation,
            background: background,
            relationship: relationship,
            interactionStyle: interactionStyle
        ) { [weak self] result in
            switch result {
            case .success(let character):
                self?.characters.insert(character, at: 0)
            case .failure(let error):
                self?.errorMessage = error.localizedDescription
            }
        }
    }

    func deleteCharacter(_ character: AICharacter) {
        characters.removeAll { $0.character_id == character.character_id }
    }
    
    func searchCharacters(keyword: String, category: String? = nil, gender: String? = nil, personality: String? = nil) {
        if keyword.isEmpty && (category == nil || category == "全部") && gender == nil && personality == nil {
            fetchCharacters()
            return
        }
        
        apiClient.searchCharacters(
            keyword: keyword,
            category: (category == "全部") ? nil : category
        ) { [weak self] result in
            switch result {
            case .success(let response):
                self?.characters = response.list
            case .failure(let error):
                self?.errorMessage = error.localizedDescription
            }
        }
    }
}
