import Foundation

struct CounselorTool: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let binary: String
    let adapter: String
    let extraFlags: [String]
    let model: String?

    var displayName: String {
        name
    }

    var modelLabel: String {
        model ?? adapter.capitalized
    }

    var icon: String {
        switch adapter.lowercased() {
        case "claude": return "brain.head.profile"
        case "codex": return "chevron.left.forwardslash.chevron.right"
        case "gemini": return "sparkles"
        case "amp": return "bolt.fill"
        default: return "wrench.and.screwdriver"
        }
    }

    var brandColor: String {
        switch adapter.lowercased() {
        case "claude": return "claude"
        case "codex": return "codex"
        case "gemini": return "gemini"
        case "amp": return "amp"
        default: return "custom"
        }
    }
}

struct ToolGroup: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let toolIDs: [String]
}

enum ToolTestResult: Sendable {
    case untested
    case testing
    case success
    case failure(String)
}
