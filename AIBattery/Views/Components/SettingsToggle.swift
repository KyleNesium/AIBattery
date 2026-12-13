import SwiftUI

/// A Settings on/off row: a mini switch, then its label.
///
/// A switch rather than a checkbox: the stock macOS checkbox drew as a dark square
/// heavier than the 11pt label beside it, the one piece of the popover that looked
/// like a preferences window. The switch leads so every label starts on one x —
/// SwiftUI's own switch style puts the label first, hence the hand-laid row. The
/// native `Toggle` still carries the label for VoiceOver (`labelsHidden` hides it
/// only visually), and clicking the text toggles, as a checkbox's label did.
struct SettingsToggle: View {
    let label: String
    @Binding var isOn: Bool

    init(_ label: String, isOn: Binding<Bool>) {
        self.label = label
        _isOn = isOn
    }

    var body: some View {
        HStack(spacing: Spacing.gap) {
            Toggle(label, isOn: $isOn)
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
            Text(label)
                .font(Typography.caption)
                .lineLimit(1)
                .fixedSize()
                .contentShape(Rectangle())
                .onTapGesture { isOn.toggle() }
                .accessibilityHidden(true)
        }
    }
}
