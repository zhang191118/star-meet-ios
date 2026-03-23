import SwiftUI

// MARK: - 便捷动画扩展
extension View {
    /// 添加弹跳效果
    func addBounceEffect() -> some View {
        self.modifier(BounceEffectWrapper())
    }
    
    /// 添加脉冲效果
    func addPulseEffect(color: Color = DesignSystem.Colors.primary) -> some View {
        self.modifier(PulseEffectWrapper(color: color))
    }
    
    /// 添加闪烁效果
    func addShimmerEffect() -> some View {
        self.modifier(ShimmerEffectWrapper())
    }
    
    /// 摇一摇效果
    func addShakeEffect(trigger: Bool) -> some View {
        self.modifier(ShakeEffectWrapper(trigger: trigger))
    }
    
    /// 渐显进入
    func addFadeIn(delay: Double = 0) -> some View {
        self.modifier(FadeInEffectWrapper(delay: delay))
    }
    
    /// 缩放进入
    func addScaleIn(delay: Double = 0) -> some View {
        self.modifier(ScaleInEffectWrapper(delay: delay))
    }
    
    /// 滑动进入
    func addSlideIn(from edge: SlideDirection, delay: Double = 0) -> some View {
        self.modifier(SlideInEffectWrapper(edge: edge, delay: delay))
    }
    
    enum SlideDirection {
        case top, bottom, leading, trailing
    }
}

// MARK: - 包装器视图
struct BounceEffectWrapper: ViewModifier {
    @State private var isAnimating = false
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(isAnimating ? 1.05 : 1.0)
            .animation(
                .spring(response: 0.3, dampingFraction: 0.5).repeatForever(autoreverses: true),
                value: isAnimating
            )
            .onAppear { isAnimating = true }
    }
}

struct PulseEffectWrapper: ViewModifier {
    let color: Color
    @State private var isAnimating = false
    
    func body(content: Content) -> some View {
        content
            .overlay(
                Circle()
                    .stroke(color, lineWidth: 2)
                    .scaleEffect(isAnimating ? 2.0 : 1.0)
                    .opacity(isAnimating ? 0 : 0.8)
            )
            .onAppear {
                withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                    isAnimating = true
                }
            }
    }
}

struct ShimmerEffectWrapper: ViewModifier {
    @State private var phase: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geometry in
                    LinearGradient(
                        colors: [.clear, .white.opacity(0.3), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geometry.size.width * 2)
                    .offset(x: -geometry.size.width + phase * geometry.size.width * 3)
                }
            )
            .mask(content)
            .onAppear {
                withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

struct ShakeEffectWrapper: ViewModifier {
    let trigger: Bool
    @State private var shakeAmount: CGFloat = 0
    
    func body(content: Content) -> some View {
        content
            .offset(x: shakeAmount)
            .onChange(of: trigger) { _, newValue in
                if newValue {
                    withAnimation(.linear(duration: 0.5)) {
                        shakeAmount = 10
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        withAnimation(.linear(duration: 0.5)) { shakeAmount = -10 }
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        withAnimation(.linear(duration: 0.5)) { shakeAmount = 0 }
                    }
                }
            }
    }
}

struct FadeInEffectWrapper: ViewModifier {
    let delay: Double
    @State private var opacity: Double = 0
    
    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            .onAppear {
                withAnimation(.easeOut(duration: 0.5).delay(delay)) {
                    opacity = 1
                }
            }
    }
}

struct ScaleInEffectWrapper: ViewModifier {
    let delay: Double
    @State private var scale: CGFloat = 0.5
    
    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7).delay(delay)) {
                    scale = 1
                }
            }
    }
}

struct SlideInEffectWrapper: ViewModifier {
    let edge: View.SlideDirection
    let delay: Double
    @State private var offset: CGSize = .zero
    
    var initialOffset: CGSize {
        switch edge {
        case .top: return CGSize(width: 0, height: -50)
        case .bottom: return CGSize(width: 0, height: 50)
        case .leading: return CGSize(width: -50, height: 0)
        case .trailing: return CGSize(width: 50, height: 0)
        }
    }
    
    func body(content: Content) -> some View {
        content
            .offset(offset)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(delay)) {
                    offset = .zero
                }
            }
    }
}

// MARK: - 列表项动画
struct ListItemAnimation: ViewModifier {
    let index: Int
    @State private var isAppeared = false
    
    func body(content: Content) -> some View {
        content
            .opacity(isAppeared ? 1 : 0)
            .offset(y: isAppeared ? 0 : 20)
            .onAppear {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(Double(index) * 0.05)) {
                    isAppeared = true
                }
            }
    }
}

extension View {
    func listItemAnimation(index: Int) -> some View {
        modifier(ListItemAnimation(index: index))
    }
}
