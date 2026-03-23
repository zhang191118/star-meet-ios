import Foundation
import Speech
import AVFoundation

// MARK: - 语音转文字管理器
class SpeechManager: NSObject, ObservableObject {
    static let shared = SpeechManager()

    @Published var isRecognizing = false
    @Published var recognizedText = ""
    @Published var errorMessage: String?
    @Published var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined

    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    private override init() {
        super.init()
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    }

    // MARK: - 权限请求
    func requestAuthorization(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.authorizationStatus = status
                completion(status == .authorized)
            }
        }
    }

    // MARK: - 实时语音识别
    func startRealTimeRecognition() -> Bool {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            errorMessage = "语音识别不可用"
            return false
        }

        // 取消之前的任务
        stopRecognition()

        // 配置音频会话
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "音频配置失败"
            return false
        }

        // 创建识别请求
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let request = recognitionRequest else {
            errorMessage = "无法创建识别请求"
            return false
        }

        request.shouldReportPartialResults = true

        // 启动识别任务
        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            if let result = result {
                self?.recognizedText = result.bestTranscription.formattedString
            }

            if error != nil || result?.isFinal == true {
                self?.stopRecognition()
            }
        }

        // 配置音频输入
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        // 启动引擎
        audioEngine.prepare()
        do {
            try audioEngine.start()
            isRecognizing = true
            recognizedText = ""
            return true
        } catch {
            errorMessage = "音频引擎启动失败"
            return false
        }
    }

    func stopRecognition() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)

        recognitionRequest?.endAudio()
        recognitionTask?.cancel()

        recognitionRequest = nil
        recognitionTask = nil

        isRecognizing = false
    }

    // MARK: - 识别音频文件
    func recognizeAudioFile(url: URL, completion: @escaping (Result<String, Error>) -> Void) {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            completion(.failure(SpeechError.unavailable))
            return
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false

        recognizer.recognitionTask(with: request) { result, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            if let result = result, result.isFinal {
                completion(.success(result.bestTranscription.formattedString))
            }
        }
    }

    var hasPermission: Bool {
        authorizationStatus == .authorized
    }
}

// MARK: - 语音识别错误
enum SpeechError: Error, LocalizedError {
    case unavailable
    case notAuthorized
    case recognitionFailed

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "语音识别不可用"
        case .notAuthorized:
            return "没有语音识别权限"
        case .recognitionFailed:
            return "语音识别失败"
        }
    }
}
