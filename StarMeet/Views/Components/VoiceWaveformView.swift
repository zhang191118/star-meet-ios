import SwiftUI

// MARK: - 语音波形视图
struct VoiceWaveformView: View {
    let audioLevel: Float
    let isPlaying: Bool

    @State private var animating = false

    private let barCount = 20
    private let maxHeight: CGFloat = 30

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<barCount, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(DesignSystem.Colors.primary)
                    .frame(width: 3, height: barHeight(for: index))
                    .animation(.easeInOut(duration: 0.15), value: audioLevel)
            }
        }
        .onAppear {
            if isPlaying {
                animating = true
            }
        }
        .onChange(of: isPlaying) { newValue in
            animating = newValue
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        let normalizedLevel = CGFloat(audioLevel)
        let randomFactor = CGFloat.random(in: 0.3...1.0)

        if isPlaying {
            let baseHeight = maxHeight * 0.3
            let dynamicHeight = maxHeight * normalizedLevel * randomFactor
            return max(baseHeight, dynamicHeight)
        } else {
            return maxHeight * 0.3
        }
    }
}

// MARK: - 语音消息气泡
struct VoiceMessageBubble: View {
    let duration: TimeInterval
    let isPlaying: Bool
    let audioLevel: Float
    let onPlay: () -> Void

    var body: some View {
        Button(action: onPlay) {
            HStack(spacing: 12) {
                // 播放按钮
                ZStack {
                    Circle()
                        .fill(DesignSystem.Colors.primary)
                        .frame(width: 36, height: 36)

                    if isPlaying {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    } else {
                        Image(systemName: "play.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                // 波形图
                VoiceWaveformView(audioLevel: audioLevel, isPlaying: isPlaying)
                    .frame(height: 30)

                // 时长
                Text(formatDuration(duration))
                    .font(DesignSystem.Typography.caption1)
                    .foregroundColor(DesignSystem.Colors.textSecondary)
                    .frame(width: 40)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(DesignSystem.Colors.backgroundSecondary)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - 录音波形视图
struct RecordingWaveformView: View {
    let audioLevel: Float
    let isRecording: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<30, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(isRecording ? Color.red : Color.gray.opacity(0.3))
                    .frame(width: 3, height: barHeight(for: index))
                    .animation(.easeInOut(duration: 0.1), value: audioLevel)
            }
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        let normalizedLevel = CGFloat(audioLevel)
        let baseHeight: CGFloat = 8
        let maxHeight: CGFloat = 40

        if isRecording {
            let randomFactor = CGFloat.random(in: 0.5...1.0)
            let dynamicHeight = baseHeight + (maxHeight - baseHeight) * normalizedLevel * randomFactor
            return dynamicHeight
        } else {
            return baseHeight
        }
    }
}

// MARK: - 预览
