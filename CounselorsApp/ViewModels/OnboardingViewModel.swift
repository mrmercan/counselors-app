import Foundation

enum OnboardingStep {
    case checking
    case needsNode
    case ready
    case installing
    case discoveringTools
    case done
    case error
}

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var step: OnboardingStep = .checking
    @Published var installLog: String = ""
    @Published var errorMessage: String = ""
    @Published var discoveredToolCount: Int = 0

    private let service = CounselorsService()

    func checkPrerequisites() {
        step = .checking
        installLog = ""
        errorMessage = ""

        if service.isBinaryAvailable() {
            step = .done
            discoveredToolCount = service.listToolsFromConfig().count
            return
        }

        if service.findNpm() != nil {
            step = .ready
        } else {
            step = .needsNode
        }
    }

    func installCounselors() {
        guard let npmPath = service.findNpm() else {
            errorMessage = "npm not found"
            step = .error
            return
        }

        step = .installing
        installLog = ""
        errorMessage = ""

        Task {
            let success = await runProcess(
                binary: npmPath,
                arguments: ["install", "-g", "counselors"]
            )

            if success {
                installLog += "\n✓ Counselors installed successfully\n"
                await discoverTools()
            } else {
                errorMessage = "Installation failed. Check the log above for details."
                step = .error
            }
        }
    }

    private func discoverTools() async {
        step = .discoveringTools
        installLog += "\nDiscovering available agents...\n"

        do {
            let output = try await service.discoverTools()
            installLog += output
            discoveredToolCount = service.listToolsFromConfig().count
            step = .done
        } catch {
            // discover may fail if no API keys are set yet — that's OK
            discoveredToolCount = service.listToolsFromConfig().count
            step = .done
        }
    }

    private func runProcess(binary: String, arguments: [String]) async -> Bool {
        await withCheckedContinuation { continuation in
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()

            let env = service.fullEnvironment()
            let envArgs = env.map { "\($0.key)=\($0.value)" }
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["-i"] + envArgs + [binary] + arguments
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    Task { @MainActor in
                        self?.installLog += str
                    }
                }
            }

            stderrPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    Task { @MainActor in
                        self?.installLog += str
                    }
                }
            }

            process.terminationHandler = { proc in
                stdoutPipe.fileHandleForReading.readabilityHandler = nil
                stderrPipe.fileHandleForReading.readabilityHandler = nil
                continuation.resume(returning: proc.terminationStatus == 0)
            }

            do {
                try process.run()
            } catch {
                Task { @MainActor in
                    self.installLog += "Failed to start: \(error.localizedDescription)\n"
                }
                continuation.resume(returning: false)
            }
        }
    }
}
