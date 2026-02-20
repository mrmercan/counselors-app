import SwiftUI
import LucideIcons

struct AboutView: View {
    @Environment(\.colorScheme) var colorScheme

    private let appVersion = "1.0.0"
    private let cliRepo = "https://github.com/aarondfrancis/counselors"

    var body: some View {
        VStack(spacing: 0) {
            // App icon + title
            VStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 80, height: 80)

                Text("Counselors")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Version \(appVersion)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 28)
            .padding(.bottom, 20)

            // Description
            VStack(spacing: 8) {
                Text("A native macOS interface for the Counselors CLI.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Text("Fan out prompts to multiple AI agents in parallel and compare their outputs side by side.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 300)
            }
            .padding(.bottom, 20)

            // Credits card
            VStack(spacing: 0) {
                creditRow(
                    title: "Counselors CLI",
                    description: "The core engine that powers this app",
                    detail: "by Aaron Francis",
                    url: "https://x.com/aarondfrancis",
                    icon: LucideIcon.terminal(size: 16)
                )

                Divider().padding(.leading, 44)

                creditRow(
                    title: "Counselors App",
                    description: "Native macOS GUI",
                    detail: "by Mehmet Mercan",
                    url: "https://x.com/mrmercan",
                    icon: LucideIcon.cpu(size: 16)
                )
            }
            .background(ThemeColors.surfaceElevated(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
            )
            .padding(.horizontal, 24)

            Spacer()

            // Footer links
            HStack(spacing: 16) {
                Button {
                    if let url = URL(string: cliRepo) {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 4) {
                        LucideIcon.gitBranch(size: 12)
                        Text("CLI Repository")
                    }
                    .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .focusEffectDisabled()

                Text("·")
                    .foregroundStyle(.quaternary)

                Text("MIT License")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.bottom, 20)
        }
        .frame(width: 380, height: 420)
        .background(ThemeColors.background(for: colorScheme))
    }

    private func creditRow(
        title: String,
        description: String,
        detail: String,
        url: String?,
        icon: LucideIcon
    ) -> some View {
        HStack(spacing: 10) {
            icon
                .foregroundStyle(.secondary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let url, let link = URL(string: url) {
                Button {
                    NSWorkspace.shared.open(link)
                } label: {
                    HStack(spacing: 3) {
                        LucideIcon.externalLink(size: 11)
                        Text(detail)
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
            } else {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
