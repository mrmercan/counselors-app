# Counselors App

A native macOS interface for the [Counselors CLI](https://github.com/aarondfrancis/counselors) by Aaron Francis.

Fan out prompts to multiple AI agents in parallel and compare their outputs side by side.

## Features

- **Multi-agent runs** — Send the same prompt to Claude, Codex, Gemini, and more simultaneously
- **AI Synthesis** — Automatically synthesize all agent outputs into a unified report
- **Agent groups** — Organize agents into reusable groups for quick selection
- **Run history** — Browse past runs with full output and synthesis reports
- **Agent management** — Discover, test, rename, and remove agents from the GUI
- **Dark mode** — Warm earth-tone theme with full light/dark support
- **Onboarding** — Automatic Counselors CLI installation for new users

## Requirements

- macOS 15.0 (Sequoia) or later
- Apple Silicon (arm64)
- [Node.js](https://nodejs.org) (for installing the Counselors CLI)

## Installation

### Download

[**Download Counselors-v1.0.0.dmg**](https://github.com/mrmercan/counselors-app/releases/latest/download/Counselors-v1.0.0.dmg)

Open the DMG and drag **Counselors** to your Applications folder.

> **Note:** Since the app is not signed with an Apple Developer certificate, macOS may show a "damaged" warning. To fix this, run after dragging to Applications:
> ```bash
> xattr -cr /Applications/CounselorsApp.app
> ```
> Then open the app normally.

### From Source

```bash
git clone https://github.com/mrmercan/counselors-app.git
cd counselors-app
./build.sh
open CounselorsApp.app
```

The build script compiles the project using Swift Package Manager and assembles the `.app` bundle.

### First Launch

If the Counselors CLI is not installed, the app will guide you through the setup:

1. Install Node.js if needed
2. Click "Install Counselors" to run `npm install -g counselors`
3. The app automatically discovers available agents
4. Click "Get Started"

## Usage

1. **New Run** — Write a prompt, select agents (or pick a group), and click Run
2. **Results** — View each agent's output side by side, plus an AI synthesis report
3. **History** — Revisit past runs and their synthesis reports
4. **Tools** — Manage agents and create/edit groups
5. **Settings** — Configure defaults (timeout, parallelism, synthesis agent, paths)

## Project Structure

```
CounselorsApp/
├── CounselorsApp.swift       # App entry point
├── Views/                    # SwiftUI views
│   ├── ContentView.swift     # Main layout with sidebar
│   ├── Dashboard/            # Dashboard overview
│   ├── Run/                  # New run & results
│   ├── Tools/                # Agent & group management
│   ├── Settings/             # App settings
│   ├── OnboardingView.swift  # First-launch setup
│   └── AboutView.swift       # About window
├── ViewModels/               # View models
├── Models/                   # Data models
├── Services/                 # CLI service & config
├── Components/               # Reusable UI components
└── Extensions/               # Theme colors & utilities
```

## Tech Stack

- Swift 6 + SwiftUI
- Swift Package Manager (no Xcode project)
- [LucideIcons](https://github.com/JakubMazur/lucide-icons-swift) for iconography
- Targets macOS 15.0+

## Credits

- **Counselors CLI** by [Aaron Francis](https://x.com/aarondfrancis) — the core engine that powers this app
- **Counselors App** by [Mehmet Mercan](https://x.com/mrmercan) — native macOS GUI

## License

MIT
