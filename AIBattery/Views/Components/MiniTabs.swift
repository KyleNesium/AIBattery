import SwiftUI

/// A compact segmented choice in the popover's own tab style — the small sibling of the
/// metric tabs under the header.
///
/// It replaces a stock segmented `Picker` scaled to 80%: the scaled control kept its
/// full-size layout frame, so it overhung the section's right edge, and its bezel was
/// the only native chrome in a popover whose other tabs are drawn here.
///
/// `prominent` draws it at the metric tabs' own size (caption, `Spacing.small` padding)
/// for a choice that heads its screen, such as the sign-in provider.
struct MiniTabs: View {
    let options: [String]
    @Binding var selection: String
    var prominent = false
    @State private var hovered: String?

    var body: some View {
        HStack(spacing: Spacing.tight) {
            ForEach(options, id: \.self) { option in
                let isSelected = option == selection
                Button {
                    withAnimation(MotionConstants.snappy) { selection = option }
                } label: {
                    Text(option)
                        .font(prominent ? Typography.caption : Typography.tinyLabel)
                        .foregroundStyle(isSelected ? .primary : ThemeColors.secondaryLabel)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, prominent ? Spacing.small : Spacing.tight)
                        .background(
                            // The metric tabs' selected tile: the same fill and soft shadow.
                            RoundedRectangle(cornerRadius: Layout.tabCornerRadius)
                                .fill(isSelected ? ThemeColors.surfaceLevel2 : hovered == option ? ThemeColors.hoverFill : .clear)
                                .shadow(color: isSelected ? ThemeColors.shadowColor.opacity(ThemeColors.shadowOpacity) : .clear, radius: Layout.shadowSmall, y: 0.5)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: Layout.tabCornerRadius))
                }
                .buttonStyle(.plain)
                // Only the tab that owns the hover may clear it: sliding across, the
                // old tab's exit can land after the new tab's entry.
                .onHover { inside in
                    if inside { hovered = option } else if hovered == option { hovered = nil }
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
    }
}
