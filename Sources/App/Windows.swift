import AppKit
import SwiftUI
import Observation
import MSoundEngine
import MSoundShared

@Observable final class AppTheme {
    static let shared = AppTheme()
    private(set) var current = UserDefaults.standard.string(forKey: "theme") ?? "system"
    static var isNativeLight: Bool { shared.current == "nativeLight" }

    @MainActor static func apply() {
        shared.current = UserDefaults.standard.string(forKey: "theme") ?? "system"
        switch shared.current {
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        case "sand", "nativeLight": NSApp.appearance = NSAppearance(named: .aqua)
        default: NSApp.appearance = nil
        }
        (NSApp.delegate as? AppDelegate)?.refreshTheme()
    }
}

/// Fenêtres secondaires (À propos, Réglages, Accueil) : une seule instance chacune, centrées sur l'éditeur ou l'écran ;
/// hauteur = celle du contenu (jamais fixe), largeur imposée pour que les marges tiennent dans les quatre langues.
@MainActor final class SecondaryWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var content: NSView?
    private let make: () -> NSView
    private let width: CGFloat
    private let title: () -> String
    var onVisibilityChange: (() -> Void)?

    init(width: CGFloat, title: @escaping () -> String, make: @escaping () -> NSView) { self.width = width; self.title = title; self.make = make }

    var isVisible: Bool { window?.isVisible ?? false }
    func close() { window?.close() }
    func refreshTitle() { window?.title = title() }

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: 400), styleMask: [.titled, .closable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden
            w.isReleasedWhenClosed = false
            w.collectionBehavior = [.moveToActiveSpace]      // la fenêtre vient sur le bureau actif au lieu de rester sur un autre
            w.standardWindowButton(.miniaturizeButton)?.isHidden = true
            w.standardWindowButton(.zoomButton)?.isHidden = true
            let v = make(); content = v
            w.contentView = v
            w.delegate = self
            window = w
        }
        guard let w = window else { return }
        w.title = title()
        // Hauteur du contenu à chaque affichage (liste de récents qui change, texte d'une autre langue…)
        if let v = content {
            let h = v.fittingSize.height
            if h > 80 { w.setContentSize(NSSize(width: width, height: h)) }
        }
        if !w.isVisible { w.appCenter() }
        NSApp.setActivationPolicy(.regular)
        w.makeKeyAndOrderFront(nil)
        onVisibilityChange?()
        NSApp.activate(ignoringOtherApps: true)
    }
    func windowWillClose(_ notification: Notification) { DispatchQueue.main.async { self.onVisibilityChange?() } }
}

/// The nine bars use the proportions of the existing mSOUND icon, without its app-icon tile.
struct BrandLockup: View {
    let size: CGFloat
    private let heights: [CGFloat] = [120, 230, 360, 260, 440, 300, 200, 330, 150]

    var body: some View {
        HStack(spacing: size * 0.42) {
            HStack(spacing: size * 0.088) {
                ForEach(heights.indices, id: \.self) { index in
                    Capsule()
                        .fill(Theme.brand)
                        .frame(width: size * 0.106, height: size * heights[index] / 440)
                }
            }.accessibilityHidden(true)
            Text("mSOUND").font(.system(size: size, weight: .bold)).foregroundStyle(Theme.text)
        }
        .fixedSize()
    }
}

// MARK: - À propos

struct AboutView: View {
    @State private var showingLicense = false
    private var version: String { Updater.shared.currentVersion }
    private var build: String? { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String }
    private var distinctBuild: String? { build.flatMap { $0 == version ? nil : $0 } }
    private var licenseText: String {
        ["LICENSE", "Tabler-LICENSE"].compactMap { name in
            Bundle.main.url(forResource: name, withExtension: "txt")
                .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        }.joined(separator: "\n\n")
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72).accessibilityHidden(true)
            Text("mSOUND").font(.system(size: 19, weight: .bold))
            HStack {
                Text(distinctBuild.map { Loc.t("aboutVersion", version, $0) } ?? Loc.t("updVersion", version))
                    .foregroundStyle(.secondary)
                Button(Loc.t("copyVersion")) {
                    let value = "mSOUND \(version)" + (distinctBuild.map { " (\($0))" } ?? "")
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(value, forType: .string)
                }.controlSize(.small)
            }
            Text(Loc.t("aboutTagline")).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 14) {
                Link(Loc.t("sourceCode"), destination: URL(string: "https://github.com/starbudweiser/mSOUND")!)
                Link(Loc.t("reportIssue"), destination: URL(string: "https://github.com/starbudweiser/mSOUND/issues")!)
            }
            Divider()
            Text(Loc.t("aboutCollection"))
            Link("Starbudweiser", destination: URL(string: "https://github.com/starbudweiser")!)
            Text(Loc.t("aboutLicense")).foregroundStyle(.secondary)
            Button(Loc.t("licenses")) { showingLicense.toggle() }
                .popover(isPresented: $showingLicense) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(Loc.t("aboutAuthors")).fontWeight(.semibold)
                            Text(Loc.t("aboutCredit"))
                            Text(Loc.t("aboutDisclaimer"))
                            Text(licenseText).textSelection(.enabled)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                    }.frame(width: 410, height: 380)
                }
            Link(Loc.t("support"), destination: URL(string: "https://github.com/sponsors/starbudweiser")!)
        }
        .font(.system(size: 12)).multilineTextAlignment(.center)
        .padding(24).padding(.top, 18).frame(width: 356)
        .foregroundColor(Theme.text).background(Theme.bg).fixedSize(horizontal: false, vertical: true)
    }

}

