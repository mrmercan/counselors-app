import SwiftUI
import LucideIcons

struct HistoryListView: View {
    @StateObject private var viewModel = HistoryViewModel()
    @State private var selectedRunID: String?
    @EnvironmentObject var settings: AppSettings
    @Environment(\.colorScheme) var colorScheme

    private var itemBg: Color {
        ThemeColors.surfaceElevated(for: colorScheme)
    }

    private var itemBorder: Color {
        ThemeColors.border(for: colorScheme)
    }

    var body: some View {
        HSplitView {
            // List
            VStack(spacing: 0) {
                // Search
                HStack {
                    LucideIcon.search(size: 14)
                        .foregroundStyle(.secondary)
                    TextField("Search runs...", text: $viewModel.searchText)
                        .textFieldStyle(.plain)
                }
                .padding(10)

                Divider()

                if viewModel.filteredRuns.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        LucideIcon.history(size: 36)
                            .foregroundStyle(.quaternary)
                        Text(viewModel.isLoading ? "Loading..." : "No runs found")
                            .foregroundStyle(.secondary)
                        if !viewModel.isLoading {
                            Text("Run a prompt to see history here")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(viewModel.filteredRuns) { run in
                                Button {
                                    selectedRunID = run.id
                                } label: {
                                    runRow(run)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(10)
                    }
                }
            }
            .background(ThemeColors.surface(for: colorScheme))
            .frame(minWidth: 280, maxWidth: 360)

            // Detail
            if let runID = selectedRunID,
               let run = viewModel.filteredRuns.first(where: { $0.id == runID }) {
                RunDetailView(run: run)
                    .background(ThemeColors.surfaceSecondary(for: colorScheme))
            } else {
                VStack(spacing: 12) {
                    Spacer()
                    LucideIcon.search(size: 40)
                        .foregroundStyle(.quaternary)
                    Text("Select a run to view details")
                        .foregroundStyle(.tertiary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(ThemeColors.surfaceSecondary(for: colorScheme))
            }
        }
        .task { viewModel.loadHistory() }
    }

    // MARK: - Run Row Card

    private func runRow(_ run: RunResult) -> some View {
        let isSelected = selectedRunID == run.id
        return VStack(alignment: .leading, spacing: 4) {
            Text(run.prompt.prefix(60) + (run.prompt.count > 60 ? "..." : ""))
                .font(.subheadline)
                .fontWeight(.medium)
                .lineLimit(2)
                .foregroundStyle(.primary)

            HStack(spacing: 8) {
                Text(formatRelativeDate(run.timestamp))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                HStack(spacing: 3) {
                    LucideIcon.circleCheck(size: 11)
                        .foregroundStyle(ThemeColors.success(for: colorScheme))
                    Text("\(run.successCount)/\(run.toolReports.count) tools")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if run.failureCount > 0 {
                    HStack(spacing: 3) {
                        LucideIcon.circleX(size: 11)
                            .foregroundStyle(.red)
                        Text("\(run.failureCount) failed")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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

    private func formatRelativeDate(_ date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        if interval < 60 { return "just now" }
        if interval < 3600 {
            let mins = Int(interval / 60)
            return "\(mins) min ago"
        }
        if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        }
        if interval < 604800 {
            let days = Int(interval / 86400)
            return "\(days)d ago"
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct RunDetailView: View {
    let run: RunResult
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ResultsView(result: run)
    }
}
