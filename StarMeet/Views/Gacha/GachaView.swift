import SwiftUI

struct GachaView: View {
    @StateObject private var gachaManager = GachaManager.shared
    @StateObject private var currencyManager = CurrencyManager.shared
    @State private var showingResult = false
    @State private var isAnimating = false
    @State private var gachaResult: GachaResult?
    @State private var selectedPoolId: String?
    @State private var animationCards: [GachaCardDisplay] = []
    @State private var showParticleEffect = false
    @State private var showProbabilitySheet = false

    private var selectedPool: GachaPool? {
        if let selectedPoolId {
            return gachaManager.pools.first(where: { $0.pool_id == selectedPoolId })
        }
        return gachaManager.currentPool
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                DesignSystem.Colors.night
                    .ignoresSafeArea()
                
                if showParticleEffect {
                    GachaParticleView()
                        .allowsHitTesting(false)
                }
                
                VStack(spacing: 0) {
                    poolHeader
                    
                    Spacer()
                    
                    gachaDisplayArea
                    
                    Spacer()
                    
                    pullButtons
                    guaranteeProgress
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .navigationTitle("抽卡")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 16) {
                        CurrencyBadge(currency: .moon, amount: currencyManager.moonBalance)
                        
                        Button {
                            showProbabilitySheet = true
                        } label: {
                            Image(systemName: "chart.bar.fill")
                                .foregroundColor(DesignSystem.Colors.primary)
                        }
                    }
                }
            }
            .sheet(isPresented: $showProbabilitySheet) {
                GachaProbabilityView(pool: selectedPool)
            }
            .onAppear {
                loadData()
                currencyManager.loadBalance()
            }
            .onReceive(gachaManager.$pools) { pools in
                syncSelectedPool(with: pools)
            }
            .onChange(of: selectedPoolId) { poolID in
                guard let poolID else { return }
                gachaManager.currentPool = gachaManager.pools.first(where: { $0.pool_id == poolID })
            }
            .fullScreenCover(isPresented: $showingResult) {
                if let result = gachaResult {
                    GachaResultView(result: result) {
                        showingResult = false
                    }
                }
            }
        }
    }
    
    private var poolHeader: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(gachaManager.pools) { pool in
                    PoolCard(pool: pool, isSelected: pool.pool_id == selectedPoolId)
                        .onTapGesture {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedPoolId = pool.pool_id
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        }
                }
                
                if gachaManager.pools.isEmpty {
                    ForEach([0, 1], id: \.self) { _ in
                        PoolCard(pool: GachaPool(pool_id: "default", name: "常驻卡池", type: "permanent", start_time: nil, end_time: nil, is_active: true, ssr_rate: 0.01, sr_rate: 0.04, r_rate: 0.15, n_guarantee: 80, price: 160), isSelected: selectedPoolId == "default")
                            .onTapGesture {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedPoolId = "default"
                                }
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                    }
                }
            }
            .padding(.vertical, 12)
        }
    }
    
    private var gachaDisplayArea: some View {
        ZStack {
            if isAnimating {
                GachaAnimationScene(isAnimating: isAnimating)
            } else {
                ForEach(animationCards) { card in
                    GachaCardAnimationView(card: card, isAnimating: isAnimating)
                }
            }
            
            if animationCards.isEmpty && !isAnimating {
                VStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(DesignSystem.Colors.purpleGradient)
                            .frame(width: 120, height: 120)
                            .blur(radius: 30)
                        
                        Image(systemName: "sparkles")
                            .font(.system(size: 60))
                            .foregroundStyle(DesignSystem.Colors.purpleGradient)
                    }
                    
                    Text("选择卡池开始抽卡")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                    
                    if selectedPoolId != nil {
                        Text("单抽 \(gachaManager.singlePullPrice) 月亮")
                            .font(.subheadline)
                            .foregroundColor(DesignSystem.Colors.primary.opacity(0.8))
                    }
                }
            }
        }
        .frame(height: 320)
    }
    
    private var pullButtons: some View {
        VStack(spacing: 16) {
            Button {
                performGacha(count: 10)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "star.fill")
                    Text("十连抽卡")
                    Text("¥\(gachaManager.tenPullPrice)")
                        .font(.caption)
                        .opacity(0.8)
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    LinearGradient(
                        colors: [DesignSystem.Colors.primary, DesignSystem.Colors.primary.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .shadow(color: DesignSystem.Colors.primary.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .disabled(isAnimating || gachaManager.currentPool == nil)
            .opacity(isAnimating ? 0.6 : 1)
            
            Button {
                performGacha(count: 1)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "moon.fill")
                    Text("单抽")
                    Text("¥\(gachaManager.singlePullPrice)")
                        .font(.caption)
                        .opacity(0.8)
                }
                .font(.headline)
                .foregroundColor(DesignSystem.Colors.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(DesignSystem.Colors.primary, lineWidth: 2)
                )
            }
            .disabled(isAnimating || gachaManager.currentPool == nil)
            .opacity(isAnimating ? 0.6 : 1)
        }
    }
    
    private var guaranteeProgress: some View {
        VStack(spacing: 8) {
            HStack {
                Text("保底进度")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                
                Spacer()
                
                // 更明确的保底提示
                let remaining = (gachaManager.currentPool?.n_guarantee ?? 80) - gachaManager.currentGuarantee
                if remaining > 0 {
                    Text("还差 \(remaining) 次必出SSR")
                        .font(.caption)
                        .foregroundColor(DesignSystem.Colors.primary.opacity(0.9))
                } else {
                    Text("保底已触发！")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                }
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.white.opacity(0.2))
                        .frame(height: 8)
                    
                    let progress = Double(gachaManager.currentGuarantee) / Double(gachaManager.currentPool?.n_guarantee ?? 80)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(DesignSystem.Colors.purpleGradient)
                        .frame(width: geometry.size.width * progress, height: 8)
                        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: gachaManager.currentGuarantee)
                }
            }
            .frame(height: 8)
        }
        .padding(.top, 16)
    }
    
    private func loadData() {
        gachaManager.loadPools()
        gachaManager.loadGachaHistory()
    }

    private func syncSelectedPool(with pools: [GachaPool]) {
        guard !pools.isEmpty else {
            selectedPoolId = "default"
            gachaManager.currentPool = nil
            return
        }

        if let selectedPoolId,
           let matchedPool = pools.first(where: { $0.pool_id == selectedPoolId }) {
            gachaManager.currentPool = matchedPool
            return
        }

        let preferredPool = pools.first(where: \.is_active) ?? pools[0]
        selectedPoolId = preferredPool.pool_id
        gachaManager.currentPool = preferredPool
    }
    
    private func performGacha(count: Int) {
        guard let poolId = selectedPoolId else { return }
        
        // 触觉反馈 - 开始抽卡
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        
        isAnimating = true
        animationCards = []
        showParticleEffect = true
        
        gachaManager.drawGacha(poolId: poolId, count: count) { result in
            if let result = result {
                self.gachaResult = result
                
                // 检查是否有SSR
                let hasSSR = result.characters.contains { $0.star_level >= 4 }
                let hasSR = result.characters.contains { $0.star_level >= 3 }
                
                // 根据结果触觉反馈
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    if hasSSR {
                        // SSR - 强烈触觉反馈 + 屏幕震动
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                        
                        // 延迟显示结果，让玩家感受SSR的期待感
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            self.isAnimating = false
                            self.showParticleEffect = false
                            self.showingResult = true
                        }
                    } else if hasSR {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                            self.isAnimating = false
                            self.showParticleEffect = false
                            self.showingResult = true
                        }
                    } else {
                        UINotificationFeedbackGenerator().notificationOccurred(.warning)
                        
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            self.isAnimating = false
                            self.showParticleEffect = false
                            self.showingResult = true
                        }
                    }
                }
            } else {
                self.isAnimating = false
                self.showParticleEffect = false
                UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            }
        }
    }
}

