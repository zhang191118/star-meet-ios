import SwiftUI

// MARK: - 浪漫主题枚举
enum RomanticTheme: String, CaseIterable, Identifiable {
    case romantic = "romantic"      // 粉紫浪漫
    case starlight = "starlight"    // 星空之夜
    case sunrise = "sunrise"         // 晨曦温暖
    case sunset = "sunset"           // 暮光浪漫
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .romantic: return "浪漫紫"
        case .starlight: return "星空夜"
        case .sunrise: return "晨曦"
        case .sunset: return "暮光"
        }
    }
    
    var icon: String {
        switch self {
        case .romantic: return "heart.fill"
        case .starlight: return "star.fill"
        case .sunrise: return "sun.max.fill"
        case .sunset: return "sunset.fill"
        }
    }
}

// MARK: - 主题管理器
class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    // 当前主题
    @AppStorage("selectedTheme") var selectedTheme: String = RomanticTheme.romantic.rawValue {
        didSet {
            applyTheme()
        }
    }
    
    // 深色模式开关（可选启用）
    @AppStorage("isDarkMode") var isDarkMode: Bool = false {
        didSet {
            applyTheme()
        }
    }
    
    // 计算属性：当前主题
    var currentTheme: RomanticTheme {
        RomanticTheme(rawValue: selectedTheme) ?? .romantic
    }
    
    // 背景渐变色（浅色）
    var backgroundGradientLight: LinearGradient {
        switch currentTheme {
        case .romantic:
            return LinearGradient(
                colors: [Color(hex: "FFF5F7"), Color(hex: "FDF2F8"), Color(hex: "FAE8F6")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .starlight:
            return LinearGradient(
                colors: [Color(hex: "E0F2FE"), Color(hex: "DBEAFE"), Color(hex: "EEF2FF")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunrise:
            return LinearGradient(
                colors: [Color(hex: "FFF7ED"), Color(hex: "FFEDD5"), Color(hex: "FEF3C7")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunset:
            return LinearGradient(
                colors: [Color(hex: "FEF2F2"), Color(hex: "FEE2E2"), Color(hex: "FECDD3")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    // 背景渐变色（深色）
    var backgroundGradientDark: LinearGradient {
        switch currentTheme {
        case .romantic:
            return LinearGradient(
                colors: [Color(hex: "1E1B4B"), Color(hex: "312E81"), Color(hex: "4C1D95")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .starlight:
            return LinearGradient(
                colors: [Color(hex: "0F172A"), Color(hex: "1E3A8A"), Color(hex: "1E40AF")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunrise:
            return LinearGradient(
                colors: [Color(hex: "1C1917"), Color(hex: "292524"), Color(hex: "44403C")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunset:
            return LinearGradient(
                colors: [Color(hex: "1C1917"), Color(hex: "451A03"), Color(hex: "78350F")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    // 主强调色（浅色）
    var primaryColorLight: Color {
        switch currentTheme {
        case .romantic: return Color(hex: "EC4899")
        case .starlight: return Color(hex: "3B82F6")
        case .sunrise: return Color(hex: "F97316")
        case .sunset: return Color(hex: "EF4444")
        }
    }
    
    // 主强调色（深色）
    var primaryColorDark: Color {
        switch currentTheme {
        case .romantic: return Color(hex: "F472B6")
        case .starlight: return Color(hex: "60A5FA")
        case .sunrise: return Color(hex: "FB923C")
        case .sunset: return Color(hex: "F87171")
        }
    }
    
    // 卡片背景色（浅色）
    var cardBackgroundLight: Color {
        Color.white.opacity(0.9)
    }
    
    // 卡片背景色（深色）
    var cardBackgroundDark: Color {
        Color.white.opacity(0.1)
    }
    
    // 当前背景渐变
    var currentBackgroundGradient: LinearGradient {
        isDarkMode ? backgroundGradientDark : backgroundGradientLight
    }
    
    // 当前主色
    var currentPrimaryColor: Color {
        isDarkMode ? primaryColorDark : primaryColorLight
    }
    
    // 当前卡片背景
    var currentCardBackground: Color {
        isDarkMode ? cardBackgroundDark : cardBackgroundLight
    }
    
    private init() {
        applyTheme()
    }
    
    private func applyTheme() {
        // 更新UIKit主题 - 使用UIWindowScene (iOS 15+)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            windowScene.windows.first?.overrideUserInterfaceStyle = isDarkMode ? .dark : .light
        }
    }
    
    func setTheme(_ theme: RomanticTheme) {
        withAnimation(.easeInOut(duration: 0.3)) {
            selectedTheme = theme.rawValue
        }
    }
    
    func toggleDarkMode() {
        withAnimation(.easeInOut(duration: 0.3)) {
            isDarkMode.toggle()
        }
    }
}

// MARK: - 浪漫主题切换器视图
struct ThemeSwitcherView: View {
    @StateObject private var themeManager = ThemeManager.shared
    
    var body: some View {
        VStack(spacing: 20) {
            // 主题选择
            Text("选择主题")
                .font(.headline)
                .foregroundColor(.primary)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                ForEach(RomanticTheme.allCases) { theme in
                    ThemeCard(
                        theme: theme,
                        isSelected: themeManager.currentTheme == theme
                    ) {
                        themeManager.setTheme(theme)
                    }
                }
            }
            
            // 深色模式开关
            Toggle(isOn: $themeManager.isDarkMode) {
                HStack {
                    Image(systemName: themeManager.isDarkMode ? "moon.fill" : "sun.max.fill")
                        .foregroundColor(themeManager.currentPrimaryColor)
                    Text(themeManager.isDarkMode ? "深色模式" : "浅色模式")
                        .foregroundColor(.primary)
                }
            }
            .padding()
            .background(themeManager.currentCardBackground)
            .cornerRadius(16)
            .padding(.top, 10)
        }
        .padding()
    }
}

// MARK: - 主题卡片
struct ThemeCard: View {
    let theme: RomanticTheme
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                // 主题预览渐变
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(themePreviewGradient(for: theme))
                        .frame(height: 60)
                    
                    Image(systemName: theme.icon)
                        .font(.system(size: 24))
                        .foregroundColor(.white)
                }
                
                Text(theme.displayName)
                    .font(.subheadline)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundColor(isSelected ? ThemeManager.shared.currentPrimaryColor : .secondary)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(ThemeManager.shared.currentCardBackground)
                    .shadow(color: isSelected ? ThemeManager.shared.currentPrimaryColor.opacity(0.3) : .clear, radius: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? ThemeManager.shared.currentPrimaryColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func themePreviewGradient(for theme: RomanticTheme) -> LinearGradient {
        switch theme {
        case .romantic:
            return LinearGradient(
                colors: [Color(hex: "8B5CF6"), Color(hex: "EC4899"), Color(hex: "F472B6")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .starlight:
            return LinearGradient(
                colors: [Color(hex: "1E3A8A"), Color(hex: "3B82F6"), Color(hex: "60A5FA")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunrise:
            return LinearGradient(
                colors: [Color(hex: "F97316"), Color(hex: "FBBF24"), Color(hex: "FDE68A")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .sunset:
            return LinearGradient(
                colors: [Color(hex: "DC2626"), Color(hex: "EA580C"), Color(hex: "F97316")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

// MARK: - 主题预览
struct ThemePreview: View {
    @State private var isDark = false
    
    var body: some View {
        VStack(spacing: 20) {
            // 主题切换器
            ThemeSwitcherView()
        }
    }
}
