import Foundation
import CoreML
import Accelerate

// MARK: - Mel-Band RoFormer (poids Kimberley Jensen, MIT) : séparation de la voix
// Le réseau tourne en Core ML ; la STFT, le regroupement par bandes et la iSTFT sont faits ici.

public enum MelBand {
    static let rate = 44100.0
    static let chunk = 352_800           // 8 s
    static let nfft = 2048, hop = 441
    static var bins: Int { nfft / 2 + 1 }
    static var frames: Int { chunk / hop + 1 }

    public static var directory: URL {
        if let p = ProcessInfo.processInfo.environment["MSOUND_MODELS"] { return URL(fileURLWithPath: p) }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("mSOUND/Models/MelBandRoformer-3", isDirectory: true)
    }

    public static var isInstalled: Bool {
        let fm = FileManager.default, d = directory
        return fm.fileExists(atPath: d.appendingPathComponent("bands.json").path)
            && ["MelBandRoformer.mlmodelc", "MelBandRoformer.mlpackage"].contains { fm.fileExists(atPath: d.appendingPathComponent($0).path) }
    }

    private struct Bands: Decodable { let freqIndices: [Int]; let bandsPerFreq: [Float] }

    /// Charge le modèle ; le paquet est compilé une seule fois, à côté.
    private static func load() throws -> (MLModel, Bands) {
        let d = directory
        let compiled = d.appendingPathComponent("MelBandRoformer.mlmodelc")
        if !FileManager.default.fileExists(atPath: compiled.path) {
            let tmp = try MLModel.compileModel(at: d.appendingPathComponent("MelBandRoformer.mlpackage"))
            try FileManager.default.moveItem(at: tmp, to: compiled)
        }
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndGPU
        let bands = try JSONDecoder().decode(Bands.self, from: Data(contentsOf: d.appendingPathComponent("bands.json")))
        return (try MLModel(contentsOf: compiled, configuration: config), bands)
    }

    /// Voix isolée d'un signal stéréo à 44,1 kHz. `wet` (0…1) : part de voix isolée, le reste vient de l'original.
    static func separate(_ input: [[Float]], wet: Float, token: CancelToken?, progress: (Double) -> Void) throws -> [[Float]] {
        let (model, bands) = try load()
        let n = input[0].count
        let overlap = chunk / 4, step = chunk - overlap
        var out = [[Float]](repeating: [Float](repeating: 0, count: n), count: 2)
        var weight = [Float](repeating: 0, count: n)
        let stft = STFT()
        var start = 0
        while true {
            if Task.isCancelled || token?.isCancelled == true { throw ConvertError.cancelled }
            let len = min(chunk, n - start)
            let piece = input.map { c -> [Float] in
                var p = Array(c[start..<start + len]); p += [Float](repeating: 0, count: chunk - len); return p
            }
            let voice = try autoreleasepool { try run(piece, model: model, bands: bands, stft: stft) }
            // Fondu enchaîné linéaire entre tronçons.
            for i in 0..<len {
                var w: Float = 1
                if start > 0 && i < overlap { w = Float(i + 1) / Float(overlap + 1) }
                if start + chunk < n && i >= step { w = Float(chunk - i) / Float(overlap + 1) }
                weight[start + i] += w
                for c in 0..<2 { out[c][start + i] += w * voice[c][i] }
            }
            progress(Double(start + len) / Double(max(n, 1)))
            if start + chunk >= n { break }
            start += step
        }
        for c in 0..<2 {
            for i in 0..<n { out[c][i] = out[c][i] / max(weight[i], 1e-8) * wet + input[c][i] * (1 - wet) }
        }
        return out
    }

