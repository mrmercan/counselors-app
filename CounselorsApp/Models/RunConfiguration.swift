import Foundation

struct RunConfiguration: Sendable {
    var prompt: String = ""
    var promptFilePath: String? = nil
    var selectedToolIDs: Set<String> = []
    var selectedGroupID: String? = nil
    var contextPaths: [String] = []
    var useGitDiff: Bool = false
    var readOnlyMode: ReadOnlyMode = .bestEffort
    var dryRun: Bool = false
    var outputDir: String? = nil
    /// nil = use default from settings, "" = explicitly disabled, "tool-id" = specific override
    var synthesisAgentID: String? = nil

    var cliArguments: [String] {
        var args = ["run"]

        if let filePath = promptFilePath {
            args += ["-f", filePath]
        } else {
            args.append(prompt)
        }

        if let group = selectedGroupID {
            // Group already defines which agents to run, don't also pass -t
            args += ["-g", group]
        } else if !selectedToolIDs.isEmpty {
            args += ["-t", selectedToolIDs.sorted().joined(separator: ",")]
        }

        if useGitDiff {
            args += ["--context", "."]
        } else if !contextPaths.isEmpty {
            for path in contextPaths {
                args += ["--context", path]
            }
        }

        args += ["--read-only", readOnlyMode.cliValue]

        if dryRun {
            args.append("--dry-run")
        }

        args.append("--json")

        if let dir = outputDir {
            args += ["-o", dir]
        }

        return args
    }
}

enum ReadOnlyMode: String, CaseIterable, Sendable {
    case strict = "Strict"
    case bestEffort = "Best Effort"
    case off = "Off"

    var cliValue: String {
        switch self {
        case .strict: return "strict"
        case .bestEffort: return "best-effort"
        case .off: return "off"
        }
    }
}
