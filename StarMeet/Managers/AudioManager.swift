import Foundation
import AVFoundation

// MARK: - 语音管理器
class AudioManager: NSObject, ObservableObject {
    static let shared = AudioManager()

    // 录音
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    @Published var isRecording = false
    @Published var recordingTime: TimeInterval = 0
    @Published var audioLevel: Float = 0

    // 播放
    private var audioPlayer: AVAudioPlayer?
    @Published var isPlaying = false
    @Published var playingMessageID: String?
    @Published var playbackProgress: Double = 0

    private var recordingTimer: Timer?
    private var playbackTimer: Timer?

    private override init() {
        super.init()
        setupAudioSession()
    }

    // MARK: - Audio Session
    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            print("Audio session setup failed: \(error)")
        }
    }

    // MARK: - 录音
    func startRecording() -> Bool {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("\(UUID().uuidString).m4a")
        recordingURL = audioFilename

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()
            isRecording = true
            recordingTime = 0

            // 启动定时器更新录音状态
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                self?.updateRecordingStatus()
            }

            return true
        } catch {
            print("Recording failed: \(error)")
            return false
        }
    }

    func stopRecording() -> URL? {
        recordingTimer?.invalidate()
        recordingTimer = nil

        audioRecorder?.stop()
        isRecording = false

        let url = recordingURL
        recordingURL = nil
        return url
    }

    func cancelRecording() {
        recordingTimer?.invalidate()
        recordingTimer = nil

        audioRecorder?.stop()
        audioRecorder?.deleteRecording()
        isRecording = false
        recordingURL = nil
    }

    private func updateRecordingStatus() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }

        recordingTime = recorder.currentTime
        recorder.updateMeters()
        audioLevel = recorder.averagePower(forChannel: 0)
    }

    // MARK: - 播放
    func play(url: URL, messageID: String) {
        stopPlaying()

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.play()
            isPlaying = true
            playingMessageID = messageID
            playbackProgress = 0

            playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                self?.updatePlaybackStatus()
            }
        } catch {
            print("Playback failed: \(error)")
        }
    }

    func pausePlaying() {
        audioPlayer?.pause()
        isPlaying = false
        playbackTimer?.invalidate()
    }

    func resumePlaying() {
        audioPlayer?.play()
        isPlaying = true

        playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updatePlaybackStatus()
        }
    }

    func stopPlaying() {
        playbackTimer?.invalidate()
        playbackTimer = nil
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        playingMessageID = nil
        playbackProgress = 0
    }

    private func updatePlaybackStatus() {
        guard let player = audioPlayer else { return }
        playbackProgress = player.currentTime / player.duration
    }

    // MARK: - 权限
    func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    var hasMicrophonePermission: Bool {
        AVAudioSession.sharedInstance().recordPermission == .granted
    }
}

// MARK: - AVAudioPlayerDelegate
extension AudioManager: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.stopPlaying()
        }
    }
}