    private static func run(_ x: [[Float]], model: MLModel, bands: Bands, stft: STFT) throws -> [[Float]] {
        let T = frames, F = bins, count = bands.freqIndices.count
        var spec = x.map { stft.forward($0, frames: T) }      // par canal : [t * F] réels et imaginaires

        // Fréquence et canal fusionnés (indice = f * 2 + canal), puis regroupement par bandes.
        let input = try MLMultiArray(shape: [1, T as NSNumber, (count * 2) as NSNumber], dataType: .float32)
        input.withUnsafeMutableBufferPointer(ofType: Float.self) { p, strides in
            let st = strides[1]
            for (i, idx) in bands.freqIndices.enumerated() {
                let f = idx / 2, c = idx % 2
                for t in 0..<T {
                    p[t * st + i * 2] = spec[c].re[t * F + f]
                    p[t * st + i * 2 + 1] = spec[c].im[t * F + f]
                }
            }
        }
        let result = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["x": input]))
        guard let mask = result.featureValue(for: "mask")?.multiArrayValue else { throw ConvertError.encoderFailed("isolation") }

        // Les bandes se recouvrent : on cumule les masques par fréquence puis on moyenne.
        var mr = [[Float]](repeating: [Float](repeating: 0, count: T * F), count: 2), mi = mr
        let m = MLShapedArray<Float>(converting: mask).scalars
        for (i, idx) in bands.freqIndices.enumerated() {
            let f = idx / 2, c = idx % 2
            for t in 0..<T {
                mr[c][t * F + f] += m[t * count * 2 + i * 2]
                mi[c][t * F + f] += m[t * count * 2 + i * 2 + 1]
            }
        }
        for c in 0..<2 {
            for f in 0..<F {
                let d = max(bands.bandsPerFreq[f], 1e-8)
                for t in 0..<T {
                    let k = t * F + f
                    let a = spec[c].re[k], b = spec[c].im[k], u = mr[c][k] / d, v = mi[c][k] / d
                    spec[c].re[k] = a * u - b * v
                    spec[c].im[k] = a * v + b * u
                }
            }
        }
        return spec.map { stft.inverse($0.re, $0.im, frames: T, length: chunk) }
    }

    /// STFT identique à celle de PyTorch : fenêtre de Hann périodique, bords en miroir, sans normalisation.
    final class STFT {
        private let half = nfft / 2, log2n = vDSP_Length(11)
        private let setup = vDSP_create_fftsetup(11, FFTRadix(kFFTRadix2))!
        private let window: [Float] = (0..<nfft).map { 0.5 - 0.5 * cos(2 * Float.pi * Float($0) / Float(nfft)) }
        deinit { vDSP_destroy_fftsetup(setup) }

        func forward(_ x: [Float], frames: Int) -> (re: [Float], im: [Float]) {
            let n = x.count, F = bins
            var padded = [Float](repeating: 0, count: n + nfft)
            for i in 0..<half { padded[i] = x[half - i]; padded[half + n + i] = x[n - 2 - i] }
            padded.replaceSubrange(half..<half + n, with: x)
            var re = [Float](repeating: 0, count: frames * F), im = re
            var r = [Float](repeating: 0, count: half), s = r
            var seg = [Float](repeating: 0, count: nfft)
            for t in 0..<frames {
                for i in 0..<nfft { seg[i] = padded[t * hop + i] * window[i] }
                r.withUnsafeMutableBufferPointer { rp in
                    s.withUnsafeMutableBufferPointer { sp in
                        var z = DSPSplitComplex(realp: rp.baseAddress!, imagp: sp.baseAddress!)
                        seg.withUnsafeBytes { vDSP_ctoz($0.bindMemory(to: DSPComplex.self).baseAddress!, 2, &z, 1, vDSP_Length(half)) }
                        vDSP_fft_zrip(setup, &z, 1, log2n, FFTDirection(FFT_FORWARD))
                    }
                }
                let o = t * F
                re[o] = r[0] * 0.5; re[o + half] = s[0] * 0.5
                for k in 1..<half { re[o + k] = r[k] * 0.5; im[o + k] = s[k] * 0.5 }
            }
            return (re, im)
        }

        func inverse(_ re: [Float], _ im: [Float], frames: Int, length: Int) -> [Float] {
            let F = bins
            var out = [Float](repeating: 0, count: length + nfft), norm = out
            var r = [Float](repeating: 0, count: half), s = r
            var seg = [Float](repeating: 0, count: nfft)
            let scale = 1 / Float(nfft)
            for t in 0..<frames {
                let o = t * F
                r[0] = re[o]; s[0] = re[o + half]
                for k in 1..<half { r[k] = re[o + k]; s[k] = im[o + k] }
                r.withUnsafeMutableBufferPointer { rp in
                    s.withUnsafeMutableBufferPointer { sp in
                        var z = DSPSplitComplex(realp: rp.baseAddress!, imagp: sp.baseAddress!)
                        vDSP_fft_zrip(setup, &z, 1, log2n, FFTDirection(FFT_INVERSE))
                        seg.withUnsafeMutableBytes { vDSP_ztoc(&z, 1, $0.bindMemory(to: DSPComplex.self).baseAddress!, 2, vDSP_Length(half)) }
                    }
                }
                for i in 0..<nfft {
                    out[t * hop + i] += seg[i] * scale * window[i]
                    norm[t * hop + i] += window[i] * window[i]
                }
            }
            return (0..<length).map { out[half + $0] / max(norm[half + $0], 1e-11) }
        }
    }
}
