import SwiftUI

@main
struct CounselorsApp: App {
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var settings = AppSettings.shared
    @State private var needsOnboarding: Bool? = nil

    var body: some Scene {
        WindowGroup {
            Group {
                if let needsOnboarding {
                    if needsOnboarding {
                        OnboardingView {
                            self.needsOnboarding = false
                        }
                    } else {
                        ContentView()
                    }
                } else {
                    Color.clear
                }
            }
            .environmentObject(themeManager)
            .environmentObject(settings)
            .preferredColorScheme(themeManager.currentTheme.colorScheme)
            .frame(minWidth: 960, minHeight: 640)
            .onAppear {
                if needsOnboarding == nil {
                    let service = CounselorsService()
                    needsOnboarding = !service.isBinaryAvailable()
                }
            }
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .appInfo) {
                Button("About Counselors") {
                    NSApp.orderFrontStandardAboutPanel(options: [:])
                    // Show our custom about window instead
                    AboutWindowController.shared.showWindow()
                }
            }
            CommandGroup(replacing: .appSettings) {
                Button("Settings...") {
                    NavigationState.shared.selectedItem = .settings
                    NSApp.activate(ignoringOtherApps: true)
                    if let window = NSApp.windows.first(where: { $0.isVisible && !$0.title.contains("About") }) {
                        window.makeKeyAndOrderFront(nil)
                    }
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

// MARK: - About Window Controller

@MainActor
final class AboutWindowController {
    static let shared = AboutWindowController()
    private var window: NSWindow?

    func showWindow() {
        if let window, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            return
        }

        let aboutView = AboutView()
            .preferredColorScheme(ThemeManager.shared.currentTheme.colorScheme)

        let hostingView = NSHostingView(rootView: aboutView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 380, height: 420)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 420),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "About Counselors"
        window.contentView = hostingView
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)

        self.window = window
    }
}
