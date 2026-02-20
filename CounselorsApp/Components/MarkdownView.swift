import SwiftUI
import LucideIcons

struct MarkdownTextView: View {
    let content: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ScrollView {
            Text(LocalizedStringKey(content))
                .textSelection(.enabled)
                .font(.system(.body, design: .default))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
    }
}

struct CodeBlockView: View {
    let code: String
    let language: String?
    @Environment(\.colorScheme) var colorScheme
    @State private var isCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let language {
                HStack {
                    Text(language)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    copyButton
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(ThemeColors.border(for: colorScheme).opacity(0.5))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(12)
            }
        }
        .background(ThemeColors.surface(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(ThemeColors.border(for: colorScheme), lineWidth: 1)
        )
    }

    private var copyButton: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(code, forType: .string)
            isCopied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                isCopied = false
            }
        } label: {
            if isCopied {
                LucideIcon.circleCheck(size: 12)
                    .foregroundStyle(ThemeColors.success(for: colorScheme))
            } else {
                LucideIcon.copy(size: 12)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
    }
}

struct RawOutputView: View {
    let text: String
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        ScrollView {
            Text(text.stripAnsi())
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .background(ThemeColors.surface(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
