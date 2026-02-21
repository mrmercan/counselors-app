import SwiftUI

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var configPath: String = ""
    @Published var configContent: String = ""
    @Published var doctorOutput: String = ""
    @Published var isRunningDoctor = false
    @Published var errorMessage: String?
    @Published var availableTools: [CounselorTool] = []
    @Published var installedVersion: String = ""
    @Published var latestVersion: String = ""
    @Published var isCheckingVersion = false
    @Published var isUpgrading = false
    @Published var upgradeOutput: String = ""
    @Published var isCheckingAppUpdate = false
    @Published var latestAppVersion: String?
    @Published var latestAppDownloadURL: URL?

    var hasUpdate: Bool {
        !installedVersion.isEmpty && !latestVersion.isEmpty && installedVersion != latestVersion
    }

    private let service = CounselorsService()

    func loadConfig() {
        configPath = service.getConfigFilePath()
        configContent = service.getConfigContent()
        availableTools = service.listToolsFromConfig()
    }

    func checkVersion() async {
        isCheckingVersion = true
        do {
            installedVersion = try await service.getInstalledVersion()
            latestVersion = try await service.getLatestVersion()
        } catch {
            errorMessage = error.localizedDescription
        }
        isCheckingVersion = false
    }

    func upgrade() async {
        isUpgrading = true
        upgradeOutput = ""
        do {
            upgradeOutput = try await service.upgrade()
            // Refresh version after upgrade
            installedVersion = try await service.getInstalledVersion()
        } catch {
            upgradeOutput = "Error: \(error.localizedDescription)"
        }
        isUpgrading = false
    }

    func checkAppUpdate() async {
        isCheckingAppUpdate = true
        do {
            let url = URL(string: "https://api.github.com/repos/mrmercan/counselors-app/releases/latest")!
            let (data, _) = try await URLSession.shared.data(from: url)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let tagName = json["tag_name"] as? String {
                let version = tagName.hasPrefix("v") ? String(tagName.dropFirst()) : tagName
                latestAppVersion = version

                // Find DMG asset download URL
                if let assets = json["assets"] as? [[String: Any]] {
                    for asset in assets {
                        if let name = asset["name"] as? String, name.hasSuffix(".dmg"),
                           let downloadURL = asset["browser_download_url"] as? String {
                            latestAppDownloadURL = URL(string: downloadURL)
                            break
                        }
                    }
                }
                // Fallback to release page
                if latestAppDownloadURL == nil, let htmlURL = json["html_url"] as? String {
                    latestAppDownloadURL = URL(string: htmlURL)
                }
            }
        } catch {
            errorMessage = "Could not check for updates"
        }
        isCheckingAppUpdate = false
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
