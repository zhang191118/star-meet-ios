import Foundation

// MARK: - 亲密度管理器
class AffectionManager: ObservableObject {
    static let shared = AffectionManager()

    @Published var affectionLevel: Int = 0
    @Published var affectionExp: Int = 0

    private let userDefaults = UserDefaults.standard

    // 等级配置
    struct LevelConfig {
        let level: Int
        let minExp: Int
        let maxExp: Int
        let title: String
        let icon: String

        static let configs: [LevelConfig] = [
            LevelConfig(level: 1, minExp: 0, maxExp: 100, title: "陌生人", icon: "person"),
            LevelConfig(level: 2, minExp: 100, maxExp: 300, title: "认识", icon: "person.2"),
            LevelConfig(level: 3, minExp: 300, maxExp: 600, title: "朋友", icon: "person.3"),
            LevelConfig(level: 4, minExp: 600, maxExp: 1000, title: "熟人", icon: "heart"),
            LevelConfig(level: 5, minExp: 1000, maxExp: 1500, title: "喜欢", icon: "heart.fill"),
            LevelConfig(level: 6, minExp: 1500, maxExp: 2100, title: "暗恋", icon: "sparkles"),
            LevelConfig(level: 7, minExp: 2100, maxExp: 2800, title: "暧昧", icon: "flame"),
            LevelConfig(level: 8, minExp: 2800, maxExp: 3600, title: "恋人", icon: "heart.circle.fill"),
            LevelConfig(level: 9, minExp: 3600, maxExp: 4500, title: "深爱", icon: "star.fill"),
            LevelConfig(level: 10, minExp: 4500, maxExp: 999999, title: "灵魂伴侣", icon: "sparkles.rectangle.stack")
        ]
    }

    private init() {
        loadAffection()
    }

    // MARK: - 获取当前等级配置
    var currentLevelConfig: LevelConfig {
        LevelConfig.configs.first { affectionExp >= $0.minExp && affectionExp < $0.maxExp }
            ?? LevelConfig.configs.last!
    }

    var nextLevelConfig: LevelConfig? {
        let currentIndex = LevelConfig.configs.firstIndex { $0.level == currentLevelConfig.level }
        guard let index = currentIndex, index < LevelConfig.configs.count - 1 else { return nil }
        return LevelConfig.configs[index + 1]
    }

    // MARK: - 进度百分比
    var progressToNextLevel: Double {
        guard let next = nextLevelConfig else { return 1.0 }
        let expInLevel = affectionExp - currentLevelConfig.minExp
        let expNeeded = next.minExp - currentLevelConfig.minExp
        return Double(expInLevel) / Double(expNeeded)
    }

    // MARK: - 添加经验值
    func addExp(_ amount: Int, characterID: String) {
        affectionExp += amount

        // 升级检测
        while affectionExp >= nextLevelConfig?.minExp ?? 999999 {
            affectionLevel += 1
            // 发送升级通知
            NotificationCenter.default.post(
                name: .affectionLevelUp,
                object: nil,
                userInfo: ["level": affectionLevel, "title": currentLevelConfig.title]
            )
        }

        saveAffection(characterID: characterID)
    }

    // MARK: - 聊天增加经验
    func addChatExp(characterID: String) {
        // 发送消息 +1
        addExp(AppConfig.Affection.messageBonus, characterID: characterID)
    }

    // MARK: - 每日登录奖励
    func addDailyBonus(characterID: String) {
        // 每日首次聊天 +10
        if !hasReceivedDailyBonus() {
            addExp(AppConfig.Affection.dailyBonus, characterID: characterID)
            markDailyBonusReceived()
        }
    }

    // MARK: - 特殊事件经验
    func addSpecialExp(_ event: AffectionEvent, characterID: String) {
        addExp(event.exp, characterID: characterID)
    }

    // MARK: - 持久化
    private func loadAffection() {
        affectionLevel = userDefaults.integer(forKey: "affectionLevel")
        affectionExp = userDefaults.integer(forKey: "affectionExp")
    }

    private func saveAffection(characterID: String) {
        userDefaults.set(affectionLevel, forKey: "affectionLevel")
        userDefaults.set(affectionExp, forKey: "affectionExp")
        userDefaults.set(characterID, forKey: "currentCharacterID")
    }

    func reset() {
        affectionLevel = 0
        affectionExp = 0
        userDefaults.removeObject(forKey: "affectionLevel")
        userDefaults.removeObject(forKey: "affectionExp")
    }

    // MARK: - 每日奖励
    private func hasReceivedDailyBonus() -> Bool {
        let lastDate = userDefaults.string(forKey: "lastDailyBonusDate")
        let today = DateFormatter.stringForToday
        return lastDate == today
    }

    private func markDailyBonusReceived() {
        userDefaults.set(DateFormatter.stringForToday, forKey: "lastDailyBonusDate")
    }
}

// MARK: - 亲密度事件
enum AffectionEvent {
    case sendMessage      // 发送消息
    case receiveReply     // 收到回复
    case dailyChat        // 每日首次聊天
    case sharePhoto       // 分享照片
    case voiceMessage     // 发送语音
    case specialDay       // 特殊节日

    var exp: Int {
        switch self {
        case .sendMessage: return 1
        case .receiveReply: return 2
        case .dailyChat: return 10
        case .sharePhoto: return 5
        case .voiceMessage: return 3
        case .specialDay: return 20
        }
    }
}

// MARK: - 通知
extension Notification.Name {
    static let affectionLevelUp = Notification.Name("affectionLevelUp")
}

// MARK: - DateFormatter 扩展
extension DateFormatter {
    static var stringForToday: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}
