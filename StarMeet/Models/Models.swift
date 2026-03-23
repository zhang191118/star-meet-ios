import Foundation

// MARK: - API 配置
// 使用 127.0.0.1 避免 IPv6 问题
struct APIConfig {
    static var baseURL: String { AppConfig.API.baseURL }
    static var timeout: TimeInterval { AppConfig.API.timeout }
}

// MARK: - 用户模型
struct User: Codable, Identifiable {
    var id: String { user_id }
    let user_id: String
    var phone: String?
    var email: String?
    var nickname: String?
    var avatar: String?
    var member_level: String = "free"
    var member_expire: String?
    var chat_days: Int = 0
    var char_count: Int = 0
    var msg_count: Int = 0
    var language: String = "en"
    var region: String = "US"
    var gender: String = ""
    var age: Int = 0
    var created_at: Int64 = 0
    var updated_at: Int64 = 0
    var status: String = "active"
    var last_login_at: Int64 = 0
}

struct UserSettings: Codable {
    var user_id: String = ""
    var relationship_mode: String = "romantic"
    var response_style: String = "balanced"
    var response_length: String = "medium"
    var memory_enabled: Bool = true
    var voice_auto_play: Bool = false
    var push_enabled: Bool = true
    var proactive_enable: Bool = true
    var privacy_mode: Bool = false
    var updated_at: Int64 = 0
}

// MARK: - 角色模型
struct AICharacter: Codable, Identifiable, Hashable {
    var id: String { character_id }
    let character_id: String
    var user_id: String?
    var name: String
    var gender: String = "female"
    var age: Int? = nil
    var personality: [String] = []
    var occupation: String? = nil
    var background: String? = nil
    var bg_image: String? = nil  // 聊天背景图片
    var voice_id: String? = nil
    var voice_url: String? = nil  // 添加语音URL
    var relationship: String = "恋人"
    var interaction_style: String? = nil
    var avatar: String? = nil
    var system_prompt: String? = nil
    var is_public: Bool? = nil
    var affection: Int? = nil
    var chat_count: Int = 0
    var favorite_count: Int = 0
    var is_favorited: Bool? = false
    var created_at: Int64 = 0
    var status: String? = nil
    // 新增字段
    var category: String? = nil  // 分类
    var tags: [String]? = nil  // 标签
    var is_initialized: Bool? = false  // 是否初始化
    var description: String? = nil  // 描述
    var birthday: String? = nil  // 生日
    var constellation: String? = nil  // 星座
}

// MARK: - 消息状态
enum MessageStatus: String, Codable {
    case sending = "sending"
    case sent = "sent"
    case failed = "failed"
}

// MARK: - 消息反应类型
enum MessageReaction: String, CaseIterable, Codable {
    case like = "like"
    case love = "love"
    case laugh = "laugh"
    case sad = "sad"
    case surprised = "surprised"
    case angry = "angry"

    var emoji: String {
        switch self {
        case .like: return "👍"
        case .love: return "❤️"
        case .laugh: return "😂"
        case .sad: return "😢"
        case .surprised: return "😮"
        case .angry: return "😠"
        }
    }

    var iconName: String {
        switch self {
        case .like: return "hand.thumbsup"
        case .love: return "heart"
        case .laugh: return "face.smiling"
        case .sad: return "cloud.rain"
        case .surprised: return "sparkles"
        case .angry: return "flame"
        }
    }
}

// MARK: - 消息模型
class Message: Codable, Identifiable {
    var id: String { message_id }
    let message_id: String
    let role: String  // user / assistant
    var content: String
    var message_type: String = "text"
    var voice_url: String?
    var voice_duration: Double?
    var user_emotion: String?
    var reply_emotion: String?
    var created_at: Int64
    var status: MessageStatus? = .sent  // 发送状态
    var reactions: [MessageReaction]? = []  // 消息反应
    var memory_context: String?  // 记忆上下文提示
    
    // 新增：已读状态
    var is_read: Bool? = false
    var read_at: Int64? = nil
    
