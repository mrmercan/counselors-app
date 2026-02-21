import Foundation

@MainActor
final class CounselorsService: ObservableObject {
    private let settings = AppSettings.shared

    private var configPath: String {
        let xdgConfig = ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"]
            ?? "\(NSHomeDirectory())/.config"
        return "\(xdgConfig)/counselors/config.json"
    }

    // MARK: - Config-based Tool Loading (primary, no CLI needed)

    func loadConfig() -> CounselorsConfig? {
        guard let data = FileManager.default.contents(atPath: configPath) else { return nil }
        return try? JSONDecoder().decode(CounselorsConfig.self, from: data)
    }

    func listToolsFromConfig() -> [CounselorTool] {
        guard let config = loadConfig(), let tools = config.tools else { return [] }

        return tools.map { (id, ct) in
            CounselorTool(
                id: id,
                name: id,
                binary: ct.binary ?? "",
                adapter: ct.adapter ?? "custom",
                extraFlags: ct.extraFlags ?? [],
                model: extractModel(from: ct.extraFlags ?? [])
            )
        }.sorted { $0.name < $1.name }
    }

    func listGroupsFromConfig() -> [ToolGroup] {
        guard let config = loadConfig(), let groups = config.groups else { return [] }
        return groups.map { (id, toolIDs) in
            ToolGroup(id: id, name: id, toolIDs: toolIDs)
        }.sorted { $0.name < $1.name }
    }

    func getConfigFilePath() -> String {
        configPath
    }

    func getConfigContent() -> String {
        guard let data = FileManager.default.contents(atPath: configPath) else {
            return "Config file not found at: \(configPath)"
        }
        return String(data: data, encoding: .utf8) ?? "Unable to read config"
    }

    // MARK: - Group CRUD (direct config file mutation)

    func createGroup(name: String, toolIDs: [String]) throws {
        try mutateGroups { groups in
            groups[name] = toolIDs
        }
    }

    func updateGroup(name: String, toolIDs: [String]) throws {
        try mutateGroups { groups in
            groups[name] = toolIDs
        }
    }

    func deleteGroup(name: String) throws {
        try mutateGroups { groups in
            groups.removeValue(forKey: name)
        }
    }

    func renameGroup(from oldName: String, to newName: String) throws {
        try mutateGroups { groups in
            guard let toolIDs = groups.removeValue(forKey: oldName) else { return }
            groups[newName] = toolIDs
        }
    }

