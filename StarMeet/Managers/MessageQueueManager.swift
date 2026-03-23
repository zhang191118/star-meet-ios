import Foundation
import Combine
import SwiftUI

// MARK: - 消息队列管理器（弱网优化）
class MessageQueueManager: ObservableObject {
    static let shared = MessageQueueManager()

    @Published var pendingMessages: [PendingMessage] = []
    @Published var isOnline = true

    private let networkMonitor = NetworkMonitor.shared
    private let userDefaults = UserDefaults.standard
    private var cancellables = Set<AnyCancellable>()

    struct PendingMessage: Codable {
        let id: String
        let userID: String
        let characterID: String
        let content: String
        let messageType: String
        let createdAt: Date
        var retryCount: Int = 0
    }

    private init() {
        loadPendingMessages()
        setupNetworkObserver()
    }

    // MARK: - 网络状态监听
    private func setupNetworkObserver() {
        networkMonitor.$isConnected
            .sink { [weak self] isConnected in
                self?.isOnline = isConnected
                if isConnected {
                    self?.retryPendingMessages()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - 添加待发送消息
    func addPendingMessage(_ message: PendingMessage) {
        pendingMessages.append(message)
        savePendingMessages()
        NotificationCenter.default.post(
            name: .messageQueued,
            object: nil,
            userInfo: ["count": pendingMessages.count, "character_id": message.characterID]
        )

        // 如果在线，立即发送
        if isOnline {
            sendMessage(message)
        }
    }

    // MARK: - 发送消息
    private func sendMessage(_ message: PendingMessage) {
        APIClient.shared.sendMessage(
            characterID: message.characterID,
            message: message.content
        ) { [weak self] result in
            switch result {
            case .success:
                // 发送成功，移除待发送队列
                self?.removePendingMessage(message.id)
                NotificationCenter.default.post(
                    name: .queuedMessageDelivered,
                    object: nil,
                    userInfo: ["character_id": message.characterID]
                )
            case .failure(let error):
                // 发送失败，增加重试次数
                self?.handleSendFailure(message: message, error: error)
            }
        }
    }

    // MARK: - 处理发送失败
    private func handleSendFailure(message: PendingMessage, error: Error) {
        guard var targetMessage = pendingMessages.first(where: { $0.id == message.id }) else { return }

        targetMessage.retryCount += 1

        if targetMessage.retryCount >= 3 {
            // 重试次数过多，移除并通知用户
            removePendingMessage(message.id)
            NotificationCenter.default.post(
                name: .messageSendFailed,
                object: nil,
                userInfo: ["message": message]
            )
        } else {
            // 更新重试次数
            if let index = pendingMessages.firstIndex(where: { $0.id == message.id }) {
                pendingMessages[index] = targetMessage
                savePendingMessages()

                // 延迟重试
                let delay = Double(targetMessage.retryCount) * 2.0
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    self?.sendMessage(message)
                }
            }
        }
    }

    // MARK: - 重试待发送消息
    private func retryPendingMessages() {
        if !pendingMessages.isEmpty {
            NotificationCenter.default.post(
                name: .queuedMessagesSyncStarted,
                object: nil,
                userInfo: ["count": pendingMessages.count]
            )
        }
        for message in pendingMessages {
            sendMessage(message)
        }
    }

    // MARK: - 移除待发送消息
    private func removePendingMessage(_ id: String) {
        pendingMessages.removeAll { $0.id == id }
        savePendingMessages()
    }

    // MARK: - 持久化
    private func savePendingMessages() {
        do {
            let data = try JSONEncoder().encode(pendingMessages)
            userDefaults.set(data, forKey: "pending_messages")
        } catch {
            print("Save pending messages error: \(error)")
        }
    }

    private func loadPendingMessages() {
        guard let data = userDefaults.data(forKey: "pending_messages") else { return }

        do {
            pendingMessages = try JSONDecoder().decode([PendingMessage].self, from: data)
        } catch {
            print("Load pending messages error: \(error)")
        }
    }

    // MARK: - 清空队列
    func clearQueue() {
        pendingMessages.removeAll()
        savePendingMessages()
    }
}

// MARK: - 本地消息管理器（离线存储）
class LocalMessageManager {
    static let shared = LocalMessageManager()

    private let userDefaults = UserDefaults.standard

    private init() {}

    // MARK: - 保存本地消息
    func saveLocalMessage(_ message: Message, sessionID: String) {
        var messages = getLocalMessages(sessionID: sessionID)
        if let index = messages.firstIndex(where: { $0.message_id == message.message_id }) {
            messages[index] = message
        } else {
            messages.append(message)
        }

        replaceLocalMessages(messages, sessionID: sessionID)
    }

    // MARK: - 替换本地消息
    func replaceLocalMessages(_ messages: [Message], sessionID: String) {
        let sortedMessages = messages.sorted { lhs, rhs in
            if lhs.created_at == rhs.created_at {
                return lhs.message_id < rhs.message_id
            }
            return lhs.created_at < rhs.created_at
        }

        let recentMessages = sortedMessages.count > 100 ? Array(sortedMessages.suffix(100)) : sortedMessages

        do {
            let data = try JSONEncoder().encode(recentMessages)

            if let encryptedData = SecurityManager.shared.encryptData(data, key: "message_encryption_key") {
                userDefaults.set(encryptedData, forKey: "local_messages_\(sessionID)")
            } else {
                userDefaults.set(data, forKey: "local_messages_\(sessionID)")
            }
        } catch {
            print("Save local message error: \(error)")
        }
    }

    // MARK: - 获取本地消息
    func getLocalMessages(sessionID: String) -> [Message] {
        guard let data = userDefaults.data(forKey: "local_messages_\(sessionID)") else {
            return []
        }

        var decryptedData = data
        if let decrypted = SecurityManager.shared.decryptData(data, key: "message_encryption_key") {
            decryptedData = decrypted
        }

        do {
            return try JSONDecoder().decode([Message].self, from: decryptedData)
        } catch {
            print("Get local messages error: \(error)")
            return []
        }
    }

    // MARK: - 清除本地消息
    func clearLocalMessages(sessionID: String) {
        userDefaults.removeObject(forKey: "local_messages_\(sessionID)")
    }
}

// MARK: - 通知
extension Notification.Name {
    static let messageSendFailed = Notification.Name("messageSendFailed")
    static let messageQueued = Notification.Name("messageQueued")
    static let queuedMessagesSyncStarted = Notification.Name("queuedMessagesSyncStarted")
    static let queuedMessageDelivered = Notification.Name("queuedMessageDelivered")
}
