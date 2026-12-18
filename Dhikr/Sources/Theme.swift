import SwiftUI

extension Color {
    init(hex: UInt32, _ alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// Fonts with a system fallback when a font file could not be bundled.
enum AppFont {
    static func plex(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        let name: String
        switch weight {
        case .light, .thin, .ultraLight: name = "IBMPlexSansArabic-Light"
        case .medium: name = "IBMPlexSansArabic-Medium"
        case .semibold, .bold, .heavy, .black: name = "IBMPlexSansArabic-SemiBold"
        default: name = "IBMPlexSansArabic-Regular"
        }
        if UIFont(name: name, size: size) != nil { return .custom(name, fixedSize: size) }
        return .system(size: size, weight: weight)
    }

    static func quran(_ size: CGFloat) -> Font {
        if UIFont(name: "AmiriQuran-Regular", size: size) != nil { return .custom("AmiriQuran-Regular", fixedSize: size) }
        if UIFont(name: "Amiri Quran", size: size) != nil { return .custom("Amiri Quran", fixedSize: size) }
        return .system(size: size, weight: .regular, design: .serif)
    }
}

/// Colors of the home screen for each phase of the sky. Day uses the apricot ground the user chose.
struct Palette {
    var sky: [Gradient.Stop]          // over the full 844pt design height
    var ground: Color
    var haze: Color
    var ink: Color
    var dateBg: Color
    var dateLine: Color
    var verse: Color
    var verseShadow: Color
    var fill: Color                   // lit part of the day line
    var track: Color                  // the rest of the day line
    var ring: Color
    var glow: Color
    var sun: Color
    var sunShadow: Color
    var groundInk: Color
    var groundMuted: Color
    var btnLine: Color
    var accent: Color
    var onAccent: Color
    var main: Color
    var onMain: Color
    var sheet: Color
    var labelWeight: Font.Weight
    var iconGlass: Color

    static func of(_ phase: SkyPhase) -> Palette {
        switch phase {
        case .day:
            return Palette(
                sky: [.init(color: Color(hex: 0x86B6DD), location: 0),
                      .init(color: Color(hex: 0xAFCFEA), location: 0.34),
                      .init(color: Color(hex: 0xDCE9F3), location: 0.58),
                      .init(color: Color(hex: 0xF4EFE7), location: 0.64)],
                ground: Color(hex: 0xF6C99D), haze: Color.white.opacity(0.45),
                ink: Color(hex: 0x13283B), dateBg: Color.white.opacity(0.32), dateLine: Color.white.opacity(0.55),
                verse: Color(hex: 0x2A1C0E), verseShadow: Color.white.opacity(0.55),
                fill: Color(hex: 0x3A2414), track: Color(hex: 0x3A2414, 0.45), ring: Color(hex: 0xFFD68C, 0.95),
                glow: Color(hex: 0xFFE2A0, 0.85), sun: .white, sunShadow: Color(hex: 0xFFD68C, 0.85),
                groundInk: Color(hex: 0x3A2414), groundMuted: Color(hex: 0x3A2414, 0.8), btnLine: Color(hex: 0x3A2414, 0.32),
                accent: Color(hex: 0x8C5530), onAccent: Color(hex: 0xFFF4E6),
                main: Color(hex: 0x8C5530, 0.95), onMain: Color(hex: 0xFFF4E6),
                sheet: Color(hex: 0xFBEBDA), labelWeight: .semibold, iconGlass: Color.white.opacity(0.28))
        case .maghrib:
            return Palette(
                sky: [.init(color: Color(hex: 0x1C2550), location: 0),
                      .init(color: Color(hex: 0x3D3F6E), location: 0.28),
                      .init(color: Color(hex: 0x7E5F82), location: 0.46),
                      .init(color: Color(hex: 0xC97E77), location: 0.56),
                      .init(color: Color(hex: 0xF0A86F), location: 0.615),
                      .init(color: Color(hex: 0xF8C68E), location: 0.64)],
                ground: Color(hex: 0x241B22), haze: Color(hex: 0xF8C68E, 0.3),
                ink: Color(hex: 0xFBF1E6), dateBg: Color(hex: 0x1C2550, 0.32), dateLine: Color.white.opacity(0.14),
                verse: Color(hex: 0xFFF6EA), verseShadow: Color(hex: 0x281428, 0.45),
                fill: Color(hex: 0xFBE3C4), track: Color.white.opacity(0.55), ring: Color(hex: 0xFFBE78, 0.9),
                glow: Color(hex: 0xFFBE78, 0.95), sun: Color(hex: 0xFFE1B0), sunShadow: Color(hex: 0xFFA05A, 0.8),
                groundInk: Color(hex: 0xF3E6DA), groundMuted: Color(hex: 0xF3E6DA, 0.74), btnLine: Color.white.opacity(0.24),
                accent: Color(hex: 0xC9A46A), onAccent: Color(hex: 0x1A1510),
                main: Color(hex: 0xC9A46A), onMain: Color(hex: 0x1A1510),
                sheet: Color(hex: 0x1E171D), labelWeight: .regular, iconGlass: Color.white.opacity(0.08))
        case .night:
            return Palette(
                sky: [.init(color: Color(hex: 0x0B1220), location: 0),
                      .init(color: Color(hex: 0x141E30), location: 0.40),
                      .init(color: Color(hex: 0x262E44), location: 0.56),
                      .init(color: Color(hex: 0x3E3A48), location: 0.64)],
                ground: Color(hex: 0x0C0C0F), haze: Color(hex: 0x565062, 0.45),
                ink: Color(hex: 0xEFE9E1), dateBg: Color.white.opacity(0.05), dateLine: Color.white.opacity(0.10),
                verse: Color(hex: 0xF3E4CC), verseShadow: Color(hex: 0xE8D6BC, 0.25),
                fill: Color(hex: 0xF6E7CC), track: Color.white.opacity(0.34), ring: Color(hex: 0xF1E9DC, 0.6),
                glow: Color(hex: 0xF1E9DC, 0.3), sun: Color(hex: 0xF1E9DC), sunShadow: .clear,
                groundInk: Color(hex: 0xEFE9E1), groundMuted: Color(hex: 0xEFE9E1, 0.72), btnLine: Color.white.opacity(0.22),
                accent: Color(hex: 0xC9A46A), onAccent: Color(hex: 0x1A1510),
                main: Color(hex: 0xC9A46A), onMain: Color(hex: 0x1A1510),
                sheet: Color(hex: 0x16161A), labelWeight: .regular, iconGlass: Color.white.opacity(0.07))
        }
    }

    var isDark: Bool { groundInk != Color(hex: 0x3A2414) }
}
