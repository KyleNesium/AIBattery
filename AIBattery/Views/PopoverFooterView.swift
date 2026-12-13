import SwiftUI

/// The detail view's footer: one row. The active provider's two links on the left —
/// Usage and Status — then how fresh the numbers are, then Quit.
///
/// Signing out is not here. It sat between Status and Quit until 3.6.1, which made the
/// row five items wide with a second line under it for the timestamp, and put a
/// destructive action one slip from Quit. Removing an account lives in Settings, next
/// to the account it removes.
struct PopoverFooterView: View {
    let systemStatus: ClaudeSystemStatus?
    /// Active account's provider — drives the Usage/Status link targets and copy.
    var provider: AIProvider = .claude
    /// Codex API-key account — the usage dashboard is the platform billing page.
    var apiKeyAccount: Bool = false
    let isLoading: Bool
    let lastFreshFetch: Date?
    var isShowingCachedData: Bool = false
    let rateLimitSource: RateLimitSource?
    let footerMessage: String?
    let onRefresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.gap) {
            // `gap`, not `medium`: with the ↻ the row needs those points back at 275pt.
            HStack(spacing: Spacing.gap) {
                // No "opens in browser" arrow on either: the underline on hover says
                // link, and two arrows were a third of the row's ink.
                FooterLink(
                    icon: "chart.bar",
                    label: "Usage",
                    tooltip: "Open \(provider.displayName) usage dashboard in browser"
                ) {
                    NSWorkspace.shared.open(Self.usageDashboardURL(for: provider, apiKeyAccount: apiKeyAccount))
                }

                // Status Page — colored dot acts as status indicator
                FooterLink(
                    label: "Status",
                    tooltip: statusTooltip,
                    accessibilityLabel: "System status: \(statusTooltip)"
                ) {
                    if let url = URL(string: Self.statusPageURL(systemStatus: systemStatus, provider: provider)) {
                        NSWorkspace.shared.open(url)
                    }
                } leading: {
                    statusDot
                }

                Spacer(minLength: Spacing.inner)

                // The overview footer's freshness cluster, so both faces refresh the
                // same way: ↻ then the elapsed time, a spinner in its place meanwhile.
                HStack(spacing: Spacing.gap) {
                    RefreshButton(action: onRefresh)
                        .help("Refresh (R)")
                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.4)
                            .frame(width: Layout.spinnerSize, height: Layout.spinnerSize)
                    } else if let lastFetch = lastFreshFetch {
                        RelativeTimeText(
                            date: lastFetch,
                            isStale: isShowingCachedData,
                            staleTooltip: Self.staleTooltip(source: rateLimitSource, lastFresh: lastFetch)
                        )
                    }
                }

                FooterLink(
                    icon: "xmark.circle",
                    label: "Quit",
                    tooltip: "Quit (⌘Q)",
                    accessibilityLabel: "Quit AI Battery",
                    accessibilityHint: "Quit application",
                    action: { NSApplication.shared.terminate(nil) }
                )
            }

            // Only when there is something to say: an incident, or a fetch error.
            if let names = systemStatus?.incidentNames, !names.isEmpty {
                HStack(spacing: Spacing.inner) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(Typography.tinyLabel)
                        .foregroundStyle(statusColor)
                    MarqueeText(texts: names, color: statusColor)
                }
            } else if let footerMessage {
                HStack(spacing: Spacing.gap) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(Typography.tinyLabel)
                        .foregroundStyle(ThemeColors.caution)
                    Text(footerMessage)
                        .font(Typography.tinyLabel)
                        .foregroundStyle(ThemeColors.secondaryLabel)
                }
                .copyable(footerMessage)
            }
        }
        .padding(.horizontal, Spacing.sectionHorizontal)
        .padding(.vertical, Spacing.section)
    }

    private var systemIndicator: StatusIndicator? {
        systemStatus?.indicator
    }

    /// Provider's web usage dashboard. Codex: the ChatGPT Codex usage settings page.
    nonisolated static func usageDashboardURL(for provider: AIProvider, apiKeyAccount: Bool = false) -> URL {
        switch provider {
        case .claude: URL(string: "https://claude.ai/settings/usage")!
        case .codex: apiKeyAccount
            ? URL(string: "https://platform.openai.com/usage")!
            : URL(string: "https://chatgpt.com/codex/settings/usage")!
        }
    }

    /// Status page to open: the live status's own URL when we have one (it already
    /// reflects the feed), else the provider's default page.
    static func statusPageURL(systemStatus: ClaudeSystemStatus?, provider: AIProvider) -> String {
        systemStatus?.statusPageURL ?? StatusChecker.shared(for: provider).config.statusPageBaseURL
    }

    private var statusColor: Color {
        guard let indicator = systemIndicator else { return .gray }
        return ThemeColors.statusColor(indicator)
    }

    /// Shape carrying the status color plus, for non-operational states, an
    /// inset SF Symbol so the severity is distinguishable without color.
    /// Operational and unknown stay plain dots — they're the visual default.
    private var statusDot: some View {
        ZStack {
            Circle()
                .fill(statusColor)
                .frame(width: Layout.dotSizeSmall, height: Layout.dotSizeSmall)
            if let symbol = statusSymbol {
                Image(systemName: symbol)
                    .font(Typography.statusDotSymbol)
                    .foregroundStyle(Color.white)
            }
        }
        // The enclosing FooterLink already announces "System status: …"; labelling the
        // dot as well made VoiceOver read the status twice for one control.
        .accessibilityHidden(true)
    }

    private var statusSymbol: String? {
        Self.statusSymbol(for: systemIndicator)
    }

    /// Map a status indicator to the SF Symbol overlaid inside the footer dot.
    /// Pure function — extracted so tests can pin the mapping without
    /// constructing a full SwiftUI view.
    static func statusSymbol(for indicator: StatusIndicator?) -> String? {
        switch indicator {
        case .degradedPerformance: "exclamationmark"
        case .partialOutage, .majorOutage: "xmark"
        case .maintenance: "wrench.adjustable"
        case .operational, .unknown, .none: nil
        }
    }

    static func relativeTime(_ date: Date) -> String {
        let elapsed = Date().timeIntervalSince(date)
        if elapsed < 5 {
            return "just now"
        }
        if elapsed < 60 {
            return "\(Int(elapsed))s ago"
        }
        if elapsed < 3_600 {
            return "\(Int(elapsed / 60))m ago"
        }
        return "\(Int(elapsed / 3_600))h ago"
    }

    /// `DateFormatter` is `Sendable`, so the nonisolated `staleTooltip` can share it.
    nonisolated static let absoluteFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .medium
        f.dateStyle = .none
        return f
    }()

    nonisolated static func absoluteTime(_ date: Date) -> String {
        absoluteFormatter.string(from: date)
    }

    private var statusTooltip: String {
        Self.statusTooltip(
            for: systemIndicator,
            provider: provider,
            otherAffectedServices: systemStatus?.otherAffectedServices ?? []
        )
    }

    /// The Codex feed reads only the five Codex components (`StatusFeedConfig.codex`), so an
    /// incident elsewhere on status.openai.com — a ChatGPT connector, Sora — leaves it green.
    /// It names its scope; a bare "All systems operational" contradicts OpenAI's own page.
    /// When other OpenAI services are degraded or down it names up to three of them, so a
    /// green Codex dot during an OpenAI incident explains itself.
    nonisolated static func statusTooltip(
        for indicator: StatusIndicator?,
        provider: AIProvider,
        otherAffectedServices: [String] = []
    ) -> String {
        let state = switch indicator {
        case .operational: "All systems operational"
        case .degradedPerformance: "Degraded performance"
        case .partialOutage: "Partial outage"
        case .majorOutage: "Major outage"
        case .maintenance: "Under maintenance"
        case .unknown, .none: "Check system status"
        }
        guard provider == .codex else { return state }
        guard !otherAffectedServices.isEmpty else { return "Codex: \(state)" }
        let named = otherAffectedServices.prefix(3).joined(separator: ", ")
        let rest = otherAffectedServices.count - 3
        return "Codex: \(state). Also affected at OpenAI: \(named)\(rest > 0 ? " and \(rest) more" : "")."
    }
}

