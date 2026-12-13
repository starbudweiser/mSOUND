import SwiftUI
import UniformTypeIdentifiers
import AppKit
import MSoundEngine
import MSoundShared

struct WaveformRepresentable: NSViewRepresentable {
    let doc: EditorDocument
    func makeNSView(context: Context) -> WaveformView { WaveformView(doc: doc) }
    func updateNSView(_ v: WaveformView, context: Context) { v.needsDisplay = true }
}

struct OverviewRepresentable: NSViewRepresentable {
    let doc: EditorDocument
    func makeNSView(context: Context) -> OverviewView { OverviewView(doc: doc) }
    func updateNSView(_ v: OverviewView, context: Context) { v.needsDisplay = true }
}

private struct CompactToolSpacing: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var compactToolSpacing: Bool {
        get { self[CompactToolSpacing.self] }
        set { self[CompactToolSpacing.self] = newValue }
    }
}

struct ToolLabel: View {
    let symbol: String
    let title: String
    var tint: Color = Theme.text
    var chevron = false
    @Environment(\.compactToolSpacing) private var compact

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: 15, weight: .medium))
                if chevron { Image(systemName: "chevron.down").font(.system(size: 8, weight: .semibold)) }
            }
            .frame(height: 19)
            .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
                .fixedSize()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, compact ? 3 : 7)
        .frame(minWidth: compact ? 35 : 45)
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }
}

struct ToolIcon: View {
    let symbol: String
    let title: String
    var detail: String? = nil
    var enabled = true
    var tint: Color = Theme.text
    var selected = false
    let action: () -> Void

    @State private var hover = false

    var body: some View {
        Button(action: action) {
            ToolLabel(symbol: symbol, title: title, tint: tint)
                .background(selected || (hover && enabled) ? Theme.accent.opacity(0.12) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(detail ?? title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.42)
        .onHover { hover = $0 }
        .help(detail ?? title)
    }
}

struct ToolGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 1) { content }
            .padding(3)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 9))
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(Theme.ctl.opacity(0.62)).allowsHitTesting(false) }
    }
}

struct ZoomSlider: View {
    @ObservedObject var zoom: ZoomState
    let doc: EditorDocument

    var body: some View {
        Slider(value: Binding(get: { zoom.level }, set: { doc.setZoomLevel($0) }), in: 0...1)
            .labelsHidden().tint(Theme.accent).accessibilityLabel(Loc.t("zoom"))
    }
}

struct BottomTransport: View {
    @ObservedObject var transport: Transport
    @ObservedObject var doc: EditorDocument
    @ObservedObject private var recorder = Recorder.shared

    var body: some View {
        let rate = doc.rate
        let remaining = (doc.selection?.upperBound ?? doc.total) - transport.playhead
        GeometryReader { proxy in
            let compact = proxy.size.width < 670
            let sliderWidth: CGFloat = compact ? 45 : 68
            let timeWidth: CGFloat = compact ? 64 : 83
            HStack(spacing: compact ? 4 : 9) {
                VStack(spacing: 4) {
                    ZoomSlider(zoom: doc.zoomState, doc: doc)
                    Text(Loc.t("zoom")).font(.system(size: 11))
                }
                .foregroundStyle(Theme.text2).frame(width: sliderWidth)
                Spacer(minLength: 0)
                ToolIcon(symbol: recorder.isRecording ? "stop.circle.fill" : "record.circle",
                         title: Loc.t(recorder.isRecording ? "stop" : "toolRecord"),
                         detail: Loc.t(recorder.isRecording ? "recStop" : "recStart"), tint: Theme.danger) {
                    (NSApp.delegate as? AppDelegate)?.recordAction()
                }
                Text(timeString(transport.playhead, rate: rate))
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .foregroundStyle(Theme.text).frame(width: timeWidth, alignment: .trailing)
                HStack(spacing: 1) {
                    ToolIcon(symbol: "backward.end.fill", title: Loc.t("toolStart"), detail: Loc.t("toStart")) { doc.seek(to: 0) }
                    ToolIcon(symbol: transport.isPlaying ? "pause.fill" : "play.fill",
                             title: Loc.t(transport.isPlaying ? "toolPause" : "toolPlay"), tint: Theme.accent,
                             selected: true) { doc.togglePlay() }
                    ToolIcon(symbol: "stop.fill", title: Loc.t("stop")) { doc.stop() }
                    ToolIcon(symbol: "forward.end.fill", title: Loc.t("toolEnd"), detail: Loc.t("toEnd")) { doc.seek(to: doc.total) }
                }
                Text("\u{2212}" + timeString(max(0, remaining), rate: rate))
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .foregroundStyle(Theme.text2).frame(width: timeWidth, alignment: .leading)
                Spacer(minLength: 0)
                VStack(spacing: 4) {
                    Slider(value: Binding(get: { Double(doc.volume) }, set: { doc.volume = Float($0) }), in: 0...1)
                        .labelsHidden().tint(Theme.accent).accessibilityLabel(Loc.t("volume"))
                    Text(Loc.t("volume")).font(.system(size: 11))
                }
                .foregroundStyle(Theme.text2).frame(width: sliderWidth)
            }
            .padding(.horizontal, 12).frame(height: 60)
            .environment(\.compactToolSpacing, compact)
        }
        .frame(height: 60)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 9))
    }
}

