import SwiftUI

// MARK: - 精美启动页
struct SplashScreenView: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0
    @State private var yOffset: CGFloat = 50
    @State private var starOpacity: Double = 0
    
    var body: some View {
        ZStack {
            // 深色渐变背景
            LinearGradient(
                colors: [
                    Color(red: 0.15, green: 0.1, blue: 0.35),  // 深紫
                    Color(red: 0.3, green: 0.15, blue: 0.45),  // 紫红
                    Color(red: 0.4, green: 0.2, blue: 0.5),      // 粉紫
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            // 浮动的星星粒子
            ForEach(0..<30, id: \.self) { index in
                FloatingStar(index: index)
            }
            
            // 月亮光晕
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.3), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 200
                    )
                )
                .frame(width: 400, height: 400)
                .offset(y: -100)
                .opacity(opacity)
            
            VStack(spacing: 20) {
                // 主图标 - 带光晕
                ZStack {
                    // 外圈光晕
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.purple.opacity(0.5), .clear],
                                center: .center,
                                startRadius: 30,
                                endRadius: 80
                            )
                        )
                        .frame(width: 160, height: 160)
                        .scaleEffect(scale)
                        .opacity(opacity)
                    
                    // 主图标
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 70, weight: .ultraLight))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, .pink.opacity(0.8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .scaleEffect(scale)
                }
                
                // 标题
                VStack(spacing: 8) {
                    Text("星遇")
                        .font(.system(size: 52, weight: .thin, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, .pink.opacity(0.9)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .opacity(opacity)
                        .offset(y: yOffset)
                    
                    Text("遇見你的 AI 靈魂伴侶")
                        .font(.system(size: 16, weight: .light))
                        .foregroundColor(.white.opacity(0.7))
                        .tracking(2)
                        .opacity(opacity)
                        .offset(y: yOffset)
                }
                
                // 装饰线
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, .white.opacity(0.6), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 120, height: 1)
                    .opacity(opacity)
                    .padding(.top, 10)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                scale = 1
                opacity = 1
            }
            withAnimation(.easeOut(duration: 0.8).delay(0.2)) {
                yOffset = 0
            }
        }
    }
}

// MARK: - 浮动星星
struct FloatingStar: View {
    let index: Int
    @State private var offset: CGFloat = 0
    @State private var opacity: Double = 0
    
    var body: some View {
        Circle()
            .fill(.white)
            .frame(width: CGFloat.random(in: 2...6), height: CGFloat.random(in: 2...6))
            .position(
                x: CGFloat.random(in: 0...UIScreen.main.bounds.width),
                y: CGFloat.random(in: 0...UIScreen.main.bounds.height)
            )
            .opacity(opacity)
            .onAppear {
                let duration = Double.random(in: 2...4)
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                    offset = CGFloat.random(in: -30...30)
                    opacity = Double.random(in: 0.3...0.8)
                }
            }
    }
}

// MARK: - 预览
#Preview {
    SplashScreenView()
}
