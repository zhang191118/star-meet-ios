# SwiftUI Accessibility 配置指南

为了让 UI Test 能够识别 UI 元素，需要为每个 View 添加 `accessibilityIdentifier`。

## 需要添加 Identifier 的组件

### 1. 登录页面
```swift
// LoginView.swift
TextField("手机号", text: $phone)
    .accessibilityIdentifier("phoneTextField")

SecureField("密码", text: $password)
    .accessibilityIdentifier("passwordTextField")

Button("登录") { }
    .accessibilityIdentifier("loginButton")
```

### 2. 首页 TabBar
```swift
TabView {
    HomeView()
        .tabItem { Label("首页", systemImage: "house") }
        .accessibilityIdentifier("tab_home")
    
    GachaView()
        .tabItem { Label("抽卡", systemImage: "star") }
        .accessibilityIdentifier("tab_gacha")
    
    MessageView()
        .tabItem { Label("消息", systemImage: "message") }
        .accessibilityIdentifier("tab_message")
    
    ProfileView()
        .tabItem { Label("我的", systemImage: "person") }
        .accessibilityIdentifier("tab_profile")
}
.accessibilityIdentifier("mainTabBar")
```

### 3. 角色列表
```swift
LazyVGrid(columns: grid, spacing: 16) {
    ForEach(characters) { character in
        CharacterCard(character: character)
            .accessibilityIdentifier("character_\(character.id)")
    }
}
.accessibilityIdentifier("characterList")
```

### 4. 抽卡页面
```swift
Button("单抽") { }
    .accessibilityIdentifier("singleGacha")

Button("十连抽") { }
    .accessibilityIdentifier("tenGacha")
```

### 5. 聊天页面
```swift
TextField("发送消息", text: $messageText)
    .accessibilityIdentifier("chatInputField")

Button("发送") { }
    .accessibilityIdentifier("sendButton")
```

### 6. 个人中心
```
ScrollView {
    VStack {
        ProfileHeaderView()
            .accessibilityIdentifier("profileHeader")
        
        SettingsListView()
            .accessibilityIdentifier("settingsList")
    }
}
.accessibilityIdentifier("profileView")
```

## 快速批量添加脚本

```bash
# 在项目中搜索需要添加的组件
grep -rn "TextField\|SecureField\|Button\|TabItem\|NavigationLink" --include="*.swift" Views/
```

## 测试时使用

```swift
// 在 XCTest 中
let phoneField = app.textFields["phoneTextField"]
XCTAssertTrue(phoneField.exists)

let loginButton = app.buttons["loginButton"]
loginButton.tap()
```

