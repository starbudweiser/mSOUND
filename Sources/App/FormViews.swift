import SwiftUI

struct FormHeading: View {
    let title: String
    let symbol: String

    var body: some View {
        Label {
            Text(title).font(.system(size: 21, weight: .semibold))
        } icon: {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Theme.text)
        .accessibilityAddTraits(.isHeader)
    }
}

struct FormSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 10) { content }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
                .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.ctl.opacity(0.65)).allowsHitTesting(false) }
        }
    }
}

struct FormSheet<Content: View, Actions: View>: View {
    let title: String
    let symbol: String
    let width: CGFloat
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FormHeading(title: title, symbol: symbol).padding(22)
            Divider()
            VStack(alignment: .leading, spacing: 14) { content }
                .padding(22)
            Divider()
            HStack(spacing: 8) {
                Spacer()
                actions
            }
            .controlSize(.large)
            .padding(.horizontal, 22).padding(.vertical, 14)
        }
        .frame(width: width)
        .background(Theme.bg)
    }
}

struct ProgressMeter: View {
    let value: Double
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(Theme.ctl)
                .overlay(alignment: .leading) {
                    Capsule().fill(tint).frame(width: proxy.size.width * max(0, min(1, value)))
                }
        }
        .accessibilityRepresentation {
            ProgressView(value: max(0, min(1, value)))
        }
    }
}
