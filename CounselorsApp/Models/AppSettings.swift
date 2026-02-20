import SwiftUI

enum AppTheme: String, CaseIterable, Sendable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    @AppStorage("appTheme") var appTheme: AppTheme = .system
    @AppStorage("defaultTimeout") var defaultTimeout: Int = 540
    @AppStorage("maxParallel") var maxParallel: Int = 4
    @AppStorage("maxContextKb") var maxContextKb: Int = 50
    @AppStorage("defaultReadOnly") var defaultReadOnly: String = "bestEffort"
    @AppStorage("outputDir") var outputDir: String = "./agents/counselors"
    @AppStorage("counselorsBinary") var counselorsBinary: String = "counselors"
    @AppStorage("workingDirectory") var workingDirectory: String = ""
    @AppStorage("defaultSynthesisAgent") var defaultSynthesisAgent: String = ""

    var resolvedWorkingDirectory: String {
        if !workingDirectory.isEmpty && FileManager.default.fileExists(atPath: workingDirectory) {
            return workingDirectory
        }
        return NSHomeDirectory()
    }

    private init() {}
}
