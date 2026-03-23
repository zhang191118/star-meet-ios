import Foundation
import SwiftUI

// MARK: - Supported Languages
enum SupportedLanguage: String, CaseIterable, Codable {
    case english = "en"
    case traditionalChinese = "zh-Hant"
    case simplifiedChinese = "zh-Hans"
    case korean = "ko"
    case japanese = "ja"

    var displayName: String {
        switch self {
        case .english: return "English"
        case .traditionalChinese: return "繁體中文"
        case .simplifiedChinese: return "简体中文"
        case .korean: return "한국어"
        case .japanese: return "日本語"
        }
    }

    var flag: String {
        switch self {
        case .english: return "🇺🇸"
        case .traditionalChinese: return "🇹🇼"
        case .simplifiedChinese: return "🇨🇳"
        case .korean: return "🇰🇷"
        case .japanese: return "🇯🇵"
        }
    }

    var region: String {
        switch self {
        case .english: return "USA / Australia / India / Singapore / Malaysia"
        case .traditionalChinese: return "Taiwan / Hong Kong"
        case .simplifiedChinese: return "China / Singapore / Malaysia"
        case .korean: return "Korea"
        case .japanese: return "Japan"
        }
    }
}

// MARK: - Region Mapping
struct RegionLanguage {
    let region: String
    let code: String
    let languages: [SupportedLanguage]

    static let allRegions: [RegionLanguage] = [
        RegionLanguage(region: "USA", code: "US", languages: [.english]),
        RegionLanguage(region: "Taiwan", code: "TW", languages: [.traditionalChinese]),
        RegionLanguage(region: "Hong Kong", code: "HK", languages: [.traditionalChinese, .english]),
        RegionLanguage(region: "Singapore", code: "SG", languages: [.english, .simplifiedChinese, .traditionalChinese]),
        RegionLanguage(region: "Malaysia", code: "MY", languages: [.english, .simplifiedChinese]),
        RegionLanguage(region: "Australia", code: "AU", languages: [.english]),
        RegionLanguage(region: "India", code: "IN", languages: [.english]),
        RegionLanguage(region: "South Korea", code: "KR", languages: [.korean]),
        RegionLanguage(region: "Japan", code: "JP", languages: [.japanese]),
        RegionLanguage(region: "China", code: "CN", languages: [.simplifiedChinese])
    ]
}

// MARK: - Localization Manager
class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    @Published var currentLanguage: SupportedLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: "selected_language")
            updateLocale()
        }
    }

    @Published var currentRegion: String {
        didSet {
            UserDefaults.standard.set(currentRegion, forKey: "selected_region")
        }
    }

    private init() {
        // Load saved language
        if let savedCode = UserDefaults.standard.string(forKey: "selected_language"),
           let language = SupportedLanguage(rawValue: savedCode) {
            self.currentLanguage = language
        } else {
            // Default to system language or English
            let systemLang = Locale.current.language.languageCode?.identifier ?? "en"
            self.currentLanguage = SupportedLanguage(rawValue: systemLang) ?? .english
        }

        self.currentRegion = UserDefaults.standard.string(forKey: "selected_region") ?? "US"
    }

    private func updateLocale() {
        // Note: In production, you would use a custom Locale manager
        // For now, we store the language preference and use it for string translations
    }

    func setLanguage(_ language: SupportedLanguage) {
        currentLanguage = language
    }

    func setRegion(_ region: String) {
        currentRegion = region
        // Auto-select language based on region
        if let regionLang = RegionLanguage.allRegions.first(where: { $0.region == region }) {
            if let preferredLang = regionLang.languages.first {
                currentLanguage = preferredLang
            }
        }
    }
}

// MARK: - Localized String
func localizedString(_ key: String) -> String {
    let language = LocalizationManager.shared.currentLanguage
    return LocalizationManager.getString(key, for: language)
}

struct LocalizedStringKey: View {
    let key: String

    var body: some View {
        Text(localizedString(key))
    }
}

// MARK: - Localization Helper
extension LocalizationManager {
    static func getString(_ key: String, for language: SupportedLanguage) -> String {
        // In production, this would load from localization files
        // For now, return the key mapped to Chinese/English translations
        return translations[key]?[language.rawValue] ?? key
    }

