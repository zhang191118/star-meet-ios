import SwiftUI
import AVFoundation

// MARK: - 语音消息视图
struct VoiceMessageView: View {
    let voiceURL: String?
    let duration: Double?
    let isPlaying: Bool
    let isMine: Bool
    let onPlay: () -> Void
    
    @State private var progress: Double = 0
    
    var body: some View {
        Button(action: onPlay) {
            HStack(spacing: 8) {
                // 播放按钮
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 14))
                    .foregroundColor(isMine ? .white : Color(hex: "FF6B9D"))
                
                // 波形图
                VoiceWaveformView(progress: isPlaying ? progress : 0, isMine: isMine)
                    .frame(width: 60, height: 20)
                
                // 时长
                Text(formatDuration(duration ?? 0))
                    .font(.system(size: 12))
                    .foregroundColor(isMine ? .white.opacity(0.8) : .gray)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isMine ? Color(hex: "FF6B9D") : Color(.systemGray6))
            .cornerRadius(16)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func formatDuration(_ duration: Double) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

// MARK: - 波形图视图
struct VoiceWaveformView: View {
    let progress: Double
    let isMine: Bool
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(isMine ? Color.white.opacity(0.8) : Color(hex: "FF6B9D").opacity(0.6))
                    .frame(width: 3, height: barHeight(for: index))
            }
        }
    }
    
    private func barHeight(for index: Int) -> CGFloat {
        let heights: [CGFloat] = [8, 16, 12, 20, 10]
        if progress > 0 {
            // 模拟进度
            let animatedIndex = Int(progress * 5)
            return index <= animatedIndex ? heights[index] : 4
        }
        return heights[index]
    }
}

// MARK: - 录音按钮视图
struct RecordButtonView: View {
    @Binding var isRecording: Bool
    let onRecord: () -> Void
    let onStop: () -> Void
    
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    
    var body: some View {
        ZStack {
            // 外圈
            Circle()
                .stroke(isRecording ? Color.red.opacity(0.3) : Color.gray.opacity(0.3), lineWidth: 2)
                .frame(width: 60, height: 60)
            
            // 内圈动画
            if isRecording {
                Circle()
                    .fill(Color.red.opacity(opacity))
                    .frame(width: 50, height: 50)
                    .scaleEffect(scale)
                    .onAppear {
                        withAnimation(Animation.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                            scale = 1.3
                            opacity = 0.5
                        }
                    }
            }
            
            // 录音按钮
            Button(action: {
                if isRecording {
                    onStop()
                } else {
                    onRecord()
                }
            }) {
                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 24))
                    .foregroundColor(isRecording ? .white : .red)
            }
            .frame(width: 50, height: 50)
            .background(Color(.systemBackground))
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        }
    }
}

// MARK: - 录音面板视图
struct VoiceRecorderView: View {
    @Binding var isPresented: Bool
    @StateObject private var voiceService = VoiceService.shared
    @State private var recordingTime: TimeInterval = 0
    @State private var showPermissionAlert = false
    
    var onRecordingComplete: (URL, TimeInterval) -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text("按住录音")
                .font(.headline)
                .foregroundColor(.secondary)
            
            // 录音按钮
            RecordButtonView(
                isRecording: $voiceService.isRecording,
                onRecord: startRecording,
                onStop: stopRecording
            )
            
            // 录音时长
            if voiceService.isRecording {
                Text(formatTime(voiceService.recordingTime))
                    .font(.system(size: 32, weight: .medium, design: .monospaced))
                    .foregroundColor(.red)
            }
            
            // 提示
            Text("最长60秒")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(30)
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .onReceive(NotificationCenter.default.publisher(for: .voiceRecordingCompleted)) { notification in
            if let url = notification.userInfo?["url"] as? URL,
               let duration = notification.userInfo?["duration"] as? TimeInterval {
                onRecordingComplete(url, duration)
                isPresented = false
            }
        }
        .alert("需要麦克风权限", isPresented: $showPermissionAlert) {
            Button("确定", role: .cancel) {}
            Button("设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        } message: {
            Text("请在设置中允许访问麦克风")
        }
    }
    
    private func startRecording() {
        VoiceService.requestPermission { granted in
            if granted {
                _ = voiceService.startRecording()
            } else {
                showPermissionAlert = true
            }
        }
    }
    
    private func stopRecording() {
        if let url = voiceService.stopRecording() {
            onRecordingComplete(url, recordingTime)
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
