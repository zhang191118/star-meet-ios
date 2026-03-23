import SwiftUI

struct TypingIndicatorView: View {
    @State private var animationOffset: CGFloat = 0
    
    private let dotCount = 3
    private let dotSize: CGFloat = 8
    private let maxOffset: CGFloat = 6
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<dotCount, id: \.self) { index in
                Circle()
                    .fill(DesignSystem.Colors.primary.opacity(0.6))
                    .frame(width: dotSize, height: dotSize)
                    .offset(y: animationOffset(for: index))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(hex: "2D2D44"))
        )
        .onAppear {
            withAnimation(
                Animation
                    .easeInOut(duration: 0.6)
                    .repeatForever(autoreverses: true)
            ) {
                animationOffset = maxOffset
            }
        }
    }
    
    private func animationOffset(for index: Int) -> CGFloat {
        // 错开每个点的动画
        let delay = Double(index) * 0.15
        return sin(animationOffset + CGFloat(delay) * .pi) * maxOffset
    }
}

// MARK: - 打字动画变体1: 脉冲式
struct TypingPulseView: View {
    @State private var scale: CGFloat = 0.8
    
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(DesignSystem.Colors.primaryGradient)
                    .frame(width: 10, height: 10)
                    .scaleEffect(scale(for: index))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(hex: "2D2D44"))
        )
        .onAppear {
            withAnimation(
                Animation
                    .easeInOut(duration: 0.8)
                    .repeatForever(autoreverses: true)
            ) {
                scale = 1.2
            }
        }
    }
    
    private func scale(for index: Int) -> CGFloat {
        let delay = Double(index) * 0.2
        return scale + CGFloat(sin((scale + CGFloat(delay)) * .pi)) * 0.3
    }
}

// MARK: - 打字动画变体2: 波浪式
struct TypingWaveView: View {
    @State private var phases: [CGFloat] = Array(repeating: 0, count: 5)
    
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(DesignSystem.Colors.primary.opacity(0.7))
                    .frame(width: 4, height: 16 + phases[index] * 10)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(hex: "2D2D44"))
        )
        .onAppear {
            for i in 0..<5 {
                withAnimation(
                    Animation
                        .easeInOut(duration: 0.5)
                        .repeatForever(autoreverses: true)
                        .delay(Double(i) * 0.1)
                ) {
                    phases[i] = 1
                }
            }
        }
    }
}

// MARK: - AI正在输入文字
struct AITypingTextView: View {
    var body: some View {
        HStack(spacing: 8) {
            TypingIndicatorView()
            
            Text("AI正在输入...")
                .font(.caption)
                .foregroundColor(.white.opacity(0.5))
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        TypingIndicatorView()
        TypingPulseView()
        TypingWaveView()
        AITypingTextView()
    }
    .padding()
    .background(Color.black)
}
