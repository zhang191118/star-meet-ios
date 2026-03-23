import Foundation

// MARK: - 缓存管理器
class CacheManager {
    static let shared = CacheManager()

    private let userDefaults = UserDefaults.standard
    private let fileManager = FileManager.default

    // 缓存目录
    private var cacheDirectory: URL {
        fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    private init() {}

    // MARK: - 内存缓存
    private var memoryCache = NSCache<NSString, AnyObject>()

    // MARK: - 设置内存缓存
    func setMemoryCache<T: AnyObject>(_ object: T, forKey key: String) {
        memoryCache.setObject(object, forKey: key as NSString)
    }

    // MARK: - 获取内存缓存
    func getMemoryCache<T: AnyObject>(forKey key: String) -> T? {
        memoryCache.object(forKey: key as NSString) as? T
    }

    // MARK: - 移除内存缓存
    func removeMemoryCache(forKey key: String) {
        memoryCache.removeObject(forKey: key as NSString)
    }

    // MARK: - 磁盘缓存
    func saveToDisk<T: Encodable>(_ object: T, forKey key: String) {
        do {
            let data = try JSONEncoder().encode(object)
            let url = cacheDirectory.appendingPathComponent(key)
            try data.write(to: url)
        } catch {
            print("Cache save error: \(error)")
        }
    }

    func loadFromDisk<T: Decodable>(forKey key: String, type: T.Type) -> T? {
        let url = cacheDirectory.appendingPathComponent(key)

        guard fileManager.fileExists(atPath: url.path) else { return nil }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(type, from: data)
        } catch {
            print("Cache load error: \(error)")
            return nil
        }
    }

    // MARK: - UserDefaults 缓存
    func saveToUserDefaults<T: Encodable>(_ object: T, forKey key: String) {
        do {
            let data = try JSONEncoder().encode(object)
            userDefaults.set(data, forKey: key)
        } catch {
            print("UserDefaults save error: \(error)")
        }
    }

    func loadFromUserDefaults<T: Decodable>(forKey key: String, type: T.Type) -> T? {
        guard let data = userDefaults.data(forKey: key) else { return nil }

        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            print("UserDefaults load error: \(error)")
            return nil
        }
    }

    // MARK: - 消息缓存
    func cacheMessages(_ messages: [Message], forCharacter characterID: String) {
        let key = "messages_\(characterID)"
        saveToDisk(messages, forKey: key)
        // 将数组转换为 Data 存储
        if let data = try? JSONEncoder().encode(messages) {
            setMemoryCache(data as NSData, forKey: key)
        }
    }

    func getCachedMessages(forCharacter characterID: String) -> [Message]? {
        let key = "messages_\(characterID)"

        // 先检查内存缓存
        if let cachedData: NSData = getMemoryCache(forKey: key),
           let messages = try? JSONDecoder().decode([Message].self, from: cachedData as Data) {
            return messages
        }

        // 再检查磁盘缓存
        let cached: [Message]? = loadFromDisk(forKey: key, type: [Message].self)
        if let messages = cached {
            // 存入内存缓存
            if let data = try? JSONEncoder().encode(messages) {
                setMemoryCache(data as NSData, forKey: key)
            }
        }
        return cached
    }

    // MARK: - 角色缓存
    func cacheCharacters(_ characters: [AICharacter]) {
        saveToUserDefaults(characters, forKey: "cached_characters")
    }

    func getCachedCharacters() -> [AICharacter]? {
        loadFromUserDefaults(forKey: "cached_characters", type: [AICharacter].self)
    }

    // MARK: - 清除缓存
    func clearAllCache() {
        // 清除内存缓存
        memoryCache.removeAllObjects()

        // 清除磁盘缓存
        do {
            let contents = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            for url in contents {
                try fileManager.removeItem(at: url)
            }
        } catch {
            print("Clear cache error: \(error)")
        }

        // 清除 UserDefaults 缓存
        let keys = userDefaults.dictionaryRepresentation().keys.filter { $0.hasPrefix("cached_") }
        for key in keys {
            userDefaults.removeObject(forKey: key)
        }
    }

    // MARK: - 缓存大小
    func getCacheSize() -> Int64 {
        var totalSize: Int64 = 0

        do {
            let contents = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey])
            for url in contents {
                let attributes = try fileManager.attributesOfItem(atPath: url.path)
                if let size = attributes[.size] as? Int64 {
                    totalSize += size
                }
            }
        } catch {
            print("Get cache size error: \(error)")
        }

        return totalSize
    }

    func formatCacheSize() -> String {
        let size = getCacheSize()
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }
}
