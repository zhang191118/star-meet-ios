import SwiftUI

// MARK: - Toast 提示管理器
class ToastManager: ObservableObject {
    static let shared = ToastManager()

    @Published var showToast = false
    @Published var toastMessage = ""
    @Published var toastType: ToastType = .info

    enum ToastType {
        case success
        case error
        case warning
        case info

        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "xmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            }
        }

        var color: Color {
            switch self {
            case .success: return Color.green
            case .error: return Color.red
            case .warning: return Color.orange
            case .info: return DesignSystem.Colors.primary
            }
        }
    }

    private init() {}

    func show(_ message: String, type: ToastType = .info, duration: Double = 2.0) {
        toastMessage = message
        toastType = type
        showToast = true

        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            self.showToast = false
        }
    }

    func success(_ message: String) {
        show(message, type: .success)
    }

    func error(_ message: String) {
        show(message, type: .error)
    }

    func warning(_ message: String) {
        show(message, type: .warning)
    }

    func info(_ message: String) {
        show(message, type: .info)
    }
}

// MARK: - Toast 视图
struct ToastView: View {
    let message: String
    let type: ToastManager.ToastType

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .font(.title3)
                .foregroundColor(type.color)

            Text(message)
                .font(DesignSystem.Typography.subheadline)
                .foregroundColor(DesignSystem.Colors.textPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(Color(UIColor.systemBackground))
                .shadow(color: DesignSystem.Shadow.medium.color, radius: DesignSystem.Shadow.medium.radius, x: DesignSystem.Shadow.medium.x, y: DesignSystem.Shadow.medium.y)
        )
        .overlay(
            Capsule()
                .stroke(type.color.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Toast 修饰器
struct ToastModifier: ViewModifier {
    @ObservedObject var manager = ToastManager.shared

    func body(content: Content) -> some View {
        ZStack {
            content

            if manager.showToast {
                VStack {
                    ToastView(message: manager.toastMessage, type: manager.toastType)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .padding(.top, 60)

                    Spacer()
                }
                .animation(DesignSystem.Animation.standard, value: manager.showToast)
            }
        }
    }
}

extension View {
    func toast() -> some View {
        modifier(ToastModifier())
    }
}

// MARK: - Alert 提示管理器
class AlertManager: ObservableObject {
    static let shared = AlertManager()

    @Published var showAlert = false
    @Published var alertTitle = ""
    @Published var alertMessage = ""
    @Published var alertType: AlertType = .info

    enum AlertType {
        case info
        case success
        case error
        case warning
    }

    private init() {}

    func show(title: String, message: String, type: AlertType = .info) {
        alertTitle = title
        alertMessage = message
        alertType = type
        showAlert = true
    }

    func success(_ title: String, _ message: String) {
        show(title: title, message: message, type: .success)
    }

    func error(_ title: String, _ message: String) {
        show(title: title, message: message, type: .error)
    }

    func info(_ title: String, _ message: String) {
        show(title: title, message: message, type: .info)
    }
}

// MARK: - 全局 Toast 容器
struct ToastContainer: View {
    @ObservedObject var manager = ToastManager.shared

    var body: some View {
        Group {
            if manager.showToast {
                VStack {
                    ToastView(message: manager.toastMessage, type: manager.toastType)
                        .padding(.top, 60)
                        .padding(.horizontal)

                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

// MARK: - 使用示例
struct ToastExampleView: View {
    var body: some View {
        VStack(spacing: 20) {
            Button("成功提示") {
                ToastManager.shared.success("操作成功！")
            }

            Button("错误提示") {
                ToastManager.shared.error("操作失败，请重试")
            }

            Button("警告提示") {
                ToastManager.shared.warning("请注意网络安全")
            }

            Button("信息提示") {
                ToastManager.shared.info("有新版本可用")
            }
        }
        .toast()
    }
}

