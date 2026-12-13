import Foundation
import MSoundEngine
import MSoundShared

enum LocalizedFailure: Error, Equatable {
    case conversion(ConvertError)
    case key(String)
    case system(domain: String, code: Int)

    init(_ error: Error) {
        if let conversion = error as? ConvertError { self = .conversion(conversion) }
        else if let update = error as? Updater.UpdateError { self = .key(update.messageKey) }
        else { let system = error as NSError; self = .system(domain: system.domain, code: system.code) }
    }

    var text: String {
        switch self {
        case .key(let key): return Loc.t(key)
        case .system(let domain, let code): return Loc.t("errSystem", domain, code)
        case .conversion(.unreadable(let name)): return Loc.t("errRead", name)
        case .conversion(.sameFormat): return Loc.t("sameFormat")
        case .conversion(.encoderFailed(let detail)): return Loc.t("errEncode", detail)
        case .conversion(.audioSystem(let status)): return Loc.t("errAudioSystem", status)
        case .conversion(.destinationChanged): return Loc.t("errFileChanged")
        case .conversion(.cancelled): return Loc.t("cancelled")
        }
    }
}
