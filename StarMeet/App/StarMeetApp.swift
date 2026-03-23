import SwiftUI

// MARK: - 全局主题修饰器
struct GlobalThemeModifier: ViewModifier {
    @StateObject private var themeManager = ThemeManager.shared
    
    func body(content: Content) -> some View {
        content
            .preferredColorScheme(themeManager.isDarkMode ? .dark : .light)
    }
}

@main
struct StarMeetApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            AppRootView()
                .modifier(GlobalThemeModifier())
                .toast()
        }
    }
}
