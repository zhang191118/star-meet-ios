import Foundation
import StoreKit

enum MembershipPurchaseError: LocalizedError {
    case productNotConfigured
    case productUnavailable
    case missingReceipt
    case userCancelled
    case purchasePending
    case purchaseVerificationFailed

    var errorDescription: String? {
        switch self {
        case .productNotConfigured:
            return "当前套餐未配置商品 ID"
        case .productUnavailable:
            return "未获取到可购买的商品信息"
        case .missingReceipt:
            return "未获取到有效的 App Store 收据"
        case .userCancelled:
            return "已取消购买"
        case .purchasePending:
            return "购买正在等待系统确认"
        case .purchaseVerificationFailed:
            return "购买凭证校验失败"
        }
    }
}

enum MembershipFlowState: Equatable {
    case idle
    case loadingProduct
    case awaitingAppStore
    case validatingReceipt
    case syncingMembership
    case restoring

    var title: String {
        switch self {
        case .idle:
            return ""
        case .loadingProduct:
            return "正在加载套餐信息"
        case .awaitingAppStore:
            return "等待 App Store 确认"
        case .validatingReceipt:
            return "正在校验购买凭证"
        case .syncingMembership:
            return "正在同步会员状态"
        case .restoring:
            return "正在恢复购买"
        }
    }

    var detail: String {
        switch self {
        case .idle:
            return ""
        case .loadingProduct:
            return "会先确认当前套餐是否可购买。"
        case .awaitingAppStore:
            return "如果系统弹出购买框，请完成 Face ID 或密码确认。"
        case .validatingReceipt:
            return "购买完成后还会向服务器校验凭证，避免会员状态不同步。"
        case .syncingMembership:
            return "再等几秒，会员权益会自动刷新到当前账号。"
        case .restoring:
            return "适用于换设备、重装 App 或之前已购买过会员的情况。"
        }
    }
}

// MARK: - 会员等级
enum MembershipLevel: String, CaseIterable {
    case free = "free"
    case monthly = "monthly"
    case quarterly = "quarterly"
    case yearly = "yearly"
    case lifetime = "lifetime"

    var title: String {
        switch self {
        case .free: return "免费版"
        case .monthly: return "月度会员"
        case .quarterly: return "季度会员"
        case .yearly: return "年度会员"
        case .lifetime: return "终身会员"
        }
    }

    var price: String {
        switch self {
        case .free: return "免费"
        case .monthly: return "¥30/月"
        case .quarterly: return "¥78/季"
        case .yearly: return "¥268/年"
        case .lifetime: return "¥998"
        }
    }

    var features: [String] {
        switch self {
        case .free:
            return [
                "创建1个AI角色",
                "每日100条消息",
                "基础记忆功能",
                "广告展示"
            ]
        case .monthly:
            return [
                "无限AI角色",
                "无限消息",
                "高级记忆功能",
                "语音消息",
                "专属表情包",
                "无广告"
            ]
        case .quarterly:
            return [
                "无限AI角色",
                "无限消息",
                "高级记忆功能",
                "语音消息",
                "专属表情包",
                "无广告"
            ]
        case .yearly:
            return [
                "无限AI角色",
                "无限消息",
                "高级记忆功能",
                "语音消息",
                "专属表情包",
                "无广告",
                "专属主题",
                "优先客服"
            ]
        case .lifetime:
            return [
                "所有年度会员功能",
                "终身会员身份",
                "专属头像框",
                "专属称号",
                "优先体验新功能"
            ]
        }
    }
}

// MARK: - 会员管理器
class MembershipManager: ObservableObject {
    static let shared = MembershipManager()

    @Published var currentLevel: MembershipLevel = .free
    @Published var isVIP: Bool = false
    @Published var expireDate: Date?
    @Published var isPurchasing = false
    @Published var flowState: MembershipFlowState = .idle
    @Published var statusMessage: String?
    @Published var errorMessage: String?

