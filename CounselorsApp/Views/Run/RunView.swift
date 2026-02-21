import SwiftUI
import LucideIcons

struct RunView: View {
    @ObservedObject private var viewModel = RunViewModel.shared
    @EnvironmentObject var settings: AppSettings
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HSplitView {
            configPanel
                .frame(minWidth: 360, maxWidth: 440)

            outputPanel
                .frame(minWidth: 400)
        }
        .onAppear { viewModel.loadTools() }
    }

    // MARK: - Config Panel (Left)

    private var configPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                workingDirectorySection
                promptSection
                agentSelectionSection
                advancedOptionsSection
                runButton
            }
            .padding(20)
        }
        .background(ThemeColors.surface(for: colorScheme))
    }

    // MARK: - Working Directory

    private var workingDirectorySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                LucideIcon.folder(size: 16)
                Text("Working Directory")
            }
            .font(.headline)

            HStack(spacing: 8) {
                Text(settings.workingDirectory.isEmpty ? "Not set (using ~/)" : settings.workingDirectory)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer()

                if !settings.workingDirectory.isEmpty {
                    Button {
                        settings.workingDirectory = ""
                    } label: {
                        LucideIcon.circleX(size: 13)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }

                Button("Choose...") {
                    let panel = NSOpenPanel()
                    panel.canChooseDirectories = true
                    panel.canChooseFiles = false
                    panel.canCreateDirectories = true
                    panel.message = "Select the project directory where counselors will run"
                    if panel.runModal() == .OK, let url = panel.url {
                        settings.workingDirectory = url.path
                    }
                }
                .buttonStyle(AppIconButtonStyle())
            }
            .padding(8)
            .background(ThemeColors.surfaceElevated(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
            )
        }
    }

    // MARK: - Prompt

    private var promptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                LucideIcon.messageCircle(size: 16)
                Text("Prompt")
            }
            .font(.headline)

            PromptEditor(
                text: $viewModel.configuration.prompt,
                placeholder: "Describe your task for the AI agents...",
                cursorColor: colorScheme == .dark ? NSColor(.stone) : NSColor(.anthracite)
            )
            .frame(minHeight: 120, maxHeight: 250)
            .background(ThemeColors.surfaceElevated(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
            )

            HStack {
                Button { selectPromptFile() } label: {
                    HStack(spacing: 4) {
                        LucideIcon.doc(size: 12)
                        Text("Load from file")
                    }
                    .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)

                if let path = viewModel.configuration.promptFilePath {
                    Text(URL(fileURLWithPath: path).lastPathComponent)
                        .font(.caption)
                        .foregroundStyle(.tint)
                    Button {
                        viewModel.configuration.promptFilePath = nil
                    } label: {
                        LucideIcon.circleX(size: 12)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Agent Selection

    @State private var collapsedAdapters: Set<String> = []

    private var agentSelectionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                LucideIcon.cpu(size: 16)
                Text("Select Agents")
            }
            .font(.headline)

            // Group chips
            if !viewModel.availableGroups.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        LucideIcon.group(size: 14)
                        Text("Quick Groups")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(.secondary)

                    HStack(spacing: 0) {
                        FlowLayout(spacing: 6) {
                            ForEach(viewModel.availableGroups) { group in
                                GroupChip(
                                    group: group,
                                    isSelected: viewModel.activeGroupID == group.id
                                ) {
                                    viewModel.selectGroup(group)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .background(ThemeColors.surfaceElevated(for: colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
                    )
                }
            }

            // Agents header
            HStack {
                HStack(spacing: 6) {
                    LucideIcon.cpu(size: 14)
                    Text("Agents")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                .foregroundStyle(.secondary)

                Spacer()

                Text("\(viewModel.configuration.selectedToolIDs.count) selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("All") { viewModel.selectAll() }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.tint)
                Text("/")
                    .foregroundStyle(.quaternary)
                    .font(.caption)
                Button("None") { viewModel.deselectAll() }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.tint)
            }

            // Grouped by adapter
            let grouped = Dictionary(grouping: viewModel.availableTools, by: \.adapter)
            let adapters = ["claude", "codex", "gemini", "amp", "custom"].filter { grouped[$0] != nil }
            let hasActiveGroup = viewModel.activeGroupID != nil

            VStack(spacing: 0) {
                ForEach(Array(adapters.enumerated()), id: \.element) { index, adapter in
                    let tools = grouped[adapter] ?? []
                    let isCollapsed = collapsedAdapters.contains(adapter)
                    let selectedCount = tools.filter { viewModel.configuration.selectedToolIDs.contains($0.id) }.count

                    if index > 0 {
                        Divider().padding(.leading, 12)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if isCollapsed {
                                    collapsedAdapters.remove(adapter)
                                } else {
                                    collapsedAdapters.insert(adapter)
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                let chevron = isCollapsed ? LucideIcon.chevronRight(size: 11) : LucideIcon.chevronDown(size: 11)
                                chevron
                                    .foregroundStyle(.tertiary)
                                AdapterIcon(adapter: adapter, size: 16)
                                Text(adapter.capitalized)
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.secondary)

                                Text("\(selectedCount)/\(tools.count)")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)

                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if !isCollapsed {
                            FlowLayout(spacing: 6) {
                                ForEach(tools) { tool in
                                    let isInGroup = viewModel.configuration.selectedToolIDs.contains(tool.id)
                                    let isDisabled = hasActiveGroup && !isInGroup
                                    AgentChip(
                                        tool: tool,
                                        isSelected: isInGroup,
                                        isDisabled: isDisabled
                                    ) {
                                        viewModel.toggleTool(tool.id)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                }
            }
            .background(ThemeColors.surfaceElevated(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
            )
        }
    }

    // MARK: - Advanced Options (collapsed by default)

    @State private var showAdvanced = false

    private var advancedOptionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showAdvanced.toggle()
                }
            } label: {
                HStack {
                    HStack(spacing: 6) {
                        LucideIcon.slidersHorizontal(size: 14)
                        Text("Advanced Options")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    Spacer()
                    let chevronIcon = showAdvanced ? LucideIcon.chevronUp(size: 12) : LucideIcon.chevronDown(size: 12)
                    chevronIcon
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showAdvanced {
                VStack(spacing: 0) {
                    // Git diff toggle
                    advancedRow {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Git Diff Context")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Include uncommitted changes as context")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } control: {
                        Toggle("", isOn: $viewModel.configuration.useGitDiff)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .labelsHidden()
                    }

                    advancedDivider

                    // Read-only mode
                    advancedRow {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Read-Only Mode")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Controls file modification permissions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } control: {
                        SettingsDropdown(
                            selection: Binding(
                                get: { viewModel.configuration.readOnlyMode.rawValue },
                                set: { viewModel.configuration.readOnlyMode = ReadOnlyMode(rawValue: $0) ?? .bestEffort }
                            ),
                            options: ReadOnlyMode.allCases.map { ($0.rawValue, $0.rawValue) }
                        )
                    }

                    advancedDivider

                    // Dry run toggle
                    advancedRow {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Dry Run")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Preview without executing changes")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } control: {
                        Toggle("", isOn: $viewModel.configuration.dryRun)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .labelsHidden()
                    }

                    advancedDivider

                    // Synthesis agent override
                    advancedRow {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Synthesis Agent")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Override the default synthesis agent")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } control: {
                        SettingsDropdown(
                            selection: Binding(
                                get: { viewModel.configuration.synthesisAgentID ?? "__default__" },
                                set: { viewModel.configuration.synthesisAgentID = $0 == "__default__" ? nil : $0 }
                            ),
                            options: [
                                ("__default__", "Default (\(settings.defaultSynthesisAgent.isEmpty ? "None" : settings.defaultSynthesisAgent))"),
                                ("", "Disabled")
                            ] + viewModel.availableTools.map { ($0.id, $0.name) }
                        )
                    }
                }
                .background(ThemeColors.surfaceElevated(for: colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
                )
            }
        }
    }

    private func advancedRow<Label: View, Control: View>(
        @ViewBuilder label: () -> Label,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            label()
                .frame(maxWidth: .infinity, alignment: .leading)
            control()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var advancedDivider: some View {
        Divider()
            .padding(.leading, 12)
    }

    // MARK: - Run Button

    private var runButton: some View {
        VStack(spacing: 8) {
            if viewModel.showSynthesisWarning {
                HStack(spacing: 6) {
                    LucideIcon.alertTriangle(size: 13)
                    Text("No synthesis agent selected. Set one in Settings to get a unified report.")
                        .font(.caption)
                    Spacer(minLength: 0)
                    Button("Settings") {
                        NavigationState.shared.selectedItem = .settings
                    }
                    .font(.caption)
                    .buttonStyle(.plain)
                    .foregroundStyle(.tint)
                }
                .foregroundStyle(.orange)
                .padding(8)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(3)
            }

            HStack(spacing: 10) {
                if viewModel.isRunning {
                    Button("Cancel") { viewModel.cancelRun() }
                        .buttonStyle(AppButtonStyle(role: .cancel))

                    ProgressView()
                        .controlSize(.small)
                    ElapsedTimeView(elapsed: viewModel.elapsedTime)
                } else {
                    Button {
                        Task { await viewModel.startRun() }
                    } label: {
                        HStack(spacing: 6) {
                            LucideIcon.play(size: 14)
                            Text("Run Counselors")
                        }
                    }
                    .buttonStyle(AppButtonStyle(fullWidth: true))
                    .keyboardShortcut("r", modifiers: .command)

                    if viewModel.result != nil || !viewModel.stdoutBuffer.isEmpty {
                        Button {
                            viewModel.clearRun()
                        } label: {
                            HStack(spacing: 4) {
                                LucideIcon.circleX(size: 13)
                                Text("Clear")
                                    .font(.subheadline)
                            }
                        }
                        .buttonStyle(AppIconButtonStyle())
                        .help("Clear results and prompt")
                    }
                }
            }
        }
    }

    // MARK: - Output Panel (Right)

    private var outputPanel: some View {
        VStack(spacing: 0) {
            if let result = viewModel.result {
                ResultsView(
                    result: result,
                    isSynthesizing: viewModel.isSynthesizing,
                    synthesisProgress: viewModel.synthesisProgress
                )
            } else if viewModel.isRunning {
                runProgressView
            } else if !viewModel.stdoutBuffer.isEmpty {
                RawOutputView(text: viewModel.stdoutBuffer)
            } else {
                emptyOutputView
            }
        }
        .background(ThemeColors.surfaceSecondary(for: colorScheme))
    }

    private var runProgressView: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView()
                .scaleEffect(1.5)
            Text(viewModel.progress)
                .font(.headline)
                .foregroundStyle(.secondary)
            ElapsedTimeView(elapsed: viewModel.elapsedTime)

            if !viewModel.stderrBuffer.isEmpty {
                ScrollView {
                    Text(viewModel.stderrBuffer.stripAnsi())
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .frame(maxHeight: 200)
                .background(ThemeColors.surface(for: colorScheme))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .padding(.horizontal)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyOutputView: some View {
        VStack(spacing: 16) {
            Spacer()
            LucideIcon.code(size: 48)
                .foregroundStyle(.quaternary)
            Text("Output will appear here")
                .font(.title3)
                .foregroundStyle(.tertiary)
            Text("Write a prompt, select agents, then click Run")
                .font(.subheadline)
                .foregroundStyle(.quaternary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func selectPromptFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.plainText, .text]
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.configuration.promptFilePath = url.path
        }
    }
}

// MARK: - Agent Chip

struct AgentChip: View {
    let tool: CounselorTool
    let isSelected: Bool
    var isDisabled: Bool = false
    var onTap: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 5) {
                if isSelected {
                    LucideIcon.circleCheck(size: 13)
                } else {
                    LucideIcon.circle(size: 13)
                }

                Text(tool.name)
                    .font(.system(size: 12, weight: .medium))

                if let model = tool.model {
                    Text("(\(model))")
                        .font(.system(size: 10))
                        .foregroundStyle(isSelected ? .white.opacity(0.7) : .secondary)
                }
            }
            .foregroundStyle(isSelected ? .white : isDisabled ? .secondary.opacity(0.5) : .primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                isSelected
                    ? Color.forAdapter(tool.adapter)
                    : isDisabled
                        ? ThemeColors.surfaceElevated(for: colorScheme).opacity(0.5)
                        : ThemeColors.surfaceElevated(for: colorScheme)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(
                        isSelected ? Color.clear : ThemeColors.border(for: colorScheme).opacity(isDisabled ? 0.3 : 1),
                        lineWidth: 0.5
                    )
            )
            .opacity(isDisabled ? 0.5 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }
}

// MARK: - Group Chip

struct GroupChip: View {
    let group: ToolGroup
    let isSelected: Bool
    var onTap: () -> Void
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 5) {
                LucideIcon.group(size: 12)
                Text(group.name)
                    .font(.system(size: 12, weight: .medium))
                Text("(\(group.toolIDs.count))")
                    .font(.system(size: 10))
                    .foregroundStyle(isSelected ? .white.opacity(0.7) : .secondary)
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                isSelected
                    ? Color.purple
                    : ThemeColors.surfaceElevated(for: colorScheme)
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(
                        isSelected ? Color.clear : ThemeColors.border(for: colorScheme),
                        lineWidth: 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            totalHeight = y + rowHeight
        }

        return (CGSize(width: maxWidth, height: totalHeight), positions)
    }
}
