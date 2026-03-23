import Foundation
import UIKit

// MARK: - 图片缓存管理器 (企业级优化版)
class ImageCacheManager {
    static let shared = ImageCacheManager()

    private let cache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let downloadQueue = DispatchQueue(label: "ImageDownload", qos: .utility, attributes: .concurrent)
    private let processingQueue = DispatchQueue(label: "ImageProcessing", qos: .userInitiated)

    // 占位图
    private var placeholderImage: UIImage?

    // 缓存配置 - 优化版本
    private let memoryCacheLimit = 200  // 内存缓存数量 (增加)
    private let diskCacheLimit: Int64 = 500 * 1024 * 1024 // 磁盘缓存 500MB (增加)
    private let diskCacheExpiry: TimeInterval = 14 * 24 * 60 * 60 // 14天 (增加)

    private var diskCacheDirectory: URL {
        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        let diskCache = paths[0].appendingPathComponent("ImageCache")

        if !fileManager.fileExists(atPath: diskCache.path) {
            try? fileManager.createDirectory(at: diskCache, withIntermediateDirectories: true)
        }

        return diskCache
    }

    private init() {
        // 配置内存缓存
        cache.countLimit = memoryCacheLimit
        cache.totalCostLimit = 50 * 1024 * 1024 // 50MB

        // 监听内存警告
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )

        // 启动时清理过期缓存
        cleanupExpiredCache()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleMemoryWarning() {
        // 清理内存缓存
        cache.removeAllObjects()
    }

    // MARK: - 占位图
    func setPlaceholder(_ image: UIImage?) {
        placeholderImage = image
    }

