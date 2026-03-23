import SwiftUI

// MARK: - Banner 数据模型
struct BannerItem: Identifiable, Equatable {
    let id: String
    let imageURL: String
    let title: String
    let subtitle: String?
    let actionURL: String?
    
    static func == (lhs: BannerItem, rhs: BannerItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Banner 轮播组件
struct BannerCarousel: View {
    let banners: [BannerItem]
    let onTap: (BannerItem) -> Void
    
    @State private var currentIndex = 0
    @State private var offset: CGFloat = 0
    
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(spacing: 8) {
            // Banner 滚动视图
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(banners) { banner in
                        BannerCard(banner: banner)
                            .frame(width: UIScreen.main.bounds.width - 32, height: 160)
                            .onTapGesture {
                                onTap(banner)
                            }
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollTargetBehavior(.viewAligned)
            
            // 页码指示器
            if banners.count > 1 {
                HStack(spacing: 6) {
                    ForEach(0..<banners.count, id: \.self) { index in
                        Circle()
                            .fill(index == currentIndex 
                                ? DesignSystem.Colors.primary 
                                : Color.white.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .animation(.spring(response: 0.3), value: currentIndex)
                    }
                }
            }
        }
        .onReceive(timer) { _ in
            withAnimation(.easeInOut(duration: 0.5)) {
                currentIndex = (currentIndex + 1) % max(banners.count, 1)
            }
        }
    }
}

// MARK: - Banner 卡片
struct BannerCard: View {
    let banner: BannerItem
    
    var body: some View {
        ZStack {
            // 背景图
            if let url = URL(string: banner.imageURL) {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(DesignSystem.Colors.primaryGradient)
                }
            } else {
                Rectangle()
                    .fill(DesignSystem.Colors.primaryGradient)
            }
            
            // 渐变遮罩
            LinearGradient(
                colors: [.clear, .black.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // 内容
            VStack(alignment: .leading, spacing: 4) {
                Spacer()
                
                Text(banner.title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                
                if let subtitle = banner.subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
    }
}

// MARK: - 简化的Banner入口（用于首页推荐）
struct FeaturedBannerSection: View {
    let banners: [BannerItem]
    let onTap: (BannerItem) -> Void
    
    var body: some View {
        if !banners.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("精选推荐")
                    .font(.headline)
                    .foregroundColor(DesignSystem.Colors.textPrimary)
                    .padding(.horizontal)
                
                BannerCarousel(banners: banners, onTap: onTap)
            }
        }
    }
}

// MARK: - 空状态Banner（没有内容时）
struct EmptyBannerView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(DesignSystem.Colors.primaryGradient.opacity(0.2))
            
            VStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundColor(DesignSystem.Colors.primary)
                
                Text("精彩内容即将上线")
                    .font(.headline)
                    .foregroundColor(DesignSystem.Colors.textPrimary)
                
                Text("敬请期待")
                    .font(.subheadline)
                    .foregroundColor(DesignSystem.Colors.textSecondary)
            }
        }
        .frame(height: 160)
        .padding(.horizontal, 16)
    }
}

#Preview {
    VStack(spacing: 20) {
        BannerCarousel(
            banners: [
                BannerItem(
                    id: "1",
                    imageURL: "",
                    title: "新角色上线",
                    subtitle: "邂逅你的AI灵魂伴侣",
                    actionURL: nil
                ),
                BannerItem(
                    id: "2",
                    imageURL: "",
                    title: "限定活动",
                    subtitle: "参与获取限定角色",
                    actionURL: nil
                )
            ],
            onTap: { banner in
                print(banner.title)
            }
        )
        
        EmptyBannerView()
    }
}
