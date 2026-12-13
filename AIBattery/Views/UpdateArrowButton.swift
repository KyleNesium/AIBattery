import SwiftUI

/// The one sign that a newer release exists: an arrow beside the gear, glowing in the
/// update colour. It no longer breathes: a SwiftUI `repeatForever` re-laid out the whole
/// popover every frame, about a CPU core while it was open. It appears only while `UsageViewModel.availableUpdate` is set and
/// replaces both the old header banner and the gear badge. Its visibility comes from
/// GitHub Releases while the click runs a Sparkle check against the appcast, so the two
/// can disagree for a few minutes after a release — the context menu keeps the release
/// page one click away for that case.
struct UpdateArrowButton: View {
    let update: VersionChecker.UpdateInfo

    nonisolated static let releaseNotesTitle = "Release notes"
    nonisolated static let checkForUpdatesTitle = "Check for Updates"

    nonisolated static func helpText(version: String) -> String {
        "v\(version) available — click to update"
    }

    nonisolated static func accessibilityLabel(version: String) -> String {
        "Update available, version \(version)"
    }

    var body: some View {
        Button(action: { AboutSection.installUpdate(update) }) {
            Image(systemName: "arrow.up.circle")
                .font(Typography.headerGear)
                .foregroundStyle(ThemeColors.updateAvailable)
                .shadow(color: ThemeColors.updateAvailable.opacity(ThemeColors.chevronGlowOpacity), radius: Layout.glowRadius)
                .frame(width: Layout.accountChipHeight, height: Layout.accountChipHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(Self.releaseNotesTitle) {
                if let url = URL(string: update.url) {
                    NSWorkspace.shared.open(url)
                }
            }
            Button(Self.checkForUpdatesTitle) {
                AboutSection.installUpdate(update)
            }
        }
        .help(Self.helpText(version: update.version))
        .accessibilityLabel(Self.accessibilityLabel(version: update.version))
        .accessibilityHint("Downloads and installs the update; right-click for release notes")
    }
}
