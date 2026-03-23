import SwiftUI
import AVKit
import PhotosUI

// MARK: - 视频消息视图
struct VideoMessageView: View {
    let videoURL: String?
    let thumbnailURL: String?
    let isMine: Bool
    let onTap: () -> Void
    
    @State private var showVideoPlayer = false
    
    var body: some View {
        Button(action: {
            if let urlString = videoURL, let url = URL(string: urlString) {
                showVideoPlayer = true
            }
        }) {
            ZStack {
                // 缩略图
                if let thumbnailURL = thumbnailURL, let url = URL(string: thumbnailURL) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.3)
                    }
                    .frame(width: 150, height: 200)
                    .clipped()
                } else {
                    Color.gray.opacity(0.3)
                        .frame(width: 150, height: 200)
                }
                
                // 播放按钮
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.white.opacity(0.9))
            }
            .frame(width: 150, height: 200)
            .cornerRadius(12)
            .shadow(radius: 4)
        }
        .fullScreenCover(isPresented: $showVideoPlayer) {
            if let urlString = videoURL, let url = URL(string: urlString) {
                VideoPlayerView(url: url)
            }
        }
    }
}

// MARK: - 视频播放器视图
struct VideoPlayerView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VideoPlayer(player: AVPlayer(url: url))
                .ignoresSafeArea()
            
            VStack {
                HStack {
                    Spacer()
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                Spacer()
            }
        }
    }
}

// MARK: - 视频录制视图
struct VideoRecorderView: View {
    @Binding var isPresented: Bool
    @StateObject private var videoService = VideoService.shared
    @State private var previewLayer: AVCaptureVideoPreviewLayer?
    @State private var showPermissionAlert = false
    
    var onVideoRecorded: (URL) -> Void
    
    var body: some View {
        ZStack {
            // 相机预览
            if let layer = previewLayer {
                CameraPreviewView(layer: layer)
                    .ignoresSafeArea()
            } else {
                Color.black
            }
            
            VStack {
                // 顶部栏
                HStack {
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                    }
                    
                    Spacer()
                    
                    // 录制时长
                    if videoService.isRecording {
                        Text(formatTime(videoService.recordingTime))
                            .font(.system(size: 18, weight: .medium, design: .monospaced))
                            .foregroundColor(.red)
                            .padding()
                    }
                    
                    Spacer()
                    
                    // 切换摄像头
                    Button(action: {}) {
                        Image(systemName: "camera.rotate")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                .padding(.top, 40)
                
                Spacer()
                
                // 底部录制按钮
                HStack {
                    Spacer()
                    
                    // 录制按钮
                    Button(action: {
                        if videoService.isRecording {
                            if let url = videoService.stopRecording() {
                                videoService.compressVideo(at: url) { compressedURL in
                                    if let finalURL = compressedURL ?? url as URL? {
                                        onVideoRecorded(finalURL)
                                        isPresented = false
                                    }
                                }
                            }
                        } else {
                            _ = videoService.startRecording()
                        }
                    }) {
                        ZStack {
                            Circle()
                                .stroke(Color.white, lineWidth: 4)
                                .frame(width: 70, height: 70)
                            
                            if videoService.isRecording {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.red)
                                    .frame(width: 30, height: 30)
                            } else {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 56, height: 56)
                            }
                        }
                    }
                    
                    Spacer()
                }
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            VideoService.checkCameraPermission { granted in
                if granted {
                    DispatchQueue.main.async {
                        previewLayer = videoService.startCamera()
                    }
                } else {
                    showPermissionAlert = true
                }
            }
        }
        .onDisappear {
            videoService.stopCamera()
        }
        .alert("需要相机权限", isPresented: $showPermissionAlert) {
            Button("确定", role: .cancel) {}
            Button("设置") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        } message: {
            Text("请在设置中允许访问相机")
        }
    }
}

// MARK: - 相机预览视图
struct CameraPreviewView: UIViewRepresentable {
    let layer: AVCaptureVideoPreviewLayer
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        layer.frame = uiView.bounds
    }
}

// MARK: - 视频选择器
struct VideoPickerView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onVideoSelected: (URL) -> Void
    
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .videos
        config.selectionLimit = 1
        
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: VideoPickerView
        
        init(_ parent: VideoPickerView) {
            self.parent = parent
        }
        
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.isPresented = false
            
            guard let provider = results.first?.itemProvider,
                  provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) else {
                return
            }
            
            provider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { url, error in
                guard let url = url, error == nil else { return }
                
                // 复制到Documents目录
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let destinationURL = documentsPath.appendingPathComponent("video_\(Int(Date().timeIntervalSince1970)).mp4")
                
                do {
                    if FileManager.default.fileExists(atPath: destinationURL.path) {
                        try FileManager.default.removeItem(at: destinationURL)
                    }
                    try FileManager.default.copyItem(at: url, to: destinationURL)
                    
                    DispatchQueue.main.async {
                        self.parent.onVideoSelected(destinationURL)
                    }
                } catch {
                    print("视频复制失败: \(error)")
                }
            }
        }
    }
}