    // 初始化器
    init(message_id: String, role: String, content: String, created_at: Int64) {
        self.message_id = message_id
        self.role = role
        self.content = content
        self.created_at = created_at
    }
    
    // 新增：撤回状态
    var is_recalled: Bool? = false
    var recalled_at: Int64? = nil
    
    // 新增：引用
    var quoted_message_id: String? = nil
    var quoted_message: Message? = nil  // 被引用的消息
}

// MARK: - 会话模型
struct Session: Codable, Identifiable {
    var id: String { session_id }
    let session_id: String
    let character_info: CharacterBasic
    var last_message: String?
    var last_message_at: Int64
    var unread_count: Int = 0
    var is_pinned: Bool? = false
}

struct CharacterBasic: Codable {
    let character_id: String
    let name: String
    var avatar: String?
    var relationship: String?
    var background: String?
    var bg_image: String?
    var gender: String?
    var personality: [String]?
    var chat_count: Int = 0
    var favorite_count: Int = 0
    var is_favorited: Bool? = false
    var created_at: Int64 = 0
    // 新增字段
    var age: Int? = nil  // 年龄
    var occupation: String? = nil  // 职业
    var unread_emotion: String? = nil  // 最新消息情绪

    private enum CodingKeys: String, CodingKey {
        case character_id
        case name
        case avatar
        case relationship
        case background
        case bg_image
        case gender
        case personality
        case chat_count
        case favorite_count
        case is_favorited
        case created_at
        case age
        case occupation
        case unread_emotion
    }

    init(
        character_id: String,
        name: String,
        avatar: String? = nil,
        relationship: String? = nil,
        background: String? = nil,
        bg_image: String? = nil,
        gender: String? = nil,
        personality: [String]? = nil,
        chat_count: Int = 0,
        favorite_count: Int = 0,
        is_favorited: Bool? = false,
        created_at: Int64 = 0,
        age: Int? = nil,
        occupation: String? = nil,
        unread_emotion: String? = nil
    ) {
        self.character_id = character_id
        self.name = name
        self.avatar = avatar
        self.relationship = relationship
        self.background = background
        self.bg_image = bg_image
        self.gender = gender
        self.personality = personality
        self.chat_count = chat_count
        self.favorite_count = favorite_count
        self.is_favorited = is_favorited
        self.created_at = created_at
        self.age = age
        self.occupation = occupation
        self.unread_emotion = unread_emotion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        character_id = try container.decode(String.self, forKey: .character_id)
        name = try container.decode(String.self, forKey: .name)
        avatar = try container.decodeIfPresent(String.self, forKey: .avatar)
        relationship = try container.decodeIfPresent(String.self, forKey: .relationship)
        background = try container.decodeIfPresent(String.self, forKey: .background)
        bg_image = try container.decodeIfPresent(String.self, forKey: .bg_image)
        gender = try container.decodeIfPresent(String.self, forKey: .gender)
        personality = try container.decodeIfPresent([String].self, forKey: .personality)
        chat_count = try container.decodeIfPresent(Int.self, forKey: .chat_count) ?? 0
        favorite_count = try container.decodeIfPresent(Int.self, forKey: .favorite_count) ?? 0
        is_favorited = try container.decodeIfPresent(Bool.self, forKey: .is_favorited) ?? false
        created_at = try container.decodeIfPresent(Int64.self, forKey: .created_at) ?? 0
        age = try container.decodeIfPresent(Int.self, forKey: .age)
        occupation = try container.decodeIfPresent(String.self, forKey: .occupation)
        unread_emotion = try container.decodeIfPresent(String.self, forKey: .unread_emotion)
    }
}

// MARK: - 记忆模型
struct Memory: Codable, Identifiable {
    var id: String { memory_id }
    let memory_id: String
    let user_id: String
    let character_id: String
    var content: String
    var memory_type: String = "fact"
    var source: String = "auto"
    var importance: Int = 3
    var created_at: Int64
    var updated_at: Int64
    // 新增字段
    var title: String? = nil  // 标题
    var emotion: String? = nil  // 情绪标签
    var characters: [String]? = nil  // 关联人物
    var is_archived: Bool? = false  // 是否归档
}

