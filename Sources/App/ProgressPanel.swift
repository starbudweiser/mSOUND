import SwiftUI
import AppKit
import MSoundEngine
import MSoundShared

/// Couleurs Flat Round : sombre, ou clair sable.
enum Theme {
    private static func dyn(_ dark: UInt32, _ light: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { a in
            let isDark = a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let v = isDark ? dark : light
            return NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
    static var bg: Color { AppTheme.isNativeLight ? Color(nsColor: .windowBackgroundColor) : dyn(0x131316, 0xECE3D0) }
    static var card: Color { AppTheme.isNativeLight ? Color(nsColor: .controlBackgroundColor) : dyn(0x232327, 0xF7F1E3) }
    /// Barre de titre et barre d'outils : surface claire du sable ; les groupes d'outils y prennent le fond.
    static var chrome: Color { AppTheme.isNativeLight ? Color(nsColor: .windowBackgroundColor) : dyn(0x131316, 0xF7F1E3) }
    static var group: Color { AppTheme.isNativeLight ? Color(nsColor: .quaternaryLabelColor) : dyn(0x232327, 0xECE3D0) }
    static var ctl: Color { AppTheme.isNativeLight ? Color(nsColor: .separatorColor) : dyn(0x2C2C31, 0xE1D6BD) }
    static var text: Color { AppTheme.isNativeLight ? Color(nsColor: .labelColor) : dyn(0xF5F5F7, 0x2B2619) }
    static var text2: Color { AppTheme.isNativeLight ? Color(nsColor: .secondaryLabelColor) : dyn(0x98989F, 0x5C533D) }
    static var accent: Color { AppTheme.isNativeLight ? Color(nsColor: .controlAccentColor) : dyn(0x0A84FF, 0x0369A1) }
    static var ok: Color { AppTheme.isNativeLight ? Color(nsColor: .systemGreen) : dyn(0x30D158, 0x276038) }
    static var warn: Color { AppTheme.isNativeLight ? Color(nsColor: .systemOrange) : dyn(0xFF9F0A, 0x764B06) }
    static var danger: Color { AppTheme.isNativeLight ? Color(nsColor: .systemRed) : dyn(0xFF453A, 0x9E2C1B) }
    static let brand = Color(red: 0x14 / 255, green: 0xB8 / 255, blue: 0xA6 / 255)
    static var radius: CGFloat { AppTheme.isNativeLight ? 7 : 4 }
}

struct FlatButton: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.system(size: 12.5, weight: .medium))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(primary ? Theme.accent : Theme.ctl)
            .foregroundColor(primary ? .white : Theme.text)
            .clipShape(RoundedRectangle(cornerRadius: Theme.radius))
            .opacity(enabled ? (c.isPressed ? 0.75 : 1) : 0.45)
    }
}