// MARK: - Réglages

struct SettingsView: View {
    @AppStorage("theme") private var theme = "system"
    @AppStorage("bitrate") private var bitrate = 256
    @State private var formats = Prefs.menuFormats(domain: Bundle.main.bundleIdentifier ?? "fr.stephan.msound")
    @ObservedObject private var updater = Updater.shared
    private let language = InterfaceLanguageSettings.shared
    @AppStorage("autoUpdate") private var auto = true

    private func toggle(_ f: String) {
        var s = Set(formats)
        if s.contains(f) { if s.count > 1 { s.remove(f) } } else { s.insert(f) }
        formats = Prefs.defaultMenuFormats.filter { s.contains($0) }
        UserDefaults.standard.set(formats, forKey: "menuFormats")
    }

    private var updStatus: String {
        switch updater.state {
        case .idle: return Loc.t("updVersion", updater.currentVersion)
        case .checking: return Loc.t("updChecking")
        case .upToDate: return Loc.t("updUpToDate", updater.currentVersion)
        case .available(let v): return Loc.t("updAvailable", v)
        case .downloading: return Loc.t("updDownloading")
        case .failed(let e): return Loc.t("updFailed", e.text)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            FormHeading(title: Loc.t("settingsTitle"), symbol: "gearshape")
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 16) {
                    FormSection(Loc.t("tabGeneral")) { themeRow; languageRow }
                    FormSection(Loc.t("setQuality")) { qualityRow }
                    finder
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 16) {
                    FormSection(Loc.t("setShortcuts")) { ShortcutSettings() }
                    FormSection(Loc.t("recFolder")) { RecordFolderSetting() }
                    if !Updater.isLocalPreview { updates }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 24).padding(.top, 38).padding(.bottom, 24).frame(width: 780)
        .background(Theme.bg).fixedSize(horizontal: false, vertical: true)
    }

    private var themeRow: some View {
        Picker(Loc.t("setTheme"), selection: $theme) {
            ForEach([("system", "themeSystem"), ("dark", "themeDark"), ("sand", "themeSand"),
                     ("nativeLight", "themeNativeLight")], id: \.0) { Text(Loc.t($0.1)).tag($0.0) }
        }.pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading)
            .onChange(of: theme) { _, _ in AppTheme.apply() }
    }

    private var languageRow: some View {
        Picker(Loc.t("language"), selection: Binding(get: { language.choice }, set: { choice in
            (NSApp.delegate as? AppDelegate)?.selectLanguage(choice)
        })) {
            ForEach(InterfaceLanguage.allCases, id: \.self) { Text($0.menuTitle).tag($0) }
        }.pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading)
    }

    private var qualityRow: some View {
        Picker(Loc.t("quality"), selection: $bitrate) {
            ForEach([128, 192, 256, 320], id: \.self) { Text("\($0) kb/s").tag($0) }
        }.pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading)
    }

    private var finder: some View {
        FormSection(Loc.t("setFinder")) {
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 10) {
                ForEach(Prefs.defaultMenuFormats, id: \.self) { f in
                    Toggle(f == "edit" ? Loc.t("editWith") : Prefs.displayName(f), isOn: Binding(get: { formats.contains(f) }, set: { _ in toggle(f) }))
                        .toggleStyle(.checkbox).font(.system(size: 12.5)).foregroundColor(Theme.text).lineLimit(1)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            Text(Loc.t("setFinderHint")).font(.system(size: 11.5)).foregroundColor(Theme.text2)
                .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true).padding(.top, 6)
        }
    }

    private var updates: some View {
        FormSection(Loc.t("updTitle")) {
            Toggle(Loc.t("updAuto"), isOn: $auto).toggleStyle(.checkbox).font(.system(size: 12.5)).foregroundColor(Theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                Button(Loc.t("updCheck")) { Task { await updater.check() } }.buttonStyle(FlatButton()).lineLimit(1).fixedSize()
                    .disabled(updater.state == .checking || updater.state == .downloading)
                if case .available(let v) = updater.state {
                    Button(Loc.t("updInstall", v)) { Task { await updater.install() } }.buttonStyle(FlatButton(primary: true)).lineLimit(1).fixedSize().disabled(Updater.busy)
                }
                Spacer(minLength: 0)
            }.padding(.top, 2)
            Text(updStatus + (Updater.busy && updater.state != .idle && updater.state != .upToDate ? "\n" + Loc.t("updBusy") : ""))
                .font(.system(size: 11.5)).foregroundColor(Theme.text2).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Dossier où sont rangés les enregistrements du micro.
struct RecordFolderSetting: View {
    @AppStorage("recordFolder") private var folder = ""
    var body: some View {
        HStack {
            Text((folder.isEmpty ? Recorder.folder.path : folder).replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                .font(.system(size: 12)).foregroundColor(Theme.text).lineLimit(1).truncationMode(.middle)
            Spacer()
            Button(Loc.t("recChoose")) {
                let p = NSOpenPanel(); p.canChooseDirectories = true; p.canChooseFiles = false; p.canCreateDirectories = true
                p.directoryURL = Recorder.folder
                if p.runModal() == .OK, let u = p.url { folder = u.path }
            }.buttonStyle(.bordered)
        }
    }
}
