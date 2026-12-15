import Foundation
import AVFoundation
import AudioToolbox

// MARK: - Isolation de la voix (unité « Sound Isolation » d'Apple : réseau de neurones, sur l'appareil)

enum VoiceIsolation {
    /// Part de signal isolé ; le reste garde un peu d'ambiance.
    static func wet(_ s: Strength) -> Float { switch s { case .light: return 75; case .medium: return 90; case .strong: return 100 } }

    /// Écrit dans `output` la voix isolée des clips, à durée et calage identiques (le retard de l'unité est retiré).
    static func render(_ clips: [Clip], infos: [URL: Converter.SourceInfo], rate: Double, channels: Int, frames: Int64,
                       strength: Strength, output: URL, token: CancelToken?, progress: (Double) -> Void) throws {
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: rate, channels: AVAudioChannelCount(channels)) else {
            throw ConvertError.encoderFailed("isolation")
        }
        let chunk: AVAudioFrameCount = 4096
        let reader = ClipReader(clips: clips, infos: infos, outRate: rate, channels: UInt32(channels))
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(chunk) * channels * 4, alignment: 16)
        defer { raw.deallocate() }
        var readError: Error?

        // La source lit le montage ; une fois la fin atteinte, du silence pousse la traîne hors de l'unité.
        let source = AVAudioSourceNode(format: fmt) { _, _, count, list in
            let buffers = UnsafeMutableAudioBufferListPointer(list)
            for b in buffers { memset(b.mData, 0, Int(b.mDataByteSize)) }
            var filled = 0
            while filled < Int(count) {
                let n: Int
                do { n = Int(try reader.read(into: raw, maxFrames: UInt32(min(Int(chunk), Int(count) - filled)))) }
                catch { readError = error; break }
                if n == 0 { break }
                let x = raw.assumingMemoryBound(to: Float.self)
                for (c, b) in buffers.enumerated() {
                    let d = b.mData!.assumingMemoryBound(to: Float.self)
                    for i in 0..<n { d[filled + i] = x[i * channels + c] }
                }
                filled += n
            }
            return noErr
        }
        let unit = AVAudioUnitEffect(audioComponentDescription: AudioComponentDescription(
            componentType: kAudioUnitType_Effect, componentSubType: kAudioUnitSubType_AUSoundIsolation,
            componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0))
        let engine = AVAudioEngine()
        engine.attach(source); engine.attach(unit)
        engine.connect(source, to: unit, format: fmt)
        engine.connect(unit, to: engine.mainMixerNode, format: fmt)
        try engine.enableManualRenderingMode(.offline, format: fmt, maximumFrameCount: chunk)
        var type = kAUSoundIsolationSoundType_Voice
        if #available(macOS 15, *) { type = kAUSoundIsolationSoundType_HighQualityVoice }
        AudioUnitSetParameter(unit.audioUnit, kAUSoundIsolationParam_SoundToIsolate, kAudioUnitScope_Global, 0, Float(type), 0)
        AudioUnitSetParameter(unit.audioUnit, kAUSoundIsolationParam_WetDryMixPercent, kAudioUnitScope_Global, 0, wet(strength), 0)
        try engine.start()
        defer { engine.stop() }

        var seconds: Float64 = 0
        var size = UInt32(MemoryLayout<Float64>.size)
        AudioUnitGetProperty(unit.audioUnit, kAudioUnitProperty_Latency, kAudioUnitScope_Global, 0, &seconds, &size)
        var toDrop = Int((seconds * rate).rounded()), remaining = Int(frames)

        let writer = try FloatWriter(url: output, rate: rate, channels: channels)
        defer { writer.close() }
        guard let out = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: chunk) else {
            throw ConvertError.encoderFailed("isolation")
        }
        while remaining > 0 {
            if Task.isCancelled || token?.isCancelled == true { throw ConvertError.cancelled }
            let status = try engine.renderOffline(chunk, to: out)
            if let e = readError { throw e }
            guard status == .success, let data = out.floatChannelData else { throw ConvertError.encoderFailed("isolation") }
            let drop = min(toDrop, Int(out.frameLength))
            toDrop -= drop
            let n = min(Int(out.frameLength) - drop, remaining)
            if n > 0 {
                var x = [Float](repeating: 0, count: n * channels)
                for c in 0..<channels { for i in 0..<n { x[i * channels + c] = data[c][drop + i] } }
                try writer.write(x)
                remaining -= n
            }
            progress(1 - Double(remaining) / Double(max(frames, 1)))
        }
    }
}
