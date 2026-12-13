import SwiftUI
import MSoundEngine
import MSoundShared

struct EffectRequest: Identifiable {
    let id = UUID()
    let titleKey: String
    let detailsKey: String
    let steps: [FilterStep]?
    var allTimelines = false

    static let normalize = Self(titleKey: "normalize", detailsKey: "confirmNormalizeDetail", steps: nil)
}

struct EffectConfirmation: View {
    @ObservedObject var doc: EditorDocument
    @ObservedObject var session: EditorSession
    let request: EffectRequest

    private var scope: String {
        if request.allTimelines { return Loc.t("scopeAll", session.docs.count) }
        guard let range = doc.selection else { return Loc.t("whole") }
        let start = timeString(range.lowerBound, rate: doc.rate)
        let end = timeString(range.upperBound, rate: doc.rate)
        return "\(Loc.t("selection")) · \(start) → \(end)"
    }

    var body: some View {
        FormSheet(title: Loc.t(request.titleKey), symbol: "waveform", width: 450) {
            Text(Loc.t(request.detailsKey))
                .foregroundStyle(Theme.text2)
                .fixedSize(horizontal: false, vertical: true)
            FormSection(Loc.t("scope")) {
                Text(scope)
                    .font(.body.monospacedDigit())
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } actions: {
            Button(Loc.t("cancel")) { doc.pendingEffect = nil }
                .keyboardShortcut(.cancelAction)
            Button(Loc.t("fxApply")) {
                doc.pendingEffect = nil
                if request.allTimelines {
                    session.processAll(request.steps, titleKey: request.titleKey)
                } else if let steps = request.steps {
                    doc.process(steps, titleKey: request.titleKey)
                } else {
                    doc.normalize()
                }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .accessibilityIdentifier("confirm-effect")
        }
    }
}

struct EditorWorkStatus: View {
    @ObservedObject var doc: EditorDocument
    let cancel: () -> Void

    var body: some View {
        if let work = doc.working {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text(Loc.t(work.isCancelling ? "cancellingWork" : work.titleKey))
                            .font(.system(size: 13, weight: .semibold))
                        Spacer()
                        Text(work.progress, format: .percent.precision(.fractionLength(0)))
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    }
                    ProgressMeter(value: work.progress, tint: Theme.accent)
                        .frame(height: 8)
                        .accessibilityLabel(Loc.t(work.titleKey))
                }
                Button(Loc.t("cancel"), role: .cancel, action: cancel)
                    .buttonStyle(.bordered)
                    .tint(Theme.danger)
                    .controlSize(.large)
                    .disabled(work.isCancelling)
                    .accessibilityIdentifier("cancel-processing")
            }
            .foregroundStyle(Theme.text)
            .padding(.vertical, 10).padding(.horizontal, 14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.accent.opacity(0.32)))
            .padding(.horizontal, 24).padding(.bottom, 8)
        }
    }
}
