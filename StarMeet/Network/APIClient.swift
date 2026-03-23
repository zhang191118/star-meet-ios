import Foundation

// MARK: - API 错误
enum APIError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError
    case serverError(Int, String)
    case networkError(Error)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的URL"
        case .noData:
            return "没有数据"
        case .decodingError:
            return "数据解析失败"
        case .serverError(let code, let message):
            return "服务器错误: \(code) - \(message)"
        case .networkError(let error):
            return "网络错误: \(error.localizedDescription)"
        case .cancelled:
            return "已停止生成"
        }
    }
}

private struct APIErrorEnvelope: Codable {
    let code: Int?
    let message: String?
    let error: String?
}

// MARK: - API 客户端
class APIClient {
    static let shared = APIClient()

    final class StreamRequest {
        fileprivate var task: URLSessionDataTask?
        fileprivate var delegate: StreamDelegate?

        func cancel() {
            delegate?.cancel()
            task?.cancel()
            task = nil
        }
    }

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = APIConfig.timeout
        // 禁用代理，确保本地调试可以连接
        config.connectionProxyDictionary = [:]
        self.session = URLSession(configuration: config)

        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()
    }

    private func successValueForEmptyPayload<T: Codable>(_ type: T.Type) -> T? {
        if T.self == EmptyResponse.self {
            return EmptyResponse() as? T
        }
        if T.self == Bool.self {
            return true as? T
        }
        return nil
    }

    // MARK: - 通用请求
    func request<T: Codable>(
        endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        completion: @escaping (Result<T, APIError>) -> Void
    ) {
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            completion(.failure(.invalidURL))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add Authorization header if token exists
        if let authorization = AppSession.authorizationHeader() {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }
        
        request.httpBody = body

        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                DispatchQueue.main.async {
                    completion(.failure(.networkError(error)))
                }
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                DispatchQueue.main.async {
                    completion(.failure(.noData))
                }
                return
            }
            
            // 检查 401 状态码，如果鉴权失败则强制登出
            if httpResponse.statusCode == 401 {
                #if DEBUG
        print("DEBUG: Received 401 Unauthorized from \(endpoint), triggering logout.")
        #endif
                #if DEBUG
        print("DEBUG: Token in secure storage: \(AppSession.currentToken ?? "nil")")
        #endif
                DispatchQueue.main.async {
                    self.handleUnauthorized()
                    completion(.failure(.serverError(401, "Unauthorized")))
                }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async {
                    if (200..<300).contains(httpResponse.statusCode),
                       let successValue = self.successValueForEmptyPayload(T.self) {
                        completion(.success(successValue))
                    } else {
                        completion(.failure(.noData))
                    }
                }
                return
            }

            if data.isEmpty {
                DispatchQueue.main.async {
                    if (200..<300).contains(httpResponse.statusCode),
                       let successValue = self.successValueForEmptyPayload(T.self) {
                        completion(.success(successValue))
                    } else {
                        completion(.failure(.noData))
                    }
                }
                return
            }

            do {
                // 打印响应数据用于调试
                if let dataString = String(data: data, encoding: .utf8) {
                    #if DEBUG
        print("DEBUG API Response: \(dataString.prefix(500))")
        #endif
                }
                let result = try self.decoder.decode(APIResponse<T>.self, from: data)
                
                // 也可以检查 body 里的 code == 401
                if result.code == 401 {
                    #if DEBUG
        print("DEBUG: Received code 401 from \(endpoint)")
        #endif
                    DispatchQueue.main.async {
                        self.handleUnauthorized()
                        completion(.failure(.serverError(401, result.message ?? "Unauthorized")))
                    }
                    return
                }
                
                if result.code == 200 {
                    if let responseData = result.data {
                        DispatchQueue.main.async {
                            completion(.success(responseData))
                        }
                    } else if let successValue = self.successValueForEmptyPayload(T.self) {
                        DispatchQueue.main.async {
                            completion(.success(successValue))
                        }
                    } else {
                        DispatchQueue.main.async {
                            completion(.failure(.decodingError))
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        completion(.failure(.serverError(result.code, result.message ?? "")))
                    }
                }
            } catch {
                if let envelope = try? self.decoder.decode(APIErrorEnvelope.self, from: data) {
                    let fallbackCode = envelope.code ?? httpResponse.statusCode
                    let fallbackMessage = envelope.message ?? envelope.error ?? HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
                    DispatchQueue.main.async {
                        if fallbackCode >= 400 {
                            completion(.failure(.serverError(fallbackCode, fallbackMessage)))
                        } else {
                            completion(.failure(.decodingError))
                        }
                    }
                    return
                }

                if httpResponse.statusCode >= 400 {
                    DispatchQueue.main.async {
                        completion(.failure(.serverError(httpResponse.statusCode, HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode))))
                    }
                    return
                }

                #if DEBUG
        print("DEBUG Decoding error: \(error)")
        #endif
                DispatchQueue.main.async {
                    completion(.failure(.decodingError))
                }
            }
        }.resume()
    }
    
    /// 处理 401 未授权：清除本地 Token 并通知 UI 切换到登录页
    private func handleUnauthorized() {
        AppSession.clearLogin(notify: true)
    }

    // MARK: - 用户模块

    /// 获取或创建用户（测试用）
    func getOrCreateUser(phone: String = "13800000000", completion: @escaping (Result<User, APIError>) -> Void) {
        request(endpoint: "/api/v1/user/get-or-create?phone=\(phone)", completion: completion)
    }

    /// 注册 (邮箱)
    func register(email: String, password: String, nickname: String?, verifyCode: String, gender: String = "unknown", completion: @escaping (Result<LoginResponse, APIError>) -> Void) {
        let body: [String: Any] = [
            "email": email,
            "password": password,
            "nickname": nickname ?? "",
            "code": verifyCode,
            "gender": gender
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/user/register", method: "POST", body: data, completion: completion)
    }
    
    /// 注册 (Async)
    func register(email: String, password: String, nickname: String?, verifyCode: String, gender: String = "unknown") async throws -> LoginResponse {
        try await withCheckedThrowingContinuation { continuation in
            register(email: email, password: password, nickname: nickname, verifyCode: verifyCode, gender: gender) { result in
                continuation.resume(with: result)
            }
        }
    }

    /// 登录 (邮箱)
    func login(email: String, password: String, completion: @escaping (Result<LoginResponse, APIError>) -> Void) {
        let body: [String: Any] = [
            "email": email,
            "password": password
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/user/login", method: "POST", body: data, completion: completion)
    }
    
    /// 登录 (Async)
    func login(email: String, password: String) async throws -> LoginResponse {
        try await withCheckedThrowingContinuation { continuation in
            login(email: email, password: password) { result in
                continuation.resume(with: result)
            }
        }
    }
    
    /// 发送验证码
    func sendVerifyCode(email: String, type: String, completion: @escaping (Result<EmptyResponse, APIError>) -> Void) {
        let body: [String: Any] = [
            "email": email,
            "type": type
        ]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }
        
        request(endpoint: "/api/v1/user/send-verify-code", method: "POST", body: data, completion: completion)
    }
    
    /// 发送验证码 (Async)
    func sendVerifyCode(email: String, type: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            sendVerifyCode(email: email, type: type) { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// 验证验证码
    func verifyCode(email: String, code: String, type: String, completion: @escaping (Result<EmptyResponse, APIError>) -> Void) {
        // 后端没有独立的验证码校验路由，重置密码时会在 /reset-password 内完成校验。
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !type.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            completion(.failure(.serverError(400, "参数不完整")))
            return
        }

        completion(.success(EmptyResponse()))
    }
    
    /// 验证验证码 (Async)
    func verifyCode(email: String, code: String, type: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            verifyCode(email: email, code: code, type: type) { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// 重置密码
    func resetPassword(email: String, code: String, password: String, completion: @escaping (Result<EmptyResponse, APIError>) -> Void) {
        let body: [String: Any] = [
            "email": email,
            "code": code,
            "password": password
        ]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }
        
        request(endpoint: "/api/v1/user/reset-password", method: "POST", body: data, completion: completion)
    }
    
    /// 重置密码 (Async)
    func resetPassword(email: String, code: String, password: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            resetPassword(email: email, code: code, password: password) { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - 角色模块

    /// 初始化默认角色
    func initDefaultCharacter(completion: @escaping (Result<AICharacter, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/init-default", completion: completion)
    }

    /// 创建角色
    func createCharacter(
        name: String,
        avatar: String? = nil,
        gender: String = "female",
        age: Int = 22,
        personality: [String],
        occupation: String? = nil,
        background: String? = nil,
        bg_image: String? = nil,
        relationship: String = "恋人",
        interactionStyle: String = "撒娇型",
        completion: @escaping (Result<AICharacter, APIError>) -> Void
    ) {
        var body: [String: Any] = [
            "name": name,
            "gender": gender,
            "age": age,
            "personality": personality,
            "relationship": relationship,
            "interaction_style": interactionStyle
        ]

        if let occupation = occupation {
            body["occupation"] = occupation
        }
        if let avatar = avatar {
            body["avatar"] = avatar
        }
        if let background = background {
            body["background"] = background
        }
        if let bg_image = bg_image {
            body["bg_image"] = bg_image
        }

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/character/create", method: "POST", body: data, completion: completion)
    }

    /// 获取角色列表
    func getCharacterList(page: Int = 1, completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/list?page=\(page)", completion: completion)
    }

    /// 获取公开角色列表（预设角色）
    func getPublicCharacterList(page: Int = 1, pageSize: Int = 20, completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/public?page=\(page)&page_size=\(pageSize)", completion: completion)
    }

    /// 获取用户的私有角色列表
    func getMyCharacters(page: Int = 1, pageSize: Int = 20, completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/my?page=\(page)&page_size=\(pageSize)", completion: completion)
    }

    /// 邂逅角色（将公开角色复制为用户私有角色）
    func encounterCharacter(characterID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/\(characterID)/encounter", method: "POST", completion: completion)
    }

    /// 搜索角色
    func searchCharacters(
        keyword: String,
        category: String? = nil,
        page: Int = 1,
        pageSize: Int = 20,
        completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void
    ) {
        // 正确编码keyword
        guard let encodedKeyword = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            completion(.failure(.invalidURL))
            return
        }
        
        var endpoint = "/api/v1/character/search?keyword=\(encodedKeyword)&page=\(page)&page_size=\(pageSize)"
        if let category = category, let encodedCategory = category.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            endpoint += "&category=\(encodedCategory)"
        }
        
        request(endpoint: endpoint, completion: completion)
    }

    /// 初始化用户预设角色
    func initPresetCharacters(completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/init-presets", completion: completion)
    }

    /// 获取角色详情
    func getCharacterDetail(characterID: String, completion: @escaping (Result<AICharacter, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/\(characterID)", completion: completion)
    }

    // MARK: - 聊天模块

    /// 发送消息
    func sendMessage(
        characterID: String,
        message: String,
        completion: @escaping (Result<ChatResponse, APIError>) -> Void
    ) {
        let body: [String: Any] = [
            "character_id": characterID,
            "message": message,
            "message_type": "text"
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/chat/message", method: "POST", body: data, completion: completion)
    }

    /// 获取聊天历史
    func getChatHistory(
        characterID: String,
        page: Int = 1,
        completion: @escaping (Result<PaginatedResponse<Message>, APIError>) -> Void
    ) {
        request(endpoint: "/api/v1/chat/history?character_id=\(characterID)&page=\(page)", completion: completion)
    }

    /// 获取会话列表
    func getSessions(completion: @escaping (Result<PaginatedResponse<Session>, APIError>) -> Void) {
        request(endpoint: "/api/v1/chat/sessions", completion: completion)
    }

    // MARK: - 记忆模块

    /// 获取记忆列表
    func getMemoryList(
        characterID: String,
        memoryType: String? = nil,
        page: Int = 1,
        completion: @escaping (Result<PaginatedResponse<Memory>, APIError>) -> Void
    ) {
        var endpoint = "/api/v1/memory/list?character_id=\(characterID)&page=\(page)"
        if let type = memoryType {
            endpoint += "&memory_type=\(type)"
        }
        request(endpoint: endpoint, completion: completion)
    }

    /// 添加记忆
    func addMemory(
        characterID: String,
        content: String,
        memoryType: String = "fact",
        completion: @escaping (Result<Memory, APIError>) -> Void
    ) {
        let body: [String: Any] = [
            "character_id": characterID,
            "content": content,
            "memory_type": memoryType,
            "source": "manual"
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/memory/add", method: "POST", body: data, completion: completion)
    }

    // MARK: - 角色更新接口

    /// 更新角色
    func updateCharacter(
        characterID: String,
        name: String? = nil,
        avatar: String? = nil,
        bg_image: String? = nil,
        personality: [String]? = nil,
        background: String? = nil,
        completion: @escaping (Result<Bool, APIError>) -> Void
    ) {
        var body: [String: Any] = [:]

        if let name = name { body["name"] = name }
        if let avatar = avatar { body["avatar"] = avatar }
        if let bg_image = bg_image { body["bg_image"] = bg_image }
        if let personality = personality { body["personality"] = personality }
        if let background = background { body["background"] = background }

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/character/\(characterID)", method: "PUT", body: data, completion: completion)
    }

    /// 删除角色
    func deleteCharacter(characterID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/\(characterID)", method: "DELETE", completion: completion)
    }

    /// 收藏角色
    func favoriteCharacter(characterID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/\(characterID)/favorite", method: "POST", completion: completion)
    }

    /// 取消收藏角色
    func unfavoriteCharacter(characterID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/character/\(characterID)/unfavorite", method: "POST", completion: completion)
    }

    /// 获取公开角色列表
    func getPublicCharacters(
        category: String? = nil,
        sort: String = "hot",
        page: Int = 1,
        completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void
    ) {
        var endpoint = "/api/v1/character/public?sort=\(sort)&page=\(page)"
        if let category = category {
            endpoint += "&category=\(category)"
        }
        request(endpoint: endpoint, completion: completion)
    }

    // MARK: - 用户相关接口

    /// 获取用户信息
    func getUserInfo(completion: @escaping (Result<User, APIError>) -> Void) {
        request(endpoint: "/api/v1/user/info", completion: completion)
    }

    /// 更新用户信息
    func updateUserInfo(
        nickname: String? = nil,
        avatar: String? = nil,
        language: String? = nil,
        region: String? = nil,
        gender: String? = nil,
        age: Int? = nil,
        completion: @escaping (Result<User, APIError>) -> Void
    ) {
        var body: [String: Any] = [:]

        if let nickname = nickname { body["nickname"] = nickname }
        if let avatar = avatar { body["avatar"] = avatar }
        if let language = language { body["language"] = language }
        if let region = region { body["region"] = region }
        if let gender = gender { body["gender"] = gender }
        if let age = age { body["age"] = age }
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/user/info", method: "PUT", body: data, completion: completion)
    }

    /// 获取用户陪伴偏好设置
    func getUserSettings(completion: @escaping (Result<UserSettings, APIError>) -> Void) {
        request(endpoint: "/api/v1/user/settings", completion: completion)
    }

    /// 更新用户陪伴偏好设置
    func updateUserSettings(settings: UserSettings, completion: @escaping (Result<UserSettings, APIError>) -> Void) {
        let body: [String: Any] = [
            "relationship_mode": settings.relationship_mode,
            "response_style": settings.response_style,
            "response_length": settings.response_length,
            "memory_enabled": settings.memory_enabled,
            "voice_auto_play": settings.voice_auto_play,
            "push_enabled": settings.push_enabled,
            "proactive_enable": settings.proactive_enable,
            "privacy_mode": settings.privacy_mode,
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/user/settings", method: "PUT", body: data, completion: completion)
    }

    /// 获取会员状态
    func getMemberStatus(completion: @escaping (Result<MemberStatus, APIError>) -> Void) {
        request(endpoint: "/api/v1/user/member-status", completion: completion)
    }

    /// 获取订阅计划
    func getSubscriptionPlans(completion: @escaping (Result<[SubscriptionCatalogPlan], APIError>) -> Void) {
        request(endpoint: "/api/v1/subscription/plans", completion: completion)
    }

    /// 提交苹果收据验证并创建订阅
    func verifyAppleReceipt(
        receipt: String,
        planID: String,
        isSandbox: Bool = true,
        completion: @escaping (Result<SubscriptionInfo, APIError>) -> Void
    ) {
        let body: [String: Any] = [
            "receipt": receipt,
            "plan_id": planID,
            "is_sandbox": isSandbox
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/subscription/apple/verify", method: "POST", body: data, completion: completion)
    }

    /// 获取当前有效订阅
    func getSubscriptionStatus(completion: @escaping (Result<SubscriptionInfo, APIError>) -> Void) {
        request(endpoint: "/api/v1/subscription/status", completion: completion)
    }

    // MARK: - 记忆更新接口

    /// 获取记忆统计
    func getMemoryStats(characterID: String, completion: @escaping (Result<MemoryStats, APIError>) -> Void) {
        request(endpoint: "/api/v1/memory/stats?character_id=\(characterID)", completion: completion)
    }

    /// 更新记忆
    func updateMemory(
        memoryID: String,
        content: String,
        completion: @escaping (Result<Bool, APIError>) -> Void
    ) {
        let body: [String: Any] = ["content": content]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }

        request(endpoint: "/api/v1/memory/\(memoryID)", method: "PUT", body: data, completion: completion)
    }

    /// 删除记忆
    func deleteMemory(memoryID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/memory/\(memoryID)", method: "DELETE", completion: completion)
    }

    /// 搜索记忆
    func searchMemories(
        characterID: String,
        query: String,
        completion: @escaping (Result<PaginatedResponse<Memory>, APIError>) -> Void
    ) {
        // 正确编码搜索词
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            completion(.failure(.invalidURL))
            return
        }
        request(endpoint: "/api/v1/memory/search?character_id=\(characterID)&q=\(encodedQuery)", completion: completion)
    }

    // MARK: - 聊天更新接口

    /// 删除会话
    func deleteSession(sessionID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/chat/session/\(sessionID)", method: "DELETE", completion: completion)
    }
    
    /// 删除会话 (使用characterID)
    func deleteSessionByCharacter(characterID: String, completion: @escaping (Result<Bool, APIError>) -> Void) {
        request(endpoint: "/api/v1/chat/session?character_id=\(characterID)", method: "DELETE", completion: completion)
    }

    /// 清空聊天历史
    func clearChatHistory(
        characterID: String,
        completion: @escaping (Result<Bool, APIError>) -> Void
    ) {
        request(endpoint: "/api/v1/chat/clear-history?character_id=\(characterID)", method: "DELETE", completion: completion)
    }
    
    // MARK: - 消息增强功能
    
    /// 标记消息已读
    func markMessageRead(messageID: String, characterID: String, completion: @escaping (Result<MarkReadResponse, APIError>) -> Void) {
        let body: [String: Any] = [
            "message_id": messageID,
            "character_id": characterID
        ]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }
        
        request(endpoint: "/api/v1/chat/message/read", method: "POST", body: data, completion: completion)
    }
    
    /// 获取消息已读状态
    func getMessageReadStatus(messageID: String, completion: @escaping (Result<MessageReadStatus, APIError>) -> Void) {
        request(endpoint: "/api/v1/chat/message/read?message_id=\(messageID)", completion: completion)
    }
    
    /// 撤回消息
    func recallMessage(messageID: String, reason: String? = nil, completion: @escaping (Result<EmptyResponse, APIError>) -> Void) {
        var body: [String: Any] = [:]
        if let reason = reason {
            body["reason"] = reason
        }
        
        let bodyData = body.isEmpty ? nil : try? JSONSerialization.data(withJSONObject: body)
        request(endpoint: "/api/v1/chat/message/\(messageID)", method: "DELETE", body: bodyData, completion: completion)
    }

    /// 更新会话
    func updateSession(
        characterID: String,
        isPinned: Bool? = nil,
        completion: @escaping (Result<Bool, APIError>) -> Void
    ) {
        var body: [String: Any] = [:]
        if let isPinned = isPinned {
            body["is_pinned"] = isPinned
        }
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }
        
        request(endpoint: "/api/v1/chat/session?character_id=\(characterID)", method: "PUT", body: data, completion: completion)
    }

    /// 搜索角色（简单版本）
    func searchCharacter(
        keyword: String,
        completion: @escaping (Result<PaginatedResponse<AICharacter>, APIError>) -> Void
    ) {
        searchCharacters(keyword: keyword, completion: completion)
    }
    // MARK: - 流式聊天
    
    struct StreamMeta: Codable {
        let message_id: String
        let reply_emotion: String
    }

    /// 流式发送消息
    @discardableResult
    func streamSendMessage(
        characterID: String,
        message: String,
        userMessageID: String? = nil,
        replyMessageID: String? = nil,
        onReceive: @escaping (String) -> Void,
        onMeta: ((StreamMeta) -> Void)? = nil,
        completion: @escaping (Result<Void, APIError>) -> Void
    ) -> StreamRequest? {
        let endpoint = "/api/v1/chat/stream"
        guard let url = URL(string: APIConfig.baseURL + endpoint) else {
            completion(.failure(.invalidURL))
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        
        // Add Authorization header if token exists
        if let authorization = AppSession.authorizationHeader() {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }
        
        var body: [String: Any] = [
            "character_id": characterID,
            "message": message,
            "message_type": "text"
        ]
        
        if let userMessageID = userMessageID {
            body["user_message_id"] = userMessageID
        }
        if let replyMessageID = replyMessageID {
            body["reply_message_id"] = replyMessageID
        }

        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return nil
        }
        request.httpBody = data

        // 创建专用的 Session 处理流式响应
        let delegate = StreamDelegate(onReceive: onReceive, onMeta: onMeta, completion: completion)
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        delegate.session = session // 保持引用
        
        let task = session.dataTask(with: request)
        let streamRequest = StreamRequest()
        streamRequest.task = task
        streamRequest.delegate = delegate
        task.resume()
        return streamRequest
    }
    
// MARK: - Stream Delegate
class StreamDelegate: NSObject, URLSessionDataDelegate {
    private let onReceive: (String) -> Void
    private let onMeta: ((APIClient.StreamMeta) -> Void)?
    private let completion: (Result<Void, APIError>) -> Void
    var session: URLSession?
    
    private var buffer = Data()
    private var currentEvent: String = "message"
    private var isCancelled = false
    private var didFinish = false
    
    init(onReceive: @escaping (String) -> Void, onMeta: ((APIClient.StreamMeta) -> Void)?, completion: @escaping (Result<Void, APIError>) -> Void) {
        self.onReceive = onReceive
        self.onMeta = onMeta
        self.completion = completion
    }
    
    func cancel() {
        isCancelled = true
        finish(with: .failure(.cancelled))
    }

    private func finish(with result: Result<Void, APIError>) {
        guard !didFinish else { return }
        didFinish = true
        DispatchQueue.main.async {
            self.completion(result)
            self.session?.finishTasksAndInvalidate()
            self.session = nil
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !didFinish, !isCancelled else { return }
        buffer.append(data)
        
        // 循环处理缓冲区中的完整行
        while let newlineIndex = buffer.firstIndex(of: 0x0A) { // '\n'
            let lineData = buffer.prefix(upTo: newlineIndex)
            // 移除已处理的部分（包括换行符）
            buffer.removeSubrange(...newlineIndex)
            
            guard let line = String(data: lineData, encoding: .utf8) else { continue }
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmedLine.isEmpty {
                continue
            }
            
            if trimmedLine.hasPrefix("event:") {
                currentEvent = trimmedLine.dropFirst(6).trimmingCharacters(in: .whitespaces)
                #if DEBUG
        print("DEBUG: SSE Event - \(currentEvent)")
        #endif
            } else if trimmedLine.hasPrefix("data:") {
                // data 内容需保留原始空格，仅移除 \r 等不可见字符
                // 使用 range(of:) 确保能正确处理 line 可能存在的开头空格，同时保留内容中的空格
                guard let range = line.range(of: "data:") else { continue }
                let dataContent = String(line[range.upperBound...]).replacingOccurrences(of: "\r", with: "")
                
                let finalContent: String
                if dataContent.hasPrefix(" ") {
                    finalContent = String(dataContent.dropFirst())
                } else {
                    finalContent = dataContent
                }
                
                #if DEBUG
        print("DEBUG: SSE Data [\(currentEvent)] - '\(finalContent)'")
        #endif
                
                if currentEvent == "meta" {
                    if let metaData = finalContent.data(using: .utf8),
                       let meta = try? JSONDecoder().decode(APIClient.StreamMeta.self, from: metaData) {
                        DispatchQueue.main.async { self.onMeta?(meta) }
                    }
                } else if currentEvent == "message" {
                    if finalContent == "[DONE]" {
                        continue
                    }
                    if !finalContent.isEmpty {
                        DispatchQueue.main.async { self.onReceive(finalContent) }
                    }
                } else if currentEvent == "error" {
                    finish(with: .failure(.serverError(500, finalContent)))
                }
            }
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if isCancelled {
            finish(with: .failure(.cancelled))
            return
        }

        if let error = error {
            finish(with: .failure(.networkError(error)))
        } else {
            finish(with: .success(()))
        }
    }
}
    
// MARK: - 抽卡模块
    
    /// 获取抽卡池列表
    func getGachaPools(completion: @escaping (Result<[GachaPool], APIError>) -> Void) {
        request(endpoint: "/api/v1/gacha/pools", completion: completion)
    }
    
    /// 获取用户拥有的角色
    func getUserGachaCharacters(completion: @escaping (Result<[UserCharacter], APIError>) -> Void) {
        request(endpoint: "/api/v1/gacha/characters", completion: completion)
    }
    
    /// 获取抽卡记录
    func getGachaHistory(page: Int = 1, completion: @escaping (Result<PaginatedResponse<UserGachaRecord>, APIError>) -> Void) {
        request(endpoint: "/api/v1/gacha/history?page=\(page)", completion: completion)
    }
    
    /// 抽卡
    func drawGacha(poolId: String, count: Int = 1, completion: @escaping (Result<GachaResult, APIError>) -> Void) {
        let body: [String: Any] = [
            "pool_id": poolId,
            "count": count
        ]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }
        
        request(endpoint: "/api/v1/gacha/draw", method: "POST", body: data, completion: completion)
    }
    
    // MARK: - 货币模块
    
    /// 获取货币余额
    func getCurrencyBalance(completion: @escaping (Result<[String: Int64], APIError>) -> Void) {
        request(endpoint: "/api/v1/currency/balance", completion: completion)
    }
    
    /// 获取充值套餐
    func getRechargePackages(completion: @escaping (Result<[RechargePackage], APIError>) -> Void) {
        request(endpoint: "/api/v1/currency/packages", completion: completion)
    }
    
    /// 发起充值
    func recharge(packageId: String, completion: @escaping (Result<RechargeResponse, APIError>) -> Void) {
        let body: [String: Any] = ["package_id": packageId]
        
        guard let data = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(.decodingError))
            return
        }
        
        request(endpoint: "/api/v1/currency/recharge", method: "POST", body: data, completion: completion)
    }
}
