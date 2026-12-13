import AppKit
import SwiftUI
import MSoundEngine
import MSoundShared

@MainActor final class EditorWindowController: NSObject, NSWindowDelegate {
    let session: EditorSession
    let window: NSWindow
    var onClose: ((EditorWindowController) -> Void)?

    init(session: EditorSession) {
        self.session = session
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1240, height: 680),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        super.init()
        window.title = session.active.url.lastPathComponent
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.moveToActiveSpace]
        // Règle Socle « Haut de la fenêtre » : un NSToolbar vide agrandit la barre de titre et descend les boutons de fenêtre ;
        // la rangée du haut (52 px) se centre sur leur axe.
        let bar = NSToolbar(identifier: "msound.editor.toolbar"); bar.showsBaselineSeparator = false
        window.toolbar = bar; window.toolbarStyle = .unified; window.titlebarSeparatorStyle = .none
        // La taille de la fenêtre est celle de l'utilisateur, jamais dictée par le contenu SwiftUI (sinon elle peut s'écraser).
        let host = NSHostingView(rootView: EditorRoot(session: session))
        host.sizingOptions = []
        window.contentView = host
        window.contentMinSize = NSSize(width: 960, height: 545)
        window.delegate = self
        window.center()
        session.onEmpty = { [weak self] in self?.window.close() }
    }
    func windowWillClose(_ notification: Notification) { session.closeAll(); onClose?(self) }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private var editors: [EditorWindowController] = []
    var hasEditors: Bool { !editors.isEmpty }
    private lazy var aboutWin = SecondaryWindow(width: 356, title: { Loc.t("about") }) { NSHostingView(rootView: AboutView()) }
    private lazy var homeWin = SecondaryWindow(width: 560, title: { "mSOUND" }) { [unowned self] in
        NSHostingView(rootView: HomeView(open: { urls in MainActor.assumeIsolated { urls.forEach(self.openEditor) } },
                                         openPanel: { MainActor.assumeIsolated { self.openAction() } },
                                         record: { MainActor.assumeIsolated { self.recordAction() } },
                                         settings: { MainActor.assumeIsolated { self.settingsWin.show() } }))
    }
    private lazy var settingsWin = SecondaryWindow(width: 780, title: { Loc.t("settingsTitle") }) { NSHostingView(rootView: SettingsView()) }

    /// Dock et menu seulement quand une fenêtre (éditeur, réglages, à propos) est ouverte ; sinon agent discret.
    func updatePolicy() {
        let any = !editors.isEmpty || aboutWin.isVisible || settingsWin.isVisible || homeWin.isVisible
        NSApp.setActivationPolicy(any ? .regular : .accessory)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Agent discret tant qu'aucune fenêtre d'éditeur n'est ouverte (les conversions du Finder restent silencieuses).
        NSApp.setActivationPolicy(.accessory)
        AppTheme.apply()
        MainMenu.install(target: self)
        NotificationCenter.default.addObserver(self, selector: #selector(systemLocaleChanged),
                                               name: NSLocale.currentLocaleDidChangeNotification, object: nil)
        if let f = DemoMode.file { openEditors([f]); return }
        for w in [aboutWin, settingsWin, homeWin] { w.onVisibilityChange = { [weak self] in self?.updatePolicy() } }
        // Mise à jour automatique : une recherche par jour, installation dès que rien n'est en cours.
        if !Updater.isLocalPreview {
            Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in MainActor.assumeIsolated { Updater.shared.tick() } }
            DispatchQueue.main.asyncAfter(deadline: .now() + 15) { Updater.shared.tick() }
        }
        // Lancée à la main (Dock, Finder) sans fichier ni demande du Finder : la fenêtre d'accueil s'ouvre du premier coup.
        // (Ne pas exiger que l'appli soit déjà active : macOS l'active après coup, d'où le second lancement qu'il fallait.)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            guard let self, !self.receivedOpen, self.editors.isEmpty, !self.homeWin.isVisible,
                  !ProgressPanelController.shared.model.isRunning else { return }
            self.homeWin.show()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { homeWin.show() }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    private var receivedOpen = false          // fichier ou adresse reçus au lancement : pas d'accueil
    func application(_ app: NSApplication, open urls: [URL]) {
        receivedOpen = true
        let fileURLs = urls.filter { $0.isFileURL }
        if !fileURLs.isEmpty { openEditors(fileURLs) }
        for url in urls {
            if url.isFileURL { continue }
            if url.host == "import", let d = current {
                d.importFiles((URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []).filter { $0.name == "file" }.compactMap { $0.value }.map { URL(fileURLWithPath: $0) })
                continue
            }
            if url.host == "home" { homeWin.show(); continue }
            if url.host == "settings" { settingsWin.show(); continue }
            if url.host == "about" { aboutWin.show(); continue }
            if url.host == "fx", let r = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "recipe" })?.value,
               let recipe = Recipe(rawValue: r) { current?.process(recipe.steps, titleKey: recipe.titleKey); continue }
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let files = items.filter { $0.name == "file" }.compactMap { $0.value }.map { URL(fileURLWithPath: $0) }
            guard !files.isEmpty else { continue }
            if url.host == "edit" { openEditors(files); continue }
            guard url.host == "convert", let fmt = items.first(where: { $0.name == "format" })?.value,
                  let format = AudioFormat(rawValue: fmt) else { continue }
            // Fenêtre de progression : lots (plusieurs fichiers) ; un fichier seul depuis le Finder = jauge sur son icône.
            ProgressPanelController.shared.add(files: files, format: format, showWindow: files.count > 1)
        }
    }

    // MARK: Éditeurs
    func openEditor(_ url: URL) { openEditors([url]) }

    /// Plusieurs fichiers d'un coup = une fenêtre, une timeline indépendante par fichier. Un fichier déjà ouvert est simplement ramené devant.
    func openEditors(_ urls: [URL]) {
        var fresh: [URL] = []
        for u in urls {
            if let e = editors.first(where: { $0.session.doc(for: u) != nil }) {
                e.session.select(e.session.doc(for: u)!); e.window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
            } else if !fresh.contains(u) { fresh.append(u) }
        }
        var docs: [EditorDocument] = []
        for u in fresh {
            if let d = try? EditorDocument(url: u) { docs.append(d); NSDocumentController.shared.noteNewRecentDocumentURL(u) }
            else { AppAlert.show(Loc.t("openFailed"), info: u.lastPathComponent) }
        }
        guard let first = docs.first else { return }
        let session = EditorSession(first: first)
        let c = EditorWindowController(session: session)
        c.onClose = { [weak self] c in self?.editors.removeAll { $0 === c }; self?.updatePolicy() }
        homeWin.close()
        editors.append(c)
        updatePolicy()
        if DemoMode.isOn { c.window.setContentSize(NSSize(width: 1600, height: 880)); c.window.orderBack(nil); DemoMode.stage(first) } else {
            c.window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        if docs.count > 1 { session.open(docs.dropFirst().map { $0.url }); session.select(first) }
    }

    var current: EditorDocument? {
        (editors.first { $0.window === NSApp.keyWindow } ?? editors.last)?.session.active
    }

    func editorWindow(for document: EditorDocument) -> NSWindow? {
        editors.first { controller in controller.session.docs.contains { $0 === document } }?.window
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(openAction), #selector(aboutAction), #selector(settingsAction),
             #selector(quitAction), #selector(recordAction), #selector(languageAction):
            return true
        case #selector(updatesAction):
            return !Updater.isLocalPreview
        case #selector(closeAction):
            return NSApp.keyWindow != nil
        default: break
        }
        guard let d = current else { return false }
        switch item.action {
        case #selector(exportAction): return d.total > 0 && !d.isChoosingExport
        case #selector(undoAction): return d.canUndo
        case #selector(redoAction): return d.canRedo
        case #selector(cutAction), #selector(copyAction), #selector(deleteAction), #selector(keepAction): return d.selection != nil
        case #selector(pasteAction): return !EditorDocument.clipboard.isEmpty
        default: return true
        }
    }

    // MARK: Actions de menu
    @objc func openAction() {
        let p = NSOpenPanel(); p.allowedContentTypes = [.audio]; p.allowsMultipleSelection = true
        if p.runModal() == .OK { openEditors(p.urls) }
    }
    @objc func closeAction() { NSApp.keyWindow?.performClose(nil) }
    @objc func exportAction() { current?.export() }
    @objc func undoAction() { current?.undo() }
    @objc func redoAction() { current?.redo() }
    @objc func cutAction() { current?.cut() }
    @objc func copyAction() { current?.copySel() }
    @objc func pasteAction() { current?.paste() }
    @objc func deleteAction() { current?.deleteSel() }
    @objc func keepAction() { current?.keepSel() }
    @objc func normalizeAction() { current?.requestEffect(.normalize) }
    @objc func fadeInAction() { current?.fadeIn() }
    @objc func fadeOutAction() { current?.fadeOut() }
    @objc func gainUpAction() { current?.gain(db: 3) }
    @objc func gainDownAction() { current?.gain(db: -3) }
    @objc func importAction() {
        guard let d = current else { return }
        let p = NSOpenPanel(); p.allowedContentTypes = [.audio]; p.allowsMultipleSelection = true
        if p.runModal() == .OK { d.importFiles(p.urls) }
    }
    @objc func selectAllAction() { current?.selectAll() }
    @objc func markerAction() { current?.addMarker() }
    @objc func playAction() { current?.togglePlay() }
    @objc func startAction() { current?.seek(to: 0) }
    @objc func endAction() { if let d = current { d.seek(to: d.total) } }
    @objc func zoomInAction() { if let d = current { d.zoom(factor: 0.5, anchorX: d.viewWidth / 2) } }
    @objc func zoomOutAction() { if let d = current { d.zoom(factor: 2, anchorX: d.viewWidth / 2) } }
    @objc func fitAction() { current?.fit() }
    /// Enregistre ou arrête : le fichier devient une nouvelle timeline de la fenêtre active (ou une nouvelle fenêtre).
    @objc func recordAction() {
        if !Recorder.shared.isRecording { editors.forEach { $0.session.active.stop() } }
        Recorder.shared.toggle { [weak self] url in
            guard let self else { return }
            if let c = self.editors.first(where: { $0.window === NSApp.keyWindow }) ?? self.editors.last {
                c.session.open([url]); c.window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
            } else { self.openEditors([url]) }
        }
    }
    @objc func aboutAction() { aboutWin.show() }
    @objc func settingsAction() { settingsWin.show() }
    @objc func quitAction() { NSApp.terminate(nil) }
    @objc func updatesAction() {
        settingsWin.show()
        Task { await Updater.shared.check() }
    }

    @objc func languageAction(_ item: NSMenuItem) {
        guard let value = item.representedObject as? String,
              let choice = InterfaceLanguage(rawValue: value) else { return }
        selectLanguage(choice)
    }

    func selectLanguage(_ choice: InterfaceLanguage) {
        InterfaceLanguageSettings.shared.select(choice)
        refreshLanguage()
    }

    @objc private func systemLocaleChanged() {
        InterfaceLanguageSettings.shared.refreshSystemLanguage()
        refreshLanguage()
    }

    private func refreshLanguage() {
        MainMenu.install(target: self)
        [aboutWin, settingsWin].forEach { $0.refreshTitle() }
        ProgressPanelController.shared.refreshLanguage()
        editors.forEach { $0.session.active.redraw.send() }
    }

    func refreshTheme() {
        editors.forEach { $0.session.active.redraw.send() }
    }
}

