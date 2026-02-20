import SwiftUI

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var tools: [CounselorTool] = []
    @Published var groups: [ToolGroup] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service = CounselorsService()

    func loadDashboard() {
        isLoading = true
        errorMessage = nil

        tools = service.listToolsFromConfig()
        groups = service.listGroupsFromConfig()

        if tools.isEmpty {
            errorMessage = "No tools found. Check config at: \(service.getConfigFilePath())"
        }

        isLoading = false
    }
}
