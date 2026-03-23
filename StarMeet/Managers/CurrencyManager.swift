import SwiftUI
import Foundation

// MARK: - Currency Models
enum CurrencyType: String, Codable {
    case star = "star"   // 星星 - 基础货币
    case moon = "moon"   // 月亮 - 抽卡货币
    case sun = "sun"     // 太阳 - 高级货币
    
    var displayName: String {
        switch self {
        case .star: return "星星"
        case .moon: return "月亮"
        case .sun: return "太阳"
        }
    }
    
    var icon: String {
        switch self {
        case .star: return "star.fill"
        case .moon: return "moon.fill"
        case .sun: return "sun.max.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .star: return Color(hex: "FFD700")
        case .moon: return Color(hex: "8B5CF6")
        case .sun: return Color(hex: "F97316")
        }
    }
}

struct UserCurrency: Codable, Identifiable {
    let id: String
    let userID: String
    let currency: CurrencyType
    var balance: Int64
    
    enum CodingKeys: String, CodingKey {
        case id, userID = "user_id", currency, balance
    }
}

struct CurrencyTransaction: Codable, Identifiable {
    let id: String
    let userID: String
    let currency: CurrencyType
    let amount: Int64
    let type: String
    let relatedID: String?
    let description: String?
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id, userID = "user_id", currency, amount, type
        case relatedID = "related_id", description, createdAt = "created_at"
    }
}

struct RechargePackage: Codable, Identifiable {
    let id: String
    let packageID: String
    let name: String
    let description: String?
    let currency: CurrencyType
    let amount: Int64
    let price: Double
    let isActive: Bool
    let sortOrder: Int
    
    enum CodingKeys: String, CodingKey {
        case id, packageID = "package_id", name, description, currency, amount, price
        case isActive = "is_active", sortOrder = "sort_order"
    }
}

// MARK: - Currency Manager
class CurrencyManager: ObservableObject {
    static let shared = CurrencyManager()
    
    @Published var starBalance: Int64 = 0
    @Published var moonBalance: Int64 = 0
    @Published var sunBalance: Int64 = 0
    @Published var isLoading = false
    @Published var packages: [RechargePackage] = []
    @Published var transactions: [CurrencyTransaction] = []
    @Published var error: String?
    
    private let apiClient = APIClient.shared
    
    private init() {}
    
    func loadBalance() {
        isLoading = true
        error = nil
        
        apiClient.request(endpoint: "/api/v1/currency/balance") { [weak self] (result: Result<[String: Int64], APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let data):
                    self?.starBalance = data["star"] ?? 0
                    self?.moonBalance = data["moon"] ?? 0
                    self?.sunBalance = data["sun"] ?? 0
                case .failure(let err):
                    self?.error = err.localizedDescription
                }
            }
        }
    }
    
    func loadPackages() {
        isLoading = true
        error = nil
        
        apiClient.request(endpoint: "/api/v1/currency/packages") { [weak self] (result: Result<[RechargePackage], APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let data):
                    self?.packages = data
                case .failure(let err):
                    self?.error = err.localizedDescription
                }
            }
        }
    }
    
    func recharge(package: RechargePackage, completion: @escaping (Bool) -> Void) {
        isLoading = true
        error = nil
        
        let body: [String: Any] = ["package_id": package.packageID]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            isLoading = false
            completion(false)
            return
        }
        
        apiClient.request(endpoint: "/api/v1/currency/recharge", method: "POST", body: data) { [weak self] (result: Result<RechargeResponse, APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let response):
                    self?.starBalance = response.balance["star"] ?? self?.starBalance ?? 0
                    self?.moonBalance = response.balance["moon"] ?? self?.moonBalance ?? 0
                    self?.sunBalance = response.balance["sun"] ?? self?.sunBalance ?? 0
                    completion(true)
                case .failure(let err):
                    self?.error = err.localizedDescription
                    completion(false)
                }
            }
        }
    }
}

struct RechargeResponse: Codable {
    let balance: [String: Int64]
}
