import Foundation
import Security
import CommonCrypto
import LocalAuthentication

// MARK: - 安全管理器
class SecurityManager {
    static let shared = SecurityManager()

    private let keychainService = "com.starmeet.app"

    private init() {}

    // MARK: - Keychain 操作

    func saveToKeychain(data: Data, forKey key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        // 删除已存在的
        SecItemDelete(query as CFDictionary)

        // 添加新的
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    func loadFromKeychain(forKey key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecSuccess {
            return result as? Data
        }
        return nil
    }

    func deleteFromKeychain(forKey key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - 密码加密

    func encryptPassword(_ password: String) -> String? {
        guard let data = password.data(using: .utf8) else { return nil }
        return data.base64EncodedString()
    }

    func hashPassword(_ password: String) -> String {
        guard let data = password.data(using: .utf8) else { return "" }

        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes { buffer in
            _ = CC_SHA256(buffer.baseAddress, CC_LONG(buffer.count), &hash)
        }

        return hash.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - 数据加密/解密

    func encryptData(_ data: Data, key: String) -> Data? {
        guard let keyData = key.data(using: .utf8) else { return nil }

        // 生成随机 IV
        var iv = Data(count: kCCBlockSizeAES128)
        _ = iv.withUnsafeMutableBytes { ivBytes in
            SecRandomCopyBytes(kSecRandomDefault, kCCBlockSizeAES128, ivBytes.baseAddress!)
        }

        let bufferSize = data.count + kCCBlockSizeAES128
        var buffer = Data(count: bufferSize)
        var numBytesEncrypted: size_t = 0

        let cryptStatus = keyData.withUnsafeBytes { keyBytes in
            iv.withUnsafeBytes { ivBytes in
                data.withUnsafeBytes { dataBytes in
                    buffer.withUnsafeMutableBytes { bufferBytes in
                        CCCrypt(
                            CCOperation(kCCEncrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyBytes.baseAddress,
                            kCCKeySizeAES256,
                            ivBytes.baseAddress,
                            dataBytes.baseAddress,
                            data.count,
                            bufferBytes.baseAddress,
                            bufferSize,
                            &numBytesEncrypted
                        )
                    }
                }
            }
        }

        guard cryptStatus == kCCSuccess else { return nil }

        // IV + 加密数据
        return iv + buffer.prefix(numBytesEncrypted)
    }

    func decryptData(_ encryptedData: Data, key: String) -> Data? {
        guard let keyData = key.data(using: .utf8),
              encryptedData.count > kCCBlockSizeAES128 else { return nil }

        // 分离 IV 和加密数据
        let iv = encryptedData.prefix(kCCBlockSizeAES128)
        let cipherData = encryptedData.dropFirst(kCCBlockSizeAES128)

        let bufferSize = cipherData.count + kCCBlockSizeAES128
        var buffer = Data(count: bufferSize)
        var numBytesDecrypted: size_t = 0

        let cryptStatus = keyData.withUnsafeBytes { keyBytes in
            iv.withUnsafeBytes { ivBytes in
                cipherData.withUnsafeBytes { cipherBytes in
                    buffer.withUnsafeMutableBytes { bufferBytes in
                        CCCrypt(
                            CCOperation(kCCDecrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyBytes.baseAddress,
                            kCCKeySizeAES256,
                            ivBytes.baseAddress,
                            cipherBytes.baseAddress,
                            cipherData.count,
                            bufferBytes.baseAddress,
                            bufferSize,
                            &numBytesDecrypted
                        )
                    }
                }
            }
        }

        guard cryptStatus == kCCSuccess else { return nil }

        return buffer.prefix(numBytesDecrypted)
    }

    // MARK: - Token 存储（使用 Keychain 更安全）

    func saveToken(_ token: String) {
        // 使用 Keychain 存储而不是 UserDefaults
        guard let data = token.data(using: .utf8) else { return }
        _ = saveToKeychain(data: data, forKey: "auth_token")
    }

    func getToken() -> String? {
        guard let data = loadFromKeychain(forKey: "auth_token") else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func clearToken() {
        _ = deleteFromKeychain(forKey: "auth_token")
    }

    // MARK: - 刷新 Token 存储

    func saveRefreshToken(_ token: String) {
        guard let data = token.data(using: .utf8) else { return }
        _ = saveToKeychain(data: data, forKey: "refresh_token")
    }

    func getRefreshToken() -> String? {
        guard let data = loadFromKeychain(forKey: "refresh_token") else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func clearRefreshToken() {
        _ = deleteFromKeychain(forKey: "refresh_token")
    }

    // MARK: - 生物识别认证

    /// 检查设备是否支持生物识别
    func isBiometricAvailable() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    /// 获取生物识别类型
    func biometricType() -> BiometricType {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }

        switch context.biometryType {
        case .none:
            return .none
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .opticID:
            return .opticID
        @unknown default:
            return .none
        }
    }

    /// 使用生物识别验证
    func authenticateWithBiometrics(reason: String, completion: @escaping (Bool, Error?) -> Void) {
        let context = LAContext()
        var error: NSError?

        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            completion(false, error)
            return
        }

        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                completion(success, error)
            }
        }
    }

    /// 启用生物识别保护
    func enableBiometricProtection(enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: "biometric_protection_enabled")
    }

    /// 检查是否启用了生物识别保护
    func isBiometricProtectionEnabled() -> Bool {
        return UserDefaults.standard.bool(forKey: "biometric_protection_enabled")
    }

    // MARK: - App 保护

    /// 清除所有安全数据（退出登录时调用）
    func clearAllSecureData() {
        clearToken()
        clearRefreshToken()
        _ = deleteFromKeychain(forKey: "user_id")
        _ = deleteFromKeychain(forKey: "user_info")
    }

    /// 加密文件
    func encryptFile(at sourceURL: URL, to destinationURL: URL, key: String) -> Bool {
        guard let data = try? Data(contentsOf: sourceURL),
              let encrypted = encryptData(data, key: key) else {
            return false
        }

        do {
            try encrypted.write(to: destinationURL)
            return true
        } catch {
            return false
        }
    }

    /// 解密文件
    func decryptFile(at sourceURL: URL, key: String) -> Data? {
        guard let encryptedData = try? Data(contentsOf: sourceURL) else {
            return nil
        }
        return decryptData(encryptedData, key: key)
    }

    // MARK: - 敏感数据加密存储

    func saveSecureData(_ data: String, forKey key: String) -> Bool {
        guard let dataToSave = data.data(using: .utf8),
              let encrypted = encryptData(dataToSave, key: getEncryptionKey()) else {
            return false
        }
        return saveToKeychain(data: encrypted, forKey: key)
    }

    func loadSecureData(forKey key: String) -> String? {
        guard let encrypted = loadFromKeychain(forKey: key),
              let decrypted = decryptData(encrypted, key: getEncryptionKey()),
              let string = String(data: decrypted, encoding: .utf8) else {
            return nil
        }
        return string
    }

    private func getEncryptionKey() -> String {
        // 从 Keychain 获取或生成密钥
        let key = "encryption_key"
        if let existingKey = loadFromKeychain(forKey: key) {
            return existingKey.base64EncodedString()
        }

        // 生成新密钥
        var keyData = Data(count: 32)
        _ = keyData.withUnsafeMutableBytes { bytes in
            SecRandomCopyBytes(kSecRandomDefault, 32, bytes.baseAddress!)
        }

        _ = saveToKeychain(data: keyData, forKey: key)
        return keyData.base64EncodedString()
    }
}

// MARK: - 生物识别类型
enum BiometricType {
    case none
    case touchID
    case faceID
    case opticID

    var displayName: String {
        switch self {
        case .none:
            return "无"
        case .touchID:
            return "Touch ID"
        case .faceID:
            return "Face ID"
        case .opticID:
            return "Optic ID"
        }
    }

    var iconName: String {
        switch self {
        case .none:
            return "lock"
        case .touchID:
            return "touchid"
        case .faceID:
            return "faceid"
        case .opticID:
            return "opticid"
        }
    }
}