    private static let translations: [String: [String: String]] = [
        // Common
        "app_name": ["en": "StarMeet", "zh-Hant": "星遇", "zh-Hans": "星遇", "ko": "스타밋", "ja": "スター・ミート"],
        "confirm": ["en": "Confirm", "zh-Hant": "確認", "zh-Hans": "确认", "ko": "확인", "ja": "確認"],
        "cancel": ["en": "Cancel", "zh-Hant": "取消", "zh-Hans": "取消", "ko": "취소", "ja": "キャンセル"],
        "save": ["en": "Save", "zh-Hant": "儲存", "zh-Hans": "保存", "ko": "저장", "ja": "保存"],
        "done": ["en": "Done", "zh-Hant": "完成", "zh-Hans": "完成", "ko": "완료", "ja": "完了"],

        // Auth
        "login": ["en": "Login", "zh-Hant": "登入", "zh-Hans": "登录", "ko": "로그인", "ja": "ログイン"],
        "register": ["en": "Register", "zh-Hant": "註冊", "zh-Hans": "注册", "ko": "회원가입", "ja": "登録"],
        "logout": ["en": "Logout", "zh-Hant": "登出", "zh-Hans": "登出", "ko": "로그아웃", "ja": "ログアウト"],
        "phone_number": ["en": "Phone Number", "zh-Hant": "手機號碼", "zh-Hans": "手机号码", "ko": "전화번호", "ja": "電話番号"],
        "password": ["en": "Password", "zh-Hant": "密碼", "zh-Hans": "密码", "ko": "비밀번호", "ja": "パスワード"],
        "verify_code": ["en": "Verification Code", "zh-Hant": "驗證碼", "zh-Hans": "验证码", "ko": "인증번호", "ja": "認証コード"],

        // Settings
        "settings": ["en": "Settings", "zh-Hant": "設定", "zh-Hans": "设置", "ko": "설정", "ja": "設定"],
        "language": ["en": "Language", "zh-Hant": "語言", "zh-Hans": "语言", "ko": "언어", "ja": "言語"],
        "select_language": ["en": "Select Language", "zh-Hant": "選擇語言", "zh-Hans": "选择语言", "ko": "언어 선택", "ja": "言語を選択"],
        "select_region": ["en": "Select Region", "zh-Hant": "選擇地區", "zh-Hans": "选择地区", "ko": "지역 선택", "ja": "地域を選択"],

        // Profile
        "profile": ["en": "Profile", "zh-Hant": "個人資料", "zh-Hans": "个人资料", "ko": "프로필", "ja": "プロフィール"],
        "nickname": ["en": "Nickname", "zh-Hant": "暱稱", "zh-Hans": "昵称", "ko": "닉네임", "ja": "ニックネーム"],
        "avatar": ["en": "Avatar", "zh-Hant": "頭像", "zh-Hans": "头像", "ko": "아바타", "ja": "アバター"],

        // Home
        "home": ["en": "Home", "zh-Hant": "首頁", "zh-Hans": "首页", "ko": "홈", "ja": "ホーム"],
        "messages": ["en": "Messages", "zh-Hant": "訊息", "zh-Hans": "消息", "ko": "메시지", "ja": "メッセージ"],
        "characters": ["en": "Characters", "zh-Hant": "角色", "zh-Hans": "角色", "ko": "캐릭터", "ja": "キャラクター"],
        "memory": ["en": "Memory", "zh-Hant": "回憶", "zh-Hans": "回忆", "ko": "추억", "ja": "思い出"],

        // Chat
        "send_message": ["en": "Send Message", "zh-Hant": "發送訊息", "zh-Hans": "发送消息", "ko": "메시지 보내기", "ja": "メッセージ送信"],
        "typing": ["en": "Typing...", "zh-Hant": "輸入中...", "zh-Hans": "输入中...", "ko": "입력 중...", "ja": "入力中..."],

        // VIP
        "vip_member": ["en": "VIP Member", "zh-Hant": "VIP 會員", "zh-Hans": "VIP 会员", "ko": "VIP 회원", "ja": "VIPメンバー"],
        "upgrade": ["en": "Upgrade", "zh-Hant": "升級", "zh-Hans": "升级", "ko": "업그레이드", "ja": "アップグレード"],

        // Errors
        "network_error": ["en": "Network Error", "zh-Hant": "網絡錯誤", "zh-Hans": "网络错误", "ko": "네트워크 오류", "ja": "ネットワークエラー"],
        "unknown_error": ["en": "Unknown Error", "zh-Hant": "未知錯誤", "zh-Hans": "未知错误", "ko": "알 수 없는 오류", "ja": "不明なエラー"]
    ]
}
