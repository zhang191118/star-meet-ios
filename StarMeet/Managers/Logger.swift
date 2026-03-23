import Foundation
import os.log

// MARK: - 日志管理器
struct Logger {
    // 日志分类
    static let api = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "API")
    static let database = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "Database")
    static let network = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "Network")
    static let audio = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "Audio")
    static let video = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "Video")
    static let cache = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "Cache")
    static let general = os.Logger(subsystem: Bundle.main.bundleIdentifier ?? "StarMeet", category: "General")
    
    #if DEBUG
    // Debug模式：打印到控制台
    static func debug(_ message: String, category: Logger = .general) {
        category.debug("\(message)")
    }
    
    static func info(_ message: String, category: Logger = .general) {
        category.info("\(message)")
    }
    
    static func error(_ message: String, category: Logger = .general) {
        category.error("\(message)")
    }
    
    static func fault(_ message: String, category: Logger = .general) {
        category.fault("\(message)")
    }
    #else
    // Release模式：不打印
    static func debug(_ message: String, category: Logger = .general) {}
    static func info(_ message: String, category: Logger = .general) {}
    static func error(_ message: String, category: Logger = .general) {}
    static func fault(_ message: String, category: Logger = .general) {}
    #endif
}

// 便捷方法
extension Logger {
    static var api: os.Logger { Logger.api }
    static var database: osLogger { Logger.database }
    static var network: os.Logger { Logger.network }
    static var audio: os.Logger { Logger.audio }
    static var video: os.Logger { Logger.video }
    static var cache: os.Logger { Logger.cache }
}
