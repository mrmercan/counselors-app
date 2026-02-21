import SwiftUI
import LucideIcons

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var themeManager: ThemeManager
    @StateObject private var viewModel = SettingsViewModel()
    @Environment(\.colorScheme) var colorScheme

    private var cardBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.16, green: 0.15, blue: 0.14)
            : Color(red: 0.95, green: 0.94, blue: 0.92)
    }

    private var cardBorder: Color {
        ThemeColors.border(for: colorScheme)
    }

    private var pageBackground: Color {
        ThemeColors.background(for: colorScheme)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Appearance
                settingsGroup("Appearance") {
                    settingsRow(
                        title: "Theme",
                        description: "Use light, dark, or match your system"
                    ) {
                        themePicker
                    }
                }

                // Execution
                settingsGroup("Execution Defaults") {
                    settingsRow(
                        title: "Synthesis Agent",
                        description: "Agent that synthesizes all outputs into a unified report after each run"
                    ) {
                        SettingsDropdown(
                            selection: $settings.defaultSynthesisAgent,
                            options: [("", "None")] + viewModel.availableTools.map { ($0.id, $0.name) }
                        )
                    }

                    settingsDivider

                    settingsRow(
                        title: "Timeout",
                        description: "Maximum time each agent can run before being stopped"
                    ) {
                        HStack(spacing: 6) {
                            SettingsNumberField(value: $settings.defaultTimeout, width: 56)
                            Text("seconds")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }

                    settingsDivider

                    settingsRow(
                        title: "Max Parallel",
                        description: "Number of agents that can run simultaneously"
                    ) {
                        HStack(spacing: 8) {
                            Slider(value: Binding(
                                get: { Double(settings.maxParallel) },
                                set: { settings.maxParallel = Int($0) }
                            ), in: 1...10, step: 1)
                            .frame(width: 120)
                            Text("\(settings.maxParallel)")
                                .font(.system(.body, design: .monospaced))
                                .frame(width: 24, alignment: .trailing)
                        }
                    }

                    settingsDivider

                    settingsRow(
                        title: "Max Context",
                        description: "Maximum context size sent to each agent"
                    ) {
                        HStack(spacing: 6) {
                            SettingsNumberField(value: $settings.maxContextKb, width: 56)
                            Text("KB")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    }

                    settingsDivider

                    settingsRow(
                        title: "Read-Only Default",
                        description: "Controls whether agents can modify files on disk"
                    ) {
                        SettingsDropdown(
                            selection: $settings.defaultReadOnly,
                            options: [
                                ("strict", "Strict"),
                                ("bestEffort", "Best Effort"),
                                ("off", "Off")
                            ]
                        )
                    }

                }

                // Paths
                settingsGroup("Paths") {
                    settingsRow(
                        title: "Output Directory",
                        description: "Where counselors saves run results and agent outputs"
                    ) {
                        HStack(spacing: 6) {
                            SettingsTextField(text: $settings.outputDir, width: 220)
                            Button("Browse") {
                                selectOutputDir()
                            }
                            .buttonStyle(AppIconButtonStyle())
                        }
                    }

                    settingsDivider

                    settingsRow(
                        title: "Binary Path",
                        description: "Path to the counselors CLI executable"
                    ) {
                        SettingsTextField(text: $settings.counselorsBinary, width: 260)
                    }

                    if !viewModel.configPath.isEmpty {
                        settingsDivider

                        settingsRow(
                            title: "Config File",
                            description: "Location of the counselors configuration file"
                        ) {
                            Text(viewModel.configPath.stripAnsi())
                                .font(.system(.subheadline, design: .monospaced))
                                .textSelection(.enabled)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // CLI Version
                settingsGroup("CLI Version") {
                    settingsRow(
                        title: "Installed",
                        description: "Currently installed counselors CLI version"
                    ) {
                        HStack(spacing: 8) {
                            if viewModel.isCheckingVersion {
                                ProgressView()
                                    .controlSize(.small)
                            } else if !viewModel.installedVersion.isEmpty {
                                Text("v\(viewModel.installedVersion)")
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundStyle(.primary)
                            } else {
                                Text("—")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    if !viewModel.latestVersion.isEmpty {
                        settingsDivider

                        settingsRow(
                            title: "Latest",
                            description: viewModel.hasUpdate ? "A newer version is available" : "You're up to date"
                        ) {
                            HStack(spacing: 8) {
                                Text("v\(viewModel.latestVersion)")
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundStyle(viewModel.hasUpdate ? .orange : .green)

                                if viewModel.hasUpdate {
                                    Button {
                                        Task { await viewModel.upgrade() }
                                    } label: {
                                        HStack(spacing: 4) {
                                            LucideIcon.download(size: 13)
                                            Text(viewModel.isUpgrading ? "Upgrading..." : "Update")
                                        }
                                    }
                                    .buttonStyle(AppButtonStyle())
                                    .disabled(viewModel.isUpgrading)
                                }
                            }
                        }
                    }

                    if !viewModel.upgradeOutput.isEmpty {
                        settingsDivider

                        RawOutputView(text: viewModel.upgradeOutput)
                            .frame(maxHeight: 200)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                    }
                }

                // App Update
                settingsGroup("App") {
                    settingsRow(
                        title: "Version",
                        description: "Counselors App"
                    ) {
                        HStack(spacing: 8) {
                            Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?")")
                                .font(.system(.body, design: .monospaced))

                            if viewModel.isCheckingAppUpdate {
                                ProgressView()
                                    .controlSize(.small)
                            } else if let latest = viewModel.latestAppVersion {
                                let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
                                if current != latest {
                                    Text("v\(latest) available")
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                    Button {
                                        if let url = viewModel.latestAppDownloadURL {
                                            NSWorkspace.shared.open(url)
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            LucideIcon.download(size: 13)
                                            Text("Download")
                                        }
                                    }
                                    .buttonStyle(AppButtonStyle())
                                } else {
                                    Text("Up to date")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                }
                            } else {
                                Button {
                                    Task { await viewModel.checkAppUpdate() }
                                } label: {
                                    Text("Check for Updates")
                                }
                                .buttonStyle(AppButtonStyle())
                            }
                        }
                    }
                }

                // Diagnostics
                settingsGroup("Diagnostics") {
                    settingsRow(
                        title: "Doctor",
                        description: "Check your counselors setup for common issues"
                    ) {
                        Button {
                            Task { await viewModel.runDoctor() }
                        } label: {
                            HStack(spacing: 6) {
                                LucideIcon.stethoscope(size: 14)
                                Text(viewModel.isRunningDoctor ? "Running..." : "Run Doctor")
                            }
                        }
                        .buttonStyle(AppButtonStyle())
                        .disabled(viewModel.isRunningDoctor)
                    }

                    if !viewModel.doctorOutput.isEmpty {
                        settingsDivider

                        RawOutputView(text: viewModel.doctorOutput)
                            .frame(maxHeight: 300)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 12)
                    }
                }
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .padding(.horizontal, 28)
        }
        .background(pageBackground)
        .onAppear {
            viewModel.loadConfig()
            Task { await viewModel.checkVersion() }
        }
    }

    // MARK: - Theme Picker

    private var themePicker: some View {
        HStack(spacing: 0) {
            ForEach(AppTheme.allCases, id: \.self) { theme in
                let isSelected = themeManager.currentTheme == theme
                Button {
                    themeManager.setTheme(theme)
                } label: {
                    HStack(spacing: 5) {
                        themeIconView(theme)
                        Text(theme.rawValue)
                            .font(.subheadline)
                            .fontWeight(isSelected ? .medium : .regular)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        isSelected
                            ? (colorScheme == .dark ? Color(red: 0.26, green: 0.24, blue: 0.22) : ThemeColors.surfaceElevated(for: colorScheme))
                            : Color.clear
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(
                                isSelected
                                    ? ThemeColors.border(for: colorScheme)
                                    : Color.clear,
                                lineWidth: 0.5
                            )
                    )
                    .shadow(color: isSelected ? .black.opacity(0.06) : .clear, radius: 2, y: 1)
                }
                .buttonStyle(.plain)
                .foregroundStyle(isSelected ? .primary : .secondary)
            }
        }
        .padding(3)
        .background(colorScheme == .dark ? Color(red: 0.18, green: 0.17, blue: 0.15) : Color(red: 0.91, green: 0.90, blue: 0.88))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    // MARK: - Settings Group

    private func settingsGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3)
                .fontWeight(.semibold)

            VStack(spacing: 0) {
                content()
            }
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(cardBorder, lineWidth: 0.5)
            )
        }
    }

    // MARK: - Settings Row

    private func settingsRow<Control: View>(
        title: String,
        description: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .fontWeight(.medium)
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            control()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var settingsDivider: some View {
        Divider()
            .padding(.leading, 16)
    }

    @ViewBuilder
    private func themeIconView(_ theme: AppTheme) -> some View {
        switch theme {
        case .light:
            LucideIcon.sun(size: 14)
        case .dark:
            LucideIcon.moon(size: 14)
        case .system:
            LucideIcon.sunMoon(size: 14)
        }
    }

    private func selectOutputDir() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            settings.outputDir = url.path
        }
    }
}
