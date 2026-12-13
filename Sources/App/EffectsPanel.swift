import SwiftUI
import MSoundEngine
import MSoundShared

struct EffectsPanel: View {
    enum Category: String, CaseIterable {
        case recipes = "fxRecipes"
        case filters = "fxFilters"
        case levels = "fxLevels"
    }

    let doc: EditorDocument
    @ObservedObject var session: EditorSession
    var close: () -> Void
    @State private var category: Category = .recipes
    @State private var allTimelines = false
    @State private var recipe = Recipe.voicePro
    @State private var filter = "fDenoise"
    @State private var level = "normalize"
    @State private var strength: Strength = .medium
    @State private var eq: EQPreset = .voice
    @State private var comp: CompPreset = .studio
    @State private var target: Double = -16

    private var all: Bool { allTimelines && session.docs.count > 1 && category != .levels }

    var body: some View {
        FormSheet(title: Loc.t("menuEffects"), symbol: "slider.horizontal.3", width: 465) {
            Picker(Loc.t("menuEffects"), selection: $category) {
                ForEach(Category.allCases, id: \.self) { Text(Loc.t($0.rawValue)).tag($0) }
            }
            .pickerStyle(.segmented).labelsHidden()
            FormSection(Loc.t(category.rawValue)) {
                switch category {
                case .recipes:
                    Picker(Loc.t("fxRecipes"), selection: $recipe) {
                        ForEach(Recipe.allCases, id: \.self) { Text(Loc.t($0.titleKey)).tag($0) }
                    }.labelsHidden()
                    description(Loc.t(recipe.titleKey + "D"))
                case .filters:
                    Picker(Loc.t("fxFilters"), selection: $filter) {
                        ForEach(["fDenoise", "fClean", "fEQ", "fComp", "fLoud"], id: \.self) { Text(Loc.t($0)).tag($0) }
                    }.labelsHidden()
                    filterOptions
                    description(Loc.t(filter + "D"))
                case .levels:
                    Picker(Loc.t("fxLevels"), selection: $level) {
                        ForEach(["normalize", "fadeInShort", "fadeOutShort", "gainUp", "gainDown"], id: \.self) { Text(Loc.t($0)).tag($0) }
                    }.labelsHidden()
                    if level == "normalize" { description(Loc.t("confirmNormalizeDetail")) }
                }
            }
            .pickerStyle(.menu)
            FormSection(Loc.t("scope")) {
                if session.docs.count > 1 && category != .levels {
                    Picker(Loc.t("scope"), selection: $allTimelines) {
                        Text(Loc.t(doc.selection == nil ? "whole" : "selection")).tag(false)
                        Text(Loc.t("scopeAll", session.docs.count)).tag(true)
                    }.labelsHidden().pickerStyle(.menu)
                } else {
                    Text(Loc.t(doc.selection == nil ? "whole" : "selection")).foregroundStyle(Theme.text2)
                }
            }
        } actions: {
            Button(Loc.t("cancel"), action: close).keyboardShortcut(.cancelAction)
            Button(Loc.t("fxApply"), action: apply).buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
        }
    }

    @ViewBuilder
    private var filterOptions: some View {
        switch filter {
        case "fDenoise":
            option(Loc.t("fDenoise"), $strength, [("sLight", .light), ("sMedium", .medium), ("sStrong", .strong)])
        case "fEQ":
            option(Loc.t("fEQ"), $eq, [("eqVoice", .voice), ("eqWarm", .warm), ("eqBright", .bright)])
        case "fComp":
            option(Loc.t("fComp"), $comp, [("cSoft", .soft), ("cStudio", .studio), ("cRadio", .radio)])
        case "fLoud":
            option("LUFS", $target, [("lTV", -23), ("lPod", -16), ("lStream", -14)])
        default: EmptyView()
        }
    }

    private func option<T: Hashable>(_ title: String, _ selection: Binding<T>, _ choices: [(String, T)]) -> some View {
        Picker(title, selection: selection) {
            ForEach(choices, id: \.0) { Text(Loc.t($0.0)).tag($0.1) }
        }.pickerStyle(.segmented).labelsHidden()
    }

    private func description(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(Theme.text2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func apply() {
        close()
        switch category {
        case .recipes: run(recipe.steps, title: recipe.titleKey)
        case .filters:
            switch filter {
            case "fClean": run([.clean(highpassHz: 80)], title: filter)
            case "fEQ": run([.eq(eq)], title: filter)
            case "fComp":
                doc.requestEffect(EffectRequest(titleKey: filter, detailsKey: "confirmCompressDetail",
                                                steps: [.compress(comp)], allTimelines: all))
            case "fLoud": run([.loudness(target)], title: filter)
            default: run([.denoise(strength)], title: filter)
            }
        case .levels:
            switch level {
            case "fadeInShort": doc.fadeIn()
            case "fadeOutShort": doc.fadeOut()
            case "gainUp": doc.gain(db: 3)
            case "gainDown": doc.gain(db: -3)
            default: doc.requestEffect(.normalize)
            }
        }
    }

    private func run(_ steps: [FilterStep], title: String) {
        if all { session.processAll(steps, titleKey: title) }
        else { doc.process(steps, titleKey: title) }
    }
}

extension Recipe {
    var titleKey: String {
        switch self {
        case .voicePro: return "rVoicePro"
        case .noisyInterview: return "rInterview"
        case .warmNarration: return "rNarration"
        case .instrument: return "rInstrument"
        }
    }
}