struct PoolCard: View {
    let pool: GachaPool
    let isSelected: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(pool.name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                if pool.isLimited || pool.type == "limited" {
                    Text("限定")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .clipShape(Capsule())
                }
            }
            
            Text("¥\(pool.price)/抽")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
            
            if pool.type == "event" {
                Text("活动")
                    .font(.caption2)
                    .foregroundColor(DesignSystem.Colors.primary)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(isSelected ? DesignSystem.Colors.primary.opacity(0.3) : Color.white.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isSelected ? DesignSystem.Colors.primary : Color.clear, lineWidth: 2)
        )
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
    }
}

struct CurrencyBadge: View {
    let currency: CurrencyType
    let amount: Int64
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: currency.icon)
                .font(.system(size: 12))
            Text("\(amount)")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundColor(currency.color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.3))
        )
    }
}

struct GachaParticleView: View {
    @State private var particles: [GachaParticle] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(particles) { particle in
                    Circle()
                        .fill(particle.color)
                        .frame(width: particle.size, height: particle.size)
                        .position(particle.position)
                        .opacity(particle.opacity)
                }
            }
            .onAppear {
                createParticles(in: geometry.size)
                animateParticles()
            }
        }
        .allowsHitTesting(false)
    }
    
    private func createParticles(in size: CGSize) {
        particles = (0..<30).map { _ in
            GachaParticle(
                position: CGPoint(x: CGFloat.random(in: 0...size.width), y: size.height + 20),
                color: [Color.yellow, Color.pink, Color.purple, Color.orange].randomElement()!,
                size: CGFloat.random(in: 4...12),
                opacity: Double.random(in: 0.5...1)
            )
        }
    }
    
    private func animateParticles() {
        withAnimation(.easeOut(duration: 2.0)) {
            for i in particles.indices {
                particles[i].position.y -= 400
                particles[i].opacity = 0
            }
        }
    }
}

