import Foundation
import CryptoKit

// MARK: - Modèle déjà présent sur le Mac : recherche par contenu et choix du dossier de rangement.

/// Taille et empreinte SHA-256 attendues d'un fichier.
struct Expected: Sendable { let size: Int; let sha256: String }

/// Fichiers qui identifient le modèle, en paquet `.mlpackage` ou déjà compilé (`.mlmodelc`, les mêmes poids).
struct ModelSignature: Sendable { let weights, bands, spec, manifest: Expected }

struct FoundModel: Sendable {
    let folder: URL
    let bands: URL
    var package: URL?
    var compiled: URL?
}

final class ModelLocator: @unchecked Sendable {
    /// Noms usuels d'un dossier central de modèles, cherchés dans le dossier personnel.
    static let centralNames = ["Modèles IA", "AI Models", "Modelos IA", "Modelli IA", "Models", "AI-Models"]
    private static let skipped: Set<String> = ["node_modules", "site-packages", "venv", "__pycache__"]
    private static let maxDepth = 6

    private struct State: Codable {
        var customFolder: String?
        /// Empreintes déjà calculées : chemin → taille, date, SHA-256.
        var hashes: [String: Hash] = [:]
        struct Hash: Codable { var size: Int; var date: Double; var sha256: String }
    }

    let signature: ModelSignature
    let folderName: String
    let ownDirectory: URL
    private let stateURL: URL
    private let central: [URL]
    private let others: [URL]
    private let lock = NSLock()
    private var state: State
    private var found: (model: FoundModel, stamps: [String: Double])?

    /// `central` : dossiers partagés possibles ; `others` : dossiers d'autres applis ou outils, en lecture seule.
    init(signature: ModelSignature, ownDirectory: URL, stateURL: URL, central: [URL], others: [URL]) {
        self.signature = signature
        self.ownDirectory = ownDirectory
        self.folderName = ownDirectory.lastPathComponent
        self.stateURL = stateURL
        self.central = central
        self.others = others
        state = (try? Data(contentsOf: stateURL)).flatMap { try? JSONDecoder().decode(State.self, from: $0) } ?? State()
    }

    var customDirectory: URL? {
        lock.lock(); defer { lock.unlock() }
        return custom()
    }

    func setCustomDirectory(_ url: URL?) {
        lock.lock(); defer { lock.unlock() }
        state.customFolder = url?.path
        found = nil
        save()
    }

    /// Dossier partagé : choix de l'utilisateur, sinon dossier central détecté.
    var sharedDirectory: URL? {
        lock.lock(); defer { lock.unlock() }
        return custom() ?? central.first(where: Self.isDirectory)
    }

    var downloadDirectory: URL {
        sharedDirectory?.appendingPathComponent(folderName, isDirectory: true) ?? ownDirectory
    }

    /// Modèle présent sur le Mac, ou nil. Ordre : dossier choisi, dossiers centraux, dossier de l'appli, autres.
    func locate() -> FoundModel? {
        lock.lock(); defer { lock.unlock() }
        if let f = found, f.stamps.allSatisfy({ Self.stamp($0.key) == $0.value }) { return f.model }
        found = nil
        var roots = custom().map { [$0] } ?? []
        roots += central + [ownDirectory] + others
        for root in roots {
            if let model = search(root) {
                var files = [model.bands]
                if let p = model.package { files.append(p.appendingPathComponent("Data/com.apple.CoreML/weights/weight.bin")) }
                if let c = model.compiled { files.append(c.appendingPathComponent("weights/weight.bin")) }
                found = (model, Dictionary(files.map { ($0.path, Self.stamp($0.path) ?? 0) }, uniquingKeysWith: { a, _ in a }))
                break
            }
        }
        save()
        return found?.model
    }

    /// Met en place un dossier préparé. Hors du dossier de l'appli, rien n'est supprimé ni écrasé :
    /// si le nom est pris, le modèle va dans un dossier voisin numéroté (il est retrouvé par son contenu).
    func place(_ staging: URL, at target: URL) throws -> URL {
        let fm = FileManager.default
        var destination = target
        if target.standardizedFileURL.path == ownDirectory.standardizedFileURL.path {
            if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
        } else {
            var n = 2
            while (try? fm.attributesOfItem(atPath: destination.path)) != nil {
                destination = target.deletingLastPathComponent().appendingPathComponent("\(target.lastPathComponent) (\(n))", isDirectory: true)
                n += 1
            }
        }
        try fm.moveItem(at: staging, to: destination)
        return destination
    }

