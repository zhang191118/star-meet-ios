import SwiftUI

// MARK: - 自定义导航视图包装器
struct NavigationContainer<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        NavigationView {
            content
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - 页面过渡动画 Modifier
struct PageTransitionModifier: ViewModifier {
    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.95

    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            .scaleEffect(scale)
            .onAppear {
                withAnimation(DesignSystem.Animation.standard) {
                    opacity = 1
                    scale = 1
                }
            }
    }
}

extension View {
    func pageTransition() -> some View {
        modifier(PageTransitionModifier())
    }
}

// MARK: - 滑动手势视图修饰器
struct SwipeToDismissModifier: ViewModifier {
    let onDismiss: () -> Void
    @State private var offset: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(y: offset)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if value.translation.height > 0 {
                            offset = value.translation.height * 0.3
                        }
                    }
                    .onEnded { value in
                        if value.translation.height > 100 {
                            onDismiss()
                        } else {
                            withAnimation(DesignSystem.Animation.standard) {
                                offset = 0
                            }
                        }
                    }
            )
    }
}

extension View {
    func swipeToDismiss(onDismiss: @escaping () -> Void) -> some View {
        modifier(SwipeToDismissModifier(onDismiss: onDismiss))
    }
}

// MARK: - 共享元素过渡 ID
struct HeroTransitionKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

extension EnvironmentValues {
    var heroTransitionID: String? {
        get { self[HeroTransitionKey.self] }
        set { self[HeroTransitionKey.self] = newValue }
    }
}

extension View {
    func heroTransition(_ id: String) -> some View {
        environment(\.heroTransitionID, id)
    }
}
