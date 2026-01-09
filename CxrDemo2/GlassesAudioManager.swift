import Foundation
import AVFoundation
import RGCxrKit
import Opus

// MARK: - Configuration

enum Language: String, CaseIterable {
    case automatic = "auto"
    case english = "en"
    case spanish = "es"
    case french = "fr"
    case german = "de"
    case chinese = "zh"
    case japanese = "ja"
    var code: String { rawValue }
}

struct SonioxConfig {
    var language: Language = .automatic
    var speakerIdEnabled: Bool = false
    var translationEnabled: Bool = false
    var targetLanguage: Language? = nil
}

struct ChannelAmplitude {
    let channel: Int
    let rms: Float
    let peak: Float
}

// MARK: - Glasses Audio Manager

class GlassesAudioManager: NSObject {
    
    static let shared = GlassesAudioManager()
    
    // MARK: - Constants (match Android)
    private let numChannels = 4
    private let sampleRate: Double = 16000
    private let frameSamples = 960
    
    // Soniox
    private let sonioxURL = "wss://stt-rt.soniox.com/transcribe-websocket"
    private let sonioxAPIKey = "83d23098dc22d624ade7a7302fdd2d51a754b5a5f8abf3268e2017d340b92b10"
    
    // MARK: - State
    private(set) var isStreaming = false
    private(set) var isConnectedToSoniox = false
    private(set) var currentMode: String = "idle"
    private var packetsReceived: Int64 = 0
    private var packetsDropped: Int64 = 0
    var testMode = true
    
    // MARK: - Opus Decoders (one per channel)
    private var opusDecoders: [Opus.Decoder] = []
    private var opusFormat: AVAudioFormat!
    
    // MARK: - Soniox WebSocket
    private var sonioxSocket: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var sonioxConfig = SonioxConfig()
    private var currentTranscript = ""
    private var speakerTranscripts: [Int: String] = [:]
    
    // MARK: - Callbacks
    var onTranscript: ((String) -> Void)?
    var onChannelAmplitudes: (([ChannelAmplitude]) -> Void)?
    var onError: ((String) -> Void)?
    var onSonioxReady: (() -> Void)?
    var onAudioReceived: ((Data) -> Void)?
    var onModeChanged: ((String) -> Void)?
    