extension PopoverFooterView {
    /// Why the footer says "Cached", in the active provider's terms. The Claude path is
    /// cached when Anthropic rate-limits the probes; the Codex path when OpenAI's usage
    /// endpoint is unreachable / backing off, possibly showing the CLI session-log reading.
    nonisolated static func staleTooltip(source: RateLimitSource?, lastFresh: Date) -> String {
        let when = "Last fresh: \(absoluteTime(lastFresh))"
        switch source {
        case .codexSessionLog:
            return "Showing the last reading from your Codex CLI session log — OpenAI's usage endpoint is unreachable. \(when)"
        case .codexUsageEndpoint:
            return "Showing cached values — OpenAI's usage endpoint is unreachable or backing off after an error. \(when)"
        default:
            return "Rate limits may be stale — API is rate-limiting probes. \(when)"
        }
    }
}

/// How old the numbers are — just the elapsed time ("4m ago"); the tooltip and the
/// accessibility label carry "Updated". Stale data keeps its word, "Cached 4m ago" in
/// the caution colour, because that state must not rest on colour alone.
/// Ticks through `PanelPeriodicView`, so only while the panel is on screen.
private struct RelativeTimeText: View {
    let date: Date
    var isStale: Bool = false
    var staleTooltip: String? = nil

    var body: some View {
        PanelPeriodicView(every: 10) { _ in
            label
        }
    }

    private var label: some View {
        let elapsed = PopoverFooterView.relativeTime(date)
        // "Cached 4m", not "Cached 4m ago": beside the ↻ the full phrase pushed the row
        // past 275pt and clipped Quit. The tooltip and VoiceOver keep the whole phrase.
        return Text(isStale ? "Cached \(elapsed.replacingOccurrences(of: " ago", with: ""))" : elapsed)
            .font(Typography.monoTiny)
            .foregroundStyle(isStale ? ThemeColors.caution : ThemeColors.tertiaryLabel)
            .lineLimit(1)
            .fixedSize()
            .help(isStale
                ? (staleTooltip ?? "Rate limits may be stale — API is rate-limiting probes. Last fresh: \(PopoverFooterView.absoluteTime(date))")
                : "Updated \(elapsed) (\(PopoverFooterView.absoluteTime(date)))")
            .accessibilityLabel(isStale ? "Cached \(elapsed)" : "Updated \(elapsed)")
    }
}