    // MARK: Recherche (verrou pris)

    private func custom() -> URL? {
        state.customFolder.map { URL(fileURLWithPath: $0, isDirectory: true) }.flatMap { Self.isDirectory($0) ? $0 : nil }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? FileManager.default.createDirectory(at: stateURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: stateURL, options: .atomic)
    }

    private func search(_ root: URL) -> FoundModel? {
        var hits: [URL] = []
        collect(root, size: signature.weights.size, depth: 0, into: &hits)
        var models: [String: FoundModel] = [:]
        for weights in hits.sorted(by: { $0.path < $1.path }) {
            // Les noms à l'intérieur d'un modèle Core ML sont imposés ; ceux des dossiers autour sont libres.
            let dir = weights.deletingLastPathComponent(), container = dir.deletingLastPathComponent()
            guard weights.lastPathComponent == "weight.bin", dir.lastPathComponent == "weights", matches(weights, signature.weights) else { continue }
            let isPackage = container.lastPathComponent == "com.apple.CoreML" && container.deletingLastPathComponent().lastPathComponent == "Data"
            let item = isPackage ? container.deletingLastPathComponent().deletingLastPathComponent() : container
            if isPackage {
                guard matches(container.appendingPathComponent("model.mlmodel"), signature.spec),
                      matches(item.appendingPathComponent("Manifest.json"), signature.manifest) else { continue }
            } else {
                // La forme compilée dépend de la version du compilateur : seuls les poids et les bandes sont comparés.
                guard FileManager.default.fileExists(atPath: container.appendingPathComponent("model.mil").path) else { continue }
            }
            let folder = item.deletingLastPathComponent()
            if models[folder.path] == nil {
                let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
                guard let bands = names.sorted().map({ folder.appendingPathComponent($0) }).first(where: { matches($0, signature.bands) }) else { continue }
                models[folder.path] = FoundModel(folder: folder, bands: bands)
            }
            if isPackage { models[folder.path]?.package = item } else { models[folder.path]?.compiled = item }
        }
        return models.sorted { ($0.value.compiled == nil ? 1 : 0, $0.key) < ($1.value.compiled == nil ? 1 : 0, $1.key) }.first?.value
    }

    /// Fichiers de la taille voulue. Les dossiers liés ne sont pas suivis (boucles) ; les fichiers liés le sont.
    private func collect(_ dir: URL, size: Int, depth: Int, into out: inout [URL]) {
        let fm = FileManager.default
        for name in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] {
            let url = dir.appendingPathComponent(name)
            let type = (try? fm.attributesOfItem(atPath: url.path))?[.type] as? FileAttributeType
            if type == .typeDirectory {
                if depth < Self.maxDepth && !name.hasPrefix(".") && !Self.skipped.contains(name) { collect(url, size: size, depth: depth + 1, into: &out) }
            } else if Self.attributes(url.path)?.size == size {
                out.append(url)
            }
        }
    }

    private func matches(_ url: URL, _ expected: Expected) -> Bool {
        guard let a = Self.attributes(url.path), a.size == expected.size else { return false }
        if let h = state.hashes[url.path], h.size == a.size, h.date == a.date { return h.sha256 == expected.sha256 }
        guard let sha = try? Self.sha256(of: url) else { return false }
        state.hashes[url.path] = .init(size: a.size, date: a.date, sha256: sha)
        return sha == expected.sha256
    }

    static func sha256(of url: URL) throws -> String {
        let h = try FileHandle(forReadingFrom: url)
        defer { try? h.close() }
        var hasher = SHA256()
        while try autoreleasepool(invoking: {
            guard let d = try h.read(upToCount: 4 << 20), !d.isEmpty else { return false }
            hasher.update(data: d)
            return true
        }) {}
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// Taille et date du fichier réel (liens suivis).
    private static func attributes(_ path: String) -> (size: Int, date: Double)? {
        var s = stat()
        guard stat(path, &s) == 0, s.st_mode & S_IFMT == S_IFREG else { return nil }
        return (Int(s.st_size), Double(s.st_mtimespec.tv_sec) + Double(s.st_mtimespec.tv_nsec) / 1e9)
    }

    private static func stamp(_ path: String) -> Double? { attributes(path)?.date }

    private static func isDirectory(_ url: URL) -> Bool {
        var d: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &d) && d.boolValue
    }
}
