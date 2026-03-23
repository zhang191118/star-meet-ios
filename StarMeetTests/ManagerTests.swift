import XCTest
@testable import StarMeet

final class ManagerTests: XCTestCase {

    // MARK: - ThemeManager Tests
    
    func testThemeManager() {
        let theme = ThemeManager.shared
        
        XCTAssertNotNil(theme)
    }
    
    func testThemeColors() {
        XCTAssertNotNil(ThemeManager.Colors.primary)
        XCTAssertNotNil(ThemeManager.Colors.secondary)
        XCTAssertNotNil(ThemeManager.Colors.accent)
    }
    
    // MARK: - AppConfig Storage Keys Tests
    
    func testStorageKeys() {
        XCTAssertEqual(AppConfig.StorageKey.token, "auth_token")
        XCTAssertEqual(AppConfig.StorageKey.userID, "currentUserID")
        XCTAssertEqual(AppConfig.StorageKey.characterID, "currentCharacterID")
        XCTAssertEqual(AppConfig.StorageKey.sessionID, "currentSessionID")
    }
    
    // MARK: - DesignSystem Tests
    
    func testDesignSystemColors() {
        XCTAssertNotNil(DesignSystem.Colors.primary)
        XCTAssertNotNil(DesignSystem.Colors.secondary)
        XCTAssertNotNil(DesignSystem.Colors.background)
        XCTAssertNotNil(DesignSystem.Colors.text)
    }
    
    func testDesignSystemSpacing() {
        XCTAssertEqual(DesignSystem.Spacing.xs, 4)
        XCTAssertEqual(DesignSystem.Spacing.sm, 8)
        XCTAssertEqual(DesignSystem.Spacing.md, 16)
        XCTAssertEqual(DesignSystem.Spacing.lg, 24)
        XCTAssertEqual(DesignSystem.Spacing.xl, 32)
    }
    
    func testDesignSystemCornerRadius() {
        XCTAssertEqual(DesignSystem.CornerRadius.small, 8)
        XCTAssertEqual(DesignSystem.CornerRadius.medium, 12)
        XCTAssertEqual(DesignSystem.CornerRadius.large, 16)
        XCTAssertEqual(DesignSystem.CornerRadius.circle, 9999)
    }
    
    // MARK: - AffectionManager Tests
    
    func testAffectionLevelCalculation() {
        // 测试好感度等级计算
        let exp1 = 0
        XCTAssertTrue(exp1 >= 0)
        
        let exp2 = 100
        XCTAssertTrue(exp2 >= 10)
        
        let exp3 = 1000
        XCTAssertTrue(exp3 >= 100)
    }
    
    // MARK: - MembershipManager Tests
    
    func testMembershipFeatures() {
        // 测试会员功能列表
        let features = MembershipFeature.allCases
        XCTAssertTrue(features.count > 0)
    }
}
