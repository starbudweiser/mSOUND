import XCTest
import CryptoKit
@testable import MSoundEngine

final class ModelLocatorTests: XCTestCase {
    var dir: URL!
    let fm = FileManager.default

    override func setUpWithError() throws {
        dir = fm.temporaryDirectory.appendingPathComponent("msound-model-\(UUID().uuidString)").resolvingSymlinksInPath()
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try? fm.removeItem(at: dir) }

    let contents = (weights: "poids-du-modele", bands: "les-bandes", spec: "la-specification", manifest: "le-manifeste")

    var signature: ModelSignature {
        func e(_ s: String) -> Expected {
            Expected(size: s.utf8.count, sha256: SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined())
        }
        return ModelSignature(weights: e(contents.weights), bands: e(contents.bands), spec: e(contents.spec), manifest: e(contents.manifest))
    }

    func url(_ path: String) -> URL { dir.appendingPathComponent(path, isDirectory: false) }

    func write(_ path: String, _ text: String) throws {
        try fm.createDirectory(at: url(path).deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url(path))
    }

    func package(in folder: String, weights: String? = nil) throws {
        try write("\(folder)/bands.json", contents.bands)
        try write("\(folder)/M.mlpackage/Manifest.json", contents.manifest)
        try write("\(folder)/M.mlpackage/Data/com.apple.CoreML/model.mlmodel", contents.spec)
        try write("\(folder)/M.mlpackage/Data/com.apple.CoreML/weights/weight.bin", weights ?? contents.weights)
    }

    func locator() -> ModelLocator {
        ModelLocator(signature: signature, ownDirectory: url("own/MelBandRoformer-3"), stateURL: url("state.json"),
                     central: [url("central")], others: [url("mslice")])
    }

    func testSameSizeButWrongContentIsRejected() throws {
        try package(in: "central/x", weights: String(repeating: "x", count: contents.weights.utf8.count))
        XCTAssertNil(locator().locate())
    }

    func testReusesCompiledModelOfAnotherApp() throws {
        try write("mslice/melband/bands.json", contents.bands)
        try write("mslice/melband/model.mlmodelc/model.mil", "compile")
        try write("mslice/melband/model.mlmodelc/weights/weight.bin", contents.weights)
        let m = locator().locate()
        XCTAssertEqual(m?.folder.lastPathComponent, "melband")
        XCTAssertNotNil(m?.compiled)
        XCTAssertNil(m?.package)
    }

    func testPriorityChosenThenCentralThenOwn() throws {
        try package(in: "own/MelBandRoformer-3")
        let l = locator()
        XCTAssertEqual(l.locate()?.folder.path, url("own/MelBandRoformer-3").path)
        try package(in: "central/MelBandRoformer-3")
        XCTAssertEqual(locator().locate()?.folder.path, url("central/MelBandRoformer-3").path)
        try package(in: "chosen/any name")
        l.setCustomDirectory(url("chosen"))
        XCTAssertEqual(l.locate()?.folder.lastPathComponent, "any name")
        // Le choix est gardé d'un lancement à l'autre.
        XCTAssertEqual(locator().customDirectory?.lastPathComponent, "chosen")
    }

    func testRemovedModelIsForgotten() throws {
        try package(in: "central/MelBandRoformer-3")
        let l = locator()
        XCTAssertNotNil(l.locate())
        try fm.removeItem(at: url("central/MelBandRoformer-3"))
        XCTAssertNil(l.locate())
    }

    func testDownloadsIntoSharedFolderElseOwn() throws {
        XCTAssertEqual(locator().downloadDirectory.path, url("own/MelBandRoformer-3").path)
        try fm.createDirectory(at: url("central"), withIntermediateDirectories: true)
        XCTAssertEqual(locator().downloadDirectory.path, url("central/MelBandRoformer-3").path)
    }

    func testNeverOverwritesOutsideOwnFolder() throws {
        try write("central/MelBandRoformer-3/keep.txt", "à garder")
        try write("staging/new.txt", "neuf")
        let l = locator()
        let placed = try l.place(url("staging"), at: l.downloadDirectory)
        XCTAssertEqual(placed.lastPathComponent, "MelBandRoformer-3 (2)")
        XCTAssertTrue(fm.fileExists(atPath: url("central/MelBandRoformer-3/keep.txt").path))
    }

    func testReplacesItsOwnFolder() throws {
        try write("own/MelBandRoformer-3/broken.txt", "incomplet")
        try write("staging/new.txt", "neuf")
        let l = locator()
        _ = try l.place(url("staging"), at: l.ownDirectory)
        XCTAssertTrue(fm.fileExists(atPath: url("own/MelBandRoformer-3/new.txt").path))
        XCTAssertFalse(fm.fileExists(atPath: url("own/MelBandRoformer-3/broken.txt").path))
    }

    /// Les empreintes attendues sont celles du modèle publié : vérifié sur l'installation existante, sans y toucher.
    func testSignatureMatchesInstalledModel() throws {
        let installed = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("mSOUND/Models/MelBandRoformer-3")
        try XCTSkipUnless(fm.fileExists(atPath: installed.appendingPathComponent("MelBandRoformer.mlpackage").path))
        let l = ModelLocator(signature: RoFormer.voice.locator.signature, ownDirectory: installed, stateURL: url("state.json"), central: [], others: [])
        let m = l.locate()
        XCTAssertNotNil(m?.package)
        XCTAssertEqual(m?.folder.lastPathComponent, "MelBandRoformer-3")
    }
}
