import UIKit
import SwiftUI

// MARK: - 分享服务
class ShareService {
    static let shared = ShareService()
    
    private init() {}
    
    // MARK: - 分享文本
    func shareText(_ text: String, from viewController: UIViewController) {
        let activityVC = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        viewController.present(activityVC, animated: true)
    }
    
    // MARK: - 分享图片
    func shareImage(_ image: UIImage, from viewController: UIViewController) {
        let activityVC = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        viewController.present(activityVC, animated: true)
    }
    
    // MARK: - 分享URL
    func shareURL(_ url: URL, from viewController: UIViewController) {
        let activityVC = UIActivityViewController(activityItems: [url], applicationApplications: nil)
        viewController.present(activityVC, animated: true)
    }
    
    // MARK: - 分享角色
    func shareCharacter(_ character: AICharacter, from viewController: UIViewController) {
        let shareText = "快来和我一起认识\(character.name)吧！\n这是一个很棒的AI伙伴~"
        let activityVC = UIActivityViewController(activityItems: [shareText], applicationActivities: nil)
        viewController.present(activityVC, animated: true)
    }
    
    // MARK: - 分享对话截图
    func shareChatScreenshot(images: [UIImage], from viewController: UIViewController) {
        let activityVC = UIActivityViewController(activityItems: images, applicationActivities: nil)
        viewController.present(activityVC, animated: true)
    }
}

// MARK: - SwiftUI分享视图
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - 分享按钮
struct ShareButton: View {
    let character: AICharacter?
    let message: String?
    let image: UIImage?
    
    var body: some View {
        Menu {
            Button(action: shareCharacter) {
                Label("分享角色", systemImage: "person.fill")
            }
            
            if image != nil {
                Button(action: shareImage) {
                    Label("分享图片", systemImage: "photo")
                }
            }
            
            if message != nil {
                Button(action: shareText) {
                    Label("复制文字", systemImage: "doc.on.doc")
                }
            }
        } label: {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 16))
                .foregroundColor(.secondary)
        }
    }
    
    private func shareCharacter() {
        guard let character = character else { return }
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }
        ShareService.shared.shareCharacter(character, from: rootVC)
    }
    
    private func shareImage() {
        guard let image = image else { return }
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else { return }
        ShareService.shared.shareImage(image, from: rootVC)
    }
    
    private func shareText() {
        guard let message = message else { return }
        UIPasteboard.general.string = message
    }
}