struct GachaParticle: Identifiable {
    let id = UUID()
    var position: CGPoint
    let color: Color
    let size: CGFloat
    var opacity: Double
}

struct GachaAnimationScene: View {
    let isAnimating: Bool
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 0.8
    @State private var pulseScale: CGFloat = 1.0
    @State private var ringScales: [CGFloat] = Array(repeating: 0.5, count: 5)
    @State private var ringOpacities: [Double] = Array(repeating: 0.0, count: 5)
    
    var body: some View {
        ZStack {
            // 多层光环效果
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                DesignSystem.Colors.primary.opacity(ringOpacities[index]),
                                DesignSystem.Colors.secondary.opacity(ringOpacities[index] * 0.5),
                                .clear
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 3
                    )
                    .frame(
                        width: 150 + CGFloat(index * 40) * ringScales[index],
                        height: 150 + CGFloat(index * 40) * ringScales[index]
                    )
                    .rotationEffect(.degrees(rotation + Double(index * 20)))
                    .scaleEffect(ringScales[index])
            }
            
            // 中央光球
            ZStack {
                // 脉冲光晕
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                DesignSystem.Colors.primary.opacity(0.5),
                                DesignSystem.Colors.primary.opacity(0.2),
                                .clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 80
                        )
                    )
                    .scaleEffect(pulseScale)
                
                // 核心
                Circle()
                    .fill(DesignSystem.Colors.purpleGradient)
                    .frame(width: 60, height: 60)
                    .shadow(color: DesignSystem.Colors.primary.opacity(0.8), radius: 20)
                
                // 星星图标
                Image(systemName: "star.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.white)
            }
        }
        .onAppear {
            // 旋转动画
            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            
            // 脉冲动画
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                pulseScale = 1.3
            }
            
            // 圆环扩散动画
            for i in 0..<5 {
                withAnimation(.easeOut(duration: 1.5).delay(Double(i) * 0.2)) {
                    ringScales[i] = 1.5
                    ringOpacities[i] = 0.8
                }
                withAnimation(.easeIn(duration: 1.5).delay(Double(i) * 0.2 + 1.0)) {
                    ringOpacities[i] = 0
                }
            }
        }
    }
}

