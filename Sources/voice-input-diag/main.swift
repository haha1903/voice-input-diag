import AVFoundation
import Foundation
import WhisperKit

@main
struct Diag {
    static func main() async {
        guard CommandLine.arguments.count >= 2 else {
            print("usage: voice-input-diag <wav>")
            exit(1)
        }
        let wavPath = CommandLine.arguments[1]
        let modelFolder = ("~/Library/Application Support/VoiceInput/models/argmaxinc/whisperkit-coreml/openai_whisper-large-v3_turbo" as NSString).expandingTildeInPath

        print("Loading large-v3_turbo...")
        let config = WhisperKitConfig(
            modelFolder: modelFolder, verbose: false, logLevel: .none,
            prewarm: true, load: true, download: false
        )

        do {
            let kit = try await WhisperKit(config)
            let samples = try loadWavAs16kMono(path: wavPath)
            let secs = Double(samples.count) / 16_000.0
            print(String(format: "Audio: %d samples (%.2fs)\n", samples.count, secs))

            // A bunch of parameter combos. Prefix says what's different from the app default.
            let configs: [(String, DecodingOptions)] = [
                ("[prefill=true, chunk=none]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: true, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6,
                    chunkingStrategy: Optional<ChunkingStrategy>.none)),
                ("[prefill=false, chunk=none]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: false, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6,
                    chunkingStrategy: Optional<ChunkingStrategy>.none)),
                ("[prefill=false, chunk=vad]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: false, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6,
                    chunkingStrategy: .vad)),
                ("[prefill=true, chunk=vad]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: true, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6,
                    chunkingStrategy: .vad)),
                ("[OLD APP DEFAULTS]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: true, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6)),
                ("[no suppressBlank]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: true, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: false, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6)),
                ("[auto-detect lang]", DecodingOptions(
                    verbose: false, task: .transcribe, language: nil,
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: true, detectLanguage: true,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6)),
                ("[no prefillPrompt]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: false, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6)),
                ("[with timestamps]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.0, temperatureFallbackCount: 0,
                    usePrefillPrompt: true, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: false,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6)),
                ("[temperature 0.2 + fallback 3]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh",
                    temperature: 0.2, temperatureFallbackCount: 3,
                    usePrefillPrompt: true, detectLanguage: false,
                    skipSpecialTokens: true, withoutTimestamps: true,
                    suppressBlank: true, compressionRatioThreshold: 2.4,
                    logProbThreshold: -1.0, noSpeechThreshold: 0.6)),
                ("[WhisperKit defaults-ish]", DecodingOptions(
                    verbose: false, task: .transcribe, language: "zh")),
            ]

            for (label, options) in configs {
                let t0 = Date()
                let results = try await kit.transcribe(audioArray: samples, decodeOptions: options)
                let dt = Date().timeIntervalSince(t0)
                let text = results.map { $0.text }.joined(separator: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                print(String(format: "%@ | %.2fs | %@", label, dt,
                             text.isEmpty ? "(empty)" : "'\(text)'"))
            }
        } catch {
            print("Error: \(error)")
            exit(2)
        }
    }

    static func loadWavAs16kMono(path: String) throws -> [Float] {
        let url = URL(fileURLWithPath: path)
        let src = try AVAudioFile(forReading: url)
        let srcFormat = src.processingFormat
        guard let targetFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false)
        else { throw NSError(domain: "diag", code: 1) }
        guard let srcBuf = AVAudioPCMBuffer(pcmFormat: srcFormat, frameCapacity: AVAudioFrameCount(src.length))
        else { throw NSError(domain: "diag", code: 2) }
        try src.read(into: srcBuf)
        if srcFormat.sampleRate == targetFormat.sampleRate && srcFormat.channelCount == targetFormat.channelCount {
            let n = Int(srcBuf.frameLength)
            let ptr = srcBuf.floatChannelData![0]
            return Array(UnsafeBufferPointer(start: ptr, count: n))
        }
        guard let converter = AVAudioConverter(from: srcFormat, to: targetFormat) else { throw NSError(domain: "diag", code: 3) }
        let ratio = targetFormat.sampleRate / srcFormat.sampleRate
        let outCap = AVAudioFrameCount(Double(srcBuf.frameLength) * ratio + 16)
        guard let outBuf = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outCap) else { throw NSError(domain: "diag", code: 4) }
        var consumed = false
        var err: NSError?
        _ = converter.convert(to: outBuf, error: &err) { _, status in
            if consumed { status.pointee = .endOfStream; return nil }
            consumed = true
            status.pointee = .haveData
            return srcBuf
        }
        if let err = err { throw err }
        let n = Int(outBuf.frameLength)
        let ptr = outBuf.floatChannelData![0]
        return Array(UnsafeBufferPointer(start: ptr, count: n))
    }
}
