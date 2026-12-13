import SwiftUI

// MARK: - Error

struct PopoverErrorView: View {
    let message: String
    let onRetry: () -> Void
    @State private var retryHovered = false

    var body: some View {
        VStack(spacing: Spacing.section) {
            Image(systemName: "exclamationmark.triangle")
                .font(Typography.stateIcon)
                .foregroundStyle(ThemeColors.caution)
                .accessibilityHidden(true)
            Text(message)
                .font(Typography.caption)
                .foregroundStyle(ThemeColors.secondaryLabel)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                // The container is a fixed height, so a long provider error truncates
                // at three lines. Without these the user could neither read the rest nor
                // copy it into a bug report.
                .textSelection(.enabled)
                .help(message)
                .copyable(message)
            Button(action: onRetry) {
                HStack(spacing: Spacing.inner) {
                    Image(systemName: "arrow.clockwise")
                        .font(Typography.monoTiny)
                        .accessibilityHidden(true)
                    Text("Retry")
                        .font(Typography.caption)
                        .underline(retryHovered)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(ThemeColors.action)
            .onHover { retryHovered = $0 }
            .accessibilityLabel("Retry")
            .accessibilityHint("Retry loading usage data")
            .help("Retry loading usage data")
        }
        .padding(.horizontal, Spacing.sectionHorizontal)
        .frame(maxWidth: .infinity)
        .frame(height: Layout.stateHeightError)
    }
}

// MARK: - Empty

struct PopoverEmptyView: View {
    var provider: AIProvider = .claude

    private var toolName: String { provider == .codex ? "Codex" : "Claude Code" }

    var body: some View {
        VStack(spacing: Spacing.inner) {
            Image(systemName: "tray")
                .font(Typography.stateIcon)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .accessibilityHidden(true)
            Text("No \(toolName) data found")
                .font(Typography.caption)
                .foregroundStyle(ThemeColors.secondaryLabel)
            Text("Usage appears here once you start a \(toolName) session.")
                .font(Typography.tinyLabel)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Spacing.sectionHorizontal)
        .frame(maxWidth: .infinity)
        .frame(height: Layout.stateHeightEmpty)
    }
}

// MARK: - Idle Filtered

struct PopoverIdleFilteredView: View {
    let idleSessionMinutes: Double

    var body: some View {
        VStack(spacing: Spacing.inner) {
            Image(systemName: "moon.zzz")
                .font(Typography.stateIcon)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .accessibilityHidden(true)
            Text("No active sessions")
                .font(Typography.caption)
                .foregroundStyle(ThemeColors.secondaryLabel)
            let idleMinutes = Int(idleSessionMinutes)
            if idleMinutes > 0 {
                Text("Idle cutoff: \(idleMinutes)m")
                    .font(Typography.tinyLabel)
                    .foregroundStyle(ThemeColors.tertiaryLabel)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.authGap)
    }
}
