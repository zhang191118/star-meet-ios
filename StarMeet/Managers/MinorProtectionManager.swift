import Foundation
import Combine

class MinorProtectionManager: ObservableObject {
    static let shared = MinorProtectionManager()
    
    @Published var isMinorModeEnabled: Bool = false
    @Published var remainingDailyTime: TimeInterval = 3600 // 1 hour default
    @Published var isCurfewActive: Bool = false
    
    // Computed properties for ChatView compatibility
    var maxDailyUsageSeconds: TimeInterval = 3600
    
    var dailyUsageSeconds: TimeInterval {
        return maxDailyUsageSeconds - remainingDailyTime
    }
    
    var isUsageLimitExceeded: Bool {
        return remainingDailyTime <= 0
    }
    
    var isCurfewTime: Bool {
        return isCurfewActive
    }
    
    var shouldRestrictAccess: Bool {
        return isMinorModeEnabled && (isCurfewActive || remainingDailyTime <= 0)
    }
    
    var restrictionReason: String? {
        return getRestrictionReason()
    }
    
    private var timer: Timer?
    private let curfewStartHour = 22
    private let curfewEndHour = 6
    
    private init() {
        checkCurfew()
        startTimer()
    }
    
    func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.checkCurfew()
            self?.updateUsageTime()
        }
    }
    
    private func checkCurfew() {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= curfewStartHour || hour < curfewEndHour {
            isCurfewActive = true
        } else {
            isCurfewActive = false
        }
    }
    
    private func updateUsageTime() {
        if isMinorModeEnabled && !isCurfewActive {
            if remainingDailyTime > 0 {
                remainingDailyTime -= 60
            }
        }
    }
    
    func canChat() -> Bool {
        if !isMinorModeEnabled { return true }
        if isCurfewActive { return false }
        if remainingDailyTime <= 0 { return false }
        return true
    }
    
    func getRestrictionReason() -> String? {
        if !isMinorModeEnabled { return nil }
        if isCurfewActive { return "宵禁时间 (22:00 - 06:00)，请休息吧" }
        if remainingDailyTime <= 0 { return "今日使用时长已耗尽" }
        return nil
    }
}
