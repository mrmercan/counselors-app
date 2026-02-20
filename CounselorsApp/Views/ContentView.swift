import SwiftUI
import LucideIcons

enum SidebarItem: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case run = "New Run"
    case history = "History"
    case tools = "Tools"
    case settings = "Settings"

    var id: String { rawValue }
}

@MainActor
final class NavigationState: ObservableObject {
    static let shared = NavigationState()
    @Published var selectedItem: SidebarItem = .dashboard
}

struct ContentView: View {
    @StateObject private var navigation = NavigationState.shared
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        HStack(spacing: 0) {
            // Custom sidebar
            sidebar
                .frame(width: 180)

            // Separator
            Rectangle()
                .fill(ThemeColors.border(for: colorScheme))
                .frame(width: 0.5)

            // Detail area
            VStack(spacing: 0) {
                // Custom toolbar
                toolbar
                Rectangle()
                    .fill(ThemeColors.border(for: colorScheme))
                    .frame(height: 0.5)

                // Content
                detailView
            }
        }
        .ignoresSafeArea(.all, edges: .top)
    }

    // MARK: - Sidebar

    private func sidebarIcon(for item: SidebarItem) -> LucideIcon {
        switch item {
        case .dashboard: return LucideIcon.dashboard(size: 16)
        case .run: return LucideIcon.play(size: 16)
        case .history: return LucideIcon.history(size: 16)
        case .tools: return LucideIcon.wrench(size: 16)
        case .settings: return LucideIcon.settings(size: 16)
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            // Drag area / title
            HStack {
                Text("Counselors")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 48)
            .padding(.bottom, 12)

            // Nav items
            VStack(spacing: 2) {
                ForEach(SidebarItem.allCases) { item in
                    let isSelected = navigation.selectedItem == item
                    Button {
                        navigation.selectedItem = item
                    } label: {
                        HStack(spacing: 8) {
                            sidebarIcon(for: item)
                                .foregroundStyle(isSelected ? .primary : .secondary)
                            Text(item.rawValue)
                                .font(.body)
                                .foregroundStyle(isSelected ? .primary : .secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            isSelected
                                ? (colorScheme == .dark
                                    ? Color(red: 0.20, green: 0.18, blue: 0.17)
                                    : Color(red: 0.88, green: 0.87, blue: 0.85))
                                : Color.clear
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .focusEffectDisabled()
                }
            }
            .padding(.horizontal, 8)

            Spacer()

            // Theme picker at bottom
            VStack(spacing: 8) {
                Rectangle()
                    .fill(ThemeColors.border(for: colorScheme))
                    .frame(height: 0.5)
                HStack(spacing: 8) {
                    if colorScheme == .dark {
                        LucideIcon.moon(size: 14)
                            .foregroundStyle(.secondary)
                    } else {
                        LucideIcon.sun(size: 14)
                            .foregroundStyle(.secondary)
                    }
                    Picker("", selection: Binding(
                        get: { themeManager.currentTheme },
                        set: { themeManager.setTheme($0) }
                    )) {
                        ForEach(AppTheme.allCases, id: \.self) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .controlSize(.small)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .background(ThemeColors.sidebar(for: colorScheme))
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack {
            Text(navigation.selectedItem.rawValue)
                .font(.title3)
                .fontWeight(.semibold)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 48)
        .padding(.bottom, 10)
        .background(ThemeColors.surfaceSecondary(for: colorScheme))
    }

    // MARK: - Detail

    @ViewBuilder
    private var detailView: some View {
        switch navigation.selectedItem {
        case .dashboard:
            DashboardView()
        case .run:
            RunView()
        case .history:
            HistoryListView()
        case .tools:
            ToolsListView()
        case .settings:
            SettingsView()
        }
    }
}