    private func mutateGroups(_ mutation: (inout [String: [String]]) -> Void) throws {
        guard let data = FileManager.default.contents(atPath: configPath) else {
            throw CounselorsError.parseError("Config file not found")
        }
        guard var raw = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CounselorsError.parseError("Invalid config JSON")
        }
        var groups = (raw["groups"] as? [String: [String]]) ?? [:]
        mutation(&groups)
        raw["groups"] = groups
        let newData = try JSONSerialization.data(withJSONObject: raw, options: [.prettyPrinted, .sortedKeys])
        try newData.write(to: URL(fileURLWithPath: configPath))
    }

    // MARK: - CLI Operations

    func discoverTools() async throws -> String {
        try await execute(["tools", "discover"])
    }

    func testTool(_ toolID: String) async throws -> String {
        try await execute(["tools", "test", toolID])
    }

    func removeTool(_ toolID: String) async throws {
        _ = try await execute(["tools", "remove", toolID])
    }

    func renameTool(from oldName: String, to newName: String) async throws {
        _ = try await execute(["tools", "rename", oldName, newName])
    }

    func runDoctor() async throws -> String {
        try await execute(["doctor"])
    }

    func cleanup() async throws -> String {
        try await execute(["cleanup"])
    }

    func getInstalledVersion() async throws -> String {
        let output = try await execute(["--version"])
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func getLatestVersion() async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["-i", "PATH=\(self.fullEnvironment()["PATH"] ?? "/usr/bin")", "npm", "view", "counselors", "version"]
            process.standardOutput = pipe
            process.standardError = pipe
            do {
                try process.run()
                process.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                continuation.resume(returning: output.trimmingCharacters(in: .whitespacesAndNewlines))
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    func upgrade() async throws -> String {
        try await execute(["upgrade"])
    }

    // MARK: - Run

    func run(configuration: RunConfiguration) async throws -> AsyncStream<RunEvent> {
        // Ensure output directory exists before running
        ensureOutputDirectory()

        let args = configuration.cliArguments
        return streamExecute(args)
    }

    private func ensureOutputDirectory() {
        let workDir = settings.resolvedWorkingDirectory
        let outputDir = settings.outputDir

        let fullPath: String
        if outputDir.hasPrefix("/") {
            fullPath = outputDir
        } else if outputDir.hasPrefix("./") {
            fullPath = workDir + "/" + String(outputDir.dropFirst(2))
        } else {
            fullPath = workDir + "/" + outputDir
        }

        if !FileManager.default.fileExists(atPath: fullPath) {
            try? FileManager.default.createDirectory(
                atPath: fullPath,
                withIntermediateDirectories: true
            )
        }
    }

    // MARK: - Synthesis

    func runSynthesis(toolID: String, prompt: String) -> AsyncStream<RunEvent> {
        guard let config = loadConfig(),
              let toolConfig = config.tools?[toolID] else {
            return AsyncStream { continuation in
                continuation.yield(.error("Tool '\(toolID)' not found in config"))
                continuation.finish()
            }
        }

        let binary = toolConfig.binary ?? toolID
        let adapter = (toolConfig.adapter ?? "custom").lowercased()
        let extraFlags = toolConfig.extraFlags ?? []

        var arguments: [String] = []
        var stdinInput: String? = nil

        switch adapter {
        case "claude":
            arguments = ["-p", "--output-format", "text"] + extraFlags + [prompt]
        case "codex":
            arguments = ["exec"] + extraFlags + [prompt]
        case "gemini":
            arguments = ["-p", ""] + extraFlags
            stdinInput = prompt
        case "amp":
            arguments = ["--prompt", prompt] + extraFlags
        default:
            arguments = extraFlags + [prompt]
        }

        return streamExecuteAgent(binary: binary, arguments: arguments, stdinInput: stdinInput)
    }

    private func streamExecuteAgent(
        binary: String,
        arguments: [String],
        stdinInput: String? = nil
    ) -> AsyncStream<RunEvent> {
        AsyncStream { continuation in
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()

            let env = self.fullEnvironment()
            let envArgs = env.map { "\($0.key)=\($0.value)" }
            // Use /usr/bin/env -i to launch with a completely clean environment
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["-i"] + envArgs + [binary] + arguments
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe
            process.currentDirectoryURL = URL(
                fileURLWithPath: self.settings.resolvedWorkingDirectory
            )

            if let input = stdinInput, let data = input.data(using: .utf8) {
                let stdinPipe = Pipe()
                process.standardInput = stdinPipe
                stdinPipe.fileHandleForWriting.write(data)
                stdinPipe.fileHandleForWriting.closeFile()
            }

            stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    continuation.yield(.stdout(str))
                }
            }

            stderrPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    continuation.yield(.stderr(str))
                }
            }

            process.terminationHandler = { proc in
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                continuation.yield(.completed(exitCode: Int(proc.terminationStatus)))
                continuation.finish()
            }

            do {
                try process.run()
                continuation.yield(.started)
            } catch {
                continuation.yield(.error(error.localizedDescription))
                continuation.finish()
            }
        }
    }

    // MARK: - Binary Detection

    func isBinaryAvailable() -> Bool {
        let path = findBinary()
        return FileManager.default.isExecutableFile(atPath: path)
    }

    func findNpm() -> String? {
        let home = NSHomeDirectory()
        let paths = [
            "/opt/homebrew/bin/npm",
            "/usr/local/bin/npm",
            "\(home)/.local/bin/npm",
            "\(home)/.nvm/current/bin/npm",
            "\(home)/Library/Application Support/Herd/config/nvm/versions/node/v22.21.1/bin/npm",
            "/usr/bin/npm"
        ]
        for p in paths {
            if FileManager.default.isExecutableFile(atPath: p) { return p }
        }
        return nil
    }

    // MARK: - Private

    private func extractModel(from flags: [String]) -> String? {
        for (i, flag) in flags.enumerated() {
            if (flag == "--model" || flag == "-m"), i + 1 < flags.count {
                return flags[i + 1]
            }
        }
        return nil
    }

    private func findBinary() -> String {
        let custom = settings.counselorsBinary
        if custom != "counselors" && FileManager.default.isExecutableFile(atPath: custom) {
            return custom
        }

        let home = NSHomeDirectory()
        let possiblePaths = [
            "/opt/homebrew/bin/counselors",
            "/usr/local/bin/counselors",
            "\(home)/.local/bin/counselors",
            "\(home)/.nvm/current/bin/counselors",
            "\(home)/Library/Application Support/Herd/config/nvm/versions/node/v22.21.1/bin/counselors"
        ]

        for path in possiblePaths {
            if FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }

        return custom
    }

    func fullEnvironment() -> [String: String] {
        let inherited = ProcessInfo.processInfo.environment
        // Build a minimal environment with only what CLI tools need.
        // Passing the full inherited environment or reading shell profiles
        // can trigger macOS TCC permission prompts (Photos, Music, Documents).
        var env: [String: String] = [:]

        // Essentials
        env["HOME"] = inherited["HOME"] ?? NSHomeDirectory()
        env["USER"] = inherited["USER"] ?? NSUserName()
        env["SHELL"] = "/bin/zsh"
        env["LANG"] = inherited["LANG"] ?? "en_US.UTF-8"
        env["TERM"] = "xterm-256color"
        env["TMPDIR"] = inherited["TMPDIR"] ?? NSTemporaryDirectory()

        // Prevent shell profile sourcing which can trigger TCC prompts
        env["ZDOTDIR"] = "/var/empty"
        env["BASH_ENV"] = ""
        env["ENV"] = ""

        // Clear Apple's bundle identifier to prevent TCC from attributing
        // subprocess access to CounselorsApp
        env["__CFBundleIdentifier"] = ""

        // Config paths
        if let xdg = inherited["XDG_CONFIG_HOME"] { env["XDG_CONFIG_HOME"] = xdg }
        if let xdgData = inherited["XDG_DATA_HOME"] { env["XDG_DATA_HOME"] = xdgData }

        // API keys and cloud config that CLI tools need
        let apiKeys = [
            "ANTHROPIC_API_KEY", "OPENAI_API_KEY", "GOOGLE_API_KEY",
            "GEMINI_API_KEY", "GOOGLE_GEMINI_API_KEY",
            "GOOGLE_CLOUD_PROJECT", "GOOGLE_CLOUD_LOCATION"
        ]
        for key in apiKeys {
            if let val = inherited[key] { env[key] = val }
        }

        // PATH — use only known safe paths, do NOT inherit the full PATH
        // which may contain entries that trigger macOS TCC permission prompts.
        let home = env["HOME"]!
        let cleanPaths = [
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "\(home)/.local/bin",
            "\(home)/.nvm/current/bin",
            "\(home)/Library/Application Support/Herd/config/nvm/versions/node/v22.21.1/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin"
        ]
        env["PATH"] = cleanPaths.joined(separator: ":")

        return env
    }

    private func execute(_ arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            let pipe = Pipe()

            let binary = findBinary()
            let env = fullEnvironment()
            let envArgs = env.map { "\($0.key)=\($0.value)" }
            // Use /usr/bin/env -i to launch with a completely clean environment,
            // breaking TCC attribution from the parent app bundle
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["-i"] + envArgs + [binary] + arguments
            process.standardOutput = pipe
            process.standardError = pipe
            process.currentDirectoryURL = URL(fileURLWithPath: settings.resolvedWorkingDirectory)

            do {
                try process.run()
                process.waitUntilExit()

                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                if process.terminationStatus == 0 {
                    continuation.resume(returning: output)
                } else {
                    continuation.resume(throwing: CounselorsError.executionFailed(output))
                }
            } catch {
                continuation.resume(throwing: CounselorsError.binaryNotFound(binary))
            }
        }
    }

    private func streamExecute(_ arguments: [String]) -> AsyncStream<RunEvent> {
        AsyncStream { continuation in
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()

            let binary = findBinary()
            let env = self.fullEnvironment()
            let envArgs = env.map { "\($0.key)=\($0.value)" }
            // Use /usr/bin/env -i to launch with a completely clean environment
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["-i"] + envArgs + [binary] + arguments
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe
            process.currentDirectoryURL = URL(fileURLWithPath: self.settings.resolvedWorkingDirectory)

            stdoutPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    continuation.yield(.stdout(str))
                }
            }

            stderrPipe.fileHandleForReading.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    continuation.yield(.stderr(str))
                }
            }

            process.terminationHandler = { proc in
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                continuation.yield(.completed(exitCode: Int(proc.terminationStatus)))
                continuation.finish()
            }

            do {
                try process.run()
                continuation.yield(.started)
            } catch {
                continuation.yield(.error(error.localizedDescription))
                continuation.finish()
            }
        }
    }
}

// MARK: - Events & Errors

enum RunEvent: Sendable {
    case started
    case stdout(String)
    case stderr(String)
    case completed(exitCode: Int)
    case error(String)
}

enum CounselorsError: LocalizedError {
    case binaryNotFound(String)
    case executionFailed(String)
    case parseError(String)

    var errorDescription: String? {
        switch self {
        case .binaryNotFound(let path):
            return "Counselors binary not found at: \(path)"
        case .executionFailed(let output):
            return "Execution failed: \(output)"
        case .parseError(let msg):
            return "Parse error: \(msg)"
        }
    }
}
