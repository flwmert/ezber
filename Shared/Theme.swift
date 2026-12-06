import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

extension Font {
    static func rounded(_ style: Font.TextStyle, _ weight: Font.Weight = .regular) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

/// Uygulamanın renk teması. Mağazadan açılan temalar da buradan gelir.
struct AppTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let emoji: String
    let price: Int
    let isDark: Bool
    let bgTop: Color
    let bgBottom: Color
    let surface: Color
    let surfaceHigh: Color
    let stroke: Color
    let accent: Color
    let accentShadow: Color
    let onAccent: Color
    let text: Color
    let textMuted: Color
    let units: [Color]

    // Tüm temalarda ortak anlam renkleri
    let success = Color(hex: 0x58CC02)
    let successShadow = Color(hex: 0x46A302)
    let error = Color(hex: 0xFF4B4B)
    let errorShadow = Color(hex: 0xD33131)
    let info = Color(hex: 0x1CB0F6)
    let flame = Color(hex: 0xFF9600)
    let gem = Color(hex: 0x2EC8FF)
    let gold = Color(hex: 0xFFC800)

    var background: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
    }
    var scheme: ColorScheme { isDark ? .dark : .light }
    var locked: Color { isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.07) }
    var lockedShadow: Color { isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.13) }
    var neutralShadow: Color { isDark ? Color.black.opacity(0.45) : Color.black.opacity(0.14) }

    func unitColor(_ index: Int) -> Color {
        units[((index % units.count) + units.count) % units.count]
    }

    static func == (a: AppTheme, b: AppTheme) -> Bool { a.id == b.id }

    private static func palette(_ hexes: UInt32...) -> [Color] { hexes.map { Color(hex: $0) } }

    static let night = AppTheme(
        id: "night", name: "Gece", emoji: "🌙", price: 0, isDark: true,
        bgTop: Color(hex: 0x14122E), bgBottom: Color(hex: 0x261A4A),
        surface: Color(hex: 0x2A2550), surfaceHigh: Color(hex: 0x37315F), stroke: Color.white.opacity(0.07),
        accent: Color(hex: 0xFFC83D), accentShadow: Color(hex: 0xC9921A), onAccent: Color(hex: 0x2A1C00),
        text: .white, textMuted: Color.white.opacity(0.62),
        units: palette(0x8B6CFF, 0x1CB0F6, 0x58CC02, 0xFF9600, 0xFF5FA2, 0x00C2A8))

    static let day = AppTheme(
        id: "day", name: "Gündüz", emoji: "☀️", price: 0, isDark: false,
        bgTop: Color(hex: 0xF7F6FD), bgBottom: Color(hex: 0xEAE7FB),
        surface: Color(hex: 0xFFFFFF), surfaceHigh: Color(hex: 0xF0EEFA), stroke: Color.black.opacity(0.06),
        accent: Color(hex: 0x7C5CFF), accentShadow: Color(hex: 0x5B3FD8), onAccent: .white,
        text: Color(hex: 0x1E1A3A), textMuted: Color(hex: 0x1E1A3A, opacity: 0.55),
        units: palette(0x7C5CFF, 0x1CB0F6, 0x58CC02, 0xFF9600, 0xFF5FA2, 0x00B39A))

    static let oled = AppTheme(
        id: "oled", name: "OLED Siyah", emoji: "🖤", price: 0, isDark: true,
        bgTop: .black, bgBottom: .black,
        surface: Color(hex: 0x121212), surfaceHigh: Color(hex: 0x1E1E20), stroke: Color.white.opacity(0.08),
        accent: Color(hex: 0xF2F2F2), accentShadow: Color(hex: 0x9A9A9A), onAccent: .black,
        text: .white, textMuted: Color.white.opacity(0.6),
        units: palette(0xA78BFA, 0x38BDF8, 0x4ADE80, 0xFB923C, 0xF472B6, 0x2DD4BF))

    static let ocean = AppTheme(
        id: "ocean", name: "Okyanus", emoji: "🌊", price: 300, isDark: true,
        bgTop: Color(hex: 0x03263A), bgBottom: Color(hex: 0x065070),
        surface: Color(hex: 0x0A3D55), surfaceHigh: Color(hex: 0x125570), stroke: Color.white.opacity(0.08),
        accent: Color(hex: 0x2EE6D6), accentShadow: Color(hex: 0x17A89B), onAccent: Color(hex: 0x002320),
        text: .white, textMuted: Color.white.opacity(0.65),
        units: palette(0x2EE6D6, 0x4FA8FF, 0x7CF29A, 0xFFD166, 0xFF8FA3, 0xB39DFF))

    static let forest = AppTheme(
        id: "forest", name: "Orman", emoji: "🌲", price: 300, isDark: true,
        bgTop: Color(hex: 0x0E2216), bgBottom: Color(hex: 0x1E3D28),
        surface: Color(hex: 0x1C3826), surfaceHigh: Color(hex: 0x284C34), stroke: Color.white.opacity(0.08),
        accent: Color(hex: 0xB8F25E), accentShadow: Color(hex: 0x86B83A), onAccent: Color(hex: 0x142108),
        text: .white, textMuted: Color.white.opacity(0.65),
        units: palette(0xB8F25E, 0x5ED3A6, 0xFFD166, 0x7FB8FF, 0xFF9F68, 0xE0A6FF))

    static let sunset = AppTheme(
        id: "sunset", name: "Gün Batımı", emoji: "🌅", price: 500, isDark: true,
        bgTop: Color(hex: 0x2A0F54), bgBottom: Color(hex: 0xA82C66),
        surface: Color(hex: 0x3C1A5E), surfaceHigh: Color(hex: 0x51256F), stroke: Color.white.opacity(0.1),
        accent: Color(hex: 0xFFB347), accentShadow: Color(hex: 0xD9862A), onAccent: Color(hex: 0x2A0F54),
        text: .white, textMuted: Color.white.opacity(0.68),
        units: palette(0xFFB347, 0xFF6B8B, 0xFFD86B, 0x7FDBFF, 0xC792EA, 0x8DF29A))

    static let sakura = AppTheme(
        id: "sakura", name: "Sakura", emoji: "🌸", price: 500, isDark: false,
        bgTop: Color(hex: 0xFFF3F7), bgBottom: Color(hex: 0xFFE0EB),
        surface: Color(hex: 0xFFFFFF), surfaceHigh: Color(hex: 0xFFEAF1), stroke: Color.black.opacity(0.06),
        accent: Color(hex: 0xFF5C8A), accentShadow: Color(hex: 0xD8436F), onAccent: .white,
        text: Color(hex: 0x3A1D2A), textMuted: Color(hex: 0x3A1D2A, opacity: 0.55),
        units: palette(0xFF5C8A, 0xB37BFF, 0x4FB3FF, 0x3CC48A, 0xFFA94D, 0xFF7A59))

    static let neon = AppTheme(
        id: "neon", name: "Neon", emoji: "⚡", price: 600, isDark: true,
        bgTop: Color(hex: 0x07070F), bgBottom: Color(hex: 0x140726),
        surface: Color(hex: 0x15122A), surfaceHigh: Color(hex: 0x211C3D), stroke: Color(hex: 0x00F0FF, opacity: 0.18),
        accent: Color(hex: 0x00F0FF), accentShadow: Color(hex: 0x00A9B4), onAccent: Color(hex: 0x00161A),
        text: .white, textMuted: Color.white.opacity(0.62),
        units: palette(0x00F0FF, 0xFF2BD6, 0xB6FF00, 0xFFE600, 0x8C5CFF, 0xFF7A00))

    static let all: [AppTheme] = [night, day, oled, ocean, forest, sunset, sakura, neon]

    static func find(_ id: String) -> AppTheme {
        all.first { $0.id == id } ?? night
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = AppTheme.night
}

extension EnvironmentValues {
    var theme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}
