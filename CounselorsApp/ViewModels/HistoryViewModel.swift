import SwiftUI

@MainActor
final class HistoryViewModel: ObservableObject {
    @Published var runs: [RunResult] = []
    @Published var isLoading = false
    @Published var searchText = ""
    @Published var errorMessage: String?

    var filteredRuns: [RunResult] {
        if searchText.isEmpty { return runs }
        return runs.filter { run in
            run.prompt.localizedCaseInsensitiveContains(searchText) ||
            run.slug.localizedCaseInsensitiveContains(searchText)
        }
    }

    func loadHistory() {
        isLoading = true
        errorMessage = nil

        let workDir = AppSettings.shared.resolvedWorkingDirectory
        let outputDir = AppSettings.shared.outputDir

        let expandedPath: String
        if outputDir.hasPrefix("/") {
            expandedPath = outputDir
        } else if outputDir.hasPrefix("./") {
            expandedPath = workDir + "/" + String(outputDir.dropFirst(2))
        } else {
            expandedPath = workDir + "/" + outputDir
        }

        guard FileManager.default.fileExists(atPath: expandedPath) else {
            isLoading = false
            return
        }

        do {
            let contents = try FileManager.default.contentsOfDirectory(atPath: expandedPath)
            var results: [RunResult] = []

            for dir in contents.sorted().reversed() {
                let runDir = expandedPath + "/" + dir
                var isDir: ObjCBool = false
                guard FileManager.default.fileExists(atPath: runDir, isDirectory: &isDir), isDir.boolValue else {
                    continue
                }

                let manifestPath = runDir + "/run.json"
                guard let data = FileManager.default.contents(atPath: manifestPath) else { continue }

                if let manifest = try? JSONDecoder().decode(RunManifest.self, from: data) {
                    let promptText = manifest.prompt ?? ""
                    var reports: [ToolReport] = []

                    for tm in manifest.tools ?? [] {
                        let toolID = tm.toolId ?? "unknown"

                        let status: RunStatus
                        switch tm.status {
                        case "success": status = .success
                        case "timeout": status = .timeout
                        default: status = .failure
                        }

                        var output = ""
                        if let outputFile = tm.outputFile {
                            let fullPath = resolvePath(outputFile, runDir: runDir, workDir: workDir)
                            if let d = FileManager.default.contents(atPath: fullPath) {
                                output = String(data: d, encoding: .utf8) ?? ""
                            }
                        }

                        var stderr = ""
                        if let stderrFile = tm.stderrFile {
                            let fullPath = resolvePath(stderrFile, runDir: runDir, workDir: workDir)
                            if let d = FileManager.default.contents(atPath: fullPath) {
                                stderr = String(data: d, encoding: .utf8) ?? ""
                            }
                        }

                        let durationSec = (tm.durationMs ?? 0) / 1000.0

                        reports.append(ToolReport(
                            id: toolID,
                            toolID: toolID,
                            status: status,
                            exitCode: tm.exitCode ?? -1,
                            duration: durationSec,
                            wordCount: tm.wordCount ?? 0,
                            output: output,
                            stderr: stderr,
                            cost: tm.cost?.total,
                            outputPath: tm.outputFile ?? ""
                        ))
                    }

                    // Read summary if exists
                    var summary = ""
                    let summaryPath = runDir + "/summary.md"
                    if let summaryData = FileManager.default.contents(atPath: summaryPath) {
                        summary = String(data: summaryData, encoding: .utf8) ?? ""
                    }

                    // Read synthesis if exists
                    var synthesis = ""
                    let synthesisPath = runDir + "/synthesis.md"
                    if let synthesisData = FileManager.default.contents(atPath: synthesisPath) {
                        synthesis = String(data: synthesisData, encoding: .utf8) ?? ""
                    }

                    var result = RunResult(
                        id: dir,
                        slug: manifest.slug ?? dir,
                        timestamp: parseTimestamp(manifest.timestamp) ?? Date(),
                        prompt: promptText,
                        toolReports: reports,
                        summary: summary,
                        outputDir: runDir
                    )
                    result.synthesis = synthesis
                    results.append(result)
                }
            }

            runs = results.sorted { $0.timestamp > $1.timestamp }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func cleanupHistory() async {
        let service = CounselorsService()
        do {
            _ = try await service.cleanup()
            runs.removeAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func resolvePath(_ path: String, runDir: String, workDir: String) -> String {
        if path.hasPrefix("/") { return path }
        // Try relative to working directory first
        let fromWorkDir = workDir + "/" + path
        if FileManager.default.fileExists(atPath: fromWorkDir) { return fromWorkDir }
        // Try relative to run directory
        let fromRunDir = runDir + "/" + URL(fileURLWithPath: path).lastPathComponent
        if FileManager.default.fileExists(atPath: fromRunDir) { return fromRunDir }
        return fromWorkDir
    }

    private func parseTimestamp(_ str: String?) -> Date? {
        guard let str else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: str) ?? ISO8601DateFormatter().date(from: str)
    }
}
