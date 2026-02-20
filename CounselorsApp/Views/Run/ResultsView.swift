import SwiftUI
import LucideIcons

struct ResultsView: View {
    let result: RunResult
    var isSynthesizing: Bool = false
    var synthesisProgress: String = ""
    @State private var selectedTab: ResultTab = .summary
    @State private var selectedToolID: String?
    @State private var showRawMarkdown = false
    @State private var copiedButton: String? = nil
    @Environment(\.colorScheme) var colorScheme

    enum ResultTab: String, CaseIterable {
        case summary = "Summary"
        case tools = "Tool Outputs"
        case costs = "Costs"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header bar
            resultHeader

            Divider()

            // Tab bar
            resultTabBar
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(ThemeColors.surfaceSecondary(for: colorScheme))

            // Content
            switch selectedTab {
            case .summary:
                summaryTab
            case .tools:
                toolOutputsTab
            case .costs:
                costsTab
            }
        }
        .background(ThemeColors.surfaceSecondary(for: colorScheme))
    }

    // MARK: - Header

    private var resultHeader: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Run Complete")
                    .font(.headline)
                Text(result.prompt.prefix(80) + (result.prompt.count > 80 ? "..." : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    LucideIcon.circleCheck(size: 13)
                    Text("\(result.successCount) passed")
                }
                .foregroundStyle(ThemeColors.success(for: colorScheme))
                .font(.caption)
                if result.failureCount > 0 {
                    HStack(spacing: 4) {
                        LucideIcon.circleX(size: 13)
                        Text("\(result.failureCount) failed")
                    }
                    .foregroundStyle(.red)
                    .font(.caption)
                }
            }
        }
        .padding(16)
        .background(ThemeColors.surface(for: colorScheme))
    }

    // MARK: - Tab Bar

    private func tabIcon(for tab: ResultTab) -> LucideIcon {
        switch tab {
        case .summary: return LucideIcon.fileText(size: 14)
        case .tools: return LucideIcon.code(size: 14)
        case .costs: return LucideIcon.dollarSign(size: 14)
        }
    }

    private var resultTabBar: some View {
        HStack(spacing: 0) {
            ForEach(ResultTab.allCases, id: \.self) { tab in
                let isActive = selectedTab == tab
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 6) {
                        tabIcon(for: tab)
                        Text(tab.rawValue)
                            .font(.subheadline)
                            .fontWeight(isActive ? .medium : .regular)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .foregroundStyle(isActive ? .primary : .secondary)
                    .background(
                        isActive
                            ? (colorScheme == .dark
                                ? Color(red: 0.24, green: 0.22, blue: 0.20)
                                : ThemeColors.surfaceElevated(for: colorScheme))
                            : Color.clear
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(
                                isActive ? ThemeColors.border(for: colorScheme) : .clear,
                                lineWidth: 0.5
                            )
                    )
                    .shadow(color: isActive ? .black.opacity(0.04) : .clear, radius: 1.5, y: 1)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(
            colorScheme == .dark
                ? Color(red: 0.14, green: 0.13, blue: 0.12)
                : Color(red: 0.91, green: 0.90, blue: 0.88)
        )
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    // MARK: - Summary

    private var summaryTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Synthesis section (prominent, at top)
                if isSynthesizing {
                    synthesisLoadingView
                } else if !result.synthesis.isEmpty {
                    synthesisReportView
                }

                if !result.summary.isEmpty {
                    MarkdownTextView(content: result.summary)
                }

                ForEach(result.toolReports) { report in
                    toolReportCard(report)
                }
            }
            .padding(16)
        }
    }

    private var synthesisLoadingView: some View {
        HStack(spacing: 12) {
            ProgressView()
                .controlSize(.small)
            Text(synthesisProgress)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(20)
        .background(ThemeColors.surfaceElevated(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(ThemeColors.border(for: colorScheme), lineWidth: 0.5)
        )
    }

    private var synthesisReportView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                LucideIcon.cpu(size: 16)
                    .foregroundStyle(.tint)
                Text("AI Synthesis")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                HStack(spacing: 0) {
                    outputActionButton(
                        icon: copiedButton == "synth-md" ? LucideIcon.circleCheck(size: 13) : LucideIcon.copy(size: 13),
                        label: copiedButton == "synth-md" ? "Copied!" : "Copy MD",
                        isActive: false,
                        tint: copiedButton == "synth-md" ? ThemeColors.success(for: colorScheme) : nil
                    ) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(result.synthesis, forType: .string)
                        copiedButton = "synth-md"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedButton = nil }
                    }

                    outputActionButton(
                        icon: copiedButton == "synth-plain" ? LucideIcon.circleCheck(size: 13) : LucideIcon.fileText(size: 13),
                        label: copiedButton == "synth-plain" ? "Copied!" : "Copy Text",
                        isActive: false,
                        tint: copiedButton == "synth-plain" ? ThemeColors.success(for: colorScheme) : nil
                    ) {
                        let plain = stripMarkdown(result.synthesis)
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(plain, forType: .string)
                        copiedButton = "synth-plain"
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedButton = nil }
                    }
                }
                .padding(2)
                .background(
                    colorScheme == .dark
                        ? Color(red: 0.14, green: 0.13, blue: 0.12)
                        : Color(red: 0.91, green: 0.90, blue: 0.88)
                )
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }

            RenderedMarkdownView(content: result.synthesis)
        }
        .padding(16)
        .background(ThemeColors.surfaceElevated(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.accentColor.opacity(0.3), lineWidth: 1)
        )
    }

    private func toolReportCard(_ report: ToolReport) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                AdapterIcon(adapter: adapterForTool(report.toolID), size: 24)
                Text(report.toolID)
                    .font(.headline)
                Spacer()
                StatusBadge(status: report.status)
            }

            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    LucideIcon.clock(size: 13)
                    Text(formatDuration(report.duration))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    LucideIcon.type(size: 13)
                    Text("\(report.wordCount) words")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                if let cost = report.cost {
                    HStack(spacing: 4) {
                        LucideIcon.dollarSign(size: 13)
                        Text(String(format: "$%.4f", cost))
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .cardStyle(colorScheme)
    }

    // MARK: - Tool Outputs

    private var toolOutputsTab: some View {
        HSplitView {
            // Tool list
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(result.toolReports) { report in
                        let isSelected = selectedToolID == report.toolID
                        Button {
                            selectedToolID = report.toolID
                        } label: {
                            HStack(spacing: 8) {
                                AdapterIcon(adapter: adapterForTool(report.toolID), size: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(report.toolID)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .lineLimit(1)
                                    StatusBadge(status: report.status)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                isSelected
                                    ? (colorScheme == .dark ? Color(red: 0.22, green: 0.20, blue: 0.19) : Color(red: 0.90, green: 0.89, blue: 0.87))
                                    : Color.clear
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
            }
            .background(ThemeColors.surface(for: colorScheme))
            .frame(minWidth: 200, maxWidth: 240)

            // Output
            if let toolID = selectedToolID,
               let report = result.toolReports.first(where: { $0.toolID == toolID }) {
                VStack(alignment: .leading, spacing: 0) {
                    // Header with tool name and actions
                    HStack(spacing: 10) {
                        AdapterIcon(adapter: adapterForTool(report.toolID), size: 22)
                        Text(report.toolID)
                            .font(.headline)

                        Spacer()

                        // View mode + copy actions in a unified bar
                        outputActionBar(report: report)
                    }
                    .padding(12)
                    .background(ThemeColors.surface(for: colorScheme))

                    Divider()

                    if report.output.isEmpty {
                        VStack {
                            Spacer()
                            Text("No output")
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .frame(maxWidth: .infinity)
                        .background(ThemeColors.surfaceSecondary(for: colorScheme))
                    } else if showRawMarkdown {
                        RawOutputView(text: report.output)
                    } else {
                        RenderedMarkdownView(content: report.output)
                    }
                }
                .background(ThemeColors.surfaceSecondary(for: colorScheme))
            } else {
                VStack {
                    Spacer()
                    Text("Select a tool to view its output")
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .background(ThemeColors.surfaceSecondary(for: colorScheme))
            }
        }
    }

    // MARK: - Output Action Bar

    private func outputActionBar(report: ToolReport) -> some View {
        HStack(spacing: 0) {
            // Rendered view
            outputActionButton(
                icon: LucideIcon.fileText(size: 13),
                label: "Rendered",
                isActive: !showRawMarkdown
            ) {
                showRawMarkdown = false
            }

            // Raw markdown view
            outputActionButton(
                icon: LucideIcon.code(size: 13),
                label: "Source",
                isActive: showRawMarkdown
            ) {
                showRawMarkdown = true
            }

            // Separator
            Rectangle()
                .fill(ThemeColors.border(for: colorScheme))
                .frame(width: 0.5, height: 18)
                .padding(.horizontal, 4)

            // Copy markdown
            outputActionButton(
                icon: copiedButton == "md" ? LucideIcon.circleCheck(size: 13) : LucideIcon.copy(size: 13),
                label: copiedButton == "md" ? "Copied!" : "Copy MD",
                isActive: false,
                tint: copiedButton == "md" ? ThemeColors.success(for: colorScheme) : nil
            ) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(report.output, forType: .string)
                copiedButton = "md"
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedButton = nil }
            }

            // Copy plain text
            outputActionButton(
                icon: copiedButton == "plain" ? LucideIcon.circleCheck(size: 13) : LucideIcon.fileText(size: 13),
                label: copiedButton == "plain" ? "Copied!" : "Copy Text",
                isActive: false,
                tint: copiedButton == "plain" ? ThemeColors.success(for: colorScheme) : nil
            ) {
                let plain = stripMarkdown(report.output)
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(plain, forType: .string)
                copiedButton = "plain"
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedButton = nil }
            }
        }
        .padding(3)
        .background(
            colorScheme == .dark
                ? Color(red: 0.14, green: 0.13, blue: 0.12)
                : Color(red: 0.91, green: 0.90, blue: 0.88)
        )
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func outputActionButton(
        icon: LucideIcon,
        label: String,
        isActive: Bool,
        tint: Color? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                icon
                Text(label)
                    .font(.caption)
                    .fontWeight(isActive ? .medium : .regular)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(tint ?? (isActive ? .primary : .secondary))
            .background(
                isActive
                    ? (colorScheme == .dark
                        ? Color(red: 0.24, green: 0.22, blue: 0.20)
                        : ThemeColors.surfaceElevated(for: colorScheme))
                    : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(isActive ? ThemeColors.border(for: colorScheme) : .clear, lineWidth: 0.5)
            )
            .shadow(color: isActive ? .black.opacity(0.04) : .clear, radius: 1.5, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Costs

    private var costsTab: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Cost Breakdown")
                    .font(.title3)
                    .fontWeight(.semibold)

                let reportsWithCost = result.toolReports.filter { $0.cost != nil }

                if reportsWithCost.isEmpty {
                    Text("No cost data available for this run")
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 40)
                        .frame(maxWidth: .infinity)
                } else {
                    // Table header
                    HStack {
                        Text("Tool").fontWeight(.semibold).frame(width: 200, alignment: .leading)
                        Text("Duration").fontWeight(.semibold).frame(width: 100, alignment: .trailing)
                        Text("Words").fontWeight(.semibold).frame(width: 80, alignment: .trailing)
                        Text("Cost").fontWeight(.semibold).frame(width: 100, alignment: .trailing)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)

                    Divider()

                    ForEach(result.toolReports) { report in
                        HStack {
                            HStack(spacing: 8) {
                                AdapterIcon(adapter: adapterForTool(report.toolID), size: 18)
                                Text(report.toolID)
                            }
                            .frame(width: 200, alignment: .leading)

                            Text(formatDuration(report.duration))
                                .frame(width: 100, alignment: .trailing)

                            Text("\(report.wordCount)")
                                .frame(width: 80, alignment: .trailing)

                            Text(report.cost.map { String(format: "$%.4f", $0) } ?? "-")
                                .frame(width: 100, alignment: .trailing)
                        }
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                    }

                    Divider()

                    HStack {
                        Text("Total")
                            .fontWeight(.semibold)
                            .frame(width: 200, alignment: .leading)
                        Spacer()
                        Text(String(format: "$%.4f", result.totalCost))
                            .fontWeight(.semibold)
                            .frame(width: 100, alignment: .trailing)
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                }
            }
            .padding(16)
        }
    }

    // MARK: - Helpers

    private func adapterForTool(_ toolID: String) -> String {
        if toolID.contains("claude") { return "claude" }
        if toolID.contains("codex") { return "codex" }
        if toolID.contains("gemini") { return "gemini" }
        if toolID.contains("amp") { return "amp" }
        return "custom"
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        }
        return "\(seconds)s"
    }

    private func stripMarkdown(_ text: String) -> String {
        var result = text
        // Remove headers
        result = result.replacingOccurrences(of: "^#{1,6}\\s+", with: "", options: .regularExpression, range: nil)
        // Remove bold/italic
        result = result.replacingOccurrences(of: "\\*{1,3}([^*]+)\\*{1,3}", with: "$1", options: .regularExpression)
        result = result.replacingOccurrences(of: "_{1,3}([^_]+)_{1,3}", with: "$1", options: .regularExpression)
        // Remove inline code
        result = result.replacingOccurrences(of: "`([^`]+)`", with: "$1", options: .regularExpression)
        // Remove links [text](url) -> text
        result = result.replacingOccurrences(of: "\\[([^\\]]+)\\]\\([^)]+\\)", with: "$1", options: .regularExpression)
        // Remove images
        result = result.replacingOccurrences(of: "!\\[([^\\]]*)\\]\\([^)]+\\)", with: "$1", options: .regularExpression)
        // Remove horizontal rules
        result = result.replacingOccurrences(of: "---+", with: "", options: .regularExpression)
        // Remove list markers (line by line)
        result = result.components(separatedBy: "\n").map { line in
            var l = line
            l = l.replacingOccurrences(of: "^\\s*[-*+]\\s+", with: "", options: .regularExpression)
            l = l.replacingOccurrences(of: "^\\s*\\d+\\.\\s+", with: "", options: .regularExpression)
            return l
        }.joined(separator: "\n")
        return result
    }
}

// MARK: - Rendered Markdown View

struct RenderedMarkdownView: View {
    let content: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(parseBlocks().enumerated()), id: \.offset) { _, block in
                    renderBlock(block)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
    }

    // MARK: - Block Types

    private enum MarkdownBlock {
        case heading(level: Int, text: String)
        case paragraph(text: String)
        case listItem(text: String, indent: Int)
        case codeBlock(code: String, language: String?)
        case horizontalRule
        case empty
    }

    // MARK: - Parser

    private func parseBlocks() -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        let lines = content.components(separatedBy: "\n")
        var i = 0

        while i < lines.count {
            let line = lines[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Empty line
            if trimmed.isEmpty {
                blocks.append(.empty)
                i += 1
                continue
            }

            // Horizontal rule
            if trimmed.range(of: "^-{3,}$", options: .regularExpression) != nil ||
               trimmed.range(of: "^\\*{3,}$", options: .regularExpression) != nil {
                blocks.append(.horizontalRule)
                i += 1
                continue
            }

            // Code block
            if trimmed.hasPrefix("```") {
                let lang = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                var codeLines: [String] = []
                i += 1
                while i < lines.count && !lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    codeLines.append(lines[i])
                    i += 1
                }
                i += 1 // skip closing ```
                blocks.append(.codeBlock(code: codeLines.joined(separator: "\n"), language: lang.isEmpty ? nil : lang))
                continue
            }

            // Heading
            if let match = trimmed.range(of: "^(#{1,6})\\s+(.+)$", options: .regularExpression) {
                let fullMatch = String(trimmed[match])
                let hashCount = fullMatch.prefix(while: { $0 == "#" }).count
                let text = String(fullMatch.drop(while: { $0 == "#" })).trimmingCharacters(in: .whitespaces)
                blocks.append(.heading(level: hashCount, text: text))
                i += 1
                continue
            }

            // List item
            if let match = trimmed.range(of: "^(\\s*[-*+]|\\s*\\d+\\.)\\s+(.+)$", options: .regularExpression) {
                let _ = match
                let leadingSpaces = line.prefix(while: { $0 == " " || $0 == "\t" }).count
                let indent = leadingSpaces / 2
                var text = trimmed
                // Remove list marker
                text = text.replacingOccurrences(of: "^\\s*[-*+]\\s+", with: "", options: .regularExpression)
                text = text.replacingOccurrences(of: "^\\s*\\d+\\.\\s+", with: "", options: .regularExpression)
                blocks.append(.listItem(text: text, indent: indent))
                i += 1
                continue
            }

            // Paragraph (collect consecutive non-empty lines)
            var paraLines: [String] = []
            while i < lines.count {
                let l = lines[i].trimmingCharacters(in: .whitespaces)
                if l.isEmpty || l.hasPrefix("#") || l.hasPrefix("```") || l.hasPrefix("---") || l.hasPrefix("***") {
                    break
                }
                if l.range(of: "^\\s*[-*+]\\s+", options: .regularExpression) != nil ||
                   l.range(of: "^\\s*\\d+\\.\\s+", options: .regularExpression) != nil {
                    break
                }
                paraLines.append(l)
                i += 1
            }
            if !paraLines.isEmpty {
                blocks.append(.paragraph(text: paraLines.joined(separator: " ")))
            }
        }

        return blocks
    }

    // MARK: - Renderers

    @ViewBuilder
    private func renderBlock(_ block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let level, let text):
            renderInlineMarkdown(text)
                .font(fontForHeading(level))
                .fontWeight(.bold)
                .padding(.top, level <= 2 ? 16 : 10)
                .padding(.bottom, 4)

        case .paragraph(let text):
            renderInlineMarkdown(text)
                .font(.body)
                .lineSpacing(4)
                .padding(.vertical, 4)

        case .listItem(let text, let indent):
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("•")
                    .foregroundStyle(.secondary)
                renderInlineMarkdown(text)
                    .font(.body)
                    .lineSpacing(3)
            }
            .padding(.leading, CGFloat(indent) * 16 + 8)
            .padding(.vertical, 2)

        case .codeBlock(let code, let language):
            VStack(alignment: .leading, spacing: 0) {
                if let lang = language {
                    Text(lang)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(ThemeColors.border(for: colorScheme).opacity(0.5))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(code)
                        .font(.system(.callout, design: .monospaced))
                        .padding(10)
                }
            }
            .background(ThemeColors.codeBackground(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(ThemeColors.border(for: colorScheme), lineWidth: 1)
            )
            .padding(.vertical, 6)

        case .horizontalRule:
            Divider()
                .padding(.vertical, 8)

        case .empty:
            Spacer()
                .frame(height: 4)
        }
    }

    private func renderInlineMarkdown(_ text: String) -> Text {
        // Process bold, italic, inline code, links
        var result = Text("")
        var remaining = text

        while !remaining.isEmpty {
            // Bold: **text** or __text__
            if let range = remaining.range(of: "\\*\\*(.+?)\\*\\*", options: .regularExpression) {
                let before = String(remaining[remaining.startIndex..<range.lowerBound])
                if !before.isEmpty { result = result + Text(before) }
                let inner = String(remaining[range]).dropFirst(2).dropLast(2)
                result = result + Text(String(inner)).bold()
                remaining = String(remaining[range.upperBound...])
                continue
            }

            // Italic: *text* or _text_
            if let range = remaining.range(of: "(?<![*])\\*(?![*])(.+?)(?<![*])\\*(?![*])", options: .regularExpression) {
                let before = String(remaining[remaining.startIndex..<range.lowerBound])
                if !before.isEmpty { result = result + Text(before) }
                let inner = String(remaining[range]).dropFirst(1).dropLast(1)
                result = result + Text(String(inner)).italic()
                remaining = String(remaining[range.upperBound...])
                continue
            }

            // Inline code: `text`
            if let range = remaining.range(of: "`([^`]+)`", options: .regularExpression) {
                let before = String(remaining[remaining.startIndex..<range.lowerBound])
                if !before.isEmpty { result = result + Text(before) }
                let inner = String(remaining[range]).dropFirst(1).dropLast(1)
                result = result + Text(String(inner))
                    .font(.system(.callout, design: .monospaced))
                    .foregroundColor(colorScheme == .dark ? .orange : .purple)
                remaining = String(remaining[range.upperBound...])
                continue
            }

            // Link: [text](url)
            if let range = remaining.range(of: "\\[([^\\]]+)\\]\\([^)]+\\)", options: .regularExpression) {
                let before = String(remaining[remaining.startIndex..<range.lowerBound])
                if !before.isEmpty { result = result + Text(before) }
                let full = String(remaining[range])
                if let linkText = full.range(of: "(?<=\\[)[^\\]]+(?=\\])", options: .regularExpression) {
                    result = result + Text(String(full[linkText]))
                        .foregroundColor(.blue)
                        .underline()
                }
                remaining = String(remaining[range.upperBound...])
                continue
            }

            // No more patterns, add the rest
            result = result + Text(remaining)
            break
        }

        return result
    }

    private func fontForHeading(_ level: Int) -> Font {
        switch level {
        case 1: return .title
        case 2: return .title2
        case 3: return .title3
        default: return .headline
        }
    }
}
