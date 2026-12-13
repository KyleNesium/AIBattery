import SwiftUI
import Charts

// MARK: - Insight rows, hover helpers, and static formatters

extension InsightsView {
    // MARK: - Insight rows (merged from former Insights section)

    static let insightLabelWidth: CGFloat = Layout.insightLabel

    @ViewBuilder
    func insightRows(_ snapshot: UsageSnapshot) -> some View {
        // Date range
        if let start = snapshot.firstSessionDate,
           let lastDay = snapshot.dailyActivity.last?.date,
           let end = DateFormatters.dateKey.date(from: lastDay) {
            insightRow(
                label: "Period",
                value: DateFormatters.formatDateRange(from: start, to: end),
                tooltip: "Date range of tracked data"
            )
        }

        // Longest session
        if let duration = snapshot.longestSessionDuration, snapshot.longestSessionMessages > 0 {
            insightRow(
                label: "Longest",
                value: "\(duration) \u{00B7} \(snapshot.longestSessionMessages) turns",
                tooltip: "Longest single session by duration"
            )
        }

        // All Time — uses totalTokens (all types) to match model breakdown and chart data
        insightRow(
            label: "All Time",
            value: "\(TokenFormatter.format(snapshot.totalTokens)) tokens \u{00B7} \(snapshot.totalSessions) sessions",
            tooltip: Self.allTimeTooltip(for: snapshot.provider, since: snapshot.ledgerSince, unattributed: snapshot.unattributedTurnCount)
        )
        .accessibilityLabel("All time: \(TokenFormatter.format(snapshot.totalTokens)) tokens, \(snapshot.totalSessions) sessions")
    }

    /// Codex has no stats cache: its all-time figures come from the session logs
    /// AI Battery has scanned, kept as a high-water mark in the app's own token ledger
    /// so they survive the CLI rotating or deleting rollouts — but nothing from before
    /// the first scan is recoverable. Say exactly that, and name the date when known.
    nonisolated static func allTimeTooltip(for provider: AIProvider, since: Date? = nil, unattributed: Int = 0) -> String {
        switch provider {
        case .claude: return "Cumulative tokens across all sessions"
        case .codex:
            var text = "Cumulative tokens from Codex session logs since AI Battery first scanned them (kept across log rotation; Codex has no lifetime cache of its own)"
            if let since {
                text += " — since \(DateFormatters.mediumDate(since))"
            }
            if unattributed > 0 {
                text += " · \(unattributed) turn\(unattributed == 1 ? "" : "s") from older Codex CLI versions not shown"
            }
            return text
        }
    }