struct ProgressRowView: View {
    let row: ProgressModel.Row
    var body: some View {
        HStack(spacing: 12) {
            Text(row.format.displayName)
                .font(.system(size: 9.5, weight: .bold)).foregroundColor(.white)
                .frame(width: 80, height: 30)
                .background(Theme.ok.opacity(0.9)).clipShape(RoundedRectangle(cornerRadius: Theme.radius))
            VStack(alignment: .leading, spacing: 5) {
                let filename: String = {
                    if case .done(let url) = row.state { return url.lastPathComponent }
                    return row.name
                }()
                Text(filename).help(filename).font(.system(size: 12.5, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1).truncationMode(.middle)
                ProgressMeter(value: row.progress, tint: barColor)
                    .frame(height: 8)
                if case .failed(let error) = row.state {
                    Text(error.text).font(.system(size: 11)).foregroundColor(Theme.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(status).font(.system(size: 11, weight: .semibold)).foregroundColor(statusColor)
                    .multilineTextAlignment(.trailing).fixedSize(horizontal: false, vertical: true)
                if let sizes = row.sizes { Text("\(Loc.size(sizes.source)) → \(Loc.size(sizes.output))").font(.system(size: 11)).foregroundColor(Theme.text2) }
            }.frame(width: 120, alignment: .trailing)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(Theme.card).clipShape(RoundedRectangle(cornerRadius: Theme.radius))
    }
    private var barColor: Color { if case .done = row.state { return Theme.ok }; if case .failed = row.state { return Theme.danger }; return Theme.accent }
    private var status: String {
        switch row.state {
        case .waiting: return Loc.t("waiting")
        case .running: return "\(Loc.t(row.isEditorExport ? "exporting" : "running")) · \(Int(row.progress * 100)) %"
        case .done: return Loc.t(row.isEditorExport ? "exportComplete" : "done")
        case .failed: return Loc.t(row.isEditorExport ? "exportError" : "failed")
        case .cancelled: return Loc.t(row.isEditorExport ? "exportCancelled" : "cancelled")
        case .skipped: return Loc.t("sameFormat")
        }
    }
    private var statusColor: Color {
        switch row.state { case .done: return Theme.ok; case .failed: return Theme.danger; default: return Theme.text2 }
    }
}

struct ProgressContentView: View {
    @ObservedObject var model: ProgressModel
    var body: some View {
        VStack(spacing: 14) {
            HStack {
                BrandLockup(size: 15)
                Spacer()
                Text(Loc.t("summary", model.finished, model.rows.count)).font(.system(size: 12)).foregroundColor(Theme.text2)
            }
            ScrollView { VStack(spacing: 6) { ForEach(model.rows) { ProgressRowView(row: $0) } } }
                .frame(maxHeight: 320)
            Divider()
            HStack {
                if model.isRunning {
                    Button(Loc.t(model.isCancelling ? "cancellingWork" : "cancel"), role: .cancel) { model.cancelAll() }
                        .buttonStyle(.bordered).tint(Theme.danger).disabled(model.isCancelling)
                }
                Spacer()
                Button(Loc.t("showInFinder")) { NSWorkspace.shared.activateFileViewerSelecting(model.outputs) }
                    .buttonStyle(.borderedProminent).disabled(model.outputs.isEmpty)
            }
        }
        .controlSize(.large).padding(18).frame(width: 560).background(Theme.bg)
    }
}

/// Petite fenêtre flottante qui n'active jamais l'appli (mode silencieux).
@MainActor
final class ProgressPanelController {
    static let shared = ProgressPanelController()
    let model = ProgressModel()
    private let panel: NSPanel
    private var closeWork: DispatchWorkItem?

    init() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 560, height: 200),
                        styleMask: [.titled, .closable, .nonactivatingPanel, .fullSizeContentView],
                        backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .statusBar   // au-dessus des fenêtres normales
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.becomesKeyOnlyIfNeeded = true
        panel.hidesOnDeactivate = false
        panel.title = Loc.t("exporting")
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isReleasedWhenClosed = false
        let host = NSHostingController(rootView: ProgressContentView(model: model))
        host.sizingOptions = [.preferredContentSize]
        panel.contentViewController = host
        model.onAllFinished = { [weak self] in self?.finished() }
    }

    /// `showWindow` : lot de plusieurs fichiers ou conversion lancée depuis l'appli. Un seul fichier venant du Finder
    /// n'a que la jauge sur son icône (la fenêtre n'apparaît alors qu'en cas d'échec).
    func add(files: [URL], format: AudioFormat, showWindow: Bool) {
        panel.title = Loc.t("running")
        closeWork?.cancel()
        model.add(files: files, format: format)
        if showWindow {
            if !panel.isVisible { place() }
            panel.orderFrontRegardless()
        }
    }

    /// En haut à droite de l'écran où se trouve le pointeur (là où l'utilisateur travaille), sans prendre le focus.
    private func place() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let f = screen?.visibleFrame else { panel.center(); return }
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: f.maxX - size.width - 24, y: f.maxY - size.height - 24))
    }

    /// Export lancé depuis l'éditeur : la fenêtre de progression s'affiche.
    func addCustom(name: String, format: AudioFormat, onFinish: ((Bool) -> Void)?,
                   work: @escaping @Sendable (CancelToken, @escaping @Sendable (Double) -> Void) throws -> URL) {
        panel.title = Loc.t("exporting")
        closeWork?.cancel()
        model.addCustom(name: name, format: format, onFinish: onFinish, work: work)
        if !panel.isVisible { place() }
        panel.orderFrontRegardless()
    }

    func refreshLanguage() {
        panel.title = Loc.t(model.rows.contains(where: \.isEditorExport) ? "exporting" : "running")
    }

    private func finished() {
        if model.hasFailure {
            if !panel.isVisible { place() }
            panel.orderFrontRegardless()   // les erreurs restent affichées jusqu'à fermeture
            return
        }
        if !model.rows.contains(where: \.isEditorExport) { scheduleClose() }
    }

    private func scheduleClose() {
        let w = DispatchWorkItem { [weak self] in
            guard let self, !self.model.isRunning else { return }
            self.panel.orderOut(nil)
        }
        closeWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: w)
    }
}
