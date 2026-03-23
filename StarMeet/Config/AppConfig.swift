import Foundation
import SwiftUI

// MARK: - App 配置
enum AppConfig {
    // MARK: - API 配置
    enum API {
        static var baseURL: String {
            #if DEBUG
            if let override = UserDefaults.standard.string(forKey: StorageKey.debugAPIBaseURL)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !override.isEmpty {
                return override
            }
            if let override = ProcessInfo.processInfo.environment["STARMEET_API_BASE_URL"]?
                .trimmingCharacters(in: .whitespacesAndNewlines),
               !override.isEmpty {
                return override
            }
            return "http://127.0.0.1:8080"
            #else
            return "https://api.starmeet.com"
            #endif
        }

        static let timeout: TimeInterval = 30
        static let retryCount = 3
    }

    // MARK: - OSS 配置
    enum OSS {
        // 商业化版本不在客户端内置 AK/SK，统一通过后端签名或代理上传。
        static let endpoint = "https://oss-cn-hangzhou.aliyuncs.com"
        static let bucketName = "star-meet"
    }

    // MARK: - App 信息
    enum App {
        static let name = "星遇"
        static let bundleID = "com.starmeet.app"
        static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        static let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    // MARK: - 存储 Key
    enum StorageKey {
        static let userID = "currentUserID"
        static let token = "authToken"
        static let lastSyncTime = "lastSyncTime"
        static let notificationEnabled = "notificationEnabled"
        static let voiceEnabled = "voiceEnabled"
        static let darkModeEnabled = "isDarkMode"
        static let debugAPIBaseURL = "debugAPIBaseURL"
    }

    // MARK: - 分页配置
    enum Pagination {
        static let defaultPageSize = 20
        static let chatPageSize = 50
    }

    // MARK: - 缓存配置
    enum Cache {
        static let messageMaxCount = 1000
        static let imageCacheMaxSize = 100 * 1024 * 1024 // 100MB
        static let memoryCacheExpiration: TimeInterval = 7 * 24 * 60 * 60 // 7天
    }

    // MARK: - AI 配置
    enum AI {
        static let maxMemories = 5
        static let maxTokens = 1024
        static let temperature: Double = 0.7
        static let topP: Double = 0.8
    }

    // MARK: - 亲密度配置
    enum Affection {
        static let messageBonus = 1
        static let dailyBonus = 10
        static let maxLevel = 100
    }
}

// MARK: - 主题配置
extension AppConfig {
    enum Theme {
        // 主色调
        static let primaryColor = Color(hex: "F279B3")
        static let secondaryColor = Color(hex: "E91E63")

        // 情绪颜色
        enum Emotion {
            static let happy = Color(hex: "FFD700")
            static let sad = Color(hex: "5C6BC0")
            static let angry = Color(hex: "F44336")
            static let love = Color(hex: "E91E63")
            static let lonely = Color(hex: "9C27B0")
            static let neutral = Color(hex: "9E9E9E")
        }

        // 圆角
        static let cornerRadius: CGFloat = 16
        static let smallCornerRadius: CGFloat = 8
        static let largeCornerRadius: CGFloat = 24

        // 间距
        static let spacing: CGFloat = 16
        static let smallSpacing: CGFloat = 8
        static let largeSpacing: CGFloat = 24

        // 阴影
        static let shadowRadius: CGFloat = 8
        static let shadowOpacity: Double = 0.1

        // 动画
        static let animationDuration: Double = 0.3
    }
}

// MARK: - Color 扩展
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - 登录态管理
enum AppSession {
    private static let defaults = UserDefaults.standard

    static var currentUserID: String? {
        let userID = defaults.string(forKey: AppConfig.StorageKey.userID)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return userID.isEmpty ? nil : userID
    }

    static var currentToken: String? {
        if let token = SecurityManager.shared.getToken()?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty {
            return token
        }

        let legacyToken = defaults.string(forKey: AppConfig.StorageKey.token)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !legacyToken.isEmpty else { return nil }

        SecurityManager.shared.saveToken(legacyToken)
        defaults.removeObject(forKey: AppConfig.StorageKey.token)
        return legacyToken
    }

    static var isLoggedIn: Bool {
        currentUserID != nil && currentToken != nil
    }

