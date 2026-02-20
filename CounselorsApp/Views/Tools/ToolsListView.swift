import SwiftUI
import LucideIcons

enum ToolsTab: String, CaseIterable {
    case agents = "Agents"
    case groups = "Groups"
}

struct ToolsListView: View {
    @StateObject private var viewModel = ToolsViewModel()
    @State private var selectedTab: ToolsTab = .agents
    @State private var selectedToolID: String?
    @State private var selectedGroupID: String?
    @State private var showRenameSheet = false
    @State private var renameNewName = ""
    @State private var renameOldName = ""
    @State private var showCreateGroupSheet = false
    @State private var showRenameGroupSheet = false
    @State private var renameGroupOldName = ""
    @State private var renameGroupNewName = ""
    @Environment(\.colorScheme) var colorScheme

    private var itemBg: Color {
        ThemeColors.surfaceElevated(for: colorScheme)
    }

    private var itemBorder: Color {
        ThemeColors.border(for: colorScheme)
    }

    var body: some View {
        HSplitView {
            // Left pane
            VStack(spacing: 0) {
                // Tab picker
                HStack(spacing: 0) {
                    ForEach(ToolsTab.allCases, id: \.self) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            selectedTab = tab
                        } label: {
                            HStack(spacing: 5) {
                                tabIcon(tab)
                                Text(tab.rawValue)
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
                .padding(.horizontal, 10)
                .padding(.top, 8)
                .padding(.bottom, 4)

                if selectedTab == .agents {
                    agentsLeftPane
                } else {
                    groupsLeftPane
                }
            }
            .background(ThemeColors.surface(for: colorScheme))
            .frame(minWidth: 240, maxWidth: 320)

            // Right pane (detail)
            rightPane
        }
        .onAppear { viewModel.loadTools() }
        .sheet(isPresented: $showRenameSheet) { renameSheet }
        .sheet(isPresented: $showCreateGroupSheet) { createGroupSheet }
        .sheet(isPresented: $showRenameGroupSheet) { renameGroupSheet }
        .overlay {
            if viewModel.isLoading && viewModel.tools.isEmpty {
                ProgressView("Loading tools...")
            }
        }
    }

    // MARK: - Right Pane

    @ViewBuilder
    private var rightPane: some View {
        if selectedTab == .agents {
            if let toolID = selectedToolID,
               let tool = viewModel.tools.first(where: { $0.id == toolID }) {
                toolDetailView(tool)
                    .background(ThemeColors.surfaceSecondary(for: colorScheme))
            } else {
                emptyDetailView(icon: LucideIcon.wrench(size: 40), text: "Select an agent to view details")
            }
        } else {
            if let groupID = selectedGroupID,
               let group = viewModel.groups.first(where: { $0.id == groupID }) {
                groupDetailView(group)
                    .background(ThemeColors.surfaceSecondary(for: colorScheme))
            } else {
                emptyDetailView(icon: LucideIcon.group(size: 40), text: "Select a group to view details")
            }
        }
    }

    private func emptyDetailView(icon: LucideIcon, text: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            icon.foregroundStyle(.quaternary)
            Text(text)
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemeColors.surfaceSecondary(for: colorScheme))
    }

    // MARK: - Agents Left Pane

    private var agentsLeftPane: some View {
        VStack(spacing: 0) {
            // Action buttons
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button {
                        Task { await viewModel.discoverTools() }
                    } label: {
                        HStack(spacing: 4) {
                            if viewModel.isDiscovering {
                                ProgressView()
                                    .controlSize(.mini)
                            } else {
                                LucideIcon.search(size: 13)
                            }
                            Text(viewModel.isDiscovering ? "Scanning..." : "Discover")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(AppIconButtonStyle())
                    .disabled(viewModel.isDiscovering)

                    Button {
                        Task { await viewModel.testAllTools() }
                    } label: {
                        HStack(spacing: 4) {
                            LucideIcon.shieldCheck(size: 13)
                            Text("Test All")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(AppIconButtonStyle())

                    Spacer()

                    Button {
                        Task { viewModel.loadTools() }
                    } label: {
                        LucideIcon.refreshCw(size: 14)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)

                if let status = viewModel.statusMessage {
                    HStack(spacing: 5) {
                        LucideIcon.circleCheck(size: 12)
                            .foregroundStyle(ThemeColors.success(for: colorScheme))
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.2), value: viewModel.statusMessage)
            .animation(.easeInOut(duration: 0.2), value: viewModel.isDiscovering)

            Divider()

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(viewModel.tools) { tool in
                        Button {
                            selectedToolID = tool.id
                        } label: {
                            toolRow(tool)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
            }
        }
    }

    // MARK: - Groups Left Pane

    private var groupsLeftPane: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    showCreateGroupSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                        Text("New Group")
                    }
                    .font(.caption)
                }
                .buttonStyle(AppIconButtonStyle())

                Spacer()

                Button {
                    viewModel.loadTools()
                } label: {
                    LucideIcon.refreshCw(size: 14)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()

            if viewModel.groups.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    LucideIcon.group(size: 32)
                        .foregroundStyle(.quaternary)
                    Text("No groups yet")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                    Text("Create a group to organize your agents")
                        .font(.caption)
                        .foregroundStyle(.quaternary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(viewModel.groups) { group in
                            Button {
                                selectedGroupID = group.id
                            } label: {
                                groupRow(group)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                }
            }
        }
    }

    // MARK: - Tool Row Card

    private func toolRow(_ tool: CounselorTool) -> some View {
        let isSelected = selectedToolID == tool.id
        return HStack(spacing: 10) {
            AdapterIcon(adapter: tool.adapter, size: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(tool.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                Text(tool.adapter.capitalized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let result = viewModel.testResults[tool.id] {
                switch result {
                case .testing:
                    ProgressView()
                        .controlSize(.small)
                case .success:
                    LucideIcon.circleCheck(size: 16)
                        .foregroundStyle(ThemeColors.success(for: colorScheme))
                case .failure:
                    LucideIcon.circleX(size: 16)
                        .foregroundStyle(.red)
                case .untested:
                    EmptyView()
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSelected ? (colorScheme == .dark ? Color(red: 0.22, green: 0.20, blue: 0.19) : Color(red: 0.92, green: 0.91, blue: 0.89)) : itemBg)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isSelected ? (colorScheme == .dark ? Color(red: 0.30, green: 0.27, blue: 0.25) : Color(red: 0.84, green: 0.81, blue: 0.78)) : itemBorder, lineWidth: 0.5)
        )
    }

    // MARK: - Group Row Card

    private func groupRow(_ group: ToolGroup) -> some View {
        let isSelected = selectedGroupID == group.id
        return HStack(spacing: 10) {
            LucideIcon.group(size: 20)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 1) {
                Text(group.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                Text("\(group.toolIDs.count) agent\(group.toolIDs.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSelected ? (colorScheme == .dark ? Color(red: 0.22, green: 0.20, blue: 0.19) : Color(red: 0.92, green: 0.91, blue: 0.89)) : itemBg)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isSelected ? (colorScheme == .dark ? Color(red: 0.30, green: 0.27, blue: 0.25) : Color(red: 0.84, green: 0.81, blue: 0.78)) : itemBorder, lineWidth: 0.5)
        )
    }

    // MARK: - Tool Detail

    private func toolDetailView(_ tool: CounselorTool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(spacing: 16) {
                    AdapterIcon(adapter: tool.adapter, size: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tool.name)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(tool.adapter.capitalized + " Adapter")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                Divider()

                // Details
                VStack(alignment: .leading, spacing: 12) {
                    detailRow(label: "Binary", value: tool.binary)
                    detailRow(label: "Adapter", value: tool.adapter)
                    if !tool.extraFlags.isEmpty {
                        detailRow(label: "Extra Flags", value: tool.extraFlags.joined(separator: " "))
                    }
                }

                Divider()

                // Actions
                VStack(alignment: .leading, spacing: 12) {
                    Text("Actions")
                        .font(.headline)

                    HStack(spacing: 10) {
                        Button {
                            Task { await viewModel.testTool(tool.id) }
                        } label: {
                            HStack(spacing: 4) {
                                LucideIcon.shieldCheck(size: 14)
                                Text("Test Tool")
                            }
                        }
                        .buttonStyle(AppIconButtonStyle())

                        Button {
                            renameOldName = tool.name
                            renameNewName = tool.name
                            showRenameSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                LucideIcon.pencil(size: 14)
                                Text("Rename")
                            }
                        }
                        .buttonStyle(AppIconButtonStyle())

                        Button {
                            Task { await viewModel.removeTool(tool.id) }
                        } label: {
                            HStack(spacing: 4) {
                                LucideIcon.trash(size: 14)
                                Text("Remove")
                            }
                        }
                        .buttonStyle(AppButtonStyle(role: .destructive))
                    }

                    // Test result
                    if let result = viewModel.testResults[tool.id] {
                        switch result {
                        case .testing:
                            HStack {
                                ProgressView().controlSize(.small)
                                Text("Testing...")
                                    .foregroundStyle(.secondary)
                            }
                        case .success:
                            HStack(spacing: 6) {
                                LucideIcon.circleCheck(size: 16)
                                Text("Test passed")
                            }
                            .foregroundStyle(ThemeColors.success(for: colorScheme))
                        case .failure(let msg):
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    LucideIcon.circleX(size: 16)
                                    Text("Test failed")
                                }
                                .foregroundStyle(.red)
                                Text(msg.stripAnsi())
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        case .untested:
                            EmptyView()
                        }
                    }
                }
            }
            .padding(24)
        }
    }

    // MARK: - Group Detail

    private func groupDetailView(_ group: ToolGroup) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.15))
                            .frame(width: 48, height: 48)
                        LucideIcon.group(size: 24)
                            .foregroundStyle(.purple)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("\(group.toolIDs.count) agent\(group.toolIDs.count == 1 ? "" : "s")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }

                Divider()

                // Agents in group
                VStack(alignment: .leading, spacing: 12) {
                    Text("Agents")
                        .font(.headline)

                    ForEach(viewModel.tools) { tool in
                        let isInGroup = group.toolIDs.contains(tool.id)
                        Button {
                            toggleToolInGroup(tool: tool, group: group)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: isInGroup ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(isInGroup ? .blue : .secondary)
                                    .font(.title3)

                                AdapterIcon(adapter: tool.adapter, size: 24)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(tool.name)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Text(tool.adapter.capitalized)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider()

                // Actions
                VStack(alignment: .leading, spacing: 12) {
                    Text("Actions")
                        .font(.headline)

                    HStack(spacing: 10) {
                        Button {
                            renameGroupOldName = group.name
                            renameGroupNewName = group.name
                            showRenameGroupSheet = true
                        } label: {
                            HStack(spacing: 4) {
                                LucideIcon.pencil(size: 14)
                                Text("Rename")
                            }
                        }
                        .buttonStyle(AppIconButtonStyle())

                        Button {
                            viewModel.deleteGroup(group.name)
                            selectedGroupID = nil
                        } label: {
                            HStack(spacing: 4) {
                                LucideIcon.trash(size: 14)
                                Text("Delete Group")
                            }
                        }
                        .buttonStyle(AppButtonStyle(role: .destructive))
                    }
                }
            }
            .padding(24)
        }
    }

    private func toggleToolInGroup(tool: CounselorTool, group: ToolGroup) {
        var newToolIDs = group.toolIDs
        if let idx = newToolIDs.firstIndex(of: tool.id) {
            newToolIDs.remove(at: idx)
        } else {
            newToolIDs.append(tool.id)
        }
        viewModel.updateGroup(group.name, toolIDs: newToolIDs)
    }

    @ViewBuilder
    private func tabIcon(_ tab: ToolsTab) -> some View {
        switch tab {
        case .agents:
            LucideIcon.cpu(size: 14)
        case .groups:
            LucideIcon.group(size: 14)
        }
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 100, alignment: .trailing)
            Text(value)
                .font(.subheadline)
                .textSelection(.enabled)
            Spacer()
        }
    }

    // MARK: - Rename Tool Sheet

    private var renameSheet: some View {
        VStack(spacing: 16) {
            Text("Rename Tool")
                .font(.headline)

            TextField("New name", text: $renameNewName)
                .textFieldStyle(.roundedBorder)

            HStack(spacing: 10) {
                Button("Cancel") { showRenameSheet = false }
                    .buttonStyle(AppButtonStyle(role: .cancel))
                Button("Rename") {
                    Task {
                        await viewModel.renameTool(from: renameOldName, to: renameNewName)
                        showRenameSheet = false
                    }
                }
                .buttonStyle(AppButtonStyle())
                .disabled(renameNewName.isEmpty || renameNewName == renameOldName)
            }
        }
        .padding(24)
        .frame(width: 320)
    }

    // MARK: - Create Group Sheet

    private var createGroupSheet: some View {
        CreateGroupSheet(
            tools: viewModel.tools,
            colorScheme: colorScheme,
            onCreate: { name, toolIDs in
                viewModel.createGroup(name: name, toolIDs: toolIDs)
                selectedGroupID = name
                showCreateGroupSheet = false
            },
            onCancel: {
                showCreateGroupSheet = false
            }
        )
    }

    // MARK: - Rename Group Sheet

    private var renameGroupSheet: some View {
        VStack(spacing: 16) {
            Text("Rename Group")
                .font(.headline)

            TextField("New name", text: $renameGroupNewName)
                .textFieldStyle(.roundedBorder)

            HStack(spacing: 10) {
                Button("Cancel") { showRenameGroupSheet = false }
                    .buttonStyle(AppButtonStyle(role: .cancel))
                Button("Rename") {
                    viewModel.renameGroup(from: renameGroupOldName, to: renameGroupNewName)
                    selectedGroupID = renameGroupNewName
                    showRenameGroupSheet = false
                }
                .buttonStyle(AppButtonStyle())
                .disabled(renameGroupNewName.isEmpty || renameGroupNewName == renameGroupOldName)
            }
        }
        .padding(24)
        .frame(width: 320)
    }
}

// MARK: - Create Group Sheet

struct CreateGroupSheet: View {
    let tools: [CounselorTool]
    let colorScheme: ColorScheme
    let onCreate: (String, [String]) -> Void
    let onCancel: () -> Void

    @State private var groupName = ""
    @State private var selectedToolIDs: Set<String> = []

    var body: some View {
        VStack(spacing: 16) {
            Text("New Group")
                .font(.headline)

            TextField("Group name", text: $groupName)
                .textFieldStyle(.roundedBorder)

            VStack(alignment: .leading, spacing: 8) {
                Text("Select Agents")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(tools) { tool in
                            let isSelected = selectedToolIDs.contains(tool.id)
                            Button {
                                if isSelected {
                                    selectedToolIDs.remove(tool.id)
                                } else {
                                    selectedToolIDs.insert(tool.id)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(isSelected ? .blue : .secondary)

                                    AdapterIcon(adapter: tool.adapter, size: 20)

                                    Text(tool.name)
                                        .font(.subheadline)

                                    Spacer()
                                }
                                .padding(.vertical, 4)
                                .padding(.horizontal, 8)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 200)
            }

            HStack(spacing: 10) {
                Button("Cancel") { onCancel() }
                    .buttonStyle(AppButtonStyle(role: .cancel))
                Button("Create") {
                    onCreate(groupName, Array(selectedToolIDs))
                }
                .buttonStyle(AppButtonStyle())
                .disabled(groupName.isEmpty || selectedToolIDs.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 380)
    }
}