func timeString(_ frames: Int64, rate: Double, ms: Bool = true) -> String {
    let t = max(0, Double(frames) / max(rate, 1))
    let h = Int(t) / 3600, m = (Int(t) % 3600) / 60, s = Int(t) % 60
    let base = h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    return ms ? base + String(format: ".%03d", Int((t - t.rounded(.down)) * 1000)) : base
}

struct Card<Content: View>: View {
    let title: String
    var fill = false
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AppTheme.isNativeLight ? title : title.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(0.5).foregroundColor(Theme.text2)
            VStack(spacing: 6) { content }.frame(maxHeight: fill ? .infinity : nil, alignment: .top)
                .padding(24).frame(maxWidth: .infinity)
                .background(Theme.card).clipShape(RoundedRectangle(cornerRadius: Theme.radius))
        }
    }
}

struct KV: View {
    let k: String, v: String
    var body: some View {
        HStack { Text(k).foregroundColor(Theme.text2); Spacer(); Text(v).fontWeight(.semibold).foregroundColor(Theme.text) }
            .font(.system(size: 12))
    }
}

struct EditorView: View {
    @ObservedObject var doc: EditorDocument
    @ObservedObject var session: EditorSession
    @State private var dropping = false
    @State private var fxOpen = false
    @State private var importOpen = false
    @ObservedObject private var rec = Recorder.shared
    @AppStorage("inspectorVisible") private var inspectorVisible = false
    @Environment(\.colorScheme) private var scheme

    private var infoLine: String {
        let ch = doc.info.channels == 1 ? Loc.t("chMono") : doc.info.channels == 2 ? Loc.t("chStereo") : Loc.t("chMany", doc.info.channels)
        return "\(String(format: "%g", doc.info.sampleRate / 1000)) kHz · \(Loc.t("bits", doc.info.bitDepth)) · \(ch) · \(timeString(doc.total, rate: doc.rate, ms: false))"
    }