    static func authorizationHeader() -> String? {
        guard let token = currentToken else { return nil }
        return "Bearer \(token)"
    }

    static func saveLogin(userID: String, token: String, notify: Bool = true) {
        defaults.set(userID, forKey: AppConfig.StorageKey.userID)
        SecurityManager.shared.saveToken(token)
        defaults.removeObject(forKey: AppConfig.StorageKey.token)

        if notify {
            NotificationCenter.default.post(name: .userDidLogin, object: nil)
        }
    }

    static func clearLogin(notify: Bool = false) {
        defaults.removeObject(forKey: AppConfig.StorageKey.userID)
        defaults.removeObject(forKey: AppConfig.StorageKey.token)
        SecurityManager.shared.clearAllSecureData()

        if notify {
            NotificationCenter.default.post(name: .userDidLogout, object: nil)
        }
    }
}

// MARK: - 登录检查
func checkLoginAndRedirect() {
    if !AppSession.isLoggedIn {
        NotificationCenter.default.post(name: .userDidLogout, object: nil)
    }
}

#if DEBUG
struct DebugLaunchChatRoute {
    let characterID: String
    let characterName: String
    let characterAvatar: String?
    let characterBackground: String?
    let backgroundImage: String?
}

struct DebugLaunchOptions {
    static let current = DebugLaunchOptions()

    let skipSplash: Bool
    let autoLoginEmail: String?
    let autoLoginPassword: String?
    let initialTabIndex: Int?
    let chatRoute: DebugLaunchChatRoute?
    let autoSendMessage: String?
    let autoStopAfterSeconds: TimeInterval?
    let autoContinueAfterSeconds: TimeInterval?
    let autoRegenerateAfterSeconds: TimeInterval?

    private init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        autoLoginEmail = environment.normalizedValue(for: "STARMEET_E2E_AUTO_LOGIN_EMAIL")
        autoLoginPassword = environment.normalizedValue(for: "STARMEET_E2E_AUTO_LOGIN_PASSWORD")
        initialTabIndex = environment.intValue(for: "STARMEET_E2E_INITIAL_TAB")
        autoSendMessage = environment.normalizedValue(for: "STARMEET_E2E_AUTO_SEND_MESSAGE")
        autoStopAfterSeconds = environment.timeIntervalValue(for: "STARMEET_E2E_AUTO_STOP_AFTER")
        autoContinueAfterSeconds = environment.timeIntervalValue(for: "STARMEET_E2E_AUTO_CONTINUE_AFTER")
        autoRegenerateAfterSeconds = environment.timeIntervalValue(for: "STARMEET_E2E_AUTO_REGENERATE_AFTER")

        if let characterID = environment.normalizedValue(for: "STARMEET_E2E_CHAT_CHARACTER_ID"),
           let characterName = environment.normalizedValue(for: "STARMEET_E2E_CHAT_CHARACTER_NAME") {
            chatRoute = DebugLaunchChatRoute(
                characterID: characterID,
                characterName: characterName,
                characterAvatar: environment.normalizedValue(for: "STARMEET_E2E_CHAT_CHARACTER_AVATAR"),
                characterBackground: environment.normalizedValue(for: "STARMEET_E2E_CHAT_CHARACTER_BACKGROUND"),
                backgroundImage: environment.normalizedValue(for: "STARMEET_E2E_CHAT_BG_IMAGE")
            )
        } else {
            chatRoute = nil
        }

        skipSplash = environment.boolValue(for: "STARMEET_E2E_SKIP_SPLASH")
            || autoLoginEmail != nil
            || chatRoute != nil
    }
}

private extension Dictionary where Key == String, Value == String {
    func normalizedValue(for key: String) -> String? {
        guard let value = self[key]?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else {
            return nil
        }
        return value
    }

    func boolValue(for key: String) -> Bool {
        guard let value = normalizedValue(for: key)?.lowercased() else { return false }
        return value == "1" || value == "true" || value == "yes"
    }

    func intValue(for key: String) -> Int? {
        guard let value = normalizedValue(for: key),
              let integer = Int(value) else {
            return nil
        }
        return integer
    }

    func timeIntervalValue(for key: String) -> TimeInterval? {
        guard let value = normalizedValue(for: key),
              let seconds = Double(value),
              seconds >= 0 else {
            return nil
        }
        return seconds
    }
}
#endif