// MARK: - API 响应
struct APIResponse<T: Codable>: Codable {
    let code: Int
    let message: String?
    let data: T?
}

struct EmptyResponse: Codable {}

// MARK: - 消息增强响应
struct MarkReadResponse: Codable {
    let message_id: String
    let read_at: Int64
}

struct MessageReadStatus: Codable {
    let is_read: Bool
    let read_at: Int64
}

struct LoginResponse: Codable {
    let user_id: String
    let token: String
    let is_new: Bool
}

struct ChatResponse: Codable {
    let message_id: String
    let reply: String
    let reply_type: String
    let user_emotion: String?
    let reply_emotion: String?
    let created_at: Int64

    private enum CodingKeys: String, CodingKey {
        case message_id
        case reply
        case reply_type
        case user_emotion
        case reply_emotion
        case created_at
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        message_id = try container.decode(String.self, forKey: .message_id)
        reply = try container.decode(String.self, forKey: .reply)
        reply_type = try container.decode(String.self, forKey: .reply_type)
        user_emotion = try container.decodeIfPresent(String.self, forKey: .user_emotion)
        reply_emotion = try container.decodeIfPresent(String.self, forKey: .reply_emotion)

        if let intValue = try? container.decode(Int64.self, forKey: .created_at) {
            created_at = intValue
        } else if let stringValue = try? container.decode(String.self, forKey: .created_at),
                  let intValue = Int64(stringValue) {
            created_at = intValue
        } else {
            created_at = 0
        }
    }
}

struct PaginatedResponse<T: Codable>: Codable {
    let list: [T]
    let total: Int
}

// MARK: - 会员状态 (后端返回 is_member)
struct MemberStatus: Codable {
    let is_member: Bool        // 是否会员
}

struct SubscriptionCatalogPlan: Codable, Identifiable {
    let backend_id: UInt?
    let plan_id: String
    let name: String
    let description: String?
    let level: String
    let apple_product_id: String
    let price: Double
    let currency: String
    let duration: Int

    var id: String { plan_id }

    private enum CodingKeys: String, CodingKey {
        case backend_id = "id"
        case plan_id
        case name
        case description
        case level
        case apple_product_id
        case price
        case currency
        case duration
    }
}

struct SubscriptionInfo: Codable {
    let backend_id: UInt?
    let user_id: String
    let plan_id: String
    let start_time: String?
    let end_time: String?
    let status: String?
    let environment: String?
    let auto_renew_status: Bool?
    let apple_original_transaction_id: String?

    private enum CodingKeys: String, CodingKey {
        case backend_id = "id"
        case user_id
        case plan_id
        case start_time
        case end_time
        case status
        case environment
        case auto_renew_status
        case apple_original_transaction_id
    }
}

// MARK: - 记忆统计 (使用 snake_case 匹配后端)
struct MemoryStats: Codable {
    let total_count: Int       // 总记忆数
    let today_count: Int      // 今日新增
    let preference_cnt: Int   // 偏好记忆数
    let emotion_cnt: Int      // 情绪记忆数
    let event_cnt: Int        // 事件记忆数
    let relationship_cnt: Int // 关系记忆数
}

// MARK: - 抽卡稀有度
enum GachaRarity: String, Codable, CaseIterable {
    case SSR = "SSR" // 限定角色 1%
    case SR = "SR"   // 高级角色 4%
    case R = "R"     // 普通角色 15%
    case N = "N"     // 基础角色 80%
    
    var displayName: String {
        switch self {
        case .SSR: return "SSR"
        case .SR: return "SR"
        case .R: return "R"
        case .N: return "N"
        }
    }
    
    var color: String {
        switch self {
        case .SSR: return "gachaSSR"
        case .SR: return "gachaSR"
        case .R: return "gachaR"
        case .N: return "gachaN"
        }
    }
    
    var probability: Double {
        switch self {
        case .SSR: return 0.01
        case .SR: return 0.04
        case .R: return 0.15
        case .N: return 0.80
        }
    }
}