    // MARK: - 加载图片 (企业级优化版)
    func loadImage(
        from urlString: String,
        placeholder: UIImage? = nil,
        completion: @escaping (UIImage?, Bool) -> Void
    ) {
        let cacheKey = urlString.sha256Hash
        let placeholderToUse = placeholder ?? placeholderImage

        // 0. 先显示占位图
        if let placeholder = placeholderToUse {
            DispatchQueue.main.async {
                completion(placeholder, false)
            }
        }

        // 1. 检查内存缓存
        if let cachedImage = cache.object(forKey: cacheKey as NSString) {
            DispatchQueue.main.async {
                completion(cachedImage, true)
            }
            return
        }

        // 2. 检查磁盘缓存
        downloadQueue.async { [weak self] in
            guard let self = self else { return }

            if let diskImage = self.loadFromDisk(key: cacheKey) {
                self.cache.setObject(diskImage, forKey: cacheKey as NSString)
                DispatchQueue.main.async {
                    completion(diskImage, true)
                }
                return
            }

            // 3. 下载图片
            guard let url = URL(string: urlString) else {
                DispatchQueue.main.async {
                    completion(placeholderToUse, false)
                }
                return
            }

            var request = URLRequest(url: url)
            request.cachePolicy = .returnCacheDataElseLoad
            request.timeoutInterval = 30

            URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
                guard let self = self,
                      let data = data,
                      let httpResponse = response as? HTTPURLResponse,
                      httpResponse.statusCode == 200,
                      let image = UIImage(data: data),
                      error == nil else {
                    DispatchQueue.main.async {
                        completion(placeholderToUse, false)
                    }
                    return
                }

                // 后处理：图片压缩和下采样
                self.processingQueue.async {
                    let processedImage = self.processImage(image)

                    // 保存到缓存
                    self.cache.setObject(processedImage, forKey: cacheKey as NSString)
                    self.saveToDisk(image: processedImage, key: cacheKey)

                    DispatchQueue.main.async {
                        completion(processedImage, true)
                    }
                }
            }.resume()
        }
    }

    // MARK: - 图片后处理
    private func processImage(_ image: UIImage) -> UIImage {
        // 限制最大尺寸
        let maxSize: CGFloat = 1024
        let size = image.size

        if size.width <= maxSize && size.height <= maxSize {
            return image
        }

        let scale = min(maxSize / size.width, maxSize / size.height)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: - 渐进式加载 (用于大图)
    func loadImageProgressive(
        from urlString: String,
        progressHandler: @escaping (UIImage?) -> Void,
        completion: @escaping (UIImage?) -> Void
    ) {
        let cacheKey = urlString.sha256Hash

        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }

        // 检查缓存
        if let cachedImage = cache.object(forKey: cacheKey as NSString) {
            completion(cachedImage)
            return
        }

        let configuration = URLSessionConfiguration.default
        configuration.httpMaximumConnectionsPerHost = 4

        let session = URLSession(configuration: configuration, delegate: nil, delegateQueue: nil)

        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad

        session.dataTask(with: request) { [weak self] data, _, error in
            guard let self = self,
                  let data = data,
                  let image = UIImage(data: data),
                  error == nil else {
                DispatchQueue.main.async {
                    completion(nil)
                }
                return
            }

            // 保存缓存
            self.cache.setObject(image, forKey: cacheKey as NSString)
            self.saveToDisk(image: image, key: cacheKey)

            DispatchQueue.main.async {
                completion(image)
            }
        }.resume()
    }

    // MARK: - 预加载图片 (企业级优化版)
    func preloadImages(urls: [String], priority: Operation.QueuePriority = .normal) {
        let limitedUrls = Array(urls.prefix(20)) // 限制一次预加载数量

        for urlString in limitedUrls {
            loadImage(from: urlString) { _, _ in }
        }
    }

    // MARK: - 预加载可见区域图片 (用于列表滚动优化)
    func preloadVisibleImages(urls: [String], visibleRange: Range<Int>) {
        let visibleUrls = urls.suffix(from: visibleRange.lowerBound)
                                .prefix(visibleRange.upperBound - visibleRange.lowerBound)
                                .map { $0 }

        preloadImages(urls: Array(visibleUrls))
    }

    // MARK: - 取消预加载
    func cancelPreload(urls: [String]) {
        // 可以通过标记来取消正在进行的下载
    }

    // MARK: - 磁盘缓存
    private func saveToDisk(image: UIImage, key: String) {
        let fileURL = diskCacheDirectory.appendingPathComponent(key)

        guard let data = image.jpegData(compressionQuality: 0.8) else { return }

        try? data.write(to: fileURL)
    }

    private func loadFromDisk(key: String) -> UIImage? {
        let fileURL = diskCacheDirectory.appendingPathComponent(key)

        guard fileManager.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }

        return image
    }

    // MARK: - 清除缓存
    func clearCache() {
        cache.removeAllObjects()

        try? fileManager.removeItem(at: diskCacheDirectory)
        try? fileManager.createDirectory(at: diskCacheDirectory, withIntermediateDirectories: true)
    }

    // MARK: - 清理过期缓存
    private func cleanupExpiredCache() {
        processingQueue.async { [weak self] in
            guard let self = self else { return }

            let expiryDate = Date().addingTimeInterval(-self.diskCacheExpiry)

            guard let contents = try? self.fileManager.contentsOfDirectory(
                at: self.diskCacheDirectory,
                includingPropertiesForKeys: [.creationDateKey],
                options: .skipsHiddenFiles
            ) else { return }

            for fileURL in contents {
                guard let attributes = try? fileURL.resourceValues(forKeys: [.creationDateKey]),
                      let creationDate = attributes.creationDate,
                      creationDate < expiryDate else {
                    continue
                }

                try? self.fileManager.removeItem(at: fileURL)
            }

            // 检查缓存大小，如果超限则清理
            self.cleanupIfNeeded()
        }
    }

    // MARK: - 检查并清理缓存 (如果超限)
    private func cleanupIfNeeded() {
        let currentSize = getCacheSize()

        guard currentSize > diskCacheLimit else { return }

        // 按修改时间排序，删除最旧的
        guard let contents = try? fileManager.contentsOfDirectory(
            at: diskCacheDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: .skipsHiddenFiles
        ) else { return }

        let sortedFiles = contents.sorted { url1, url2 in
            let date1 = (try? url1.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
            let date2 = (try? url2.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
            return date1 < date2
        }

        var freedSpace: Int64 = 0
        let targetFree = currentSize - diskCacheLimit / 2 // 释放一半超出的空间

        for fileURL in sortedFiles {
            guard freedSpace < targetFree else { break }

            if let size = (try? fileURL.resourceValues(forKeys: [.fileSizeKey]))?.fileSize {
                try? fileManager.removeItem(at: fileURL)
                freedSpace += Int64(size)
            }
        }
    }

    // MARK: - 缓存大小
    func getCacheSize() -> Int64 {
        var totalSize: Int64 = 0

        if let contents = try? fileManager.contentsOfDirectory(at: diskCacheDirectory, includingPropertiesForKeys: [.fileSizeKey]) {
            for url in contents {
                if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                    totalSize += Int64(size)
                }
            }
        }

        return totalSize
    }
}

// MARK: - String SHA256 扩展
import CommonCrypto

extension String {
    var sha256Hash: String {
        let data = Data(self.utf8)
        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))

        data.withUnsafeBytes { buffer in
            _ = CC_SHA256(buffer.baseAddress, CC_LONG(buffer.count), &hash)
        }

        return hash.map { String(format: "%02x", $0) }.joined()
    }
}
