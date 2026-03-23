import SwiftUI

// MARK: - 全局主题包装器
// 使用此视图包装器让所有子视图自动适应主题
struct RomanticThemeWrapper<Content: View>: View {
    @StateObject private var themeManager = ThemeManager.shared
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .preferredColorScheme(themeManager.isDarkMode ? .dark : .light)
            .environment(\.colorScheme, themeManager.isDarkMode ? .dark : .light)
    }
}

// MARK: - 全局主题视图修饰器
extension View {
    func romanticTheme() -> some View {
        self.modifier(RomanticThemeModifier())
    }
}

struct RomanticThemeModifier: ViewModifier {
    @StateObject private var themeManager = ThemeManager.shared
    
    func body(content: Content) -> some View {
        content
            .preferredColorScheme(themeManager.isDarkMode ? .dark : .light)
    }
}

// MARK: - 主题感知的背景色
struct ThemedBackground: View {
    @StateObject private var themeManager = ThemeManager.shared
    
    var body: some View {
        Group {
            if themeManager.isDarkMode {
                themeManager.currentBackgroundGradient
            } else {
                Color(UIColor.systemBackground)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 主题感知的内容背景
struct ThemedCard<Content: View>: View {
    @StateObject private var themeManager = ThemeManager.shared
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .background(Color(UIColor.systemBackground))
            .cornerRadius(12)
    }
}
