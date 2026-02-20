import SwiftUI

@MainActor
final class ToolsViewModel: ObservableObject {
    @Published var tools: [CounselorTool] = []
    @Published var groups: [ToolGroup] = []
    @Published var testResults: [String: ToolTestResult] = [:]
    @Published var isLoading = false
    @Published var isDiscovering = false
    @Published var discoveryOutput: String = ""
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    private let service = CounselorsService()

    func loadTools() {
        isLoading = true
        errorMessage = nil
        tools = service.listToolsFromConfig()
        groups = service.listGroupsFromConfig()
        isLoading = false
    }

    func discoverTools() async {
        isDiscovering = true
        statusMessage = nil
        do {
            discoveryOutput = try await service.discoverTools()
            let previousCount = tools.count
            loadTools()
            let newCount = tools.count
            let diff = newCount - previousCount
            if diff > 0 {
                statusMessage = "\(diff) new tool\(diff == 1 ? "" : "s") discovered"
            } else {
                statusMessage = "All \(newCount) tools up to date"
            }
            // Auto-dismiss after 3 seconds
            Task {
                try? await Task.sleep(for: .seconds(3))
                statusMessage = nil
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isDiscovering = false
    }

    func testTool(_ toolID: String) async {
        testResults[toolID] = .testing
        do {
            let output = try await service.testTool(toolID)
            if output.lowercased().contains("fail") || output.lowercased().contains("error") {
                testResults[toolID] = .failure(output)
            } else {
                testResults[toolID] = .success
            }
        } catch {
            testResults[toolID] = .failure(error.localizedDescription)
        }
    }

    func removeTool(_ toolID: String) async {
        do {
            try await service.removeTool(toolID)
            loadTools()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func renameTool(from oldName: String, to newName: String) async {
        do {
            try await service.renameTool(from: oldName, to: newName)
            loadTools()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func testAllTools() async {
        for tool in tools {
            await testTool(tool.id)
        }
    }

    // MARK: - Group CRUD

    func createGroup(name: String, toolIDs: [String]) {
        do {
            try service.createGroup(name: name, toolIDs: toolIDs)
            loadTools()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateGroup(_ name: String, toolIDs: [String]) {
        do {
            try service.updateGroup(name: name, toolIDs: toolIDs)
            loadTools()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteGroup(_ name: String) {
        do {
            try service.deleteGroup(name: name)
            loadTools()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func renameGroup(from oldName: String, to newName: String) {
        do {
            try service.renameGroup(from: oldName, to: newName)
            loadTools()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