    var body: some View {
        let _ = doc.revision
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                titleBar
                    .appAlert($rec.error)
                if session.docs.count > 1 { TimelineTabs(session: session) }
                toolRow
                if let workingDoc = session.batchDocument ?? (doc.working != nil ? doc : nil) {
                    EditorWorkStatus(doc: workingDoc) {
                        if session.batchRunning { session.cancelBatch() } else { doc.cancelWork() }
                    }
                } else if doc.selection != nil || doc.lastWorkStatus != nil {
                    editStatus
                }
            }.background(Theme.chrome)
            if AppTheme.isNativeLight { Divider() }
            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 12) {
                    if rec.isRecording {
                        RecordingPanel { rec.stop(save: true) }
                    } else {
                        OverviewRepresentable(doc: doc).frame(height: 44).background(Theme.card).clipShape(RoundedRectangle(cornerRadius: Theme.radius))
                        WaveformRepresentable(doc: doc).frame(minHeight: 118).background(Theme.card).clipShape(RoundedRectangle(cornerRadius: Theme.radius))
                    }
                    BottomTransport(transport: doc.transport, doc: doc)
                }.frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity)
                if inspectorVisible { inspector.frame(width: 260) }
            }.padding(.horizontal, 28).padding(.top, scheme == .light ? 14 : 4).padding(.bottom, 14).frame(maxHeight: .infinity)
        }
        .frame(minWidth: 960, minHeight: 545)
        .background(Theme.bg)
        .overlay {
            if dropping {
                RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.accent, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
                    .background(Theme.accent.opacity(0.12)).padding(10).allowsHitTesting(false)
                    .overlay(Text(Loc.t("dropHint")).font(.system(size: 15, weight: .semibold)).foregroundColor(Theme.text))
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $dropping) { providers in
            for p in providers {
                p.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    guard let d = item as? Data, let u = URL(dataRepresentation: d, relativeTo: nil),
                          Prefs.audioExtensions.contains(u.pathExtension.lowercased()) else { return }
                    DispatchQueue.main.async { session.open([u]) }
                }
            }
            return true
        }
        .appAlert($doc.message)
        .sheet(isPresented: $doc.isChoosingExport) { EditorExportSheet(doc: doc) }
        .sheet(item: $doc.pendingEffect) { EffectConfirmation(doc: doc, session: session, request: $0) }
    }

    // MARK: Zones

    private var titleBar: some View {
        HStack(spacing: 16) {
            BrandLockup(size: 16)
            VStack(spacing: 2) {
                Text(doc.url.lastPathComponent)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1).truncationMode(.middle)
                    .help(doc.url.lastPathComponent)
                    .accessibilityIdentifier("editor-document-title")
                Text(infoLine)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.text2)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            EditorExportButton(doc: doc)
        }
        .padding(.leading, 94).padding(.trailing, 24).frame(height: 54)
        .onAppear { updateWindowTitle() }
        .onChange(of: doc.url) { _, _ in updateWindowTitle() }
    }

    private func updateWindowTitle() {
        (NSApp.delegate as? AppDelegate)?.editorWindow(for: doc)?.title = doc.url.lastPathComponent
    }

    private var toolRow: some View {
        HStack(spacing: 8) {
            ViewThatFits(in: .horizontal) {
                editingTools
                editingTools.environment(\.compactToolSpacing, true)
                ScrollView(.horizontal) {
                    editingTools.environment(\.compactToolSpacing, true)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            ToolGroup {
                ToolIcon(symbol: "sidebar.right", title: Loc.t("inspector"), selected: inspectorVisible) { inspectorVisible.toggle() }
            }
            .fixedSize()
        }
        .padding(.horizontal, 24).padding(.bottom, 8)
    }

    private var editingTools: some View {
        let available = doc.working == nil && !session.batchRunning
        let hasSelection = available && doc.selection != nil
        return HStack(alignment: .top, spacing: 7) {
            ToolGroup {
                ToolIcon(symbol: "arrow.uturn.backward", title: Loc.t("undo"), enabled: available && doc.canUndo) { doc.undo() }
                ToolIcon(symbol: "arrow.uturn.forward", title: Loc.t("redo"), enabled: available && doc.canRedo) { doc.redo() }
            }
            ToolGroup {
                ToolIcon(symbol: "scissors", title: Loc.t("cut"), enabled: hasSelection) { doc.cut() }
                ToolIcon(symbol: "doc.on.doc", title: Loc.t("copy"), enabled: hasSelection) { doc.copySel() }
                ToolIcon(symbol: "doc.on.clipboard", title: Loc.t("paste"), enabled: available && !EditorDocument.clipboard.isEmpty) { doc.paste() }
                ToolIcon(symbol: "trash", title: Loc.t("delete"), enabled: hasSelection) { doc.deleteSel() }
                ToolIcon(symbol: "crop", title: Loc.t("toolKeep"), detail: Loc.t("keep"), enabled: hasSelection) { doc.keepSel() }
            }
            ToolGroup {
                ToolIcon(symbol: "slider.horizontal.3", title: Loc.t("menuEffects"), enabled: available) { fxOpen.toggle() }
                    .popover(isPresented: $fxOpen, arrowEdge: .bottom) { EffectsPanel(doc: doc, session: session) { fxOpen = false } }
                ShortcutButtons(doc: doc, session: session)
            }
            ToolGroup {
                ToolIcon(symbol: "flag", title: Loc.t("toolMarker"), detail: Loc.t("marker"), enabled: available) { doc.addMarker() }
                Button { importOpen.toggle() } label: {
                    ToolLabel(symbol: "plus.rectangle.on.rectangle", title: Loc.t("toolImport"), chevron: true)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Loc.t("toolImport"))
                .popover(isPresented: $importOpen, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Button(Loc.t("insertHere")) {
                            importOpen = false
                            DispatchQueue.main.async { pickAndImport() }
                        }.disabled(!available)
                        Button(Loc.t("newTimelines")) {
                            importOpen = false
                            DispatchQueue.main.async { pickAndOpen() }
                        }
                    }
                    .buttonStyle(.borderless)
                    .padding(14)
                }
                ToolIcon(symbol: "arrow.left.and.right", title: Loc.t("toolFit"), detail: Loc.t("fit")) { doc.fit() }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var editStatus: some View {
        HStack(spacing: 10) {
            if let status = doc.lastWorkStatus {
                Label(Loc.t(status), systemImage: status == "cancelled" ? "xmark.circle" : "checkmark.circle")
            }
            Spacer(minLength: 0)
            if let range = doc.selection {
                Text(Loc.t("selection") + " · " + timeString(range.lowerBound, rate: doc.rate)
                     + " → " + timeString(range.upperBound, rate: doc.rate))
                    .monospacedDigit()
            }
        }
        .font(.system(size: 11)).foregroundStyle(Theme.text2)
        .padding(.horizontal, 24).padding(.bottom, 7)
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 16) {
            Card(title: Loc.t("markers"), fill: true) {
                if doc.model.markers.isEmpty {
                    Spacer()
                    Text(Loc.t("noMarkers")).font(.system(size: 12)).multilineTextAlignment(.center).foregroundColor(Theme.text2)
                        .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 2) {
                            ForEach(doc.model.markers) { m in
                                Button {
                                    doc.selection = nil
                                    doc.seek(to: m.frame)
                                } label: {
                                    HStack {
                                        Text(doc.markerLabel(m)).foregroundColor(Theme.text)
                                        Spacer()
                                        Text(timeString(m.frame, rate: doc.rate, ms: false)).foregroundColor(Theme.text2)
                                    }.font(.system(size: 12)).padding(.vertical, 5).contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                    .contextMenu { Button(Loc.t("delete")) { doc.removeMarker(m.id) } }
                            }
                        }
                    }.frame(maxHeight: .infinity)
                }
                Button { doc.markSilences() } label: {
                    Text(Loc.t("detectSilences")).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }.buttonStyle(FlatButton())
                    .frame(maxWidth: .infinity, alignment: .center).padding(.top, 6)
            }.frame(maxHeight: .infinity)
            if doc.tintsInUse.count > 1 {
                Card(title: Loc.t("samples")) {
                    ForEach(doc.tintsInUse, id: \.self) { t in
                        HStack(spacing: 8) {
                            Circle().fill(Color(nsColor: WavePalette.color(t, dark: true))).frame(width: 9, height: 9)
                            Text(t == 0 ? doc.name : (doc.sourceNames[t] ?? "—")).font(.system(size: 12)).foregroundColor(Theme.text)
                                .lineLimit(1).truncationMode(.middle)
                            Spacer()
                        }
                    }
                }
            }
            Card(title: Loc.t("file")) {
                KV(k: Loc.t("format"), v: doc.url.pathExtension.uppercased())
                KV(k: Loc.t("sampleRate"), v: "\(String(format: "%g", doc.info.sampleRate / 1000)) kHz")
                KV(k: Loc.t("channels"), v: "\(doc.info.channels)")
                KV(k: Loc.t("bitDepth"), v: "\(Loc.t("bits", doc.info.bitDepth))")
                KV(k: Loc.t("size"), v: fileSize())
                KV(k: Loc.t("segments"), v: "\(doc.model.clips.count)")
            }
        }
    }

    // MARK: Utilitaires
    private func fileSize() -> String {
        let b = (try? FileManager.default.attributesOfItem(atPath: doc.url.path)[.size] as? Int) ?? 0
        return Loc.size(b)
    }
    private func pickAndOpen() {
        let p = NSOpenPanel(); p.allowedContentTypes = [.audio]; p.allowsMultipleSelection = true
        if p.runModal() == .OK { session.open(p.urls) }
    }
    private func pickAndImport() {
        let p = NSOpenPanel(); p.allowedContentTypes = [.audio]; p.allowsMultipleSelection = true
        if p.runModal() == .OK { doc.importFiles(p.urls) }
    }
}