    func insightRow(
        label: String,
        value: String,
        tooltip: String,
        valueColor: Color = .primary
    ) -> some View {
        HStack {
            Text(label)
                .font(Typography.caption)
                .foregroundStyle(ThemeColors.secondaryLabel)
                .frame(width: Self.insightLabelWidth, alignment: .leading)
                .help(tooltip)
            Spacer()
            Text(value)
                .font(Typography.monoCaption)
                .foregroundStyle(valueColor)
        }
        .copyable("\(label) \u{00B7} \(value)", bleed: .horizontal)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Hover helpers

    static let selectionRuleStyle = StrokeStyle(lineWidth: Layout.chartTickWidth, dash: [3, 3])

    /// Tooltip label styling.
    func tooltipLabel(_ text: String) -> some View {
        Text(text)
            .font(Typography.monoCaptionSmall)
            .foregroundStyle(ThemeColors.secondaryLabel)
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.tight)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: Layout.smallCornerRadius))
    }

    /// Chart overlay that handles hover detection AND renders the tooltip at the correct X position.
    /// The tooltip is drawn as an overlay child (not a chart annotation), so it never affects chart layout.
    func chartHoverOverlay(
        proxy: ChartProxy,
        tooltipText: String?,
        onHover: @escaping (CGFloat) -> Void,
        onEnd: @escaping () -> Void
    ) -> some View {
        GeometryReader { geo in
            let plotFrame = geo[proxy.plotAreaFrame]
            Rectangle().fill(.clear).contentShape(Rectangle())
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let location):
                        onHover(location.x - plotFrame.origin.x)
                    case .ended:
                        onEnd()
                    }
                }
                .overlay(alignment: .topLeading) {
                    if let tooltipText, let hoverX = currentHoverX(proxy: proxy, plotFrame: plotFrame) {
                        tooltipLabel(tooltipText)
                            .offset(x: plotFrame.origin.x + hoverX - 20, y: 2)
                            .allowsHitTesting(false)
                    }
                }
        }
    }

    /// Current hover X position within the plot area, derived from selection state.
    func currentHoverX(proxy: ChartProxy, plotFrame: CGRect) -> CGFloat? {
        switch mode {
        case .sevenDay:
            guard let id = selectedDailyId,
                  let point = cachedSevenDay.first(where: { $0.id == id }),
                  let x = proxy.position(forX: point.date) else { return nil }
            return x
        case .fiveHour:
            guard let offset = selectedFiveHourOffset,
                  let x = proxy.position(forX: offset) else { return nil }
            return x
        case .monthly:
            guard let id = selectedMonthlyId,
                  let point = cachedMonthly.first(where: { $0.id == id }),
                  let x = proxy.position(forX: point.date) else { return nil }
            return x
        }
    }

    /// Tooltip text for the currently hovered point, or nil if nothing selected.
    var hoverTooltipText: String? {
        switch mode {
        case .sevenDay:
            guard let id = selectedDailyId,
                  let point = cachedSevenDay.first(where: { $0.id == id }) else { return nil }
            return "\(Self.compactCount(point.count)) tokens"
        case .fiveHour:
            guard let offset = selectedFiveHourOffset,
                  let point = cachedFiveHour.first(where: { $0.id == offset }) else { return nil }
            let timeLabel = Self.fiveHourAxisLabel(offset: point.offset)
            return "\(timeLabel) — \(Self.compactCount(point.count)) tokens"
        case .monthly:
            guard let id = selectedMonthlyId,
                  let point = cachedMonthly.first(where: { $0.id == id }) else { return nil }
            let projected = point.isProjected ? " (projected)" : ""
            return "\(Self.monthAbbrev(point.date)) — \(Self.compactCount(point.count)) tokens\(projected)"
        }
    }

    // MARK: - Formatters

    static func dayShortLabel(_ date: Date) -> String {
        DateFormatters.shortDay.string(from: date)
    }

    static func monthAbbrev(_ date: Date) -> String {
        DateFormatters.shortMonth.string(from: date)
    }

    /// Compact integer counts for chart axes (e.g. 1500 → "2K").
    /// Differs from TokenFormatter which formats fractional token values (e.g. 1500 → "1.5K").
    static func compactCount(_ value: Int) -> String {
        if value >= 1_000_000_000 {
            let b = Double(value) / 1_000_000_000
            return b == b.rounded() ? "\(Int(b))B" : String(format: "%.1fB", b)
        }
        if value >= 1_000_000 {
            let m = Double(value) / 1_000_000
            if m >= 999.5 {
                return "1.0B"
            }
            return m == m.rounded() ? "\(Int(m))M" : String(format: "%.1fM", m)
        }
        if value >= 1_000 {
            let k = Double(value) / 1_000
            if k >= 999.5 {
                return "1.0M"
            }
            return k == k.rounded() ? "\(Int(k))K" : String(format: "%.0fK", k)
        }
        return "\(value)"
    }

    private static let hourLabels: [String] = (0..<24).map { String(format: "%02d", $0) }

    static func formatHourLabel(_ hour: Int) -> String {
        guard hour >= 0 && hour < 24 else { return String(format: "%02d", hour) }
        return hourLabels[hour]
    }

    /// Full HH:00 format for chart x-axis labels (e.g. "06:00", "18:00").
    /// Distinct from formatHourLabel which returns "HH" only (used in tooltips/trend with manual :00 suffix).
    static func formatHourLabelFull(_ hour: Int) -> String {
        String(format: "%02d:00", max(0, min(23, hour)))
    }

    /// Returns the subset of dates to label on the 12M x-axis:
    /// quarterly anchor months (Jan=1, Apr=4, Jul=7, Oct=10) plus the current month.
    /// `allDates` must be start-of-month Dates ordered chronologically.
    /// `now` is injectable for testing.
    static func quarterlyLabelDates(from allDates: [Date], now: Date = Date()) -> [Date] {
        let cal = Calendar.current
        let currentMonth = cal.component(.month, from: now)
        let currentYear = cal.component(.year, from: now)
        return allDates.filter { date in
            let month = cal.component(.month, from: date)
            let year = cal.component(.year, from: date)
            let isQuarterly = (month % 3 == 1) // Jan(1), Apr(4), Jul(7), Oct(10)
            let isCurrent = (month == currentMonth && year == currentYear)
            return isQuarterly || isCurrent
        }
    }
}
