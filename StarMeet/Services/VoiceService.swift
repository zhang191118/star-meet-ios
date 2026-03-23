import AVFoundation
import Foundation

// MARK: - 语音服务
class VoiceService: NSObject, ObservableObject {
    static let shared = VoiceService()
    
    @Published var isRecording = false
    @Published var isPlaying = false
    @Published var recordingTime: TimeInterval = 0
    @Published var currentPlayingURL: URL?
    
    private var audioRecorder: AVAudioRecorder?
    private var audioPlayer: AVAudioPlayer?
    private var recordingTimer: Timer?
    private var recordingURL: URL?
    
    private override init() {
        super.init()
        setupAudioSession()
    }
    
    // MARK: - 音频会话设置
    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
        } catch {
            #if DEBUG
        print("音频会话设置失败: \(error)")
        }
    }
    
    // MARK: - 开始录制
    func startRecording() -> Bool {
        guard !isRecording else { return false }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileName = "voice_\(Int(Date().timeIntervalSince1970)).m4a"
        recordingURL = documentsPath.appendingPathComponent(fileName)
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: recordingURL!, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.record()
            
            isRecording = true
            recordingTime = 0
            
            // 启动计时器
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                self?.recordingTime += 0.1
            }
            
            return true
        } catch {
            #if DEBUG
        print("录音失败: \(error)")
            return false
        }
    }
    
    // MARK: - 停止录制
    func stopRecording() -> URL? {
        guard isRecording, let recorder = audioRecorder else { return nil }
        
        recordingTimer?.invalidate()
        recordingTimer = nil
        
        let duration = recorder.currentTime
        recorder.stop()
        
        isRecording = false
        
        // 返回录音URL和时长
        if let url = recordingURL {
            // 可以通过NotificationCenter发送录音完成通知
            NotificationCenter.default.post(
                name: .voiceRecordingCompleted,
                object: nil,
                userInfo: ["url": url, "duration": duration]
            )
        }
        
        return recordingURL
    }
    
    // MARK: - 取消录制
    func cancelRecording() {
        guard isRecording else { return }
        
        recordingTimer?.invalidate()
        recordingTimer = nil
        
        audioRecorder?.stop()
        audioRecorder?.deleteRecording()
        
        isRecording = false
        recordingTime = 0
    }
    
    // MARK: - 播放语音
    func play(url: URL, completion: ((Bool) -> Void)? = nil) {
        // 如果正在播放其他语音，先停止
        if isPlaying {
            stop()
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.play()
            
            isPlaying = true
            currentPlayingURL = url
            
            completion?(true)
        } catch {
            #if DEBUG
        print("播放失败: \(error)")
            completion?(false)
        }
    }
    
    // MARK: - 播放URL (远程)
    func playRemote(url: URL, completion: ((Bool) -> Void)? = nil) {
        if isPlaying {
            stop()
        }
        
        // 下载后播放
        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            guard let data = data, error == nil else {
                DispatchQueue.main.async { completion?(false) }
                return
            }
            
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("temp_voice.m4a")
            do {
                try data.write(to: tempURL)
                DispatchQueue.main.async {
                    self?.play(url: tempURL, completion: completion)
                }
            } catch {
                DispatchQueue.main.async { completion?(false) }
            }
        }.resume()
    }
    
    // MARK: - 停止播放
    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        currentPlayingURL = nil
    }
    
    // MARK: - 获取录音时长
    func getDuration(url: URL) -> TimeInterval {
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            return player.duration
        } catch {
            return 0
        }
    }
    
    // MARK: - 请求麦克风权限
    static func requestPermission(completion: @escaping (Bool) -> Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }
    
    // MARK: - 检查权限状态
    static var permissionStatus: AVAudioSession.RecordPermission {
        return AVAudioSession.sharedInstance().recordPermission
    }
}

// MARK: - AVAudioRecorderDelegate
extension VoiceService: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            #if DEBUG
        print("录音未成功完成")
        }
    }
    
    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        if let error = error {
            #if DEBUG
        print("录音编码错误: \(error)")
        }
    }
}

// MARK: - AVAudioPlayerDelegate
extension VoiceService: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
        currentPlayingURL = nil
    }
    
    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        if let error = error {
            #if DEBUG
        print("播放解码错误: \(error)")
        }
        isPlaying = false
    }
}

// MARK: - Notification.Name
extension Notification.Name {
    static let voiceRecordingCompleted = Notification.Name("voiceRecordingCompleted")
}
