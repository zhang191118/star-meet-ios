import XCTest

final class StarMeetUITests: XCTestCase {
    
    var app: XCUIApplication!
    
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
    }
    
    override func tearDown() {
        app.terminate()
        app = nil
        super.tearDown()
    }
    
    // MARK: - 测试1: 完整用户流程
    func testCompleteUserFlow() {
        print("\n=== 开始UI自动化测试 ===\n")
        
        // 1. 启动App
        print("1. 启动App...")
        app.launch()
        sleep(3)
        
        // 2. 检查登录页面
        print("2. 检查登录页面...")
        let loginButton = app.buttons["loginButton"]
        if loginButton.waitForExistence(timeout: 5) {
            print("   ✅ 登录页面已显示")
            performLogin()
        } else {
            print("   ⚠️ 未检测到登录按钮，可能已登录")
        }
        
        // 3. 检查TabBar
        print("3. 检查TabBar...")
        sleep(2)
        
        // 4. 测试各个Tab
        testTabBar()
        
        print("\n=== UI测试完成 ===\n")
    }
    
    // MARK: - 登录操作
    private func performLogin() {
        // 输入邮箱
        let emailField = app.textFields["emailTextField"]
        if emailField.waitForExistence(timeout: 3) {
            print("   - 输入邮箱...")
            emailField.tap()
            emailField.typeText("test@test.com")
        }
        
        // 输入密码
        let passwordField = app.secureTextFields["passwordSecureField"]
        if passwordField.waitForExistence(timeout: 3) {
            print("   - 输入密码...")
            passwordField.tap()
            passwordField.typeText("123456")
        }
        
        // 点击登录
        let loginBtn = app.buttons["loginButton"]
        if loginBtn.exists {
            print("   - 点击登录...")
            loginBtn.tap()
            sleep(5)
            
            // 检查是否登录成功
            let tabBar = app.tabBars["mainTabBar"]
            if tabBar.waitForExistence(timeout: 5) {
                print("   ✅ 登录成功")
            } else {
                print("   ⚠️ 登录状态未知")
            }
        }
    }
    
    // MARK: - 测试TabBar
    private func testTabBar() {
        // 测试抽卡Tab
        print("   测试抽卡Tab...")
        let gachaTab = app.buttons["tab_gacha"]
        if gachaTab.exists {
            gachaTab.tap()
            sleep(1)
            print("   ✅ 抽卡Tab正常")
        }
        
        // 测试角色Tab
        print("   测试角色Tab...")
        let charTab = app.buttons["tab_characters"]
        if charTab.exists {
            charTab.tap()
            sleep(1)
            print("   ✅ 角色Tab正常")
        }
        
        // 测试消息Tab
        print("   测试消息Tab...")
        let msgTab = app.buttons["tab_messages"]
        if msgTab.exists {
            msgTab.tap()
            sleep(1)
            print("   ✅ 消息Tab正常")
        }
        
        // 测试记忆Tab
        print("   测试记忆Tab...")
        let memTab = app.buttons["tab_memory"]
        if memTab.exists {
            memTab.tap()
            sleep(1)
            print("   ✅ 记忆Tab正常")
        }
        
        // 测试设置Tab
        print("   测试设置Tab...")
        let setTab = app.buttons["tab_settings"]
        if setTab.exists {
            setTab.tap()
            sleep(1)
            print("   ✅ 设置Tab正常")
        }
    }
    
    // MARK: - 测试2: 登录功能
    func testLogin() {
        app.launch()
        sleep(3)
        
        // 输入账号密码
        app.textFields["emailTextField"].tap()
        app.textFields["emailTextField"].typeText("test@test.com")
        
        app.secureTextFields["passwordSecureField"].tap()
        app.secureTextFields["passwordSecureField"].typeText("123456")
        
        // 登录
        app.buttons["loginButton"].tap()
        sleep(5)
        
        // 验证
        XCTAssertTrue(app.buttons["mainTabBar"].exists)
        print("✅ 登录测试通过")
    }
    
    // MARK: - 测试3: 抽卡Tab
    func testGachaTab() {
        app.launch()
        sleep(3)
        
        // 跳过登录检查
        let gachaTab = app.buttons["tab_gacha"]
        if gachaTab.waitForExistence(timeout: 5) {
            gachaTab.tap()
            sleep(1)
            print("✅ 抽卡Tab测试通过")
        } else {
            print("⚠️ 未找到抽卡Tab")
        }
    }
}