// MARK: - 抽卡池
struct GachaPool: Codable, Identifiable {
    var id: String { pool_id }
    let pool_id: String
    let name: String
    let type: String  // limited, permanent, event
    let start_time: String?
    let end_time: String?
    let is_active: Bool
    let ssr_rate: Double
    let sr_rate: Double
    let r_rate: Double
    let n_guarantee: Int  // SSR保底抽数
    let price: Int  // 单抽价格(月亮)
    var characters: [GachaCharacter]? = []
    // 新增字段
    var description: String? = nil  // 描述
    var banner: String? = nil  // 横幅图片
    var icon: String? = nil  // 图标
    var total_count: Int = 0  // 总抽数
    var remaining_count: Int? = nil  // 剩余抽数(限时活动)
    
    var isLimited: Bool {
        type == "limited" || type == "event"
    }
    
    var isEvent: Bool {
        type == "event"
    }
}

// MARK: - 抽卡角色
struct GachaCharacter: Codable, Identifiable {
    var id: String { character_id }
    let character_id: String
    let pool_id: String
    let rarity: GachaRarity
    let weight: Int
    let is_limited: Bool
    // 关联的角色信息
    var character: AICharacter?
}

// MARK: - 用户抽卡记录
struct UserGachaRecord: Codable, Identifiable {
    var id: String { "\(user_id)_\(pool_id)_\(count)" }
    let user_id: String
    let pool_id: String
    let character_id: String
    let rarity: GachaRarity
    let count: Int
    let is_guarantee: Bool
    let cost: Int
    let created_at: String
}

// MARK: - 用户拥有的角色
struct UserCharacter: Codable, Identifiable {
    var id: String { "\(user_id)_\(character_id)" }
    let user_id: String
    let character_id: String
    let obtain_type: String
    var star_level: Int
    var exp: Int
    var is_favorite: Bool
    
    var isFavorite: Bool {
        is_favorite
    }
    
    // 关联的角色信息
    var character: AICharacter?
}

// MARK: - 抽卡结果
struct GachaResult: Codable {
    let records: [UserGachaRecord]
    let characters: [UserCharacter]
    let remaining_moon: Int
}

// MARK: - 抽卡请求
struct GachaRequest: Codable {
    let pool_id: String
    let count: Int  // 1 or 10
}

// MARK: - 角色配置
struct CharacterConfig: Codable {
    var character_id: String
    var speech_tone: String?
    var personality: [String]?
    var hobbies: [String]?
    var catchphrases: [String]?
    var strengths: String?
    var weaknesses: String?
    var interaction_mode: String?
    var appearance: String?
    var birthday: String?
    var constellation: String?
    var personality_tags: [String]?
}

// MARK: - 角色定制选项
struct CharacterCustomizeOptions {
    // 说话语气选项
    static let speechTones = [
        "软萌", "御姐", "元气", "温柔", "冷酷", "幽默", "深情", "傲娇"
    ]
    
    // 性格标签选项
    static let personalityTags = [
        "外冷内热", "温柔体贴", "幽默风趣", "活泼可爱", "成熟稳重",
        "浪漫多情", "单纯善良", "聪明伶俐", "古灵精怪", "深情专一"
    ]
    
    // 爱好选项
    static let hobbyOptions = [
        "音乐", "电影", "旅行", "美食", "运动", "阅读", "游戏",
        "绘画", "摄影", "健身", "烹饪", "宠物", "科技", "时尚"
    ]
    
    // 口头禅选项
    static let catchphraseOptions = [
        "真的吗？", "太棒了！", "嘿嘿~", "讨厌啦~", "人家不管啦",
        "好累哦", "抱抱~", "想你啦", "爱你哟", "嗯嗯~", "好吧~"
    ]
    
    // 互动模式选项
    static let interactionModes = [
        ("active", "主动型"),
        ("passive", "被动型"),
        ("healing", "治愈型")
    ]
    
    // 星座选项
    static let constellations = [
        "白羊座", "金牛座", "双子座", "巨蟹座", "狮子座", "处女座",
        "天秤座", "天蝎座", "射手座", "摩羯座", "水瓶座", "双鱼座"
    ]
}
