import Foundation
import UserNotifications
import UIKit

// MARK: - 推送通知服务
class PushNotificationService: NSObject, ObservableObject {
    static let shared = PushNotificationService()
    
    @Published var isAuthorized = false
    @Published var deviceToken: String?
    
    private override init() {
        super.init()
    }
    
    // MARK: - 请求推送权限
    func requestPermission(completion: @escaping (Bool) -> Void) {
        let center = UNUserNotificationCenter.current()
        
        center.requestAuthorization(options: [.alert, .badge, .sound]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
                
                if granted {
                    self?.registerForRemoteNotifications()
                }
                
                completion(granted)
            }
            
            if let error = error {
                print("推送权限请求失败: \(error)")
            }
        }
    }
    
    // MARK: - 注册远程推送
    private func registerForRemoteNotifications() {
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }
    
    // MARK: - 处理Device Token
    func handleDeviceToken(_ deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        self.deviceToken = token
        
        // 保存到服务器
        saveTokenToServer(token: token)
        
        print("Device Token: \(token)")
    }
    
    // MARK: - 保存Token到服务器
    private func saveTokenToServer(token: String) {
        guard let userID = UserDefaults.standard.string(forKey: AppConfig.StorageKey.userID) else {
            return
        }
        
        // API调用保存token
        var request = URLRequest(url: URL(string: "\(AppConfig.API.baseURL)/api/v1/user/push-token")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "user_id": userID,
            "token": token,
            "platform": "ios"
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                print("保存推送Token失败: \(error)")
            }
        }.resume()
    }
    
    // MARK: - 检查权限状态
    func checkPermissionStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }
    
    // MARK: - 发送本地通知
    func sendLocalNotification(title: String, body: String, identifier: String = "default") {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("本地通知发送失败: \(error)")
            }
        }
    }
    
    // MARK: - 定时通知 (提醒聊天)
    func scheduleChatReminder(characterName: String, delay: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = "来聊天吧"
        content.body = "\(characterName) 想你了，快去找她聊聊吧~"
        content.sound = .default
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let request = UNNotificationRequest(
            identifier: "chat_reminder_\(characterName)",
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    // MARK: - 取消所有通知
    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
    
    // MARK: - 取消特定通知
    func cancelNotification(identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}

// MARK: - AppDelegate扩展 (在AppDelegate中调用)
extension PushNotificationService {
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        handleDeviceToken(deviceToken)
    }
    
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("注册推送失败: \(error)")
    }
}