#Preview {
    GachaView()
}

struct GachaCardDisplay: Identifiable {
    let id = UUID()
    let rarity: GachaRarity
    let name: String
    let avatar: String?
}

struct GachaCardAnimationView: View {
    let card: GachaCardDisplay
    let isAnimating: Bool
    
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var rotation: Double = 0
    @State private var glowRadius: CGFloat = 0
    @State private var sparkleScale: CGFloat = 0
    
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                // 背景光晕 - 根据稀有度
                Circle()
                    .fill(rarityGradient)
                    .frame(width: 120 + glowRadius, height: 120 + glowRadius)
                    .blur(radius: isAnimating ? 10 : 30)
                
                // 角色头像
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.gray.opacity(0.5), .gray.opacity(0.3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                
                Image(systemName: "person.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.white)
                
                // SSR特效 - 光线
                if card.rarity == .SSR {
                    SSRLightRays(isAnimating: isAnimating)
                }
                
                // 星级飘动
                StarBurstAnimation(rarity: card.rarity)
                
                // 闪烁特效
                ForEach(0..<6, id: \.self) { index in
                    Image(systemName: "sparkle")
                        .foregroundColor(.white)
                        .font(.system(size: 12))
                        .offset(
                            x: cos(Double(index) * .pi / 3) * 50 * sparkleScale,
                            y: sin(Double(index) * .pi / 3) * 50 * sparkleScale
                        )
                        .opacity(isAnimating ? sparkleScale : 0)
                }
            }
            
            // 角色名称
            Text(card.name)
                .font(.headline)
                .foregroundColor(.white)
            
            // 稀有度标签
            Text(card.rarity.displayName)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(rarityColor)
                .textShadow(color: rarityColor.opacity(0.5), radius: 5)
        }
        .scaleEffect(scale)
        .opacity(opacity)
        .rotationEffect(.degrees(rotation))
        .onAppear {
            // 入场动画
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
                scale = 1
                opacity = 1
            }
            
            // 持续旋转
            withAnimation(.linear(duration: 3).repeatForever(autoreverses: true)) {
                rotation = 3
            }
            