    private let apiClient = APIClient.shared
    private let userDefaults = UserDefaults.standard
    private let productIDs = [
        MembershipLevel.monthly: "com.starmeet.monthly",
        MembershipLevel.quarterly: "com.starmeet.quarterly",
        MembershipLevel.yearly: "com.starmeet.yearly",
        MembershipLevel.lifetime: "com.starmeet.lifetime"
    ]
    private var cachedProducts: [MembershipLevel: Product] = [:]

    private init() {
        loadMembershipStatus()
    }

    // MARK: - 加载会员状态
    private func loadMembershipStatus() {
        let levelString = userDefaults.string(forKey: "membershipLevel") ?? "free"
        currentLevel = normalizedLevel(from: levelString)

        if let expireTimestamp = userDefaults.object(forKey: "membershipExpireDate") as? TimeInterval {
            expireDate = Date(timeIntervalSince1970: expireTimestamp)

            // 检查是否过期
            if let expire = expireDate, expire < Date() {
                degradeToFree()
            }
        }

        isVIP = currentLevel != .free
    }

    func refreshMembershipStatus(completion: ((Bool) -> Void)? = nil) {
        guard AppSession.currentToken?.isEmpty == false else {
            completion?(isVIP)
            return
        }

        apiClient.getMemberStatus { [weak self] result in
            guard let self else { return }

            switch result {
            case .success(let status):
                if !status.is_member {
                    self.degradeToFree()
                    completion?(false)
                    return
                }

                self.apiClient.getUserInfo { userResult in
                    switch userResult {
                    case .success(let user):
                        self.syncMembershipStatus(from: user, isMember: status.is_member)
                        completion?(self.isVIP)
                    case .failure:
                        self.isVIP = true
                        if self.currentLevel == .free {
                            self.currentLevel = .monthly
                            self.userDefaults.set(self.currentLevel.rawValue, forKey: "membershipLevel")
                        }
                        completion?(true)
                    }
                }
            case .failure:
                completion?(self.isVIP)
            }
        }
    }

    // MARK: - 购买
    func purchase(_ level: MembershipLevel, completion: @escaping (Result<Void, Error>) -> Void) {
        isPurchasing = true
        flowState = .loadingProduct
        statusMessage = flowState.detail
        errorMessage = nil

        Task {
            do {
                let product = try await fetchProduct(for: level)
                await MainActor.run {
                    self.flowState = .awaitingAppStore
                    self.statusMessage = self.flowState.detail
                }
                let purchaseResult = try await product.purchase()

                switch purchaseResult {
                case .success(let verification):
                    let transaction = try checkVerified(verification)
                    await MainActor.run {
                        self.flowState = .validatingReceipt
                        self.statusMessage = self.flowState.detail
                    }
                    let receipt = try await loadAppStoreReceipt()

                    apiClient.verifyAppleReceipt(receipt: receipt, planID: level.rawValue, isSandbox: false) { [weak self] result in
                        guard let self else { return }

                        switch result {
                        case .success(let subscription):
                            self.flowState = .syncingMembership
                            self.statusMessage = self.flowState.detail
                            self.activateMembership(level, expireAt: Self.parseExpireDate(subscription.end_time))
                            self.refreshMembershipStatus { _ in
                                self.isPurchasing = false
                                self.flowState = .idle
                                self.statusMessage = "会员状态已刷新，可以直接使用新权益。"
                                self.errorMessage = nil
                                NotificationCenter.default.post(
                                    name: .membershipPurchased,
                                    object: nil,
                                    userInfo: ["level": level]
                                )
                                Task {
                                    await transaction.finish()
                                }
                                completion(.success(()))
                            }
                        case .failure(let error):
                            self.isPurchasing = false
                            self.flowState = .idle
                            self.statusMessage = nil
                            self.errorMessage = error.localizedDescription
                            completion(.failure(error))
                        }
                    }
                case .userCancelled:
                    await MainActor.run {
                        self.isPurchasing = false
                        self.flowState = .idle
                        self.statusMessage = "这次购买已取消，没有扣费。"
                        self.errorMessage = nil
                    }
                    completion(.failure(MembershipPurchaseError.userCancelled))
                case .pending:
                    await MainActor.run {
                        self.isPurchasing = false
                        self.flowState = .idle
                        self.statusMessage = "购买正在等待系统确认，稍后可以点恢复购买查看结果。"
                        self.errorMessage = nil
                    }
                    completion(.failure(MembershipPurchaseError.purchasePending))
                @unknown default:
                    await MainActor.run {
                        self.isPurchasing = false
                        self.flowState = .idle
                        self.statusMessage = nil
                        self.errorMessage = MembershipPurchaseError.purchaseVerificationFailed.localizedDescription
                    }
                    completion(.failure(MembershipPurchaseError.purchaseVerificationFailed))
                }
            } catch {
                await MainActor.run {
                    self.isPurchasing = false
                    self.flowState = .idle
                    self.statusMessage = nil
                    self.errorMessage = error.localizedDescription
                }
                completion(.failure(error))
            }
        }
    }

