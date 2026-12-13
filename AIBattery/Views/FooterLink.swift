import SwiftUI

/// Footer link button with hover underline effect.
///
/// Icon (or a custom leading view) plus a label — secondary at rest, primary and
/// underlined on hover or keyboard focus. Links that open the browser say so in their
/// tooltip and accessibility hint, not with a trailing arrow.
struct FooterLink<Leading: View>: View {
    let icon: String?
    let label: String
    var tooltip: String = ""
    var accessibilityLabel: String?
    var accessibilityHint: String = "Opens in browser"
    let action: () -> Void
    let leading: () -> Leading

    @State private var isHovered = false
    @FocusState private var isFocused: Bool

    init(
        icon: String? = nil,
        label: String,
        tooltip: String = "",
        accessibilityLabel: String? = nil,
        accessibilityHint: String = "Opens in browser",
        action: @escaping () -> Void,
        @ViewBuilder leading: @escaping () -> Leading = { EmptyView() }
    ) {
        self.icon = icon
        self.label = label
        self.tooltip = tooltip
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityHint = accessibilityHint
        self.action = action
        self.leading = leading
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.tight) {
                if Leading.self != EmptyView.self {
                    leading()
                } else if let icon {
                    Image(systemName: icon)
                        .font(Typography.monoTiny)
                }
                Text(label)
                    .font(Typography.tinyLabel)
                    .underline(isHovered || isFocused)
            }
            .fixedSize()
        }
        .buttonStyle(.plain)
        .foregroundStyle(isHovered || isFocused ? .primary : .secondary)
        .focused($isFocused)
        .onHover { isHovered = $0 }
        .help(tooltip)
        .accessibilityLabel(accessibilityLabel ?? label)
        .accessibilityHint(accessibilityHint)
    }
}
