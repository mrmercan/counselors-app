import SwiftUI

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var configPath: String = ""
    @Published var configContent: String = ""
    @Published var doctorOutput: String = ""
    @Published var isRunningDoctor = false
    @Published var errorMessage: String?
    @Published var availableTools: [CounselorTool] = []

    private let service = CounselorsService()

    func loadConfig() {
        configPath = service.getConfigFilePath()
        configContent = service.getConfigContent()
        availableTools = service.listToolsFromConfig()
    }

    func runDoctor() async {
        isRunningDoctor = true
        do {
            doctorOutput = try await service.runDoctor()
        } catch {
            doctorOutput = "Error: \(error.localizedDescription)"
        }
        isRunningDoctor = false
    }
}
