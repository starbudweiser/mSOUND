import Foundation
import CoreML
import Accelerate

// MARK: - Réseaux BS-RoFormer en Core ML : isolation de la voix (Mel-Band, poids Kimberley Jensen, MIT)
// et dé-réverbération (poids anvuew, GPL-3.0, téléchargés à part). La STFT, les bandes et la iSTFT sont faites ici.

public struct RoFormer: Sendable {
    static let rate = 44100.0
    static let nfft = 2048
    static var bins: Int { nfft / 2 + 1 }

    let chunk: Int, hop: Int
    var frames: Int { chunk / hop + 1 }
    let locator: ModelLocator
    let modelURL: URL
    let modelSHA256: String
    public let downloadMegabytes: Int

    // MARK: Les deux modèles

    /// `MSOUND_MODELS` (essais) : ce dossier seul, sans recherche ailleurs.
    private static func makeLocator(_ signature: ModelSignature, folder: String, state: String, legacy: [String]) -> ModelLocator {
        let fm = FileManager.default
        let env = ProcessInfo.processInfo.environment
        if let p = env["MSOUND_MODELS"] {
            let dir = URL(fileURLWithPath: p, isDirectory: true)
            return ModelLocator(signature: signature, ownDirectory: dir.appendingPathComponent(folder, isDirectory: true),
                                stateURL: dir.appendingPathComponent(state), central: [], others: [dir])
        }
        let home = fm.homeDirectoryForCurrentUser
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let hub = env["HF_HUB_CACHE"].map { URL(fileURLWithPath: $0) }
            ?? env["HF_HOME"].map { URL(fileURLWithPath: $0).appendingPathComponent("hub") }
            ?? home.appendingPathComponent(".cache/huggingface/hub")
        return ModelLocator(
            signature: signature,
            ownDirectory: support.appendingPathComponent("mSOUND/Models/\(folder)", isDirectory: true),
            stateURL: support.appendingPathComponent("mSOUND/\(state)"),
            central: ModelLocator.centralNames.map { home.appendingPathComponent($0, isDirectory: true) },
            others: legacy.map { support.appendingPathComponent($0) } + [hub, home.appendingPathComponent("ComfyUI/models")])
    }

    /// Isolation de la voix : tronçons de 8 s.
    public static let voice = RoFormer(
        chunk: 352_800, hop: 441,
        locator: makeLocator(ModelSignature(
            weights: Expected(size: 456_675_616, sha256: "218f95303e75d6ae3f69e83670f561acb70e2ca22dd57c9d11cbaa91149790ab"),
            bands: Expected(size: 24_662, sha256: "6f70eaeaf6813348c44232cd132c9012bcacf1d4d5a79038105058ce15b38f1c"),
            spec: Expected(size: 659_859, sha256: "8f87e12699e61662edb6ec5fa155548f028cf7d708be41f213f9d95a43ff2a46"),
            manifest: Expected(size: 617, sha256: "02839277ab5bb2f853787debed0360829f7be5ce744863be6a195cb0b518489c")),
                             folder: "MelBandRoformer-3", state: "models.json", legacy: ["mSLICE/models", "mSLICE DEV/models"]),
        modelURL: URL(string: "https://github.com/starbudweiser/mSOUND/releases/download/modele-melband-3/MelBandRoformer-3.zip")!,
        modelSHA256: "95150f137af72cec7077f201e074c286a1f17d423683e0ef5dd481aaa0d9a0b5",
        downloadMegabytes: 420)

    /// Dé-réverbération : tronçons de 10 s.
    public static let dereverb = RoFormer(
        chunk: 448_000, hop: 512,
        locator: makeLocator(ModelSignature(
            weights: Expected(size: 102383824, sha256: "27deebd3ec0a34cc42d04a32c01637a672fb151359ac8375a0889259ae90b4b5"),
            bands: Expected(size: 16350, sha256: "5ee1236f419f616d0636498cdab79b97bbd230d2646a7a3c4161ece2e1a0b1e0"),
            spec: Expected(size: 841405, sha256: "0fbc2dc0ff267c9e083c4da17fcf2a1e08e9bf7e2ab02004331bc5ca365216bc"),
            manifest: Expected(size: 617, sha256: "58a215051aecf186ab051687a704bf638213fff7c5e1658781544ff89d1011d5")),
                             folder: "Dereverb-BSRoformer-CoreML", state: "models-dereverb.json", legacy: []),
        modelURL: URL(string: "https://github.com/starbudweiser/mSOUND/releases/download/modele-dereverb-1/DereverbBSRoformer.zip")!,
        modelSHA256: "cd842400bd4a0945e7313788f43e29f83afc62c5ba8760095c6bcfbf36ff68e7",
        downloadMegabytes: 95)

    /// La première recherche calcule une empreinte de 450 Mo : à ne pas appeler sur le fil principal.
    public var isInstalled: Bool { locator.locate() != nil }
    /// Dossier du modèle réutilisé, ou nil.
    public var installedFolder: URL? { locator.locate()?.folder }
    public var sharedFolder: URL? { locator.sharedDirectory }
    public var hasCustomFolder: Bool { locator.customDirectory != nil }
    public var downloadFolder: URL { locator.downloadDirectory }
    /// Dossier de modèles choisi par l'utilisateur (nil : dossier central détecté).
    public static func setModelsFolder(_ url: URL?) { for m in [voice, dereverb] { m.locator.setCustomDirectory(url) } }

    // MARK: Téléchargement du modèle (publié en pièce jointe d'une release GitHub)

