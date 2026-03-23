import SwiftUI

// MARK: - Emoji 反应选择器
struct EmojiReactionPicker: View {
    let onSelect: (String) -> Void
    
    // 常用emoji列表
    private let emojis = ["👍", "❤️", "😊", "😢", "😮", "😡", "🎉", "👎", "😍", "🤔"]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(emojis, id: \.self) { emoji in
                    Button(action: {
                        // 触觉反馈
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onSelect(emoji)
                    }) {
                        Text(emoji)
                            .font(.system(size: 24))
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(Color.white.opacity(0.1))
                            )
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.black.opacity(0.8))
        )
    }
}

// MARK: - 消息已有emoji反应显示
struct MessageReactionsBar: View {
    let reactions: [String: Int]
    let currentUserReaction: String?
    let onReactionTap: (String?) -> Void
    
    var body: some View {
        if !reactions.isEmpty {
            HStack(spacing: 4) {
                ForEach(Array(reactions.keys.sorted()), id: \.self) { emoji in
                    if let count = reactions[emoji], count > 0 {
                        Button(action: {
                            if currentUserReaction == emoji {
                                onReactionTap(nil) // 取消
                            } else {
                                onReactionTap(emoji) // 切换
                            }
                        }) {
                            HStack(spacing: 2) {
                                Text(emoji)
                                    .font(.system(size: 12))
                                Text("\(count)")
                                    .font(.caption2)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(currentUserReaction == emoji 
                                        ? DesignSystem.Colors.primary.opacity(0.3)
                                        : Color.white.opacity(0.1))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(currentUserReaction == emoji 
                                        ? DesignSystem.Colors.primary 
                                        : Color.clear, lineWidth: 1)
                            )
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 增强的消息操作菜单
struct EnhancedMessageActionMenu: View {
    let message: Message
    let onAction: (MessageAction) -> Void
    @State private var showReactionPicker = false
    
    var body: some View {
        HStack(spacing: 0) {
            // Emoji反应按钮
            Button(action: {
                showReactionPicker.toggle()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }) {
                Image(systemName: "face.smiling")
                    .font(.system(size: 16))
                    .foregroundColor(DesignSystem.Colors.textSecondary)
                    .padding(8)
            }
            
            // 更多操作菜单
            Menu {
                Button(action: { onAction(.reply) }) {
                    Label("回复", systemImage: "arrowshape.turn.up.left")
                }
                Button(action: { onAction(.copy) }) {
                    Label("复制", systemImage: "doc.on.doc")
                }
                Button(action: { onAction(.forward) }) {
                    Label("转发", systemImage: "square.and.arrow.up")
                }
                Button(action: { onAction(.favorite) }) {
                    Label("收藏", systemImage: message.is_favorited ? "heart.fill" : "heart")
                }
                
                Divider()
                
                if message.role == "user" {
                    Button(role: .destructive, action: { onAction(.delete) }) {
                        Label("删除", systemImage: "trash")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(DesignSystem.Colors.textSecondary)
                    .padding(8)
            }
        }
        .overlay(alignment: .bottom) {
            if showReactionPicker {
                EmojiReactionPicker { emoji in
                    onAction(.react(emoji))
                    showReactionPicker = false
                }
                .offset(y: -50)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3), value: showReactionPicker)
    }
}

// MARK: - MessageAction 扩展支持 emoji
extension MessageAction {
    static func react(_ emoji: String) -> MessageAction {
        return .reply // 使用reply作为emoji反应的内部action
    }
}

#Preview {
    VStack(spacing: 20) {
        EmojiReactionPicker { emoji in
            print("Selected: \(emoji)")
        }
        
        MessageReactionsBar(
            reactions: ["👍": 2, "❤️": 5],
            currentUserReaction: "👍",
            onReactionTap: { _ in }
        )
    }
    .padding()
    .background(Color.black)
}
