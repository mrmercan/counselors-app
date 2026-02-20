import SwiftUI
import LucideIcons

struct OnboardingView: View {
    @StateObject private var viewModel = OnboardingViewModel()
    @Environment(\.colorScheme) var colorScheme
    var onComplete: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 24) {
                // App icon + title
                VStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 80, height: 80)

                    Text("Welcome to Counselors")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Fan out prompts to multiple AI agents in parallel")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                // Step content
                stepContent
                    .frame(maxWidth: 480)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemeColors.background(for: colorScheme))
        .onAppear {
            viewModel.checkPrerequisites()
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.step {
        case .checking:
            checkingView
        case .needsNode:
            needsNodeView
        case .ready:
            readyView
        case .installing:
            installingView
        case .discoveringTools:
            discoveringView
        case .done:
            doneView
        case .error:
            errorView
        }
    }

    // MARK: - Step Views

    private var checkingView: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
            Text("Checking your setup...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(32)
    }

    private var needsNodeView: some View {
        VStack(spacing: 16) {
            LucideIcon.globe(size: 40)
                .foregroundStyle(.orange)

            Text("Node.js Required")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Counselors CLI requires Node.js (npm) to install. Please install Node.js first, then come back.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                Button {
                    if let url = URL(string: "https://nodejs.org") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 6) {
                        LucideIcon.externalLink(size: 14)
                        Text("Download Node.js")
                    }
                }
                .buttonStyle(AppButtonStyle())

                Button {
                    viewModel.checkPrerequisites()
                } label: {
                    HStack(spacing: 6) {
                        LucideIcon.refreshCw(size: 14)
                        Text("Check Again")
                    }
                }
                .buttonStyle(AppButtonStyle(role: .cancel))
            }
        }
        .padding(32)
        .cardStyle(colorScheme)
    }

    private var readyView: some View {
        VStack(spacing: 16) {
            LucideIcon.download(size: 40)
                .foregroundStyle(.blue)

            Text("Install Counselors CLI")
                .font(.title3)
                .fontWeight(.semibold)

            Text("The Counselors CLI tool needs to be installed on your system. This will run `npm install -g counselors`.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                viewModel.installCounselors()
            } label: {
                HStack(spacing: 6) {
                    LucideIcon.packageIcon(size: 14)
                    Text("Install Counselors")
                }
            }
            .buttonStyle(AppButtonStyle())
        }
        .padding(32)
        .cardStyle(colorScheme)
    }

    private var installingView: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Installing Counselors CLI...")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            if !viewModel.installLog.isEmpty {
                RawOutputView(text: viewModel.installLog)
                    .frame(maxHeight: 200)
            }
        }
        .padding(24)
        .cardStyle(colorScheme)
    }

    private var discoveringView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("Discovering available agents...")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }

            if !viewModel.installLog.isEmpty {
                RawOutputView(text: viewModel.installLog)
                    .frame(maxHeight: 200)
            }
        }
        .padding(24)
        .cardStyle(colorScheme)
    }

    private var doneView: some View {
        VStack(spacing: 16) {
            LucideIcon.circleCheck(size: 40)
                .foregroundStyle(ThemeColors.success(for: colorScheme))

            Text("You're All Set!")
                .font(.title3)
                .fontWeight(.semibold)

            if viewModel.discoveredToolCount > 0 {
                Text("\(viewModel.discoveredToolCount) agent\(viewModel.discoveredToolCount == 1 ? "" : "s") configured and ready to use.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Counselors is installed. You can configure agents in Settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                onComplete()
            } label: {
                HStack(spacing: 6) {
                    LucideIcon.play(size: 14)
                    Text("Get Started")
                }
            }
            .buttonStyle(AppButtonStyle())
        }
        .padding(32)
        .cardStyle(colorScheme)
    }

    private var errorView: some View {
        VStack(spacing: 16) {
            LucideIcon.alertTriangle(size: 40)
                .foregroundStyle(.red)

            Text("Installation Failed")
                .font(.title3)
                .fontWeight(.semibold)

            if !viewModel.errorMessage.isEmpty {
                Text(viewModel.errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if !viewModel.installLog.isEmpty {
                RawOutputView(text: viewModel.installLog)
                    .frame(maxHeight: 200)
            }

            Button {
                viewModel.checkPrerequisites()
            } label: {
                HStack(spacing: 6) {
                    LucideIcon.refreshCw(size: 14)
                    Text("Try Again")
                }
            }
            .buttonStyle(AppButtonStyle())
        }
        .padding(24)
        .cardStyle(colorScheme)
    }
}