            // 光晕动画
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                glowRadius = 20
            }
            // 闪烁动画
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                sparkleScale = 1
            }
        }
    }
    
    private var rarityGradient: LinearGradient {
        switch card.rarity {
        case .SSR:
            return LinearGradient(
                colors: [.orange, .yellow, .white, .yellow, .orange],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .SR:
            return LinearGradient(
                colors: [.purple, .pink, .purple],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .R:
            return LinearGradient(
                colors: [.blue, .cyan, .blue],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .N:
            return LinearGradient(
                colors: [.gray, .gray.opacity(0.5)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
    
    private var rarityColor: Color {
        switch card.rarity {
        case .SSR: return .yellow
        case .SR: return .purple
        case .R: return .blue
        case .N: return .gray
        }
    }
}

// MARK: - 文字阴影修饰器
struct TextShadowModifier: ViewModifier {
    let color: Color
    let radius: CGFloat
    
    func body(content: Content) -> some View {
        content
            .shadow(color: color, radius: radius)
    }
}

extension View {
    func textShadow(color: Color, radius: CGFloat) -> some View {
        modifier(TextShadowModifier(color: color, radius: radius))
    }
}

struct GachaResultView: View {
    let result: GachaResult
    let onDismiss: () -> Void
    
    @State private var showCards = false
    @State private var cards: [GachaCardDisplay] = []
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Text("恭喜获得")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(cards) { card in
                            ResultCard(card: card)
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(maxHeight: 400)
                
                Button {
                    onDismiss()
                } label: {
                    Text("收下奖励")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(width: 200, height: 50)
                        .background(DesignSystem.Colors.purpleGradient)
                        .clipShape(Capsule())
                }
            }
            .padding()
        }
        .onAppear {
            cards = result.characters.map { userChar in
                GachaCardDisplay(
                    rarity: userChar.character?.name == nil ? .N : 
                        (userChar.star_level >= 4 ? .SSR : 
                         (userChar.star_level >= 3 ? .SR : 
                          (userChar.star_level >= 2 ? .R : .N))),
                    name: userChar.character?.name ?? "角色",
                    avatar: userChar.character?.avatar
                )
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                showCards = true
            }
        }
    }
}

struct ResultCard: View {
    let card: GachaCardDisplay
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(rarityGradient)
                    .frame(width: 80, height: 80)
                
                Image(systemName: "person.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.white)
            }
            
            Text(card.name)
                .font(.subheadline)
                .foregroundColor(.white)
            
            Text(card.rarity.displayName)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(rarityColor)
        }
        .padding()
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var rarityGradient: LinearGradient {
        switch card.rarity {
        case .SSR:
            return LinearGradient(colors: [.orange, .yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .SR:
            return LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .R:
            return LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .N:
            return LinearGradient(colors: [.gray, .gray.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
    
    private var rarityColor: Color {
        switch card.rarity {
        case .SSR: return .orange
        case .SR: return .purple
        case .R: return .blue
        case .N: return .gray
        }
    }
}

// MARK: - SSR光线动画
struct SSRLightRays: View {
    let isAnimating: Bool
    @State private var rays: [SSRRay] = []
    @State private var isRaysAnimating = false
    
    var body: some View {
        ZStack {
            ForEach(rays) { ray in
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.8), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: ray.width, height: 150)
                    .offset(x: ray.x, y: ray.y)
                    .rotationEffect(.degrees(ray.rotation))
                    .opacity(ray.opacity)
            }
        }
        .onAppear {
            if isAnimating {
                startRaysAnimation()
            }
        }
    }
    
    private func startRaysAnimation() {
        for i in 0..<8 {
            rays.append(SSRRay(
                id: i,
                x: 0,
                y: 0,
                width: 2 + Double.random(in: 1...3),
                rotation: Double(i) * 45,
                opacity: 0
            ))
        }
        
        withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
            isRaysAnimating = true
        }
        
        for i in 0..<rays.count {
            withAnimation(.easeInOut(duration: 1.0 + Double(i) * 0.1).repeatForever(autoreverses: true)) {
                rays[i].opacity = Double.random(in: 0.3...0.9)
            }
        }
    }
}

struct SSRRay: Identifiable {
    let id: Int
    var x: CGFloat
    var y: CGFloat
    var width: Double
    var rotation: Double
    var opacity: Double
}

// MARK: - 星星爆发动画
struct StarBurstAnimation: View {
    let rarity: GachaRarity
    @State private var stars: [StarItem] = []
    
    var body: some View {
        ZStack {
            ForEach(stars) { star in
                Image(systemName: "star.fill")
                    .font(.system(size: star.size))
                    .foregroundColor(starColor)
                    .offset(x: star.x, y: star.y)
                    .opacity(star.opacity)
                    .scaleEffect(star.scale)
            }
        }
        .onAppear {
            if rarity == .SSR || rarity == .SR {
                startAnimation()
            }
        }
    }
    
    private var starColor: Color {
        switch rarity {
        case .SSR: return .yellow
        case .SR: return .orange
        default: return .gray
        }
    }
    
    private func startAnimation() {
        let count = rarity == .SSR ? 15 : 10
        
        for i in 0..<count {
            stars.append(StarItem(
                id: i,
                x: 0,
                y: 0,
                size: CGFloat.random(in: 8...20),
                opacity: 1,
                scale: 1
            ))
        }
        
        withAnimation(.easeOut(duration: 0.8)) {
            for i in 0..<stars.count {
                let angle = Double(i) * (360.0 / Double(stars.count))
                let distance = CGFloat.random(in: 60...120)
                stars[i].x = cos(angle * .pi / 180) * distance
                stars[i].y = sin(angle * .pi / 180) * distance
                stars[i].opacity = 0
                stars[i].scale = 0.2
            }
        }
    }
}

struct StarItem: Identifiable {
    let id: Int
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var opacity: Double
    var scale: CGFloat
}
