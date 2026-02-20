import SwiftUI
import LucideIcons

struct StatusBadge: View {
    let status: RunStatus
    @Environment(\.colorScheme) var colorScheme

    var color: Color {
        switch status {
        case .success:
            return ThemeColors.success(for: colorScheme)
        case .failure: return .red
        case .timeout: return .orange
        case .running: return .blue
        case .pending:
            return colorScheme == .dark
                ? Color(red: 0.50, green: 0.47, blue: 0.43)
                : Color(red: 0.55, green: 0.52, blue: 0.48)
        }
    }

    private var statusIcon: LucideIcon {
        switch status {
        case .success: return LucideIcon.circleCheck(size: 12)
        case .failure: return LucideIcon.circleX(size: 12)
        case .timeout: return LucideIcon.clockAlert(size: 12)
        case .running: return LucideIcon.play(size: 12)
        case .pending: return LucideIcon.clock(size: 12)
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            statusIcon
            Text(status.rawValue.capitalized)
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }
}

struct ToolBadge: View {
    let tool: CounselorTool
    let isSelected: Bool
    var onTap: (() -> Void)? = nil
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: { onTap?() }) {
            HStack(spacing: 6) {
                LucideIcon.cpu(size: 12)
                Text(tool.name)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .foregroundStyle(isSelected ? .white : Color.forAdapter(tool.adapter))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                isSelected
                    ? Color.forAdapter(tool.adapter)
                    : Color.forAdapter(tool.adapter).opacity(0.12)
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct AdapterIcon: View {
    let adapter: String
    var size: CGFloat = 32
    @Environment(\.colorScheme) private var colorScheme

    private var logoFileName: String? {
        switch adapter.lowercased() {
        case "claude": return "claude-logo"
        case "codex": return "openai-logo"
        case "gemini": return "gemini-logo"
        default: return nil
        }
    }

    /// OpenAI logo is black, needs inversion in dark mode
    private var needsInvert: Bool {
        adapter.lowercased() == "codex" && colorScheme == .dark
    }

    var body: some View {
        if let logoFileName, let nsImage = loadLogo(logoFileName) {
            let image = Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
            if needsInvert {
                image.colorInvert().clipShape(Circle())
            } else {
                image.clipShape(Circle())
            }
        } else {
            ZStack {
                Circle()
                    .fill(Color.forAdapter(adapter).gradient)
                    .frame(width: size, height: size)
                fallbackIcon
                    .foregroundStyle(.white)
            }
        }
    }

    @ViewBuilder
    private var fallbackIcon: some View {
        switch adapter.lowercased() {
        case "amp":
            LucideIcon.bolt(size: size * 0.4)
        default:
            LucideIcon.wrench(size: size * 0.4)
        }
    }

    private func loadLogo(_ name: String) -> NSImage? {
        if let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "Resources") {
            return NSImage(contentsOf: url)
        }
        if let url = Bundle.module.url(forResource: name, withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        return nil
    }
}

struct ElapsedTimeView: View {
    let elapsed: TimeInterval

    var body: some View {
        Text(formatDuration(elapsed))
            .font(.system(.body, design: .monospaced))
            .foregroundStyle(.secondary)
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        let tenths = Int((t - Double(Int(t))) * 10)
        if minutes > 0 {
            return String(format: "%d:%02d.%d", minutes, seconds, tenths)
        }
        return String(format: "%d.%ds", seconds, tenths)
    }
}