    public enum ModelError: Error, LocalizedError {
        case corrupted, unzipFailed
        public var errorDescription: String? {
            self == .corrupted ? "Le modèle téléchargé est incomplet ou altéré." : "Le modèle n'a pas pu être décompressé."
        }
    }

    /// Réutilise le modèle s'il est déjà là ; sinon télécharge, vérifie l'empreinte et décompresse dans le dossier
    /// partagé (à défaut, celui de l'appli). Rend le dossier du modèle. `progress` : 0…1.
    @discardableResult
    public func download(progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        if let f = installedFolder { progress(1); return f }
        let fetcher = Fetcher(progress: progress)
        let zip = try await fetcher.fetch(modelURL)
        defer { try? FileManager.default.removeItem(at: zip) }
        guard try ModelLocator.sha256(of: zip) == modelSHA256 else { throw ModelError.corrupted }
        // Une autre appli a pu l'installer pendant le téléchargement.
        if let f = installedFolder { return f }
        let fm = FileManager.default
        var target = downloadFolder
        func makeStaging() throws -> URL {
            let s = target.deletingLastPathComponent().appendingPathComponent(".install-\(UUID().uuidString)")
            try fm.createDirectory(at: s, withIntermediateDirectories: true)
            return s
        }
        let staging: URL
        do { staging = try makeStaging() } catch {          // dossier partagé non inscriptible
            target = locator.ownDirectory
            staging = try makeStaging()
        }
        defer { try? fm.removeItem(at: staging) }
        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        unzip.arguments = ["-x", "-k", zip.path, staging.path]
        try unzip.run(); unzip.waitUntilExit()
        guard unzip.terminationStatus == 0, fm.fileExists(atPath: staging.appendingPathComponent("bands.json").path) else {
            throw ModelError.unzipFailed
        }
        return try locator.place(staging, at: target)
    }

    private final class Fetcher: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
        let progress: @Sendable (Double) -> Void
        var cont: CheckedContinuation<URL, Error>?
        init(progress: @escaping @Sendable (Double) -> Void) { self.progress = progress }
        func fetch(_ url: URL) async throws -> URL {
            let session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)
            defer { session.finishTasksAndInvalidate() }
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { c in cont = c; session.downloadTask(with: url).resume() }
            } onCancel: { session.invalidateAndCancel() }
        }
        func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData _: Int64, totalBytesWritten w: Int64, totalBytesExpectedToWrite e: Int64) {
            progress(e > 0 ? Double(w) / Double(e) : 0)
        }
        func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo loc: URL) {
            if let r = t.response as? HTTPURLResponse, r.statusCode != 200 { cont?.resume(throwing: URLError(.badServerResponse)); cont = nil; return }
            let keep = FileManager.default.temporaryDirectory.appendingPathComponent("msound-model-\(UUID().uuidString).zip")
            do { try FileManager.default.moveItem(at: loc, to: keep); cont?.resume(returning: keep) } catch { cont?.resume(throwing: error) }
            cont = nil
        }
        func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: Error?) {
            if let e { cont?.resume(throwing: e); cont = nil }
        }
    }

    private struct Bands: Decodable { let freqIndices: [Int]; let bandsPerFreq: [Float] }

    /// Charge le modèle. Un modèle compilé trouvé sur place sert tel quel ; sinon le paquet est compilé
    /// une seule fois, dans le dossier de l'appli (jamais à côté d'un modèle partagé).
    private func load() throws -> (MLModel, Bands) {
        guard let found = locator.locate() else { throw ConvertError.encoderFailed("isolation") }
        let config = MLModelConfiguration()
        config.computeUnits = .cpuAndGPU
        let bands = try JSONDecoder().decode(Bands.self, from: Data(contentsOf: found.bands))
        if let c = found.compiled {
            do { return (try MLModel(contentsOf: c, configuration: config), bands) }
            catch { if found.package == nil { throw error } }
        }
        guard let package = found.package else { throw ConvertError.encoderFailed("isolation") }
        let cache = locator.ownDirectory.deletingLastPathComponent()
            .appendingPathComponent("Compiled-\(locator.signature.weights.sha256.prefix(16)).mlmodelc", isDirectory: true)
        let fm = FileManager.default
        if !fm.fileExists(atPath: cache.path) {
            let tmp = try MLModel.compileModel(at: package)
            try fm.createDirectory(at: cache.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fm.moveItem(at: tmp, to: cache)
        }
        return (try MLModel(contentsOf: cache, configuration: config), bands)
    }

    /// Voix isolée d'un signal stéréo à 44,1 kHz. `wet` (0…1) : part de voix isolée, le reste vient de l'original.
    func separate(_ input: [[Float]], wet: Float, token: CancelToken?, progress: (Double) -> Void) throws -> [[Float]] {
        let (model, bands) = try load()
        let n = input[0].count
        let overlap = chunk / 4, step = chunk - overlap
        var out = [[Float]](repeating: [Float](repeating: 0, count: n), count: 2)
        var weight = [Float](repeating: 0, count: n)
        let stft = STFT(hop: hop)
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

    private func run(_ x: [[Float]], model: MLModel, bands: Bands, stft: STFT) throws -> [[Float]] {
        let T = frames, F = Self.bins, count = bands.freqIndices.count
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
        private let hop: Int
        init(hop: Int) { self.hop = hop }
        private let window: [Float] = (0..<nfft).map { 0.5 - 0.5 * cos(2 * Float.pi * Float($0) / Float(nfft)) }
        deinit { vDSP_destroy_fftsetup(setup) }

        func forward(_ x: [Float], frames: Int) -> (re: [Float], im: [Float]) {
            let n = x.count, F = RoFormer.bins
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
            let F = RoFormer.bins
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
