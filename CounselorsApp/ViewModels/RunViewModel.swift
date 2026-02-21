import SwiftUI

@MainActor
final class RunViewModel: ObservableObject {
    static let shared = RunViewModel()

    @Published var configuration = RunConfiguration()
    @Published var isRunning = false
    @Published var progress: String = ""
    @Published var stdoutBuffer: String = ""
    @Published var stderrBuffer: String = ""
    @Published var result: RunResult?
    @Published var errorMessage: String?
    @Published var availableTools: [CounselorTool] = []
    @Published var availableGroups: [ToolGroup] = []
    @Published var elapsedTime: TimeInterval = 0
    @Published var isSynthesizing = false
    @Published var synthesisProgress: String = ""
    @Published var showSynthesisWarning = false

    private let service = CounselorsService()
    private var timer: Timer?
    private var startTime: Date?

    func loadTools() {
        availableTools = service.listToolsFromConfig()
        availableGroups = service.listGroupsFromConfig()
    }

    func startRun() async {
        guard !configuration.prompt.isEmpty || configuration.promptFilePath != nil else {
            errorMessage = "Please enter a prompt."
            return
        }

        guard !configuration.selectedToolIDs.isEmpty else {
            errorMessage = "Please select at least one agent."
            return
        }

        // Check if synthesis agent is configured
        let settings = AppSettings.shared
        let hasSynthesis: Bool
        if let override = configuration.synthesisAgentID {
            hasSynthesis = !override.isEmpty
        } else {
            hasSynthesis = !settings.defaultSynthesisAgent.isEmpty
        }
        if !hasSynthesis {
            showSynthesisWarning = true
            return
        }
        showSynthesisWarning = false

        // Clear previous results
        result = nil
        isSynthesizing = false
        synthesisProgress = ""

        isRunning = true
        errorMessage = nil
        stdoutBuffer = ""
        stderrBuffer = ""
        progress = "Starting counselors..."
        elapsedTime = 0
        startTime = Date()

        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let start = self.startTime else { return }
                self.elapsedTime = Date().timeIntervalSince(start)
            }
        }

        do {
            let stream = try await service.run(configuration: configuration)
            for await event in stream {
                switch event {
                case .started:
                    progress = "Running..."
                case .stdout(let text):
                    stdoutBuffer += text
                    progress = "Receiving output..."
                case .stderr(let text):
                    stderrBuffer += text
                case .completed(let exitCode):
                    if exitCode == 0 {
                        progress = "Completed successfully"
                        parseJSONResult()
                        if result != nil {
                            await runSynthesis()
                        }
                    } else {
                        progress = "Failed with exit code \(exitCode)"
                        errorMessage = stderrBuffer.isEmpty ? "Process exited with code \(exitCode)" : stderrBuffer.stripAnsi()
                    }
                case .error(let msg):
                    errorMessage = msg
                    progress = "Error"
                }
            }
        } catch {
            errorMessage = error.localizedDescription
            progress = "Error"
        }

        timer?.invalidate()
        timer = nil
        isRunning = false
    }

    func cancelRun() {
        isRunning = false
        timer?.invalidate()
        timer = nil
        progress = "Cancelled"
    }

    func clearRun() {
        result = nil
        stdoutBuffer = ""
        stderrBuffer = ""
        errorMessage = nil
        progress = ""
        elapsedTime = 0
        isSynthesizing = false
        synthesisProgress = ""
        showSynthesisWarning = false
        configuration.prompt = ""
        configuration.promptFilePath = nil
    }

    @Published var activeGroupID: String? = nil

    func toggleTool(_ toolID: String) {
        // If a group is active and user toggles a tool, deactivate group mode
        activeGroupID = nil
        configuration.selectedGroupID = nil
        if configuration.selectedToolIDs.contains(toolID) {
            configuration.selectedToolIDs.remove(toolID)
        } else {
            configuration.selectedToolIDs.insert(toolID)
        }
    }

    func selectAll() {
        activeGroupID = nil
        configuration.selectedGroupID = nil
        configuration.selectedToolIDs = Set(availableTools.map(\.id))
    }

    func deselectAll() {
        activeGroupID = nil
        configuration.selectedGroupID = nil
        configuration.selectedToolIDs.removeAll()
    }

    func selectGroup(_ group: ToolGroup) {
        if activeGroupID == group.id {
            // Deselect group
            activeGroupID = nil
            configuration.selectedGroupID = nil
            configuration.selectedToolIDs.removeAll()
        } else {
            activeGroupID = group.id
            configuration.selectedGroupID = group.id
            configuration.selectedToolIDs = Set(group.toolIDs)
        }
    }

    private func parseJSONResult() {
        // The JSON output may be preceded by non-JSON lines (progress output)
        // Find the first '{' to start parsing
        let raw = stdoutBuffer
        guard let jsonStart = raw.firstIndex(of: "{") else {
            errorMessage = "No JSON found in output."
            return
        }
        let jsonString = String(raw[jsonStart...])
        guard let data = jsonString.data(using: .utf8) else { return }

        let workDir = AppSettings.shared.resolvedWorkingDirectory

        do {
            let manifest = try JSONDecoder().decode(RunManifest.self, from: data)
            var reports: [ToolReport] = []

            for tm in manifest.tools ?? [] {
                let toolID = tm.toolId ?? "unknown"

                let status: RunStatus
                switch tm.status {
                case "success": status = .success
                case "timeout": status = .timeout
                default: status = .failure
                }

                // Resolve relative paths against working directory
                var output = ""
                if let outputFile = tm.outputFile {
                    let fullPath = resolvePath(outputFile, workDir: workDir)
                    if let fileData = FileManager.default.contents(atPath: fullPath) {
                        output = String(data: fileData, encoding: .utf8) ?? ""
                    }
                }

                var stderr = ""
                if let stderrFile = tm.stderrFile {
                    let fullPath = resolvePath(stderrFile, workDir: workDir)
                    if let fileData = FileManager.default.contents(atPath: fullPath) {
                        stderr = String(data: fileData, encoding: .utf8) ?? ""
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

            // Determine actual output directory from the first tool's output file path
            var outputDir = ""
            if let firstOutputFile = (manifest.tools ?? []).first(where: { $0.outputFile != nil })?.outputFile {
                let fullPath = resolvePath(firstOutputFile, workDir: workDir)
                outputDir = (fullPath as NSString).deletingLastPathComponent
            } else if let slug = manifest.slug {
                outputDir = resolvePath("agents/counselors/\(slug)", workDir: workDir)
            }

            // Read summary.md if it exists
            var summary = ""
            let summaryPath = outputDir + "/summary.md"
            if let summaryData = FileManager.default.contents(atPath: summaryPath) {
                summary = String(data: summaryData, encoding: .utf8) ?? ""
            }

            result = RunResult(
                id: manifest.slug ?? UUID().uuidString,
                slug: manifest.slug ?? "unknown",
                timestamp: Date(),
                prompt: manifest.prompt ?? configuration.prompt,
                toolReports: reports.sorted { $0.toolID < $1.toolID },
                summary: summary,
                outputDir: outputDir
            )
        } catch {
            result = nil
            if errorMessage == nil {
                errorMessage = "Could not parse JSON output. Raw output is available."
            }
        }
    }

    // MARK: - Synthesis

    private func runSynthesis() async {
        let settings = AppSettings.shared
        let agentID: String

        if let override = configuration.synthesisAgentID {
            if override.isEmpty {
                return // Explicitly disabled
            }
            agentID = override
        } else if !settings.defaultSynthesisAgent.isEmpty {
            agentID = settings.defaultSynthesisAgent
        } else {
            return // No synthesis agent configured
        }

        guard let result = self.result else { return }

        let successfulReports = result.toolReports.filter { $0.status == .success }
        guard successfulReports.count >= 2 else { return }

        isSynthesizing = true
        synthesisProgress = "Synthesizing with \(agentID)..."

        let prompt = buildSynthesisPrompt(
            originalPrompt: result.prompt,
            reports: successfulReports
        )

        var synthesisOutput = ""

        let stream = service.runSynthesis(toolID: agentID, prompt: prompt)
        for await event in stream {
            switch event {
            case .started:
                synthesisProgress = "Synthesis agent running..."
            case .stdout(let text):
                synthesisOutput += text
                synthesisProgress = "Receiving synthesis..."
            case .stderr:
                break
            case .completed(let exitCode):
                if exitCode == 0 && !synthesisOutput.isEmpty {
                    self.result?.synthesis = synthesisOutput
                    synthesisProgress = "Synthesis complete"
                    // Save to disk
                    saveSynthesisToDisk(synthesisOutput, outputDir: result.outputDir)
                } else {
                    synthesisProgress = "Synthesis failed (exit \(exitCode))"
                }
            case .error(let msg):
                synthesisProgress = "Synthesis error: \(msg)"
            }
        }

        isSynthesizing = false
    }

    private func buildSynthesisPrompt(originalPrompt: String, reports: [ToolReport]) -> String {
        var sections = "# Synthesis Request\n\n"
        sections += "## Original Prompt\n\(originalPrompt)\n\n"
        sections += "## Agent Responses\n\n"

        for report in reports {
            sections += "### Agent: \(report.toolID)\n"
            sections += report.output + "\n\n"
        }

        sections += """
        ## Instructions
        Synthesize all agent responses into a unified report with these sections:
        - **Consensus**: What most agents agree on — key takeaways
        - **Disagreements**: Where they differ, and reasoning behind each position
        - **Key Risks**: Risks or concerns flagged by any agent
        - **Blind Spots**: Things none of the agents addressed that seem important
        - **Recommendation**: Your synthesized recommendation based on all inputs
        Be concise and actionable. Use clear markdown headings.
        """

        return sections
    }

    private func saveSynthesisToDisk(_ content: String, outputDir: String) {
        guard !outputDir.isEmpty else { return }
        let path = outputDir + "/synthesis.md"
        try? content.write(toFile: path, atomically: true, encoding: .utf8)
    }

    private func resolvePath(_ path: String, workDir: String) -> String {
        if path.hasPrefix("/") { return path }
        return workDir + "/" + path
    }
}