    // MARK: - 激活会员
    private func activateMembership(_ level: MembershipLevel, duration: TimeInterval?) {
        currentLevel = level
        isVIP = true

        if let duration = duration {
            let expire = Date().addingTimeInterval(duration)
            expireDate = expire
            userDefaults.set(expire.timeIntervalSince1970, forKey: "membershipExpireDate")
        } else {
            expireDate = nil
            userDefaults.removeObject(forKey: "membershipExpireDate")
        }

        userDefaults.set(level.rawValue, forKey: "membershipLevel")
    }

    private func activateMembership(_ level: MembershipLevel, expireAt: Date?) {
        if let expireAt {
            currentLevel = level
            isVIP = true
            expireDate = expireAt
            userDefaults.set(expireAt.timeIntervalSince1970, forKey: "membershipExpireDate")
            userDefaults.set(level.rawValue, forKey: "membershipLevel")
            return
        }

        activateMembership(level, duration: getDuration(for: level))
    }

    // MARK: - 降级到免费
    private func degradeToFree() {
        currentLevel = .free
        isVIP = false
        expireDate = nil

        userDefaults.removeObject(forKey: "isTrial")
        userDefaults.removeObject(forKey: "membershipExpireDate")
        userDefaults.set("free", forKey: "membershipLevel")
    }

    // MARK: - 恢复购买
    func restorePurchases(completion: @escaping (Bool) -> Void) {
        flowState = .restoring
        statusMessage = flowState.detail
        errorMessage = nil
        Task {
            do {
                try await AppStore.sync()
            } catch {
                // 同步失败时仍尝试从服务端刷新，避免完全阻断恢复流程。
            }

            refreshMembershipStatus { isVIP in
                self.flowState = .idle
                self.statusMessage = isVIP ? "已同步当前会员状态。" : "暂未发现可恢复的有效会员。"
                self.errorMessage = nil
                completion(isVIP)
            }
        }
    }

    func clearStatusMessage() {
        if !isPurchasing && flowState == .idle {
            statusMessage = nil
        }
    }

    // MARK: - 检查功能权限
    func canAccess(_ feature: Feature) -> Bool {
        switch feature {
        case .unlimitedCharacters:
            return isVIP
        case .unlimitedMessages:
            return isVIP
        case .voiceMessage:
            return isVIP
        case .customEmoji:
            return currentLevel == .monthly || currentLevel == .quarterly || currentLevel == .yearly || currentLevel == .lifetime
        case .noAds:
            return isVIP
        case .customTheme:
            return currentLevel == .yearly || currentLevel == .lifetime
        case .prioritySupport:
            return currentLevel == .yearly || currentLevel == .lifetime
        case .lifetimeFeatures:
            return currentLevel == .lifetime
        }
    }

    // MARK: - 试用
    func startTrial(days: Int = 7) {
        let trialLevel = MembershipLevel.monthly
        activateMembership(trialLevel, duration: TimeInterval(days * 24 * 60 * 60))
        userDefaults.set(true, forKey: "isTrial")
    }

    var isInTrial: Bool {
        userDefaults.bool(forKey: "isTrial")
    }

