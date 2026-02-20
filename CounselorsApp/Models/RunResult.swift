import Foundation

struct RunResult: Identifiable, Sendable {
    let id: String
    let slug: String
    let timestamp: Date
    let prompt: String
    let toolReports: [ToolReport]
    let summary: String
    var synthesis: String = ""
    let outputDir: String

    var totalDuration: TimeInterval {
        toolReports.map(\.duration).max() ?? 0
    }

    var totalCost: Double {
        toolReports.compactMap(\.cost).reduce(0, +)
    }

    var successCount: Int {
        toolReports.filter { $0.status == .success }.count
    }

    var failureCount: Int {
        toolReports.filter { $0.status == .failure }.count
    }
}

struct ToolReport: Identifiable, Sendable {
    let id: String
    let toolID: String
    let status: RunStatus
    let exitCode: Int
    let duration: TimeInterval
    let wordCount: Int
    let output: String
    let stderr: String
    let cost: Double?
    let outputPath: String
}

enum RunStatus: String, Sendable {
    case success = "success"
    case failure = "failure"
    case timeout = "timeout"
    case running = "running"
    case pending = "pending"

    var icon: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .failure: return "xmark.circle.fill"
        case .timeout: return "clock.badge.exclamationmark"
        case .running: return "progress.indicator"
        case .pending: return "circle.dashed"
        }
    }
}

struct RunManifest: Codable, Sendable {
    let slug: String?
    let timestamp: String?
    let prompt: String?
    let promptSource: String?
    let readOnlyPolicy: String?
    let tools: [ToolManifest]?

    struct ToolManifest: Codable, Sendable {
        let toolId: String?
        let status: String?
        let exitCode: Int?
        let durationMs: Double?
        let wordCount: Int?
        let outputFile: String?
        let stderrFile: String?
        let cost: CostInfo?
    }

    struct CostInfo: Codable, Sendable {
        let total: Double?
    }
}
