import AppKit
import MSoundEngine
import MSoundShared
import SwiftUI

struct EditorExportAttempt {
    let id = UUID()
    let editorSelection: Range<Int64>?
    let useSelection: Bool
    let customName: String?
}

@MainActor
extension EditorDocument {
    func exportBaseName(selection: Range<Int64>?) -> String {
        if selection != nil { return "\(name) (\(Loc.t("selSuffix")))" }
        let unchanged = model.clips.count == 1 && model.clips[0].source == url &&
            model.clips[0].start == 0 && model.clips[0].length == info.frames &&
            !model.clips[0].hasFX
        return unchanged ? name : "\(name) (\(Loc.t("edited")))"
    }

    func export() {
        guard total > 0 else { return }
        isChoosingExport = true
    }

    func exportWholeAutomatically() {
        let clips = model.clips
        guard !clips.isEmpty else { return }
        enqueueExport(clips, base: exportBaseName(selection: nil), directory: url.deletingLastPathComponent())
    }

    func checkExportTarget(_ target: URL) throws {
        let resolved = target.resolvingSymlinksInPath().standardizedFileURL
        let identity = try? resolved.resourceValues(forKeys: [.fileResourceIdentifierKey]).fileResourceIdentifier
        for source in Set(model.clips.map(\.source) + [url]) {
            let original = source.resolvingSymlinksInPath().standardizedFileURL
            if resolved == original { throw ExportFormError.source }
            let originalIdentity = try? original.resourceValues(forKeys: [.fileResourceIdentifierKey]).fileResourceIdentifier
            if let identity, let originalIdentity, identity.isEqual(originalIdentity) { throw ExportFormError.source }
        }
    }

    func submitExport(_ destination: ExportDestination, useSelection: Bool, customName: String?) throws {
        try checkExportTarget(destination.url)
        let scope = useSelection ? selection : nil
        let clips = scope.map { model.clips(in: $0) } ?? model.clips
        guard !clips.isEmpty else { throw ExportFormError.empty }
        let directory = destination.url.deletingLastPathComponent()
        UserDefaults.standard.set(directory.path, forKey: "lastEditorExportFolder")
        let attempt = EditorExportAttempt(editorSelection: selection, useSelection: useSelection, customName: customName)
        lastExportAttempt = attempt
        isChoosingExport = false
        enqueueExport(clips, base: destination.url.deletingPathExtension().lastPathComponent,
                      directory: directory, destination: destination) { [weak self] success in
            if success, self?.lastExportAttempt?.id == attempt.id { self?.lastExportAttempt = nil }
        }
    }

    private func enqueueExport(_ clips: [Clip], base: String, directory: URL, destination: ExportDestination? = nil,
                               onFinish: ((Bool) -> Void)? = nil) {
        let format = exportFormat, kbps = exportKbps
        let filename = destination?.url.lastPathComponent ?? "\(base).\(format.fileExtension)"
        ProgressPanelController.shared.addCustom(name: filename, format: format, onFinish: onFinish) { token, progress in
            var options = ConvertOptions()
            options.bitrateKbps = kbps
            options.cancelToken = token
            return try Converter().export(clips, to: format, options: options, baseName: base, directory: directory,
                                          destination: destination, progress: progress)
        }
    }
}

private enum ExportFormError: String, Error {
    case source = "exportSource"
    case empty = "exportEmpty"
    case invalidName = "exportInvalidName"
    case folder = "exportInvalidFolder"
}

struct EditorExportButton: View {
    @ObservedObject var doc: EditorDocument

    private static let icon: NSImage? = {
        guard let url = Bundle.main.url(forResource: "file-export", withExtension: "svg"),
              let image = NSImage(contentsOf: url) else { return nil }
        image.isTemplate = true
        return image
    }()

    var body: some View {
        Button { doc.export() } label: {
            HStack(spacing: 6) {
                if let icon = Self.icon {
                    Image(nsImage: icon).resizable().frame(width: 16, height: 16).accessibilityHidden(true)
                }
                Text(Loc.t("export"))
            }
        }
        .buttonStyle(.borderedProminent).controlSize(.large).fixedSize()
        .disabled(doc.total == 0 || doc.isChoosingExport)
        .help(Loc.t("export") + " ⌘E")
        .accessibilityIdentifier("editor-export")
    }
}

struct EditorExportSheet: View {
    @ObservedObject var doc: EditorDocument
    @State private var customName: String?
    @State private var directory: URL
    @State private var useSelection: Bool
    @State private var warning: LocalizedFailure?
    @State private var replacement: ExportDestination?
    @State private var showingReplacement = false
    @State private var choosingFolder = false
    @FocusState private var nameFocused: Bool

