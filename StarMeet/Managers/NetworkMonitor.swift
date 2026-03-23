import Foundation
import Network

// MARK: - 网络状态监控
class NetworkMonitor: ObservableObject {
    static let shared = NetworkMonitor()

    @Published var isConnected = true
    @Published var connectionType: ConnectionType = .unknown

    enum ConnectionType {
        case wifi
        case cellular
        case ethernet
        case unknown
    }

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")

    private init() {
        startMonitoring()
    }

    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isConnected = path.status == .satisfied

                if path.usesInterfaceType(.wifi) {
                    self?.connectionType = .wifi
                } else if path.usesInterfaceType(.cellular) {
                    self?.connectionType = .cellular
                } else if path.usesInterfaceType(.wiredEthernet) {
                    self?.connectionType = .ethernet
                } else {
                    self?.connectionType = .unknown
                }
            }
        }
        monitor.start(queue: queue)
    }

    func stopMonitoring() {
        monitor.cancel()
    }
}

// MARK: - 网络请求重试管理器
class NetworkRetryManager {
    static let shared = NetworkRetryManager()

    private let maxRetries = 3
    private let retryDelay: TimeInterval = 1.0

    func retry<T>(
        maxAttempts: Int = 3,
        delay: TimeInterval = 1.0,
        operation: @escaping () async throws -> T
    ) async throws -> T {
        var lastError: Error?

        for attempt in 1...maxAttempts {
            do {
                return try await operation()
            } catch {
                lastError = error

                if attempt < maxAttempts {
                    // 指数退避
                    let waitTime = delay * pow(2, Double(attempt - 1))
                    try await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
                }
            }
        }

        throw lastError ?? NetworkError.unknown
    }
}

// MARK: - 网络错误
enum NetworkError: Error, LocalizedError {
    case noConnection
    case timeout
    case serverError(Int)
    case decodingError
    case unknown

    var errorDescription: String? {
        switch self {
        case .noConnection:
            return "网络连接不可用"
        case .timeout:
            return "请求超时"
        case .serverError(let code):
            return "服务器错误: \(code)"
        case .decodingError:
            return "数据解析失败"
        case .unknown:
            return "未知错误"
        }
    }
}
