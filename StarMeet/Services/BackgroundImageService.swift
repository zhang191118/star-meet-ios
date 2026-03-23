import Foundation

// MARK: - 背景图片服务
class BackgroundImageService {
    static let shared = BackgroundImageService()

    private init() {}

    // 根据角色属性生成背景图片URL - 改进版
    func generateBackgroundImageURL(for character: AICharacter) -> String {
        // 构建更精准的关键词
        var styleKeywords = ""
        var colorKeywords = ""
        
        // 根据互动风格确定整体色调
        switch character.interaction_style {
        case "撒娇型":
            styleKeywords = "cute,pink,hearts,soft"
            colorKeywords = "pink,pastel"
        case "温柔型":
            styleKeywords = "gentle,soft,warm,sunlight"
            colorKeywords = "warm,warm yellow,peach"
        case "活泼型":
            styleKeywords = "bright,energetic,colorful"
            colorKeywords = "bright colors,rainbow"
        case "御姐型":
            styleKeywords = "elegant,sophisticated,chic"
            colorKeywords = "purple,gold,elegant"
        case "可爱型":
            styleKeywords = "kawaii,cute,adorable,pastel"
            colorKeywords = "pink,lavender,mint"
        case "傲娇型":
            styleKeywords = "tsundere,red,pink,dynamic"
            colorKeywords = "red,pink gradient"
        case "酷酷型":
            styleKeywords = "cool,edgy,street"
            colorKeywords = "dark,blue,neon"
        default:
            styleKeywords = "anime style,beautiful"
            colorKeywords = "soft colors"
        }
        
        // 根据关系添加氛围
        switch character.relationship {
        case "恋人":
            colorKeywords = "romantic,pink," + colorKeywords
        case "灵魂伴侣":
            colorKeywords = "magical,mystical," + colorKeywords
        case "朋友":
            colorKeywords = "friendly,bright," + colorKeywords
        default:
            break
        }
        
        // 组合关键词
        let fullPrompt = "\(styleKeywords),\(colorKeywords),anime background,beautiful landscape,no humans"
        
        // 使用 character_id 作为 seed 保证同一角色背景固定
        let seed = character.character_id.hashValue
        let encodedKeywords = fullPrompt.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "anime"
        
        return "https://image.pollinations.ai/prompt/\(encodedKeywords)?seed=\(abs(seed))&width=1080&height=1920&nologo=true"
    }
    
    // 为预设角色生成更精准的背景
    func generatePresetBackground(for character: AICharacter) -> String {
        var keywords = ""
        
        // 根据角色名称添加特定背景
        switch character.name {
        case let name where name.contains("老婆") || name.contains("女友"):
            keywords = "romantic date,pink cafe,cozy,kawaii"
        case let name where name.contains("老师") || name.contains("教师"):
            keywords = "classroom,library,study room,elegant"
        case let name where name.contains("护士"):
            keywords = "hospital,medical,white and pink,clean"
        case let name where name.contains("秘书"):
            keywords = "office,professional,elegant workplace"
        case let name where name.contains("偶像") || name.contains("明星"):
            keywords = "stage,concert,spotlight,glittering"
        default:
            // 使用性格生成背景
            if let personality = character.personality.first {
                switch personality {
                case "活泼":
                    keywords = "bright outdoor,sunny park,colorful"
                case "温柔":
                    keywords = "cozy room,sunlight,flowers"
                case "成熟":
                    keywords = "city night,elegant bar,sophisticated"
                case "可爱":
                    keywords = "pink bedroom,kawaii room,cute"
                case "内向":
                    keywords = "quiet room,bookshelf,peaceful"
                default:
                    keywords = "beautiful anime background"
                }
            } else {
                keywords = "beautiful anime background,soft colors"
            }
        }
        
        let seed = character.character_id.hashValue
        let encoded = keywords.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "anime"
        
        return "https://image.pollinations.ai/prompt/\(encoded)?seed=\(abs(seed))&width=1080&height=1920&nologo=true"
    }
}

// CharacterBasic版本
extension BackgroundImageService {
    func generateBackgroundImageURL(for characterBasic: CharacterBasic) -> String {
        // 根据关系和性别生成背景
        var keywords = ""
        
        switch characterBasic.relationship {
        case "恋人":
            keywords = "romantic pink cafe,couple,soft pink"
        case "朋友":
            keywords = "friendly bright,outdoor park,sunny"
        case "灵魂伴侣":
            keywords = "magical,mystical stars,beautiful"
        default:
            keywords = "beautiful anime background"
        }
        
        let seed = characterBasic.character_id.hashValue
        let encoded = keywords.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "anime"
        
        return "https://image.pollinations.ai/prompt/\(encoded)?seed=\(abs(seed))&width=1080&height=1920&nologo=true"
    }
}