    // MARK: - 获取会员剩余天数
    var remainingDays: Int {
        guard let expire = expireDate else { return 0 }
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: Date(), to: expire)
        return max(0, components.day ?? 0)
    }

    var expireDateText: String {
        guard let expireDate else { return "长期有效" }
        return MembershipManager.dateFormatter.string(from: expireDate)
    }

    // MARK: - 私有方法
    private func getDuration(for level: MembershipLevel) -> TimeInterval? {
        switch level {
        case .monthly:
            return 30 * 24 * 60 * 60  // 30天
        case .quarterly:
            return 90 * 24 * 60 * 60  // 90天
        case .yearly:
            return 365 * 24 * 60 * 60  // 365天
        case .lifetime:
            return nil
        case .free:
            return nil
        }
    }

    private func syncMembershipStatus(from user: User, isMember: Bool) {
        guard isMember else {
            degradeToFree()
            return
        }

        isVIP = true

        let level = normalizedLevel(from: user.member_level)
        currentLevel = level == .free ? (currentLevel == .free ? .monthly : currentLevel) : level
        userDefaults.set(currentLevel.rawValue, forKey: "membershipLevel")

        if let expire = Self.parseExpireDate(user.member_expire) {
            expireDate = expire
            userDefaults.set(expire.timeIntervalSince1970, forKey: "membershipExpireDate")
        } else if currentLevel == .lifetime {
            expireDate = nil
            userDefaults.removeObject(forKey: "membershipExpireDate")
        }
    }

    private func normalizedLevel(from rawValue: String) -> MembershipLevel {
        switch rawValue {
        case MembershipLevel.monthly.rawValue:
            return .monthly
        case MembershipLevel.quarterly.rawValue:
            return .quarterly
        case MembershipLevel.yearly.rawValue:
            return .yearly
        case MembershipLevel.lifetime.rawValue:
            return .lifetime
        case "pro", "vip":
            return .monthly
        default:
            return .free
        }
    }

    private static func parseExpireDate(_ value: String?) -> Date? {
        guard let value, !value.isEmpty else { return nil }
        return dateFormatter.date(from: value) ?? iso8601Formatter.date(from: value)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private func fetchProduct(for level: MembershipLevel) async throws -> Product {
        if let cached = cachedProducts[level] {
            return cached
        }

        guard let productID = productIDs[level] else {
            throw MembershipPurchaseError.productNotConfigured
        }

        let products = try await Product.products(for: [productID])
        guard let product = products.first(where: { $0.id == productID }) else {
            throw MembershipPurchaseError.productUnavailable
        }

        cachedProducts[level] = product
        return product
    }

    private func loadAppStoreReceipt() async throws -> String {
        if let receipt = try readLocalReceipt() {
            return receipt
        }

        try await AppStore.sync()

        if let receipt = try readLocalReceipt() {
            return receipt
        }

        throw MembershipPurchaseError.missingReceipt
    }

    private func readLocalReceipt() throws -> String? {
        guard let receiptURL = Bundle.main.appStoreReceiptURL else {
            return nil
        }

        let receiptData = try Data(contentsOf: receiptURL)
        guard !receiptData.isEmpty else {
            return nil
        }

        return receiptData.base64EncodedString()
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let signedType):
            return signedType
        case .unverified:
            throw MembershipPurchaseError.purchaseVerificationFailed
        }
    }
}

// MARK: - 功能枚举
enum Feature {
    case unlimitedCharacters      // 无限角色
    case unlimitedMessages       // 无限消息
    case voiceMessage            // 语音消息
    case customEmoji            // 专属表情包
    case noAds                  // 无广告
    case customTheme            // 专属主题
    case prioritySupport         // 优先客服
    case lifetimeFeatures        // 终身专属功能

    var title: String {
        switch self {
        case .unlimitedCharacters: return "无限AI角色"
        case .unlimitedMessages: return "无限消息"
        case .voiceMessage: return "语音消息"
        case .customEmoji: return "专属表情包"
        case .noAds: return "无广告"
        case .customTheme: return "专属主题"
        case .prioritySupport: return "优先客服"
        case .lifetimeFeatures: return "终身专属"
        }
    }
}

// MARK: - 通知
extension Notification.Name {
    static let membershipPurchased = Notification.Name("membershipPurchased")
    static let membershipExpired = Notification.Name("membershipExpired")
}