    private override init() {
        super.init()
        opusFormat = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: sampleRate, channels: 1, interleaved: true)!
    }
    
    // MARK: - Setup
    
    private func initOpusDecoders() {
        opusDecoders.removeAll()
        for i in 0..<numChannels {
            do {
                let decoder = try Opus.Decoder(format: opusFormat)
                opusDecoders.append(decoder)
            } catch {
                print("[GlassesAudio] Failed to create decoder \(i): \(error)")
            }
        }
        print("[GlassesAudio] Initialized \(opusDecoders.count) Opus decoders")
    }
    
    func setup() {
        initOpusDecoders()
        print("[GlassesAudio] Setup complete")
    }
    
    // MARK: - Start/Stop
    
    func start(config: SonioxConfig = SonioxConfig()) {
        guard !isStreaming else {
            print("[GlassesAudio] Already streaming")
            return
        }
        
        currentMode = "transcription"
        sendCommandToGlasses("start", data: currentMode)
        startStreaming(config: config)
        
        DispatchQueue.main.async {
            self.onModeChanged?(self.currentMode)
        }
        
        print("[GlassesAudio] Started transcription mode")
    }
    
    func stop() {
        guard isStreaming else { return }
        
        sendCommandToGlasses("stop", data: nil)
        stopStreaming()
        
        currentMode = "idle"
        
        DispatchQueue.main.async {
            self.onModeChanged?(self.currentMode)
        }
        
        print("[GlassesAudio] Stopped")
    }
    
    // MARK: - Send Commands to Glasses
    
    private func sendCommandToGlasses(_ cmd: String, data: Any?) {
        RGCxrKit.shared.sendData(cmd: cmd, data: data) { response in
            print("[GlassesAudio] Command '\(cmd)' response: \(response.stringValue())")
        }
    }
    
    func sendTranscriptToGlasses(_ text: String) {
        sendCommandToGlasses("transcript", data: text)
    }
    
    func sendLayoutToGlasses(_ layoutJson: String) {
        sendCommandToGlasses("layout", data: layoutJson)
    }
    
    // MARK: - Streaming Control
    
    private func startStreaming(config: SonioxConfig = SonioxConfig()) {
        self.sonioxConfig = config
        packetsReceived = 0
        packetsDropped = 0
        currentTranscript = ""
        speakerTranscripts.removeAll()
        
        initOpusDecoders()
        connectToSoniox()
        
        isStreaming = true
        print("[GlassesAudio] Streaming started - waiting for audio_stream from glasses")
    }
    
    func stopStreaming() {
        guard isStreaming else { return }
        
        disconnectFromSoniox()
        isStreaming = false
        
        print("[GlassesAudio] Streaming stopped. received=\(packetsReceived), dropped=\(packetsDropped)")
    }
    
    // MARK: - Opus4 Parsing (matches Android)
    
    private var lastPacketTime: Date?

    func handleOpus4Audio(data: Data) {
        let now = Date()
        if let last = lastPacketTime {
            let delta = now.timeIntervalSince(last) * 1000
            if packetsReceived % 10 == 0 {
                print("[GlassesAudio] Packet interval: \(String(format: "%.1f", delta))ms")
            }
        }
        lastPacketTime = now

//        guard isStreaming else { return }
        
        packetsReceived += 1
        
        // Parse packed opus: [len1:2][opus1:len1][len2:2][opus2:len2]...
        var offset = 0
        var decodedChannels: [[Int16]] = Array(repeating: [], count: numChannels)
        
        for ch in 0..<numChannels {
            guard offset + 2 <= data.count else {
                print("[GlassesAudio] Truncated at ch \(ch)")
                return
            }
            
            // Little-endian 2-byte length
            let frameLen = Int(data[offset]) | (Int(data[offset + 1]) << 8)
            offset += 2
            
            guard frameLen > 0, offset + frameLen <= data.count else {
                print("[GlassesAudio] Invalid len=\(frameLen) ch=\(ch)")
                return
            }
            
            let opusData = data.subdata(in: offset..<(offset + frameLen))
            offset += frameLen
            
            guard ch < opusDecoders.count else { continue }
            
            do {
                let pcmBuffer = try opusDecoders[ch].decode(opusData)
                
                if let int16Data = pcmBuffer.int16ChannelData?[0] {
                    let samples = Array(UnsafeBufferPointer(start: int16Data, count: Int(pcmBuffer.frameLength)))
                    decodedChannels[ch] = samples
                }
            } catch {
                print("[GlassesAudio] Decode failed ch=\(ch): \(error)")
                return
            }
        }
        
        let sampleCount = decodedChannels[0].count
        guard sampleCount > 0, decodedChannels.allSatisfy({ $0.count == sampleCount }) else {
            print("[GlassesAudio] Channel length mismatch or empty")
            return
        }
        
        // Test mode: report amplitudes
        if false {
            let amps = calculateAmplitudes(channels: decodedChannels)
            DispatchQueue.main.async { self.onChannelAmplitudes?(amps) }
            
            if packetsReceived % 50 == 0 {
                let rmsStr = amps.map { String(format: "%.3f", $0.rms) }.joined(separator: ", ")
                print("[GlassesAudio] #\(packetsReceived) RMS: [\(rmsStr)]")
            }
        }
        
        // Send channel 0 to Soniox as PCM bytes
        let ch0Data = int16ArrayToData(decodedChannels[0])
        sendAudioToSoniox(ch0Data)
        
        onAudioReceived?(ch0Data)
    }
    
    private func int16ArrayToData(_ array: [Int16]) -> Data {
        var data = Data(capacity: array.count * 2)
        for sample in array {
            var s = sample.littleEndian
            withUnsafeBytes(of: &s) { data.append(contentsOf: $0) }
        }
        return data
    }
    
    private func calculateAmplitudes(channels: [[Int16]]) -> [ChannelAmplitude] {
        return channels.enumerated().map { (i, samples) in
            let floats = samples.map { Float($0) / 32768.0 }
            let rms = sqrt(floats.map { $0 * $0 }.reduce(0, +) / max(Float(floats.count), 1))
            let peak = floats.map { abs($0) }.max() ?? 0
            return ChannelAmplitude(channel: i, rms: rms, peak: peak)
        }
    }
    
    // MARK: - Soniox WebSocket
    
    private func connectToSoniox() {
        guard let url = URL(string: sonioxURL) else { return }
        
        urlSession = URLSession(configuration: .default)
        sonioxSocket = urlSession?.webSocketTask(with: url)
        sonioxSocket?.resume()
        
        print("[Soniox] Connecting...")
        receiveSonioxMessage()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.sendSonioxHandshake()
        }
    }
    
    private func sendSonioxHandshake() {
        var handshake: [String: Any] = [
            "api_key": sonioxAPIKey,
            "model": "stt-rt-preview",
            "audio_format": "pcm_s16le",
            "sample_rate": 16000,
            "num_channels": 1,
            "enable_non_final_tokens": true,
            "enable_speaker_diarization": sonioxConfig.speakerIdEnabled,
            "enable_language_identification": true,
            "context": [
                "general": [
                    ["key": "product", "value": "AirCaps"],
                    ["key": "domain", "value": "Voice assistant for AR glasses"],
                    ["key": "wake_word", "value": "AirCaps"]
                ],
                "terms": ["AirCaps", "Air Caps"]
            ]
        ]
        
        if sonioxConfig.translationEnabled, let target = sonioxConfig.targetLanguage {
            handshake["translation"] = ["type": "one_way", "target_language": target.code]
        } else {
            handshake["language_hints"] = [sonioxConfig.language == .automatic ? "en" : sonioxConfig.language.code]
        }
        
        guard let json = try? JSONSerialization.data(withJSONObject: handshake),
              let str = String(data: json, encoding: .utf8) else { return }
        
        sonioxSocket?.send(.string(str)) { [weak self] error in
            if let e = error {
                print("[Soniox] Handshake error: \(e)")
                self?.onError?("Soniox handshake failed")
            } else {
                print("[Soniox] Handshake sent")
            }
        }
    }
    
    private func receiveSonioxMessage() {
        sonioxSocket?.receive { [weak self] result in
            switch result {
            case .success(.string(let text)):
                self?.handleSonioxMessage(text)
                self?.receiveSonioxMessage()
            case .success(.data(_)):
                self?.receiveSonioxMessage()
            case .failure(let e):
                print("[Soniox] Error: \(e)")
                self?.isConnectedToSoniox = false
            @unknown default:
                break
            }
        }
    }
    
    private func handleSonioxMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tokens = json["tokens"] as? [[String: Any]] else { return }
        
        if tokens.isEmpty {
            if !isConnectedToSoniox {
                isConnectedToSoniox = true
                print("[Soniox] Ready")
                DispatchQueue.main.async { self.onSonioxReady?() }
            }
            return
        }
        
        let transcript = processTokens(tokens)
        if !transcript.isEmpty {
            DispatchQueue.main.async {
                self.onTranscript?(transcript)
                self.sendTranscriptToGlasses(transcript)
            }
        }
    }
    
    private func processTokens(_ tokens: [[String: Any]]) -> String {
        var finalTokens: [(String, Int)] = []
        var nonFinalTokens: [(String, Int)] = []
        
        for token in tokens {
            let status = token["translation_status"] as? String ?? ""
            if sonioxConfig.translationEnabled && status == "original" { continue }
            
            let text = token["text"] as? String ?? ""
            let isFinal = token["is_final"] as? Bool ?? false
            let speaker = token["speaker"] as? Int ?? -1
            
            if isFinal { finalTokens.append((text, speaker)) }
            else { nonFinalTokens.append((text, speaker)) }
        }
        
        if sonioxConfig.speakerIdEnabled {
            for (text, speaker) in finalTokens {
                let id = speaker >= 0 ? speaker : 0
                speakerTranscripts[id, default: ""] += text
            }
            
            var lines = speakerTranscripts.sorted { $0.key < $1.key }
                .filter { !$0.value.isEmpty }
                .map { "Speaker \($0.key + 1): \($0.value.trimmingCharacters(in: .whitespaces))" }
            
            if !nonFinalTokens.isEmpty {
                let speaker = nonFinalTokens.first?.1 ?? 0
                let nonFinalText = nonFinalTokens.map { $0.0 }.joined()
                let existing = speakerTranscripts[speaker]?.trimmingCharacters(in: .whitespaces) ?? ""
                let prefix = "Speaker \(speaker + 1): "
                if let i = lines.firstIndex(where: { $0.hasPrefix(prefix) }) {
                    lines[i] = prefix + existing + nonFinalText
                } else {
                    lines.append(prefix + nonFinalText)
                }
            }
            return lines.joined(separator: "\n")
        } else {
            for (text, _) in finalTokens { currentTranscript += text }
            return (currentTranscript + nonFinalTokens.map { $0.0 }.joined()).trimmingCharacters(in: .whitespaces)
        }
    }
    
    private func sendAudioToSoniox(_ pcmData: Data) {
        guard isConnectedToSoniox else { return }
        sonioxSocket?.send(.data(pcmData)) { _ in }
    }
    
    private func disconnectFromSoniox() {
        isConnectedToSoniox = false
        sonioxSocket?.cancel(with: .normalClosure, reason: nil)
        sonioxSocket = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil
        currentTranscript = ""
        speakerTranscripts.removeAll()
    }
}

