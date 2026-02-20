import Foundation

@MainActor
final class ConfigService: ObservableObject {
    @Published var configPath: String = ""
    @Published var config: CounselorsConfig?

    func loadConfig() async {
        let xdgConfig = ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"]
            ?? "\(NSHomeDirectory())/.config"
        let path = "\(xdgConfig)/counselors/config.json"
        configPath = path

        guard FileManager.default.fileExists(atPath: path),
              let data = FileManager.default.contents(atPath: path) else { return }

        do {
            config = try JSONDecoder().decode(CounselorsConfig.self, from: data)
        } catch {
            print("Failed to parse config: \(error)")
        }
    }
}

struct CounselorsConfig: Codable, Sendable {
    let version: Int?
    let defaults: ConfigDefaults?
    let tools: [String: ConfigTool]?
    let groups: [String: [String]]?
}

struct ConfigDefaults: Codable, Sendable {
    let timeout: Int?
    let outputDir: String?
    let readOnly: String?
    let maxContextKb: Int?
    let maxParallel: Int?
}

struct ConfigTool: Codable, Sendable {
    let binary: String?
    let adapter: String?
    let readOnly: ConfigReadOnly?
    let extraFlags: [String]?
}

struct ConfigReadOnly: Codable, Sendable {
    let level: String?
}
