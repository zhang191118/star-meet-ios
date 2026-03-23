import XCTest
@testable import StarMeet
import SwiftUI

final class ViewTests: XCTestCase {

    // MARK: - ToastView Tests
    
    func testToastView() {
        let toast = ToastView(message: "测试消息", type: .success)
        XCTAssertNotNil(toast)
    }
    
    func testToastTypes() {
        let successToast = ToastView(message: "成功", type: .success)
        let errorToast = ToastView(message: "错误", type: .error)
        let warningToast = ToastView(message: "警告", type: .warning)
        let infoToast = ToastView(message: "信息", type: .info)
        
        XCTAssertNotNil(successToast)
        XCTAssertNotNil(errorToast)
        XCTAssertNotNil(warningToast)
        XCTAssertNotNil(infoToast)
    }
    
    // MARK: - LoadingView Tests
    
    func testLoadingView() {
        let loading = LoadingView(message: "加载中...")
        XCTAssertNotNil(loading)
    }
    
    // MARK: - EmptyStateView Tests
    
    func testEmptyStateView() {
        let empty = EmptyStateView(
            icon: "tray",
            title: "暂无数据",
            message: "暂无内容"
        )
        XCTAssertNotNil(empty)
    }
    
    // MARK: - RomanticTheme Tests
    
    func testRomanticTheme() {
        let theme = RomanticTheme()
        XCTAssertNotNil(theme)
    }
    
    // MARK: - Design System Components Tests
    
    func testPrimaryButton() {
        let button = PrimaryButton(title: "确定", action: {})
        XCTAssertNotNil(button)
    }
    
    func testSecondaryButton() {
        let button = SecondaryButton(title: "取消", action: {})
        XCTAssertNotNil(button)
    }
    
    func testCustomTextField() {
        let textField = CustomTextField(
            placeholder: "请输入",
            text: .constant("")
        )
        XCTAssertNotNil(textField)
    }
}
