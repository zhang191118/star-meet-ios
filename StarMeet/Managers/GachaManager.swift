import Foundation

class GachaManager: ObservableObject {
    static let shared = GachaManager()
    
    @Published var currentPool: GachaPool?
    @Published var pools: [GachaPool] = []
    @Published var ownedCharacters: [UserCharacter] = []
    @Published var gachaHistory: [UserGachaRecord] = []
    @Published var isLoading = false
    @Published var error: String?
    
    private let apiClient = APIClient.shared
    
    private init() {}
    
    func loadPools() {
        isLoading = true
        error = nil
        
        apiClient.request(endpoint: "/api/v1/gacha/pools") { [weak self] (result: Result<[GachaPool], APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let data):
                    self?.pools = data
                    self?.currentPool = data.first { $0.is_active } ?? data.first
                case .failure(let err):
                    self?.error = err.localizedDescription
                }
            }
        }
    }
    
    func loadOwnedCharacters() {
        isLoading = true
        error = nil
        
        apiClient.request(endpoint: "/api/v1/gacha/characters") { [weak self] (result: Result<[UserCharacter], APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let data):
                    self?.ownedCharacters = data
                case .failure(let err):
                    self?.error = err.localizedDescription
                }
            }
        }
    }
    
    func loadGachaHistory() {
        isLoading = true
        error = nil
        
        apiClient.request(endpoint: "/api/v1/gacha/history") { [weak self] (result: Result<[UserGachaRecord], APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let data):
                    self?.gachaHistory = data
                case .failure(let err):
                    self?.error = err.localizedDescription
                }
            }
        }
    }
    
    func drawGacha(poolId: String, count: Int = 1, completion: @escaping (GachaResult?) -> Void) {
        isLoading = true
        error = nil
        
        let body: [String: Any] = [
            "pool_id": poolId,
            "count": count
        ]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            isLoading = false
            completion(nil)
            return
        }
        
        apiClient.request(endpoint: "/api/v1/gacha/draw", method: "POST", body: data) { [weak self] (result: Result<GachaResult, APIError>) in
            DispatchQueue.main.async {
                self?.isLoading = false
                switch result {
                case .success(let gachaResult):
                    self?.gachaHistory.insert(contentsOf: gachaResult.records, at: 0)
                    for char in gachaResult.characters {
                        if let index = self?.ownedCharacters.firstIndex(where: { $0.character_id == char.character_id }) {
                            self?.ownedCharacters[index] = char
                        } else {
                            self?.ownedCharacters.append(char)
                        }
                    }
                    completion(gachaResult)
                case .failure(let err):
                    self?.error = err.localizedDescription
                    completion(nil)
                }
            }
        }
    }
    
    var singlePullPrice: Int {
        currentPool?.price ?? 160
    }
    
    var tenPullPrice: Int {
        (currentPool?.price ?? 160) * 10
    }
    
    var currentGuarantee: Int {
        let userPulls = gachaHistory.filter { $0.pool_id == currentPool?.pool_id }
        let lastSSR = userPulls.first { $0.rarity == .SSR }
        
        if let lastSSR = lastSSR {
            return (currentPool?.n_guarantee ?? 80) - (userPulls.firstIndex(where: { $0.id == lastSSR.id }).map { userPulls.count - $0 } ?? 0)
        }
        return (currentPool?.n_guarantee ?? 80) - userPulls.count % (currentPool?.n_guarantee ?? 80)
    }
}
