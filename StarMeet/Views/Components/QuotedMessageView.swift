import SwiftUI

// MARK: - 引用消息视图
struct QuotedMessageView: View {
    let message: Message
    let isFromCurrentUser: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            // 引用分隔线
            RoundedRectangle(cornerRadius: 2)
                .fill(isFromCurrentUser ? Color.white.opacity(0.3) : DesignSystem.Colors.primary.opacity(0.5))
                .frame(width: 3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(isFromCurrentUser ? "你" : "AI")
                    .font(.caption2)
                    .foregroundColor(isFromCurrentUser ? .white.opacity(0.5) : DesignSystem.Colors.primary)
                
                Text(message.content)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.8))
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.1))
        )
    }
}

// MARK: - 引用输入框
struct QuotedInputView: View {
    let quotedMessage: Message?
    let onCancel: () -> Void
    
    var body: some View {
        if let message = quotedMessage {
            HStack(spacing: 8) {
                // 引用分隔线
                RoundedRectangle(cornerRadius: 2)
                    .fill(DesignSystem.Colors.primary)
                    .frame(width: 3)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("回复 \(message.role == "user" ? "自己" : "AI")")
                        .font(.caption)
                        .foregroundColor(DesignSystem.Colors.primary)
                    
                    Text(message.content)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                        .lineLimit(1)
                }
                
                Spacer()
                
                Button(action: onCancel) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.05))
            )
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

// MARK: - 消息气泡带引用
struct MessageBubbleWithQuote: View {
    let message: Message
    let quotedMessage: Message?
    let isFromCurrentUser: Bool
    let characterAvatar: String?
    let maxWidth: CGFloat
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            if !isFromCurrentUser {
                // AI消息 - 左边
                if let avatar = characterAvatar, let url = URL(string: avatar) {
                    AsyncImage(url: url) { image in
                        image.resizable()
                    } placeholder: {
                        Circle().fill(DesignSystem.Colors.primary.opacity(0.3))
                    }
                    .frame(width: 36, height: 36)
                    .clipShape(Circle())
                } else {
                    Circle()
                        .fill(DesignSystem.Colors.primary.opacity(0.3))
                        .frame(width: 36, height: 36)
                        .overlay(
                            Text("A")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(DesignSystem.Colors.primary)
                        )
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    // 显示引用（如果有）
                    if let quoted = quotedMessage {
                        QuotedMessageView(message: quoted, isFromCurrentUser: false)
                    }
                    
                    Text(message.content)
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(hex: "2D2D44"))
                        )
                }
                
                Spacer(minLength: 60)
            } else {
                // 用户消息 - 右边
                Spacer(minLength: 60)
                
                VStack(alignment: .trailing, spacing: 4) {
                    // 显示引用（如果有）
                    if let quoted = quotedMessage {
                        QuotedMessageView(message: quoted, isFromCurrentUser: true)
                    }
                    
                    Text(message.content)
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(DesignSystem.Colors.primaryGradient)
                        )
                }
            }
        }
    }
}

#Preview {
    VStack {
        QuotedMessageView(
            message: Message(
                message_id: "1",
                role: "user",
                content: "这是一个被引用的消息内容",
                created_at: 1234567890
            ),
            isFromCurrentUser: false
        )
        
        QuotedMessageView(
            message: Message(
                message_id: "2",
                role: "assistant",
                content: "这是AI回复的消息",
                created_at: 1234567891
            ),
            isFromCurrentUser: true
        )
    }
    .padding()
    .background(Color.black)
}
