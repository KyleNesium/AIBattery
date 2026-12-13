import SwiftUI

/// One account on the overview: an identity line, one gauge row per quota window, and a
/// state line only when there is something to say.
///
/// The whole card is one hit target that opens that account. Three things say so: the
/// row lifts on hover, a chevron sits at the trailing edge, and the identity brightens —
/// the same vocabulary as a list row that drills down.
struct AccountCardView: View {
    let card: AccountCard
    /// The clock the relative text ("Cached 3m ago", "resets in 2h", the live dot) is
    /// read against. Injected by `OverviewContentView`'s single `TimelineView` rather
    /// than one ticker per card: only the state line and the live dot depend on it,
    /// and N tickers each re-evaluating a whole card body every 10 s added up.
    let now: Date
    let onSelect: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .center, spacing: Spacing.gap) {
                VStack(alignment: .leading, spacing: Spacing.inner) {
                    header
                    ForEach(Array(card.bars.enumerated()), id: \.offset) { _, bar in
                        AccountCardBarRow(bar: bar, showsPercent: card.rowShowsPercent)
                    }
                    // Who this account actually is, when the Display toggle asks for it.
                    // Below the gauges and sharing the state line's left edge and size:
                    // these two are the card's footnotes, and the identity is the quieter
                    // of them — the state line is the one that can be urgent.
                    if let hidden = card.hiddenIdentity {
                        Text(hidden)
                            .font(Typography.tinyLabel)
                            .foregroundStyle(ThemeColors.tertiaryLabel)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    if let text = AccountCard.stateLine(card, now: now) {
                        Text(text)
                            .font(Typography.tinyLabel)
                            .foregroundStyle(stateColor)
                    }
                }
                // Drill-in affordance, the mirror of the detail header's back control:
                // on hover it takes the account's colour, glows in it, and slides toward
                // where it leads. A lit chevron says "this goes somewhere"; a box around
                // it only said "button".
                Image(systemName: "chevron.forward")
                    .font(Typography.navChevron)
                    .foregroundStyle(hovered ? tint : ThemeColors.tertiaryLabel)
                    .shadow(color: tint.opacity(hovered ? ThemeColors.chevronGlowOpacity : 0), radius: Layout.glowRadius)
                    .offset(x: hovered ? Layout.chevronHoverShift : 0)
                    .frame(width: Layout.chevronHitSize, height: Layout.chevronHitSize)
                    .animation(MotionConstants.standard, value: hovered)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.gap)
            .padding(.vertical, Spacing.section)
            .background(rowHighlight)
            // The highlight is inset from the panel edge; the content still lines up
            // with the header and footer gutters.
            .padding(.horizontal, Spacing.medium)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help(helpText)
        .accessibilityElement(children: .ignore)
        // `children: .ignore` replaces the Button's own representation, dropping both its
        // trait and its press action. The trait alone made the card look actionable while
        // VoiceOver's activate (AXPress) did nothing, so put both back explicitly.
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onSelect() }
        .accessibilityLabel(card.accessibilityLabel)
        // The state line ("Throttled", "~2h to limit · resets in 3d", "Cached 3m ago") is
        // the card's value. `children: .ignore` hides the on-screen Text from VoiceOver,
        // so without this a screen-reader user got no state at all.
        .accessibilityValue(AccountCard.stateLine(card, now: now) ?? "")
        .accessibilityHint(card.state == .signedOut ? "Signs in to this account" : "Opens this account")
    }

    /// A transient provider-tinted wash for the row under the pointer.
    private var rowHighlight: some View {
        hoverShape
            .animation(MotionConstants.standard, value: hovered)
    }

    private var tint: Color { ThemeColors.providerBadge(card.provider) }

    private var hoverShape: some View {
        let fill: Color = tint.opacity(hovered ? ThemeColors.rowHoverTintOpacity : 0)
        let stroke: Color = tint.opacity(hovered ? ThemeColors.rowHoverStrokeOpacity : 0)
        return RoundedRectangle(cornerRadius: Layout.bannerCornerRadius)
            .fill(fill)
            // The fill alone is a blob; the hairline is what gives it an edge.
            .overlay {
                RoundedRectangle(cornerRadius: Layout.bannerCornerRadius)
                    .strokeBorder(stroke, lineWidth: Layout.subtleBorderWidth)
            }
    }

    private var header: some View {
        HStack(spacing: Spacing.xsmall) {
            // The whole card drives it. A 12pt mark is too small to aim at, and the
            // card is already the hover target for the stroke and chevron — so the
            // logo waking up is part of the card lighting up, not a separate hotspot.
            ProviderBadge(provider: card.provider, isHovered: hovered, markSize: Layout.cardProviderMarkSize)
            // The plan shows whole or not at all: a clipped "· Busine…" looked broken,
            // and the plan is still in the tooltip, the chip menu and Settings.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.xsmall) {
                    identityText
                    if let plan = card.plan {
                        Text("\u{00B7} \(plan)")
                            .font(Typography.tinyLabel)
                            .foregroundStyle(ThemeColors.tertiaryLabel)
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
                identityText
            }
            // The name is the row; the badge and the percentage keep their size.
            .layoutPriority(1)
            // After the plan, not between the name and it: a dot beside the "·" read as a
            // stray double separator ("Claude ● · Team").
            if AccountCard.isLive(lastActivity: card.lastActivity, now: now) {
                // Breathes only while the provider is actually being used.
                LiveDot(color: tint)
                    .padding(.leading, Spacing.tight)
            }
            Spacer(minLength: Spacing.inner)
            if let status = card.status {
                Circle()
                    .fill(ThemeColors.statusColor(status))
                    .frame(width: Layout.dotSizeSmall, height: Layout.dotSizeSmall)
                    .accessibilityHidden(true)
            }
            Text(card.worstPercent.map(PercentFormat.display) ?? "\u{2014}")
                .font(Typography.monoValueMedium)
                .rollingDigits(card.worstPercent)
                .foregroundStyle(card.worstPercent.map { ThemeColors.barColor(percent: $0) } ?? ThemeColors.tertiaryLabel)
                // Never squeezed by the name: the number is what the card is for.
                .fixedSize()
        }
    }

    private var identityText: some View {
        Text(card.identity)
            .font(Typography.accountTitle)
            .foregroundStyle(hovered ? .primary : ThemeColors.secondaryLabel)
            .lineLimit(1)
            .truncationMode(.middle)
    }

    private var helpText: String {
        if card.state == .signedOut {
            return "\(card.identity) — signed out. Click to sign in."
        }
        let number = card.worstPercent.map { "worst window \(PercentFormat.display($0))" } ?? "no reading yet"
        let plan = card.plan.map { " \u{00B7} \($0)" } ?? ""
        return "\(card.identity)\(plan) — \(number). Click to open this account."
    }

    private var stateColor: Color {
        switch card.state {
        case .throttled, .limitReached: ThemeColors.danger
        case .signedOut, .timeToLimit, .cached: ThemeColors.caution
        case .fetching, .none: ThemeColors.tertiaryLabel
        }
    }
}

