import UIKit
import SwiftUI

// MARK: - 触觉反馈管理器
class HapticManager {
    static let shared = HapticManager()
    
    private let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGenerator = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionGenerator = UISelectionFeedbackGenerator()
    private let notificationGenerator = UINotificationFeedbackGenerator()
    
    private init() {
        // 准备所有生成器
        prepare()
    }
    
    // 准备生成器（在应用启动时调用）
    func prepare() {
        lightGenerator.prepare()
        mediumGenerator.prepare()
        heavyGenerator.prepare()
        selectionGenerator.prepare()
        notificationGenerator.prepare()
    }
    
    // MARK: - 轻触反馈
    func light() {
        lightGenerator.impactOccurred()
    }
    
    // MARK: - 中等反馈
    func medium() {
        mediumGenerator.impactOccurred()
    }
    
    // MARK: - 重度反馈
    func heavy() {
        heavyGenerator.impactOccurred()
    }
    
    // MARK: - 选择反馈
    func selection() {
        selectionGenerator.selectionChanged()
    }
    
    // MARK: - 通知反馈
    func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        notificationGenerator.notificationOccurred(type)
    }
    
    // MARK: - 成功反馈
    func success() {
        notification(.success)
    }
    
    // MARK: - 警告反馈
    func warning() {
        notification(.warning)
    }
    
    // MARK: - 错误反馈
    func error() {
        notification(.error)
    }
    
    // MARK: - 自定义强度反馈
    func impact(intensity: CGFloat) {
        lightGenerator.impactOccurred(intensity: intensity)
    }
}

// MARK: - SwiftUI View 扩展
extension View {
    // 添加触觉反馈的按钮修饰器
    func hapticFeedback(_ style: HapticStyle = .light) -> some View {
        self.onTapGesture {
            switch style {
            case .light:
                HapticManager.shared.light()
            case .medium:
                HapticManager.shared.medium()
            case .heavy:
                HapticManager.shared.heavy()
            case .selection:
                HapticManager.shared.selection()
            case .success:
                HapticManager.shared.success()
            case .warning:
                HapticManager.shared.warning()
            case .error:
                HapticManager.shared.error()
            }
        }
    }
}

// MARK: - 触觉样式枚举
enum HapticStyle {
    case light
    case medium
    case heavy
    case selection
    case success
    case warning
    case error
}

// MARK: - 按钮触觉反馈组件
struct HapticButton<Label: View>: View {
    let action: () -> Void
    let hapticStyle: HapticStyle
    let label: () -> Label
    
    init(
        hapticStyle: HapticStyle = .light,
        @ViewBuilder label: @escaping () -> Label,
        action: @escaping () -> Void
    ) {
        self.hapticStyle = hapticStyle
        self.label = label
        self.action = action
    }
    
    var body: some View {
        Button(action: {
            // 触觉反馈
            switch hapticStyle {
            case .light:
                HapticManager.shared.light()
            case .medium:
                HapticManager.shared.medium()
            case .heavy:
                HapticManager.shared.heavy()
            case .selection:
                HapticManager.shared.selection()
            case .success:
                HapticManager.shared.success()
            case .warning:
                HapticManager.shared.warning()
            case .error:
                HapticManager.shared.error()
            }
            action()
        }) {
            label()
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 使用示例
struct HapticExamples: View {
    var body: some View {
        VStack(spacing: 20) {
            HapticButton(hapticStyle: .light) {
                Text("轻触反馈")
            }
            
            HapticButton(hapticStyle: .medium) {
                Text("中等反馈")
            }
            
            HapticButton(hapticStyle: .success) {
                Text("成功反馈")
            }
            
            HapticButton(hapticStyle: .error) {
                Text("错误反馈")
            }
        }
        .onAppear {
            // 准备触觉反馈（在视图出现时）
            HapticManager.shared.prepare()
        }
    }
}

#Preview {
    HapticExamples()
}
