import SwiftUI

// MARK: - 网络状态管理器
class NetworkStatusManager: ObservableObject {
    static let shared = NetworkStatusManager()

    @Published var isConnected: Bool = true
    @Published var connectionType: ConnectionType = .unknown

    enum ConnectionType {
        case wifi
        case cellular
        case ethernet
        case unknown

        var icon: String {
            switch self {
            case .wifi: return "wifi"
            case .cellular: return "antenna.radiowaves.left.and.right"
            case .ethernet: return "cable.connector"
            case .unknown: return "questionmark.circle"
            }
        }

        var description: String {
            switch self {
            case .wifi: return "Wi-Fi"
            case .cellular: return "移动数据"
            case .ethernet: return "有线网络"
            case .unknown: return "未知"
            }
        }
    }

    private init() {
        // 初始状态
        isConnected = NetworkMonitor.shared.isConnected
    }

    func updateStatus(isConnected: Bool, type: ConnectionType) {
        DispatchQueue.main.async {
            self.isConnected = isConnected
            self.connectionType = type
        }
    }
}

// MARK: - 离线状态横幅
struct OfflineBanner: View {
    @StateObject private var networkManager = NetworkStatusManager.shared

    var body: some View {
        if !networkManager.isConnected {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash")
                    .font(.system(size: 14, weight: .medium))

                Text("网络已断开，部分功能可能不可用")
                    .font(DesignSystem.Typography.caption1)

                Spacer()

                Button("重试") {
                    // 触发重试
                    NotificationCenter.default.post(name: .retryNetwork, object: nil)
                }
                .font(DesignSystem.Typography.caption1)
                .foregroundColor(DesignSystem.Colors.primary)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.orange)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

// MARK: - 网络状态指示器
struct NetworkStatusIndicator: View {
    @StateObject private var networkManager = NetworkStatusManager.shared

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: networkManager.connectionType.icon)
                .font(.system(size: 12))

            if networkManager.isConnected {
                Text(networkManager.connectionType.description)
            } else {
                Text("离线")
                    .foregroundColor(.orange)
            }
        }
        .font(DesignSystem.Typography.caption2)
        .foregroundColor(networkManager.isConnected ? .green : .orange)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(networkManager.isConnected ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
        )
    }
}

// MARK: - 智能重试按钮
struct SmartRetryButton: View {
    let action: () -> Void
    @State private var retryCount = 0
    @State private var isRetrying = false
    @State private var countdown = 0

    var body: some View {
        Button(action: performRetry) {
            HStack(spacing: 8) {
                if isRetrying {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: DesignSystem.Colors.primary))
                        .scaleEffect(0.8)
                } else if countdown > 0 {
                    Text("\(countdown)s")
                        .font(DesignSystem.Typography.caption1)
                } else {
                    Image(systemName: "arrow.clockwise")
                }

                Text(retryText)
                    .font(DesignSystem.Typography.subheadline)
            }
            .foregroundColor(DesignSystem.Colors.primary)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(DesignSystem.Colors.primary.opacity(0.1))
            .cornerRadius(25)
        }
        .disabled(isRetrying || countdown > 0)
    }

    private var retryText: String {
        if isRetrying {
            return "重试中..."
        } else if countdown > 0 {
            return "请稍候"
        } else {
            return retryCount > 0 ? "重试 (\(retryCount))" : "重试"
        }
    }

    private func performRetry() {
        retryCount += 1
        isRetrying = true

        // 模拟重试延迟
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            isRetrying = false

            // 如果失败，启动倒计时
            if retryCount < 3 {
                startCountdown()
            } else {
                // 多次失败后给出提示
                ToastManager.shared.warning("网络不稳定，请检查网络设置")
            }

            action()
        }
    }

    private func startCountdown() {
        countdown = 5
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            countdown -= 1
            if countdown <= 0 {
                timer.invalidate()
            }
        }
    }
}

// MARK: - 离线模式页面
struct OfflineModeView: View {
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.1))
                    .frame(width: 120, height: 120)

                Image(systemName: "wifi.slash")
                    .font(.system(size: 50))
                    .foregroundColor(.orange)
            }

            VStack(spacing: 12) {
                Text("网络已断开")
                    .font(DesignSystem.Typography.title2)

                Text("请检查您的网络连接\n离线模式下可查看历史消息")
                    .font(DesignSystem.Typography.subheadline)
                    .foregroundColor(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            SmartRetryButton(action: onRetry)

            Spacer()
        }
        .padding()
    }
}

// MARK: - 连接恢复提示
struct ConnectionRestoredToast: View {
    @State private var isVisible = false

    var body: some View {
        Group {
            if isVisible {
                HStack(spacing: 8) {
                    Image(systemName: "wifi")
                        .foregroundColor(.green)

                    Text("网络已恢复")
                        .font(DesignSystem.Typography.subheadline)
                }
                .foregroundColor(.green)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.green.opacity(0.1))
                .cornerRadius(20)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onAppear {
            withAnimation {
                isVisible = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                withAnimation {
                    isVisible = false
                }
            }
        }
    }
}

// MARK: - 通知名称
extension Notification.Name {
    static let retryNetwork = Notification.Name("retryNetwork")
}