/// label · gauge · tokens · percent, in fixed columns so every card's gauges line up.
struct AccountCardBarRow: View {
    let bar: AccountCard.BarRow
    /// Off for a lone bar that repeats the headline; the column keeps its width so the
    /// gauge ends where every other card's does.
    var showsPercent = true

    var body: some View {
        HStack(spacing: Spacing.gap) {
            Text(bar.uncapped ? "No cap" : bar.label)
                .font(Typography.tinyLabel)
                .foregroundStyle(ThemeColors.secondaryLabel)
                // Leading, not trailing: right-aligning the column made "7-Day" start a
                // few points in from "5-Hour" and the two labels read as misaligned.
                // Indented, not flush: the column is widened by the indent rather than
                // the row being offset, so the gauge, token and percent columns stay
                // exactly where they are across every card.
                .padding(.leading, Layout.cardBarLabelIndent)
                .frame(width: Layout.cardBarLabelWidth + Layout.cardBarLabelIndent, alignment: .leading)
            GaugeBar(percent: bar.percent ?? 0, barColor: ThemeColors.barColor(percent: bar.percent ?? 0))
            // Tokens spent in the window, the same figure the detail bars lead with. The
            // reset moved to the card's state line so this column fits at 275pt.
            Text(bar.tokens.map(TokenFormatter.format) ?? "")
                .font(Typography.monoTiny)
                .foregroundStyle(ThemeColors.tertiaryLabel)
                .frame(width: Layout.cardTokensWidth, alignment: .trailing)
            Text(showsPercent ? bar.percent.map(PercentFormat.display) ?? "\u{2014}" : "")
                .font(Typography.monoTiny)
                .rollingDigits(bar.percent)
                .frame(width: Layout.cardPercentWidth, alignment: .trailing)
        }
    }
}
