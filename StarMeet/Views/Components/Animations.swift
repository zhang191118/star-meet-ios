import SwiftUI

// MARK: - 极简动画

// 骨架屏占位符 - 仅加载时使用
struct SkeletonPlaceholder: View {
    var body: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.2))
    }
}
