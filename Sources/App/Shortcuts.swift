import SwiftUI
import MSoundEngine
import MSoundShared

/// Raccourcis d'effets de la fenêtre principale : trois emplacements, réglables dans les Réglages.
enum ShortcutAction: String, CaseIterable {
    case normalize, isolate, compress, voicePro, eqVoice, loudness

    static let defaults = "normalize,isolate,compress"
    static func parse(_ raw: String) -> [ShortcutAction] { raw.split(separator: ",").compactMap { ShortcutAction(rawValue: String($0)) } }

    var symbol: String {
        switch self {
        case .normalize: return "waveform.path.badge.plus"
        case .isolate: return "wand.and.stars"
        case .compress: return "waveform.path.ecg"
        case .voicePro: return "mic"
        case .eqVoice: return "slider.horizontal.3"
        case .loudness: return "speaker.wave.2"
        }
    }
    var shortTitle: String { Loc.t("sc_" + rawValue + "_s") }
    var titleKey: String { "sc_" + rawValue }
    var title: String { Loc.t(titleKey) }

    /// Chaîne de filtres ; nil pour « Normaliser » (traitement propre au document).
    var steps: [FilterStep]? {
        switch self {
        case .normalize: return nil
        case .isolate: return [.clean(highpassHz: 80), .denoise(.medium)]
        case .compress: return [.compress(.studio)]
        case .voicePro: return Recipe.voicePro.steps
        case .eqVoice: return [.eq(.voice)]
        case .loudness: return [.loudness(-16)]
        }
    }

    /// Sélection ou tout l'échantillon ; avec ⌥ : toutes les timelines.
    @MainActor func run(doc: EditorDocument, session: EditorSession) {
        let all = NSEvent.modifierFlags.contains(.option) && session.docs.count > 1
        let details: String?
        switch self {
        case .normalize: details = "confirmNormalizeDetail"
        case .isolate: details = "confirmIsolateDetail"
        case .compress: details = "confirmCompressDetail"
        default: details = nil
        }
        if let details {
            doc.requestEffect(EffectRequest(titleKey: titleKey, detailsKey: details, steps: steps, allTimelines: all))
        } else if let steps {
            if all { session.processAll(steps, titleKey: titleKey) }
            else { doc.process(steps, titleKey: titleKey) }
        }
    }
}

/// Les boutons de raccourcis dans la barre d'outils.
struct ShortcutButtons: View {
    let doc: EditorDocument
    let session: EditorSession
    @AppStorage("shortcuts") private var raw = ShortcutAction.defaults
    var body: some View {
        ForEach(Array(ShortcutAction.parse(raw).prefix(3).enumerated()), id: \.offset) { _, action in
            ToolIcon(symbol: action.symbol, title: action.shortTitle, detail: action.title,
                     enabled: doc.working == nil && !session.batchRunning) {
                action.run(doc: doc, session: session)
            }
        }
    }
}

/// Réglage des trois emplacements.
struct ShortcutSettings: View {
    @AppStorage("shortcuts") private var raw = ShortcutAction.defaults
    private var slots: [ShortcutAction] {
        var l = ShortcutAction.parse(raw)
        for d in ShortcutAction.parse(ShortcutAction.defaults) where l.count < 3 { l.append(d) }
        return Array(l.prefix(3))
    }
    private func set(_ i: Int, _ a: ShortcutAction) {
        var l = slots; l[i] = a
        raw = l.map { $0.rawValue }.joined(separator: ",")
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(0..<3, id: \.self) { i in
                Picker("\(i + 1).", selection: Binding(get: { slots[i] }, set: { set(i, $0) })) {
                    ForEach(ShortcutAction.allCases, id: \.self) { action in
                        Text(action.title).tag(action)
                    }
                }.pickerStyle(.menu)
            }
        }.frame(maxWidth: .infinity)
    }
}
