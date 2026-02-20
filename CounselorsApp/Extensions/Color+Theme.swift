import SwiftUI

// MARK: - Anthracite / Stone Palette

extension Color {
    // Light mode: anthracite buttons
    static let anthracite = Color(red: 0.22, green: 0.22, blue: 0.23)
    static let anthraciteHover = Color(red: 0.30, green: 0.30, blue: 0.31)

    // Dark mode: stone/cream buttons
    static let stone = Color(red: 0.878, green: 0.855, blue: 0.820)
    static let stoneHover = Color(red: 0.82, green: 0.80, blue: 0.76)
    static let stoneMuted = Color(red: 0.65, green: 0.63, blue: 0.60)

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Card Style

extension View {
    func cardStyle(_ colorScheme: ColorScheme) -> some View {
        self
            .padding(16)
            .background(ThemeColors.surfaceElevated(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
            )
    }
}

// MARK: - Styled Buttons

struct AppButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) var colorScheme
    var role: ButtonRole?
    var fullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .foregroundStyle(foregroundColor)
            .background(backgroundColor(isPressed: configuration.isPressed))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(borderColor, lineWidth: role == nil ? 0 : 0.5)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }

    private var foregroundColor: Color {
        if role == .destructive { return .red }
        if role == .cancel { return colorScheme == .dark ? .stone : .anthracite }
        // Primary
        return colorScheme == .dark ? .black.opacity(0.85) : .white
    }

    private func backgroundColor(isPressed: Bool) -> Color {
        if role == .destructive {
            return isPressed ? .red.opacity(0.15) : .red.opacity(0.08)
        }
        if role == .cancel {
            return isPressed
                ? (colorScheme == .dark ? Color(red: 0.24, green: 0.22, blue: 0.20) : Color(red: 0.92, green: 0.90, blue: 0.87))
                : (colorScheme == .dark ? Color(red: 0.20, green: 0.18, blue: 0.17) : Color(red: 0.95, green: 0.93, blue: 0.91))
        }
        // Primary
        if colorScheme == .dark {
            return isPressed ? .stoneHover : .stone
        } else {
            return isPressed ? .anthraciteHover : .anthracite
        }
    }

    private var borderColor: Color {
        if role == .destructive { return .red.opacity(0.3) }
        if role == .cancel {
            return colorScheme == .dark ? Color(red: 0.32, green: 0.29, blue: 0.26) : Color(red: 0.85, green: 0.82, blue: 0.78)
        }
        return .clear
    }
}

struct AppIconButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        let fg: Color = colorScheme == .dark ? .stone : .anthracite
        let bg: Color = configuration.isPressed
            ? (colorScheme == .dark ? Color(red: 0.24, green: 0.22, blue: 0.20) : Color(red: 0.92, green: 0.90, blue: 0.87))
            : (colorScheme == .dark ? Color(red: 0.20, green: 0.18, blue: 0.17) : Color(red: 0.95, green: 0.93, blue: 0.91))
        let border: Color = colorScheme == .dark ? Color(red: 0.32, green: 0.29, blue: 0.26) : Color(red: 0.85, green: 0.82, blue: 0.78)
        let scale: CGFloat = configuration.isPressed ? 0.97 : 1

        configuration.label
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(fg)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(border, lineWidth: 0.5)
            )
            .scaleEffect(scale)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - String

extension String {
    func stripAnsi() -> String {
        self.replacingOccurrences(
            of: "\\e\\[[\\d;]*m|\\[\\d+m",
            with: "",
            options: .regularExpression
        )
    }
}