// MARK: - RGCxrDataDelegate

extension GlassesAudioManager: RGCxrDataDelegate {
    
    func onDataNotify(_ model: RGCxrDataResponse) {
        print("[GlassesAudio] onDataNotify: cmd=\(model.cmd) subCmd=\(model.subCmd)")
        
        // Handle audio_stream if it comes through onDataNotify (fallback)
        if model.cmd == "audio_stream" {
            print("[GlassesAudio] audio_stream via onDataNotify - responseData type: \(type(of: model.responseData))")
        }
    }
    
    func onStreamReceived(_ model: RGCxrStreamResponse) {
        print("[GlassesAudio] onStreamReceived: cmd=\(model.cmd) bytes=\(model.streamData?.count ?? -1)")
        
        if model.cmd == "audio_stream", let data = model.streamData {
            print("[GlassesAudio] ✅ Got audio streamData: \(data.count) bytes")
            handleOpus4Audio(data: data)
        }
    }
    
    func onStartAudioStream(codec: Int32, type: String) {
        print("[GlassesAudio] onStartAudioStream: codec=\(codec) type=\(type)")
    }
    
    func onAudioStream(data: Data) {
        print("[GlassesAudio] onAudioStream: \(data.count) bytes")
    }
    
    func onARTCFrame(data: Data) {
        print("[GlassesAudio] onARTCFrame: \(data.count) bytes")
    }
}
