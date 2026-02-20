import SwiftUI

// MARK: - Settings Input Theme

enum SettingsInputStyle {
    @MainActor static func inputBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.14, green: 0.13, blue: 0.12)
            : Color(red: 0.99, green: 0.98, blue: 0.97)
    }

    @MainActor static func inputBorder(for scheme: ColorScheme) -> Color {
        ThemeColors.border(for: scheme)
    }

    static let borderWidth: CGFloat = 0.5
    static let cornerRadius: CGFloat = 6
}

// MARK: - Number Field

struct SettingsNumberField: View {
    @Binding var value: Int
    var width: CGFloat = 56
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        TextField("", value: $value, format: .number)
            .font(.system(.body, design: .monospaced))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(width: width)
            .background(SettingsInputStyle.inputBackground(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: SettingsInputStyle.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SettingsInputStyle.cornerRadius, style: .continuous)
                    .stroke(SettingsInputStyle.inputBorder(for: colorScheme), lineWidth: SettingsInputStyle.borderWidth)
            )
            .textFieldStyle(.plain)
    }
}

// MARK: - Text Field

struct SettingsTextField: View {
    @Binding var text: String
    var width: CGFloat? = nil
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        TextField("", text: $text)
            .font(.system(.subheadline, design: .monospaced))
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: width)
            .background(SettingsInputStyle.inputBackground(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: SettingsInputStyle.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SettingsInputStyle.cornerRadius, style: .continuous)
                    .stroke(SettingsInputStyle.inputBorder(for: colorScheme), lineWidth: SettingsInputStyle.borderWidth)
            )
            .textFieldStyle(.plain)
    }
}

// MARK: - Dropdown

struct SettingsDropdown: View {
    @Binding var selection: String
    let options: [(value: String, label: String)]
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Menu {
            ForEach(options, id: \.value) { option in
                Button {
                    selection = option.value
                } label: {
                    HStack {
                        Text(option.label)
                        if selection == option.value {
                            Spacer()
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text(options.first(where: { $0.value == selection })?.label ?? "")
                    .font(.subheadline)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(SettingsInputStyle.inputBackground(for: colorScheme))
            .clipShape(RoundedRectangle(cornerRadius: SettingsInputStyle.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: SettingsInputStyle.cornerRadius, style: .continuous)
                    .stroke(SettingsInputStyle.inputBorder(for: colorScheme), lineWidth: SettingsInputStyle.borderWidth)
            )
        }
        .buttonStyle(.plain)
    }
}