    init(doc: EditorDocument) {
        self.doc = doc
        let last = UserDefaults.standard.string(forKey: "lastEditorExportFolder")
            .map { URL(fileURLWithPath: $0, isDirectory: true) }
        let available = last.flatMap { url in
            (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true ? url : nil
        }
        _directory = State(initialValue: available ?? doc.url.deletingLastPathComponent())
        let retry = doc.lastExportAttempt.flatMap { $0.editorSelection == doc.selection ? $0 : nil }
        _customName = State(initialValue: retry?.customName)
        _useSelection = State(initialValue: retry?.useSelection ?? (doc.selection != nil))
    }

    private var scope: Range<Int64>? { useSelection ? doc.selection : nil }
    private var suffix: String { "." + doc.exportFormat.fileExtension }
    private var name: String { customName ?? doc.exportBaseName(selection: scope) }

    var body: some View {
        FormSheet(title: Loc.t("exportButton"), symbol: "square.and.arrow.up", width: 520) {
            FormSection(Loc.t("exportAudioOptions")) {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                    GridRow {
                        Text(Loc.t("exportTitle"))
                        Picker(Loc.t("exportTitle"), selection: $doc.exportFormat) {
                            ForEach(AudioFormat.allCases, id: \.self) { Text($0.displayName).tag($0) }
                        }.labelsHidden().accessibilityIdentifier("export-format")
                    }
                    if doc.exportFormat.isLossless {
                        GridRow {
                            Text(Loc.t("qualityType"))
                            Text(Loc.t("exportLossless")).foregroundStyle(Theme.text2)
                        }
                    } else {
                        GridRow {
                            Text(Loc.t("quality"))
                            Picker(Loc.t("quality"), selection: $doc.exportKbps) {
                                ForEach([128, 192, 256, 320], id: \.self) { Text("\($0) kb/s").tag($0) }
                            }.labelsHidden().accessibilityIdentifier("export-bitrate")
                        }
                    }
                    GridRow {
                        Text(Loc.t("scope"))
                        if doc.selection != nil {
                            Picker(Loc.t("scope"), selection: $useSelection) {
                                Text(Loc.t("selection")).tag(true)
                                Text(Loc.t("whole")).tag(false)
                            }.labelsHidden().accessibilityIdentifier("export-scope")
                        } else {
                            Text(Loc.t("whole")).foregroundStyle(Theme.text2)
                        }
                    }
                }
                .pickerStyle(.menu)
            }
            FormSection(Loc.t("exportOutput")) {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                    GridRow {
                        Text(Loc.t("exportNameField"))
                        HStack(spacing: 8) {
                            TextField(Loc.t("exportNameField"), text: Binding(get: { name }, set: { customName = $0 }))
                                .textFieldStyle(.roundedBorder).focused($nameFocused)
                                .accessibilityIdentifier("export-name")
                            Text(suffix).monospaced().foregroundStyle(Theme.text2)
                        }
                    }
                    GridRow {
                        Text(Loc.t("exportLocation"))
                        HStack(spacing: 8) {
                            Text(directory.lastPathComponent.isEmpty ? directory.path : directory.lastPathComponent)
                                .lineLimit(1).truncationMode(.middle).help(directory.path)
                                .accessibilityLabel(Loc.t("exportLocation")).accessibilityValue(directory.path)
                                .accessibilityIdentifier("export-location")
                            Spacer(minLength: 4)
                            Button(Loc.t("exportChooseFolder")) { chooseFolder() }
                                .disabled(choosingFolder).accessibilityIdentifier("export-choose-folder")
                        }
                    }
                }
            }
            if let warning {
                Text(warning.text).foregroundStyle(Theme.danger).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("export-warning")
            }
        } actions: {
            Button(Loc.t("cancel")) { doc.isChoosingExport = false }
                .keyboardShortcut(.cancelAction).accessibilityIdentifier("export-cancel")
            Button(Loc.t("exportButton")) { prepare() }
                .keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
                .disabled(choosingFolder).accessibilityIdentifier("export-submit")
        }
        .onAppear { nameFocused = true }
        .onChange(of: customName) { _, _ in warning = nil }
        .alert(Loc.t("exportReplaceTitle"), isPresented: $showingReplacement, presenting: replacement) { destination in
            Button(Loc.t("cancel"), role: .cancel) {}
            Button(Loc.t("exportReplace"), role: .destructive) { submit(destination) }
        } message: { destination in
            Text(Loc.t("exportReplaceMessage", destination.url.lastPathComponent))
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = Loc.t("exportLocation")
        panel.prompt = Loc.t("exportChooseFolderAction")
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = directory
        choosingFolder = true
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            choosingFolder = false
            if response == .OK, let url = panel.url {
                directory = url
                warning = nil
            }
            nameFocused = true
        }
        if let host = (NSApp.delegate as? AppDelegate)?.editorWindow(for: doc)?.attachedSheet {
            panel.beginSheetModal(for: host, completionHandler: finish)
        } else {
            panel.begin(completionHandler: finish)
        }
    }

    private func prepare() {
        do {
            let entered = name
            let hasSuffix = customName != nil && entered.lowercased().hasSuffix(suffix)
            let stem = hasSuffix ? String(entered.dropLast(suffix.count)) : entered
            guard !stem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, stem != ".", stem != "..",
                  stem.rangeOfCharacter(from: CharacterSet(charactersIn: "/:\0")) == nil else {
                throw ExportFormError.invalidName
            }
            guard (try? directory.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
                throw ExportFormError.folder
            }
            let target = directory.appendingPathComponent(stem + suffix, isDirectory: false)
            try doc.checkExportTarget(target)
            let destination = try ExportDestination(url: target)
            if destination.replacesExistingFile {
                replacement = destination
                showingReplacement = true
            } else {
                submit(destination)
            }
        } catch { show(error) }
    }

    private func submit(_ destination: ExportDestination) {
        do { try doc.submitExport(destination, useSelection: useSelection, customName: customName) }
        catch { show(error) }
    }

    private func show(_ error: Error) {
        warning = (error as? ExportFormError).map { .key($0.rawValue) } ?? LocalizedFailure(error)
    }
}
