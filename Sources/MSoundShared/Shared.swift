import Foundation

public enum Prefs {
    /// Formats proposés par défaut dans le menu Finder (ordre d'affichage).
    public static let defaultMenuFormats = ["mp3", "m4a", "flac", "wav", "aiff", "alac", "edit"]
    public static let audioExtensions: Set<String> = ["wav", "wave", "aif", "aiff", "flac", "mp3", "m4a", "aac", "caf"]

    /// Domaine de préférences de l'appli à partir de l'identifiant de l'appli ou de son extension (…finder).
    public static func appDomain(forBundleID id: String) -> String {
        id.hasSuffix(".finder") ? String(id.dropLast(7)) : id
    }
    /// Schéma d'URL de l'appli : « msound » (version installée) ou « msound-dev ».
    public static func urlScheme(forDomain d: String) -> String { d.hasSuffix(".preview") ? "msound-preview" : (d.hasSuffix(".dev") ? "msound-dev" : "msound") }

    public static func menuFormats(domain: String) -> [String] {
        let saved = UserDefaults(suiteName: domain)?.stringArray(forKey: "menuFormats")
        return (saved?.isEmpty == false ? saved! : defaultMenuFormats)
    }
    public static var bitrate: Int {
        get { let v = UserDefaults.standard.integer(forKey: "bitrate"); return v > 0 ? v : 256 }
        set { UserDefaults.standard.set(newValue, forKey: "bitrate") }
    }
    public static func displayName(_ f: String) -> String {
        switch f { case "m4a": return "M4A (AAC)"; default: return f.uppercased() }
    }
}