@MainActor enum MainMenu {
    static func install(target t: AppDelegate) {
        let main = NSMenu()
        func item(_ title: String, _ sel: Selector, _ key: String = "", _ mods: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: sel, keyEquivalent: key); i.target = t; i.keyEquivalentModifierMask = mods; return i
        }
        @discardableResult func add(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
            let m = NSMenu(title: title)
            items.forEach { $0.isSeparatorItem ? m.addItem(.separator()) : m.addItem($0) }
            let top = NSMenuItem(title: title, action: nil, keyEquivalent: ""); top.submenu = m; main.addItem(top)
            return m
        }
        add("mSOUND", [item(Loc.t("about"), #selector(AppDelegate.aboutAction)), .separator(), item(Loc.t("settings"), #selector(AppDelegate.settingsAction), ","), .separator(), item(Loc.t("quit"), #selector(AppDelegate.quitAction), "q")])
        add(Loc.t("menuFile"), [item(Loc.t("open"), #selector(AppDelegate.openAction), "o"), item(Loc.t("merge"), #selector(AppDelegate.importAction), "i"), item(Loc.t("recToggle"), #selector(AppDelegate.recordAction), "r"), item(Loc.t("close"), #selector(AppDelegate.closeAction), "w"),
                                .separator(), item(Loc.t("export"), #selector(AppDelegate.exportAction), "e")])
        add(Loc.t("menuEdit"), [item(Loc.t("undo"), #selector(AppDelegate.undoAction), "z"), item(Loc.t("redo"), #selector(AppDelegate.redoAction), "z", [.command, .shift]),
                                .separator(), item(Loc.t("cut"), #selector(AppDelegate.cutAction), "x"), item(Loc.t("copy"), #selector(AppDelegate.copyAction), "c"),
                                item(Loc.t("paste"), #selector(AppDelegate.pasteAction), "v"),
                                item(Loc.t("delete"), #selector(AppDelegate.deleteAction), "\u{8}", []),
                                item(Loc.t("keep"), #selector(AppDelegate.keepAction), "k"),
                                item(Loc.t("selectAll"), #selector(AppDelegate.selectAllAction), "a"),
                                .separator(), item(Loc.t("marker"), #selector(AppDelegate.markerAction), "m", [])])
        add(Loc.t("menuEffects"), [item(Loc.t("normalize"), #selector(AppDelegate.normalizeAction), "n", [.command, .shift]),
                                   item(Loc.t("fadeIn"), #selector(AppDelegate.fadeInAction), "", []), item(Loc.t("fadeOut"), #selector(AppDelegate.fadeOutAction), "", []),
                                   .separator(), item(Loc.t("gainUp"), #selector(AppDelegate.gainUpAction), "", []), item(Loc.t("gainDown"), #selector(AppDelegate.gainDownAction), "", [])])
        add(Loc.t("menuPlay"), [item(Loc.t("playPause"), #selector(AppDelegate.playAction), "p"), item(Loc.t("toStart"), #selector(AppDelegate.startAction), "\u{F729}", .command),
                                item(Loc.t("toEnd"), #selector(AppDelegate.endAction), "\u{F72B}", .command), .separator(),
                                item(Loc.t("zoomIn"), #selector(AppDelegate.zoomInAction), "+"), item(Loc.t("zoomOut"), #selector(AppDelegate.zoomOutAction), "-"),
                                item(Loc.t("fit"), #selector(AppDelegate.fitAction), "0")])
        let choice = InterfaceLanguageSettings.shared.choice
        add(Loc.t("language"), InterfaceLanguage.allCases.map { language in
            let entry = item(language.menuTitle, #selector(AppDelegate.languageAction))
            entry.representedObject = language.rawValue
            entry.state = language == choice ? .on : .off
            return entry
        })

        let window = add(Loc.t("menuWindow"), [
            NSMenuItem(title: Loc.t("minimize"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"),
            NSMenuItem(title: Loc.t("windowZoom"), action: #selector(NSWindow.performZoom(_:)), keyEquivalent: ""),
            .separator(),
            NSMenuItem(title: Loc.t("bringAllToFront"), action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        ])
        let help = add(Loc.t("menuHelp"), Updater.isLocalPreview ? [] : [
            item(Loc.t("updCheck") + "…", #selector(AppDelegate.updatesAction))
        ])
        NSApp.mainMenu = main
        NSApp.windowsMenu = window
        NSApp.helpMenu = help
    }
}
