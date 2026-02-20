import SwiftUI

@MainActor
final class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    @Published var currentTheme: AppTheme = AppSettings.shared.appTheme

    private init() {}

    func setTheme(_ theme: AppTheme) {
        currentTheme = theme
        AppSettings.shared.appTheme = theme
    }
}

// MARK: - Theme Colors

extension Color {
    static let toolClaude = Color(red: 0.82, green: 0.55, blue: 0.36)
    static let toolCodex = Color(red: 0.29, green: 0.78, blue: 0.55)
    static let toolGemini = Color(red: 0.38, green: 0.53, blue: 0.94)
    static let toolAmp = Color(red: 0.85, green: 0.33, blue: 0.55)
    static let toolCustom = Color(red: 0.6, green: 0.6, blue: 0.65)

    static func forAdapter(_ adapter: String) -> Color {
        switch adapter.lowercased() {
        case "claude": return .toolClaude
        case "codex": return .toolCodex
        case "gemini": return .toolGemini
        case "amp": return .toolAmp
        default: return .toolCustom
        }
    }

    // Semantic colors
    static let surfacePrimary = Color("SurfacePrimary", bundle: nil)
    static let surfaceSecondary = Color("SurfaceSecondary", bundle: nil)
}

// MARK: - Background & Surface helpers (Claude warm earth tones)

enum ThemeColors {
    // Main page background
    static func background(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.12, green: 0.11, blue: 0.10)   // warm dark brown
            : Color(red: 0.98, green: 0.97, blue: 0.95)    // warm off-white
    }

    // Panel / sidebar surface (slightly tinted, not too yellow)
    static func surface(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.14, green: 0.13, blue: 0.12)    // deeper warm dark
            : Color(red: 0.95, green: 0.94, blue: 0.92)     // warm gray (less yellow)
    }

    // Elevated cards / content areas
    static func surfaceElevated(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.18, green: 0.17, blue: 0.15)    // warm elevated dark
            : Color(red: 0.99, green: 0.98, blue: 0.97)     // warm near-white
    }

    // Secondary surface (detail panels, output areas)
    static func surfaceSecondary(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.15, green: 0.14, blue: 0.13)    // warm mid-dark
            : Color(red: 0.97, green: 0.96, blue: 0.94)     // warm light gray
    }

    // Borders
    static func border(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.26, green: 0.24, blue: 0.22)    // warm dark border
            : Color(red: 0.88, green: 0.86, blue: 0.82)     // warm light border
    }

    // Sidebar / navigation background
    static func sidebar(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.11, green: 0.10, blue: 0.09)    // darkest warm
            : Color(red: 0.94, green: 0.93, blue: 0.91)     // warm sidebar gray
    }

    // Code block backgrounds
    static func codeBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.10, green: 0.09, blue: 0.08)    // very dark warm
            : Color(red: 0.95, green: 0.94, blue: 0.92)     // warm light code bg
    }

    // Status colors
    static func success(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.35, green: 0.75, blue: 0.45)
            : Color(red: 0.20, green: 0.55, blue: 0.30)
    }

    static func textSecondary(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.60, green: 0.56, blue: 0.52)
            : Color(red: 0.45, green: 0.42, blue: 0.38)
    }
}
