import SwiftUI

// MARK: - Trend summary and cost breakdown

// `InsightsView` is a SwiftUI View struct. On older SDKs the View protocol
// doesn't imply `@MainActor` on extensions, so this extension's methods would
// be nonisolated and couldn't synchronously call `ActivityTrendComputation`
// (which IS `@MainActor`). Tag the whole extension explicitly to keep its methods
// on the MainActor whatever the SDK — they only ever run from the View's body anyway.
@MainActor
extension InsightsView {
    // MARK: - Trend

    func trendSummary(_ snapshot: UsageSnapshot) -> some View {
        let data = ActivityTrendComputation.compute(mode: mode, snapshot: snapshot, monthTotals: cachedMonthTotals)
        return VStack(spacing: Spacing.inner) {
            trendRowTop(change: data.change, stat: data.stat)
            if data.throttleCount > 0 || data.peak != nil {
                trendRowBottom(throttleCount: data.throttleCount, peak: data.peak)
            }
        }
        .padding(.top, Spacing.inner)
        .copyable(ActivityTrendComputation.copyText(data), bleed: .horizontal)
    }

    // MARK: - Shared trend row builders

    func trendRowTop(change: ActivityChangeInfo?, stat: String?) -> some View {
        HStack(spacing: Spacing.gap) {
            if let change {
                HStack(spacing: Spacing.gap) {
                    Text(change.symbol)
                        .font(Typography.trendSymbol)
                        .foregroundStyle(change.color)
                    Text(change.label)
                        .font(Typography.monoCaption)
                        .foregroundStyle(change.color)
                }
                // The arrow is decoration; VoiceOver gets the direction in words.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(change.accessibilityLabel)
            }
            Spacer()
            if let stat {
                Text(stat)
                    .font(Typography.monoCaption)
                    .foregroundStyle(ThemeColors.secondaryLabel)
            }
        }
    }

    func trendRowBottom(throttleCount: Int, peak: String?) -> some View {
        HStack(spacing: Spacing.gap) {
            if throttleCount > 0 {
                HStack(spacing: Spacing.xsmall) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(Typography.decorativeIcon)
                        .accessibilityHidden(true)
                    Text("Throttled: \(throttleCount)×")
                        .font(Typography.monoCaption)
                }
                .foregroundStyle(ThemeColors.caution)
                Spacer()
            }
            // No throttles is the normal case and says nothing: the peak takes the
            // leading slot instead of trailing a "Throttled: 0×".
            if let peak {
                Text(peak)
                    .font(Typography.monoCaption)
                    .foregroundStyle(ThemeColors.secondaryLabel)
            }
            if throttleCount == 0 {
                Spacer()
            }
        }
    }

    // MARK: - Cost breakdown (mode-aware)

    /// Column width for cost values.
    var costColumnWidth: CGFloat { Layout.costColumn }
    /// Column width for token values.
    var tokenColumnWidth: CGFloat { Layout.tokenColumn }

    /// Model tokens for the current time window.
    var windowedModelTokens: [ModelTokenSummary] {
        guard let snapshot else { return [] }
        switch mode {
        case .fiveHour: return snapshot.todayModelTokens
        case .sevenDay: return snapshot.weekModelTokens
        case .monthly: return snapshot.monthModelTokens
        }
    }

    func isActive(_ model: ModelTokenSummary) -> Bool {
        guard let activeId = activeModelId, !activeId.isEmpty else { return false }
        return activeId.hasPrefix(model.id) || model.id.hasPrefix(activeId)
    }

    @ViewBuilder
    func costSection(_ snapshot: UsageSnapshot) -> some View {
        let models = windowedModelTokens
        if !models.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.inner) {
                ForEach(models) { model in
                    let active = isActive(model)
                    let modelTokensText = TokenFormatter.format(model.totalTokens)
                    let modelCost = "\(snapshot.costIsBilled ? "" : "~")\(ModelPricing.formatCompactCost(model.estimatedCost))"
                    let activeSuffix = active ? " \u{00B7} active" : ""
                    let shareSuffix: String = {
                        guard let share = model.reasoningShare, model.reasoningTokens > 0 else { return "" }
                        return " \u{00B7} \(Int((share * 100).rounded()))% \(ReasoningVocabulary.label(forModel: model.id))"
                    }()
                    let copyText = "\(model.displayName)\(activeSuffix) \u{00B7} \(modelCost) \u{00B7} \(modelTokensText)\(shareSuffix)"
                    HStack(spacing: Spacing.gap) {
                        // Projects-row type: `caption2` is a medium weight on macOS,
                        // which drew this list heavier than the one above it.
                        Text(model.displayName)
                            .font(Typography.caption)
                            .lineLimit(1)

                        if active {
                            Text("▶")
                                .font(Typography.decorativeIcon)
                                .foregroundStyle(ThemeColors.success)
                                .help("Active model in current session")
                                .accessibilityLabel("Active model")
                        }

                        Spacer()

                        Text(modelCost)
                            .font(Typography.monoCaptionSmall)
                            .foregroundStyle(ThemeColors.tertiaryLabel)
                            .frame(width: costColumnWidth, alignment: .trailing)

                        Text(modelTokensText)
                            .font(Typography.monoCaption)
                            .foregroundStyle(ThemeColors.secondaryLabel)
                            .frame(width: tokenColumnWidth, alignment: .trailing)
                    }
                    .copyable(copyText, bleed: .horizontal)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(model.displayName)\(active ? ", active" : ""), \(modelCost), \(modelTokensText) tokens\(shareSuffix)")
                }
            }
        }
    }
}
