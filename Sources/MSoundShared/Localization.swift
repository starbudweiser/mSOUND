import Foundation
import Observation

public enum InterfaceLanguage: String, CaseIterable {
    case system, en, zhHans = "zh-Hans", zhHant = "zh-Hant", fr, es, ja, it

    public static let preferenceKey = "interfaceLanguage"

    public var menuTitle: String {
        switch self {
        case .system: return Loc.t("languageSystem")
        case .en: return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .fr: return "Français"
        case .es: return "Español"
        case .ja: return "日本語"
        case .it: return "Italiano"
        }
    }

    public static func stored(in defaults: UserDefaults = .standard) -> Self {
        defaults.string(forKey: preferenceKey).flatMap(Self.init(rawValue:)) ?? .system
    }

    public static func match(_ preferences: [String]) -> Self {
        for preference in preferences {
            let parts = preference.replacingOccurrences(of: "_", with: "-").lowercased().split(separator: "-")
            guard let language = parts.first else { continue }
            if language == "zh" || language == "yue" {
                if parts.contains("hans") { return .zhHans }
                if parts.contains("hant") { return .zhHant }
                return language == "yue" || parts.contains(where: { ["tw", "hk", "mo"].contains($0) }) ? .zhHant : .zhHans
            }
            if let supported = Self(rawValue: String(language)), supported != .system { return supported }
        }
        return .en
    }
}

@Observable public final class InterfaceLanguageSettings {
    public static let shared = InterfaceLanguageSettings()
    public private(set) var choice: InterfaceLanguage = .stored()
    public private(set) var systemLanguage = InterfaceLanguage.match(Locale.preferredLanguages)

    private init() {}

    public func select(_ choice: InterfaceLanguage) {
        UserDefaults.standard.set(choice.rawValue, forKey: InterfaceLanguage.preferenceKey)
        self.choice = choice
    }

    public func refreshSystemLanguage() {
        systemLanguage = InterfaceLanguage.match(Locale.preferredLanguages)
    }
}

public enum Loc {
    private static let languageOverride = ProcessInfo.processInfo.environment["MSOUND_LANG"]
        .flatMap(InterfaceLanguage.init(rawValue:)).flatMap { $0 == .system ? nil : $0 }

    private static let bundles: [InterfaceLanguage: Bundle] = {
        let resources = Bundle.main.url(forResource: "mSOUND_MSoundShared", withExtension: "bundle")
            .flatMap(Bundle.init(url:)) ?? .module
        return Dictionary(uniqueKeysWithValues: InterfaceLanguage.allCases.compactMap { language in
            guard let url = resources.url(forResource: language.rawValue, withExtension: "lproj"),
                  let bundle = Bundle(url: url) else { return nil }
            return (language, bundle)
        })
    }()

    private static var language: InterfaceLanguage {
        if let languageOverride { return languageOverride }
        let settings = InterfaceLanguageSettings.shared
        return settings.choice == .system ? settings.systemLanguage : settings.choice
    }

    private static func string(_ key: String, in language: InterfaceLanguage) -> String {
        let resolved = language == .system ? InterfaceLanguage.match(Locale.preferredLanguages) : language
        return bundles[resolved]?.localizedString(forKey: key, value: nil, table: nil).nilIfEqual(to: key)
            ?? bundles[.en]?.localizedString(forKey: key, value: nil, table: nil) ?? key
    }

    public static func t(_ key: String) -> String { string(key, in: language) }

    public static func t(_ key: String, _ args: CVarArg...) -> String {
        let language = language
        return String(format: string(key, in: language), locale: Locale(identifier: language.rawValue), arguments: args)
    }

    public static func inDomain(_ domain: String, _ key: String, _ args: CVarArg...) -> String {
        let choice = UserDefaults(suiteName: domain).map { InterfaceLanguage.stored(in: $0) } ?? .system
        let format = string(key, in: choice)
        return args.isEmpty ? format : String(format: format, arguments: args)
    }

    public static func size(_ bytes: Int) -> String {
        Int64(bytes).formatted(.byteCount(style: .file).locale(Locale(identifier: language.rawValue)))
    }
}

private extension String {
    func nilIfEqual(to key: String) -> String? { self == key ? nil : self }
}
