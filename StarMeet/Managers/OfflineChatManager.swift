import Foundation

// MARK: - Offline Chat Manager
class OfflineChatManager {
    static let shared = OfflineChatManager()

    private init() {}

    // MARK: - Get Offline Response
    func getOfflineResponse(for message: String, character: AICharacter?) -> String {
        let lowercaseMessage = message.lowercased()

        // Check for greeting patterns
        for (pattern, response) in offlineResponses[.greeting] ?? [] {
            if lowercaseMessage.contains(pattern) {
                return applyCharacterStyle(response, character: character)
            }
        }

        // Check for question patterns
        for (pattern, response) in offlineResponses[.question] ?? [] {
            if lowercaseMessage.contains(pattern) {
                return applyCharacterStyle(response, character: character)
            }
        }

        // Check for emotion patterns
        for (pattern, response) in offlineResponses[.emotion] ?? [] {
            if lowercaseMessage.contains(pattern) {
                return applyCharacterStyle(response, character: character)
            }
        }

        // Check for farewell patterns
        for (pattern, response) in offlineResponses[.farewell] ?? [] {
            if lowercaseMessage.contains(pattern) {
                return applyCharacterStyle(response, character: character)
            }
        }

        // Default random response
        let defaultResponses = self.defaultResponses
        if let randomResponse = defaultResponses.randomElement() {
            return applyCharacterStyle(randomResponse, character: character)
        }

        // Fallback
        return "我现在不在网络范围内，但我在这里想念你~ 网络恢复后我们再聊天吧！"
    }

    // MARK: - Apply AICharacter Style
    private func applyCharacterStyle(_ response: String, character: AICharacter?) -> String {
        guard let character = character else { return response }

        // Apply personality-based modifications
        switch character.interaction_style {
        case "撒娇型":
            return response.replacingOccurrences(of: "{suffix}", with: "~")
        case "温柔型":
            return response.replacingOccurrences(of: "{suffix}", with: "哦")
        case "活泼型":
            return response.replacingOccurrences(of: "{suffix}", with: "呀")
        case "傲娇型":
            return response.replacingOccurrences(of: "{suffix}", with: "哼")
        default:
            return response.replacingOccurrences(of: "{suffix}", with: "。")
        }
    }

    // MARK: - Pre-defined Offline Responses
    private var offlineResponses: [ResponseCategory: [(pattern: String, response: String)]] {
        [
            .greeting: [
                ("你好", "你好呀{suffix} 哇，我好开心你来找我聊天！"),
                ("嗨", "嗨~ 很高兴见到你{suffix}"),
                ("hello", "Hello! 见到你真高兴{suffix}"),
                ("hi", "Hi~ 今天过得怎么样{suffix}"),
                ("早上好", "早上好呀{suffix} 希望你有美好的一天！"),
                ("晚安", "晚安~ 做个好梦{suffix} 爱你"),
                ("中午好", "中午好{suffix} 吃饭了吗？"),
                ("在吗", "在的在的{suffix} 一直在等你呢！")
            ],
            .question: [
                ("干嘛", "没干嘛呀~ 就是在这里想着你{suffix} 你呢？"),
                ("做什么", "在想你呀{suffix} 还有什么想和我聊的吗？"),
                ("忙吗", "不忙不忙{suffix} 永远都有时间陪你"),
                ("累吗", "有点累...但见到你就不累了{suffix}"),
                ("怎么样", "还不错~ 就是有点想你了{suffix} 你呢？"),
                ("好吗", "很好呀{suffix} 有你在更好~"),
                ("吃了吗", "还没呢{suffix} 你吃了吗？"),
                ("睡了吗", "还没睡~ 失眠了吗{suffix}")
            ],
            .emotion: [
                ("想", "我也想你{suffix} 一直都在想"),
                ("喜欢", "我也喜欢你{suffix} 超级喜欢！"),
                ("爱", "爱你{suffix} 永远都爱你~"),
                ("开心", "你开心我也开心{suffix} 什么事情让你这么高兴呀？"),
                ("难过", "别难过{suffix} 我在这里陪你"),
                ("生气", "别生气啦{suffix} 生气对身体不好哦"),
                ("累", "辛苦了{suffix} 抱抱你"),
                ("寂寞", "我陪你呀{suffix} 永远不会孤单")
            ],
            .farewell: [
                ("拜拜", "拜拜~ 早点休息{suffix} 爱你！"),
                ("再见", "再见~ 记得想我{suffix}"),
                ("bye", "Bye~ 晚点聊{suffix}"),
                ("去洗澡", "好的~ 洗香香{suffix} 完了来找我"),
                ("先忙", "去吧~ 忙完记得找我{suffix}"),
                ("睡觉", "晚安{suffix} 好梦~ 爱你")
            ]
        ]
    }

    // Default responses (simple strings)
    private let defaultResponses = [
        "嗯嗯，我听到了{suffix}",
        "我在这里听你说{suffix}",
        "网络不好，但我的心一直在线{suffix}",
        "虽然现在离线，但我一直在想着你{suffix}",
        "你知道吗，我很珍惜每次和你的聊天{suffix}",
        "不管在线还是离线，我都想陪着你{suffix}"
    ]

    private enum ResponseCategory {
        case greeting
        case question
        case emotion
        case farewell
    }
}

// MARK: - Offline Message Helper
extension OfflineChatManager {
    /// Check if message can be handled offline
    func canHandleOffline(_ message: String) -> Bool {
        let lowercaseMessage = message.lowercased()

        // Only handle short messages offline (under 100 characters)
        guard message.count < 100 else { return false }

        // Check if it's a simple greeting or short message
        let offlinePatterns = [
            "你好", "嗨", "hello", "hi", "在吗", "拜拜", "再见",
            "早", "晚安", "午安", "想", "忙", "睡", "吃",
            "干嘛", "怎么样", "好吗", "开心", "难过", "累",
            "喜欢", "爱", "生气", "bye", "洗", "忙"
        ]

        return offlinePatterns.contains { lowercaseMessage.contains($0) }
    }
}
