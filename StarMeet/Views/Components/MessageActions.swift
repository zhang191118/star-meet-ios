import SwiftUI

// MARK: - 消息操作
enum MessageAction: String, CaseIterable {
    case copy = "复制"
    case reply = "回复"
    case forward = "转发"
    case delete = "删除"
    case favorite = "收藏"

    var icon: String {
        switch self {
        case .copy: return "doc.on.doc"
        case .reply: return "arrowshape.turn.up.left"
        case .forward: return "square.and.arrow.up"
        case .delete: return "trash"
        case .favorite: return "heart"
        }
    }

    var color: Color {
        switch self {
        case .copy: return .blue
        case .reply: return .green
        case .forward: return .orange
        case .delete: return .red
        case .favorite: return .pink
        }
    }
}

// MARK: - 消息操作菜单
struct MessageActionMenu: View {
    let message: Message
    let onAction: (MessageAction) -> Void

    var body: some View {
        Menu {
            ForEach(MessageAction.allCases, id: \.self) { action in
                Button(action: { onAction(action) }) {
                    Label(action.rawValue, systemImage: action.icon)
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(DesignSystem.Colors.textSecondary)
                .padding(8)
        }
    }
}

// MARK: - 消息操作弹出层
struct MessageActionSheet: View {
    let message: Message
    let onAction: (MessageAction) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // 拖动手柄
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 40, height: 4)
                .padding(.top, 8)
                .padding(.bottom, 16)

            // 消息预览
            Text(message.content)
                .font(DesignSystem.Typography.subheadline)
                .foregroundColor(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)

            // 操作按钮
            VStack(spacing: 12) {
                ForEach(MessageAction.allCases, id: \.self) { action in
                    Button(action: {
                        onAction(action)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: action.icon)
                                .font(.system(size: 18))
                                .foregroundColor(action.color)
                                .frame(width: 28)

                            Text(action.rawValue)
                                .font(DesignSystem.Typography.body)
                                .foregroundColor(DesignSystem.Colors.textPrimary)

                            Spacer()
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(DesignSystem.Colors.backgroundSecondary)
                        .cornerRadius(12)
                    }
                }
            }
            .padding(.horizontal, 16)

            Spacer()
        }
        .frame(height: 400)
        .background(DesignSystem.Colors.background)
    }
}

// MARK: - 复制成功提示
struct CopySuccessView: View {
    @State private var showCheck = false

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 60, height: 60)

                if showCheck {
                    Image(systemName: "checkmark")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.green)
                        .scaleEffect(showCheck ? 1 : 0)
                        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: showCheck)
                }
            }

            Text("已复制")
                .font(DesignSystem.Typography.subheadline)
                .foregroundColor(DesignSystem.Colors.textSecondary)
        }
        .onAppear {
            withAnimation {
                showCheck = true
            }
        }
    }
}

// MARK: - 删除确认弹窗
struct DeleteConfirmView: View {
    let onConfirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "trash")
                .font(.system(size: 40))
                .foregroundColor(.red)

            Text("删除消息")
                .font(DesignSystem.Typography.headline)

            Text("确定要删除这条消息吗？删除后无法恢复。")
                .font(DesignSystem.Typography.subheadline)
                .foregroundColor(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            HStack(spacing: 16) {
                Button(action: { dismiss() }) {
                    Text("取消")
                        .font(DesignSystem.Typography.headline)
                        .foregroundColor(DesignSystem.Colors.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(DesignSystem.Colors.backgroundSecondary)
                        .cornerRadius(12)
                }

                Button(action: {
                    onConfirm()
                    dismiss()
                }) {
                    Text("删除")
                        .font(DesignSystem.Typography.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.red)
                        .cornerRadius(12)
                }
            }
            .padding(.horizontal, 24)
        }
        .padding(24)
    }
}

// MARK: - 预览
