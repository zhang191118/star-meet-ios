import Foundation
import os.log
import UIKit

// MARK: - 崩溃收集管理器
class CrashReporter {
    static let shared = CrashReporter()

    private let logger = Logger(subsystem: "com.starmeet.app", category: "CrashReporter")
    private var isEnabled = false

    // 崩溃日志存储路径
    private var crashLogDirectory: URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let crashPath = documentsPath.appendingPathComponent("CrashLogs", isDirectory: true)

        if !FileManager.default.fileExists(atPath: crashPath.path) {
            try? FileManager.default.createDirectory(at: crashPath, withIntermediateDirectories: true)
        }

        return crashPath
    }

    private init() {}

    // MARK: - 启动崩溃收集

    /// 初始化并启动崩溃收集
    func start() {
        guard !isEnabled else { return }

        isEnabled = true
        logger.info("Crash reporter started")

        // 捕获 Objective-C 异常
        NSSetUncaughtExceptionHandler { exception in
            CrashReporter.shared.handleException(exception)
        }
    }

    /// 停止崩溃收集
    func stop() {
        guard isEnabled else { return }

        isEnabled = false
        NSSetUncaughtExceptionHandler(nil)
        logger.info("Crash reporter stopped")
    }

    // MARK: - 崩溃处理

    private func handleException(_ exception: NSException) {
        let crashInfo = CrashInfo(
            type: .exception,
            reason: exception.reason ?? "Unknown",
            stackTrace: exception.callStackSymbols,
            timestamp: Date()
        )

        saveCrashLog(crashInfo)
        logger.error("Uncaught exception: \(crashInfo.reason)")

        // 延迟退出以确保日志写入
        Thread.sleep(forTimeInterval: 2)
    }

    // MARK: - 日志保存

    private func saveCrashLog(_ crashInfo: CrashInfo) {
        let fileName = "crash_\(Int(crashInfo.timestamp.timeIntervalSince1970)).json"
        let fileURL = crashLogDirectory.appendingPathComponent(fileName)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted

        do {
            let data = try encoder.encode(crashInfo)
            try data.write(to: fileURL)
            logger.info("Crash log saved: \(fileName)")
        } catch {
            logger.error("Failed to save crash log: \(error.localizedDescription)")
        }
    }

    // MARK: - 获取未发送的崩溃日志

    func getPendingCrashLogs() -> [CrashInfo] {
        var crashLogs: [CrashInfo] = []

        do {
            let files = try FileManager.default.contentsOfDirectory(at: crashLogDirectory, includingPropertiesForKeys: nil)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601

            for file in files where file.pathExtension == "json" {
                if let data = try? Data(contentsOf: file),
                   let crashInfo = try? decoder.decode(CrashInfo.self, from: data) {
                    crashLogs.append(crashInfo)
                }
            }
        } catch {
            logger.error("Failed to read crash logs: \(error.localizedDescription)")
        }

        return crashLogs
    }

    /// 删除已处理的崩溃日志
    func clearCrashLogs() {
        do {
            let files = try FileManager.default.contentsOfDirectory(at: crashLogDirectory, includingPropertiesForKeys: nil)
            for file in files {
                try? FileManager.default.removeItem(at: file)
            }
            logger.info("All crash logs cleared")
        } catch {
            logger.error("Failed to clear crash logs: \(error.localizedDescription)")
        }
    }

    /// 删除特定的崩溃日志
    func deleteCrashLog(timestamp: Date) {
        let fileName = "crash_\(Int(timestamp.timeIntervalSince1970)).json"
        let fileURL = crashLogDirectory.appendingPathComponent(fileName)

        try? FileManager.default.removeItem(at: fileURL)
    }

    // MARK: - 上报崩溃（实际项目中应该发送到服务器）

    /// 上报所有未发送的崩溃日志
    func reportPendingCrashes(completion: @escaping (Bool) -> Void) {
        let crashes = getPendingCrashLogs()

        guard !crashes.isEmpty else {
            completion(true)
            return
        }

        // 实际项目中，这里应该调用 API 上报崩溃
        // 暂时只打印日志
        for crash in crashes {
            logger.info("Would report crash: \(crash.reason)")
        }

        // 模拟上报成功后删除日志
        clearCrashLogs()
        completion(true)
    }
}

// MARK: - 崩溃信息模型
struct CrashInfo: Codable {
    let type: CrashType
    let reason: String
    let stackTrace: [String]
    let timestamp: Date
    let appVersion: String
    let buildNumber: String
    let deviceModel: String
    let osVersion: String

    init(type: CrashType, reason: String, stackTrace: [String], timestamp: Date) {
        self.type = type
        self.reason = reason
        self.stackTrace = stackTrace
        self.timestamp = timestamp

        // 设备信息
        self.appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
        self.buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "Unknown"
        self.deviceModel = UIDevice.current.model
        self.osVersion = UIDevice.current.systemVersion
    }
}

enum CrashType: String, Codable {
    case exception
    case signal

    var displayName: String {
        switch self {
        case .exception:
            return "Exception"
        case .signal:
            return "Signal"
        }
    }
}

// MARK: - App 启动时初始化
extension CrashReporter {
    /// 在 App 启动时调用
    static func initialize() {
        // 检查是否有上次崩溃未处理
        let pendingCrashes = shared.getPendingCrashLogs()
        if !pendingCrashes.isEmpty {
            // 可以选择立即上报或等待下次启动
            shared.reportPendingCrashes { success in
                if success {
                    print("Previous crash reports uploaded")
                }
            }
        }

        // 启动崩溃收集
        shared.start()
    }
}
