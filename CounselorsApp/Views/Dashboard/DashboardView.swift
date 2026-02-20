import SwiftUI
import LucideIcons

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    statsSection
                    toolsSection
                    groupsSection
                }
                .padding(24)
            }

            // Footer credit
            Divider()
            HStack(spacing: 6) {
                Text("Created by")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Button {
                    if let url = URL(string: "https://x.com/mrmercan") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("Mehmet Mercan")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()

                Text("·")
                    .foregroundStyle(.quaternary)

                Text("Powered by")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Button {
                    if let url = URL(string: "https://github.com/aarondfrancis/counselors") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 3) {
                        LucideIcon.gitBranch(size: 10)
                        Text("Counselors CLI")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()

                Text("by")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Button {
                    if let url = URL(string: "https://x.com/aarondfrancis") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("Aaron Francis")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(ThemeColors.background(for: colorScheme))
        }
        .background(ThemeColors.background(for: colorScheme))
        .onAppear { viewModel.loadDashboard() }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Counselors")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("Fan out prompts to multiple AI agents in parallel")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Stats

    private var statsSection: some View {
        HStack(spacing: 16) {
            StatCard(
                title: "Agents",
                value: "\(viewModel.tools.count)",
                icon: LucideIcon.cpu(size: 22),
                color: .blue,
                colorScheme: colorScheme
            )
            StatCard(
                title: "Groups",
                value: "\(viewModel.groups.count)",
                icon: LucideIcon.group(size: 22),
                color: .purple,
                colorScheme: colorScheme
            )
            StatCard(
                title: "Providers",
                value: "\(Set(viewModel.tools.map(\.adapter)).count)",
                icon: LucideIcon.building(size: 22),
                color: .orange,
                colorScheme: colorScheme
            )
        }
    }

    // MARK: - Tools Grid

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Configured Agents")
                .font(.title3)
                .fontWeight(.semibold)

            if viewModel.tools.isEmpty && !viewModel.isLoading {
                emptyToolsView
            } else {
                let grouped = Dictionary(grouping: viewModel.tools, by: \.adapter)

                ForEach(["claude", "codex", "gemini", "amp", "custom"].filter { grouped[$0] != nil }, id: \.self) { adapter in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            AdapterIcon(adapter: adapter, size: 20)
                            Text(adapter.capitalized)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                        }

                        LazyVGrid(columns: [
                            GridItem(.adaptive(minimum: 240, maximum: 320), spacing: 10)
                        ], spacing: 10) {
                            ForEach(grouped[adapter] ?? []) { tool in
                                ToolCard(tool: tool, colorScheme: colorScheme)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyToolsView: some View {
        VStack(spacing: 12) {
            LucideIcon.wrench(size: 40)
                .foregroundStyle(.secondary)
            Text("No agents configured")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Run 'counselors init' in terminal to set up your agents")
                .font(.subheadline)
                .foregroundStyle(.tertiary)

            if let err = viewModel.errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .cardStyle(colorScheme)
    }

    // MARK: - Groups

    private var groupsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Agent Groups")
                .font(.title3)
                .fontWeight(.semibold)

            if viewModel.groups.isEmpty {
                Text("No groups configured")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            } else {
                ForEach(viewModel.groups) { group in
                    HStack {
                        HStack(spacing: 6) {
                            LucideIcon.group(size: 16)
                                .foregroundStyle(.secondary)
                            Text(group.name)
                                .fontWeight(.medium)
                        }
                        Spacer()
                        ForEach(group.toolIDs, id: \.self) { toolID in
                            Text(toolID)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(ThemeColors.surface(for: colorScheme))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(12)
                    .cardStyle(colorScheme)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Sub-components

struct StatCard: View {
    let title: String
    let value: String
    let icon: LucideIcon
    let color: Color
    let colorScheme: ColorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                icon.foregroundStyle(color)
                Spacer()
            }
            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle(colorScheme)
    }
}

struct ToolCard: View {
    let tool: CounselorTool
    let colorScheme: ColorScheme

    var body: some View {
        HStack(spacing: 12) {
            AdapterIcon(adapter: tool.adapter)

            VStack(alignment: .leading, spacing: 2) {
                Text(tool.name)
                    .font(.headline)
                    .lineLimit(1)
                if let model = tool.model {
                    Text(model)
                        .font(.caption)
                        .foregroundStyle(Color.forAdapter(tool.adapter))
                } else {
                    Text(tool.adapter.capitalized)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
        .padding(12)
        .cardStyle(colorScheme)
    }
}
