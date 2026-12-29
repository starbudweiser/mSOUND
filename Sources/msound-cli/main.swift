import Foundation
import MSoundEngine

// Usage : msound-cli <format> <fichier>…   (mp3 m4a flac wav aiff alac)
let args = Array(CommandLine.arguments.dropFirst())
// msound-cli isolate <entrée> <sortie.wav> : isole la voix (moteur haute qualité s'il est installé).
// msound-cli dereverb <entrée> <sortie.wav> : retire l'écho de la pièce.
// msound-cli install-model [dereverb] : télécharge le modèle (réutilise un modèle déjà présent ; MSOUND_MODELS change le dossier).
if args.first == "install-model" {
    let sem = DispatchSemaphore(value: 0)
    Task.detached {
        do {
            let folder = try await (args.last == "dereverb" ? RoFormer.dereverb : RoFormer.voice).download { p in FileHandle.standardError.write(Data(String(format: "\r%3d %%", Int(p * 100)).utf8)) }
            print("\n✓ modèle disponible dans \(folder.path)")
        } catch { print("\n✗ \(error.localizedDescription)"); exit(1) }
        sem.signal()
    }
    sem.wait(); exit(0)
}
if let cmd = args.first, cmd == "isolate" || cmd == "dereverb", args.count == 3 {
    do {
        let url = URL(fileURLWithPath: args[1])
        let info = try Converter.info(of: url)
        let r = try Filters.apply([cmd == "dereverb" ? .dereverb(.strong) : .isolate(.strong)], to: [Clip(source: url, start: 0, length: info.frames)])
        let out = URL(fileURLWithPath: args[2])
        guard !FileManager.default.fileExists(atPath: out.path) else { print("✗ \(out.lastPathComponent) existe déjà"); exit(1) }
        try FileManager.default.moveItem(at: r.url, to: out)
        print("✓ \(out.lastPathComponent) (\(cmd == "dereverb" ? "anvuew BS-RoFormer" : RoFormer.voice.isInstalled ? "Mel-Band RoFormer" : "Apple"))")
        exit(0)
    } catch { print("✗ \(error.localizedDescription)"); exit(1) }
}
guard args.count >= 2, let format = AudioFormat(rawValue: args[0].lowercased()) else {
    FileHandle.standardError.write(Data("Usage : msound-cli <mp3|m4a|flac|wav|aiff|alac> <fichier>…\n".utf8))
    exit(2)
}
let jobs = args.dropFirst().map { BatchJob(source: URL(fileURLWithPath: $0)) }
var failed = false
let lock = NSLock()
await BatchQueue().run(jobs, to: format) { ev in
    lock.lock(); defer { lock.unlock() }
    switch ev {
    case .finished(let j, let out): print("✓ \(j.source.lastPathComponent) → \(out.lastPathComponent)")
    case .failed(let j, let e): failed = true; print("✗ \(j.source.lastPathComponent) : \(e.localizedDescription)")
    default: break
    }
}
exit(failed ? 1 : 0)
