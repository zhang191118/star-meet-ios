import AVFoundation
import UIKit
import Photos

// MARK: - 视频服务
class VideoService: NSObject, ObservableObject {
    static let shared = VideoService()
    
    @Published var isRecording = false
    @Published var isPlaying = false
    @Published var recordingTime: TimeInterval = 0
    
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureMovieFileOutput?
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var recordingTimer: Timer?
    private var recordingURL: URL?
    
    private override init() {
        super.init()
    }
    
    // MARK: - 检查相机权限
    static func checkCameraPermission(completion: @escaping (Bool) -> Void) {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            completion(true)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { completion(granted) }
            }
        default:
            completion(false)
        }
    }
    
    // MARK: - 启动相机
    func startCamera() -> AVCaptureVideoPreviewLayer? {
        captureSession = AVCaptureSession()
        guard let session = captureSession else { return nil }
        
        session.sessionPreset = .high
        
        // 视频输入
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice),
              session.canAddInput(videoInput) else {
            return nil
        }
        session.addInput(videoInput)
        
        // 音频输入
        if let audioDevice = AVCaptureDevice.default(for: .audio),
           let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
           session.canAddInput(audioInput) {
            session.addInput(audioInput)
        }
        
        // 视频输出
        videoOutput = AVCaptureMovieFileOutput()
        guard let output = videoOutput, session.canAddOutput(output) else {
            return nil
        }
        session.addOutput(output)
        
        // 预览层
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer?.videoGravity = .resizeAspectFill
        
        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }
        
        return previewLayer
    }
    
    // MARK: - 停止相机
    func stopCamera() {
        captureSession?.stopRunning()
        captureSession = nil
        previewLayer = nil
    }
    
    // MARK: - 开始录像
    func startRecording() -> Bool {
        guard let output = videoOutput, !output.isRecording else { return false }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileName = "video_\(Int(Date().timeIntervalSince1970)).mov"
        recordingURL = documentsPath.appendingPathComponent(fileName)
        
        output.startRecording(to: recordingURL!, recordingDelegate: self)
        
        isRecording = true
        recordingTime = 0
        
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.recordingTime += 0.1
        }
        
        return true
    }
    
    // MARK: - 停止录像
    func stopRecording() -> URL? {
        guard let output = videoOutput, output.isRecording else { return nil }
        
        recordingTimer?.invalidate()
        recordingTimer = nil
        
        output.stopRecording()
        isRecording = false
        
        return recordingURL
    }
    
    // MARK: - 视频压缩
    func compressVideo(at url: URL, completion: @escaping (URL?) -> Void) {
        let asset = AVURLAsset(url: url)
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetMediumQuality) else {
            completion(nil)
            return
        }
        
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent("compressed_\(Int(Date().timeIntervalSince1970)).mp4")
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        
        exportSession.exportAsynchronously {
            DispatchQueue.main.async {
                if exportSession.status == .completed {
                    completion(outputURL)
                } else {
                    completion(nil)
                }
            }
        }
    }
    
    // MARK: - 获取视频缩略图
    static func generateThumbnail(from url: URL) -> UIImage? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        
        do {
            let cgImage = try generator.copyCGImage(at: .zero, actualTime: nil)
            return UIImage(cgImage: cgImage)
        } catch {
            return nil
        }
    }
    
    // MARK: - 获取视频时长
    static func getDuration(from url: URL) -> TimeInterval {
        let asset = AVURLAsset(url: url)
        return CMTimeGetSeconds(asset.duration)
    }
}
extension VideoService: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        if error != nil {
            print("录像失败: \(error!)")
        }
    }
}
