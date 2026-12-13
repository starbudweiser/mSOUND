import AppKit

/// Couleurs des formes d'onde : 0 = fichier d'origine (teal), 1… = échantillons importés.
struct WavePalette {
    let dark: Bool

    var background: NSColor {
        AppTheme.isNativeLight ? .textBackgroundColor : dark ? .init(white: 0.125, alpha: 1) :
            .init(srgbRed: 0.95, green: 0.92, blue: 0.85, alpha: 1)
    }
    var wave: NSColor {
        AppTheme.isNativeLight ? .controlAccentColor.blended(withFraction: 0.28, of: .labelColor) ?? .controlAccentColor :
            Self.color(0, dark: dark)
    }
    var accent: NSColor {
        AppTheme.isNativeLight ? .controlAccentColor :
            dark ? .init(srgbRed: 0.04, green: 0.52, blue: 1, alpha: 1) : .init(srgbRed: 0.73, green: 0.45, blue: 0.10, alpha: 1)
    }
    var guide: NSColor {
        AppTheme.isNativeLight ? .secondaryLabelColor :
            dark ? .init(white: 0.6, alpha: 1) : .init(srgbRed: 0.49, green: 0.45, blue: 0.35, alpha: 1)
    }
    var playhead: NSColor {
        AppTheme.isNativeLight ? .labelColor :
            dark ? Self.color(0, dark: true) : .init(srgbRed: 0.05, green: 0.58, blue: 0.53, alpha: 1)
    }

    static func color(_ tint: Int, dark: Bool) -> NSColor {
        let d: [(CGFloat, CGFloat, CGFloat)] = [(0.18, 0.83, 0.75), (1.0, 0.62, 0.04), (1.0, 0.36, 0.62), (0.69, 0.52, 1.0), (0.62, 0.86, 0.25)]
        let l: [(CGFloat, CGFloat, CGFloat)] = [(0.66, 0.41, 0.10), (0.80, 0.42, 0.02), (0.78, 0.22, 0.45), (0.45, 0.30, 0.78), (0.35, 0.55, 0.10)]
        let t = (dark ? d : l)[max(0, min(tint, d.count - 1))]
        return NSColor(srgbRed: t.0, green: t.1, blue: t.2, alpha: 1)
    }
}
