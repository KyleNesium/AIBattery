import Foundation
import Testing
@testable import AIBatteryCore

@Suite("AccountCard")
struct AccountCardTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func rec(
        _ id: String, _ provider: AIProvider,
        name: String? = nil, billing: String? = nil, apiKey: Bool = false
    ) -> AccountRecord {
        AccountRecord(
            id: id, displayName: name, billingType: billing, addedAt: now,
            provider: provider, codexAccessMode: apiKey ? .apiKey : nil
        )
    }

    private func windowReading(
        _ five: Double, _ seven: Double,
        throttled: Bool = false, resetIn: TimeInterval = 3_600,
        provider: AIProvider = .claude, cached: Bool = false
    ) -> AccountReading {
        let rl = RateLimitUsage(
            representativeClaim: RateLimitUsage.fiveHourWindow,
            fiveHourUtilization: five, fiveHourReset: now.addingTimeInterval(resetIn),
            fiveHourStatus: throttled ? "throttled" : "allowed",
            sevenDayUtilization: seven, sevenDayReset: now.addingTimeInterval(resetIn * 24),
            sevenDayStatus: "allowed",
            overallStatus: throttled ? "throttled" : "allowed",
            provider: provider
        )
        return AccountReading(windows: rl, apiLimits: nil, fetchedAt: now, isCached: cached, source: nil)
    }

    private func status(_ indicator: StatusIndicator) -> ClaudeSystemStatus {
        ClaudeSystemStatus(indicator: indicator, description: "", incidentNames: [], statusPageURL: "")
    }

    // MARK: - Ordering, identity, the number a card leads with

    @Test func rows_claudeFirst_activeFlag_worstPercent_andWindowLabels() {
        let accounts = [
            rec("x1", .codex, name: "Work Codex", billing: "business"),
            rec("c1", .claude, name: "Claude Team"),
        ]
        let cards = AccountCard.rows(
            accounts: accounts,
            readings: ["c1": windowReading(0.34, 0.26), "x1": windowReading(0.12, 0.08, provider: .codex)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards.map(\.id) == ["c1", "x1"])
        #expect(cards[0].identity == "Claude Team")
        #expect(cards[0].worstPercent == 34)
        #expect(cards[0].plan == nil) // no plan looked up yet for this Claude account
        #expect(cards[1].plan == "Business")
        #expect(cards[0].bars.map(\.label) == ["5-Hour", "7-Day"])
        #expect(cards[1].bars.map(\.label) == ["5-Hour", "Weekly"])
        #expect(cards[0].state == .none)
    }

    /// Claude and Codex cards carry their plan the same way: "Claude · Max 20×" beside
    /// "Codex · Business". A legacy, unrecognised Claude billing string shows nothing.
    @Test func rows_claudePlan_alignsWithCodex() {
        let accounts = [
            rec("c1", .claude, billing: "max_20x"),
            rec("c2", .claude, billing: "stripe_subscription"),
            rec("x1", .codex, billing: "business"),
        ]
        let cards = AccountCard.rows(
            accounts: accounts, readings: [:], statuses: [:],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards.first { $0.id == "c1" }?.plan == "Max 20×")
        #expect(cards.first { $0.id == "c2" }?.plan == nil)
        #expect(cards.first { $0.id == "x1" }?.plan == "Business")
    }

    @Test func rows_carryProviderStatusOntoEveryCard() {
        let accounts = [rec("c1", .claude), rec("x1", .codex)]
        let cards = AccountCard.rows(
            accounts: accounts,
            readings: ["c1": windowReading(0.1, 0.1), "x1": windowReading(0.1, 0.1, provider: .codex)],
            statuses: [.claude: status(.operational), .codex: status(.partialOutage)],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        // Operational is not worth a dot — only trouble is.
        #expect(cards[0].status == nil)
        #expect(cards[1].status == .partialOutage)
    }

    // MARK: - Eligibility

    @Test func rows_signedOutIsASignInCard_pendingHidden() {
        let accounts = [rec("c1", .claude), rec("c2", .claude), rec("pending-9", .codex)]
        let cards = AccountCard.rows(
            accounts: accounts, readings: ["c1": windowReading(0.1, 0.1)],
            statuses: [:], isAuthenticated: { $0 != "c2" }, maskEmail: true
        )
        #expect(cards.map(\.id) == ["c1", "c2"])
        #expect(cards[1].state == .signedOut)
        #expect(cards[1].bars.isEmpty)
        #expect(cards[1].worstPercent == nil)
        // A signed-out account still counts: the overview is where you notice it.
        #expect(AccountCard.eligibleCount(accounts: accounts) == 2)
    }

    // MARK: - State precedence

    @Test func rows_statePrecedence_throttledOverCached() {
        let accounts = [rec("c1", .claude), rec("c2", .claude)]
        let throttled = windowReading(1.0, 0.2, throttled: true)
        let cached = windowReading(0.5, 0.2, cached: true)
        let cards = AccountCard.rows(
            accounts: accounts, readings: ["c1": throttled, "c2": cached],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].state == .throttled)
        #expect(cards[1].state == .cached(now))
    }

    @Test func rows_cachedData_neverAlarms() {
        // A cached 100% must not read "Limit reached" — same gate the bars use.
        let accounts = [rec("c1", .claude)]
        let cards = AccountCard.rows(
            accounts: accounts,
            readings: ["c1": windowReading(1.0, 0.2, cached: true)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].state == .cached(now))
    }

    @Test func rows_noReadingYet_isFetching_withEmptyBars() {
        let accounts = [rec("c1", .claude), rec("k1", .codex, apiKey: true)]
        let cards = AccountCard.rows(
            accounts: accounts, readings: [:],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].state == .fetching)
        #expect(cards[0].worstPercent == nil)
        #expect(cards[0].bars.map(\.label) == ["5-Hour", "7-Day"])
        #expect(cards[0].bars.allSatisfy { $0.percent == nil })
        // An API-key account keeps its own row shape before the first probe lands.
        #expect(cards[1].bars.map(\.label) == ["Requests", "Tokens"])
    }

    // MARK: - Quota shapes

    @Test func rows_creditsAndApiKinds() throws {
        let budget = CodexCreditBudget(
            usedPercent: 61, used: 61, limit: 100, remaining: 39, unit: "credit",
            resetsAt: now.addingTimeInterval(12 * 86_400), reached: false,
            hasCredits: true, unlimited: false, planType: "business"
        )
        let credits = RateLimitUsage(
            representativeClaim: "credits",
            fiveHourUtilization: 0.61, fiveHourReset: nil, fiveHourStatus: "allowed",
            sevenDayUtilization: 0.61, sevenDayReset: nil, sevenDayStatus: "allowed",
            overallStatus: "allowed", provider: .codex, creditBudget: budget
        )
        let std = try #require(StandardRateLimits.parse(openAIHeaders: [
            "x-ratelimit-limit-requests": "100", "x-ratelimit-remaining-requests": "20",
            "x-ratelimit-limit-tokens": "1000", "x-ratelimit-remaining-tokens": "900",
        ], now: now))
        let accounts = [rec("x1", .codex, billing: "business"), rec("k1", .codex, billing: "api", apiKey: true)]
        let cards = AccountCard.rows(
            accounts: accounts,
            readings: [
                "x1": AccountReading(windows: credits, apiLimits: nil, fetchedAt: now, isCached: false, source: nil),
                "k1": AccountReading(windows: nil, apiLimits: std, fetchedAt: now, isCached: false, source: nil),
            ],
            statuses: [.codex: status(.operational)],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].bars.map(\.label) == ["Credits"])
        #expect(cards[0].bars[0].percent == 61)
        #expect(cards[0].worstPercent == 61)
        #expect(cards[1].bars.map(\.label) == ["Requests", "Tokens"])
        #expect(cards[1].worstPercent == 80)
        // A lone bar that repeats the headline drops its own percent; two bars keep theirs.
        #expect(!cards[0].rowShowsPercent)
        #expect(cards[1].rowShowsPercent)
    }

    @Test func rows_balanceOnlyBudget_staysWindowed_andEstimatesTimeToLimit() {
        // Subscription plan with a purchased-credit balance: `creditBudget` is set but
        // `limit == 0` → not a credit-budget plan. Two window rows, headline = fuller
        // window, and the burn-rate state line is still computed.
        let balanceOnly = CodexCreditBudget(
            usedPercent: 0, used: 0, limit: 0, remaining: 0, unit: "credit", resetsAt: nil,
            reached: false, hasCredits: true, unlimited: false, planType: "plus", balance: 100
        )
        // 4h into a 5h window at 90%: projects to the limit before the reset.
        let rl = RateLimitUsage(
            representativeClaim: RateLimitUsage.fiveHourWindow,
            fiveHourUtilization: 0.9, fiveHourReset: now.addingTimeInterval(3_600), fiveHourStatus: "allowed",
            sevenDayUtilization: 0.2, sevenDayReset: now.addingTimeInterval(5 * 86_400), sevenDayStatus: "allowed",
            overallStatus: "allowed", provider: .codex, creditBudget: balanceOnly
        )
        let cards = AccountCard.rows(
            accounts: [rec("x1", .codex, billing: "plus")],
            readings: ["x1": AccountReading(windows: rl, apiLimits: nil, fetchedAt: now, isCached: false, source: nil)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true, now: now
        )
        #expect(cards[0].bars.map(\.label) == ["5-Hour", "Weekly"])
        #expect(cards[0].worstPercent == 90)
        guard case .timeToLimit = cards[0].state else {
            Issue.record("expected .timeToLimit, got \(cards[0].state)")
            return
        }
    }

    @Test func rows_uncappedCredits_haveNoPercent() {
        let budget = CodexCreditBudget(
            usedPercent: 0, used: 0, limit: 0, remaining: 0, unit: "credit", resetsAt: nil,
            reached: false, hasCredits: true, unlimited: false, planType: "business", uncapped: true
        )
        let credits = RateLimitUsage(
            representativeClaim: "credits",
            fiveHourUtilization: 0, fiveHourReset: nil, fiveHourStatus: "allowed",
            sevenDayUtilization: 0, sevenDayReset: nil, sevenDayStatus: "allowed",
            overallStatus: "allowed", provider: .codex, creditBudget: budget
        )
        let cards = AccountCard.rows(
            accounts: [rec("x1", .codex)],
            readings: ["x1": AccountReading(windows: credits, apiLimits: nil, fetchedAt: now, isCached: false, source: nil)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].bars[0].uncapped)
        #expect(cards[0].bars[0].percent == nil)
        #expect(cards[0].worstPercent == nil)
    }

    // MARK: - Text

    @Test func stateText_formats() {
        #expect(AccountCard.stateText(.throttled, now: now) == "Throttled")
        #expect(AccountCard.stateText(.limitReached, now: now) == "Limit reached")
        #expect(AccountCard.stateText(.signedOut, now: now) == "Signed out · click to sign in")
        #expect(AccountCard.stateText(.timeToLimit(2 * 3_600), now: now)?.hasPrefix("~") == true)
        #expect(AccountCard.stateText(.cached(now.addingTimeInterval(-180)), now: now) == "Cached 3m ago")
        #expect(AccountCard.stateText(.fetching, now: now) == "Fetching…")
        #expect(AccountCard.stateText(.none, now: now) == nil)
    }

    @Test func accessibilityLabel_namesProviderIdentityPlanAndWindows() {
        let cards = AccountCard.rows(
            accounts: [rec("x1", .codex, name: "Work", billing: "business")],
            readings: ["x1": windowReading(0.34, 0.26, provider: .codex)],
            statuses: [.codex: status(.operational)],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        let label = cards[0].accessibilityLabel
        #expect(label.contains("Codex account Work"))
        #expect(label.contains("Business"))
        // No "active": the badge was removed from the cards, and VoiceOver must not
        // announce a state sighted users can no longer see.
        #expect(!label.contains("active"))
        #expect(label.contains("5-Hour 34 percent"))
        #expect(label.contains("Weekly 26 percent"))
        #expect(!label.contains("reporting")) // healthy providers are not announced
    }

    // MARK: - Tokens and the state line

    @Test func rows_fillWindowTokensFromTheProviderSnapshot() {
        let snap = UsageSnapshotFactory.make(fiveHourTokens: 22_000_000, sevenDayTokens: 288_000_000)
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude)],
            readings: ["c1": windowReading(0.13, 0.80)],
            statuses: [:], snapshots: [.claude: snap],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].bars[0].tokens != nil)
        #expect(cards[0].bars[1].tokens != nil)
    }

    @Test func rows_withoutAProviderSnapshot_omitTokens() {
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude)],
            readings: ["c1": windowReading(0.13, 0.80)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].bars.allSatisfy { $0.tokens == nil })
    }

    @Test func rows_tokensComeFromTheCardsOwnProvider() {
        // A Claude snapshot must not leak onto a Codex card.
        let snap = UsageSnapshotFactory.make(fiveHourTokens: 1_000, sevenDayTokens: 2_000)
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude), rec("x1", .codex)],
            readings: ["c1": windowReading(0.1, 0.2), "x1": windowReading(0.1, 0.2, provider: .codex)],
            statuses: [:], snapshots: [.claude: snap],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].bars[0].tokens != nil)
        #expect(cards[1].bars.allSatisfy { $0.tokens == nil })
    }

    @Test func card_resetIsTheHeadlineWindows() {
        // 7-Day is the fuller window here, so the card counts down to the 7-day reset.
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude)],
            readings: ["c1": windowReading(0.13, 0.80, resetIn: 3_600)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].reset == now.addingTimeInterval(3_600 * 24))
    }

    @Test func stateLine_standsAloneWhenNothingIsWrong_andAppendsToAnAlarm() {
        let quiet = AccountCard.rows(
            accounts: [rec("c1", .claude)],
            readings: ["c1": windowReading(0.13, 0.20, resetIn: 3_600)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )[0]
        #expect(AccountCard.stateLine(quiet, now: now)?.hasPrefix("Resets in") == true)

        let throttled = AccountCard.rows(
            accounts: [rec("c1", .claude)],
            readings: ["c1": windowReading(1.0, 0.2, throttled: true, resetIn: 3_600)],
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: true
        )[0]
        let line = AccountCard.stateLine(throttled, now: now)
        #expect(line?.hasPrefix("Throttled") == true)
        #expect(line?.contains("resets in") == true)
    }

    @Test func stateLine_signedOutCardHasNoReset() {
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude), rec("c2", .claude)],
            readings: [:], statuses: [:], isAuthenticated: { $0 != "c2" }, maskEmail: true
        )
        #expect(AccountCard.stateLine(cards[1], now: now) == "Signed out \u{00B7} click to sign in")
    }

    @Test func rows_todayTokensOnlyWhereTheRowsShowNone() {
        // A credit budget is spend, not tokens, so its card carries today's usage on the
        // state line; a windowed card already shows per-window tokens and must not.
        let budget = CodexCreditBudget(
            usedPercent: 19, used: 19, limit: 100, remaining: 81, unit: "credit",
            resetsAt: now.addingTimeInterval(17 * 86_400), reached: false,
            hasCredits: true, unlimited: false, planType: "business"
        )
        let credits = RateLimitUsage(
            representativeClaim: "credits",
            fiveHourUtilization: 0.19, fiveHourReset: nil, fiveHourStatus: "allowed",
            sevenDayUtilization: 0.19, sevenDayReset: nil, sevenDayStatus: "allowed",
            overallStatus: "allowed", provider: .codex, creditBudget: budget
        )
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude), rec("x1", .codex, billing: "business")],
            readings: [
                "c1": windowReading(0.3, 0.8),
                "x1": AccountReading(windows: credits, apiLimits: nil, fetchedAt: now, isCached: false, source: nil),
            ],
            statuses: [:],
            snapshots: [
                .claude: UsageSnapshotFactory.make(fiveHourTokens: 15_000_000, sevenDayTokens: 329_000_000, todayTokens: 90_000_000),
                .codex: UsageSnapshotFactory.make(todayTokens: 13_000_000, provider: .codex),
            ],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].tokensToday == nil)
        #expect(cards[1].tokensToday == 13_000_000)
        #expect(AccountCard.stateLine(cards[1], now: now)?.contains("13M today") == true)
    }

    @Test func stateLine_capitalisesOnlyItsFirstFragment() {
        let cards = AccountCard.rows(
            accounts: [rec("x1", .codex, apiKey: true)],
            readings: ["x1": windowReading(0.9, 0.1, throttled: true, resetIn: 600, provider: .codex)],
            statuses: [:], snapshots: [.codex: UsageSnapshotFactory.make(todayTokens: 5_000, provider: .codex)],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        let line = AccountCard.stateLine(cards[0], now: now)
        #expect(line?.hasPrefix("Throttled") == true)
        #expect(line?.contains("resets in") == true)
    }

    @Test func alertingStatus_onlyDegradedOrWorse() {
        #expect(AccountCard.alertingStatus(nil) == nil)
        #expect(AccountCard.alertingStatus(.operational) == nil)
        #expect(AccountCard.alertingStatus(.unknown) == nil)
        #expect(AccountCard.alertingStatus(.maintenance) == nil)
        #expect(AccountCard.alertingStatus(.degradedPerformance) == .degradedPerformance)
        #expect(AccountCard.alertingStatus(.partialOutage) == .partialOutage)
        #expect(AccountCard.alertingStatus(.majorOutage) == .majorOutage)
    }

    @Test func accessibilityLabel_namesTheProviderOnlyWhenItIsDown() {
        let healthy = AccountCard.rows(
            accounts: [rec("c1", .claude, name: "A")],
            readings: ["c1": windowReading(0.1, 0.1)],
            statuses: [.claude: status(.operational)],
            isAuthenticated: { _ in true }, maskEmail: true
        )[0]
        #expect(!healthy.accessibilityLabel.contains("operational"))

        let down = AccountCard.rows(
            accounts: [rec("c1", .claude, name: "A")],
            readings: ["c1": windowReading(0.1, 0.1)],
            statuses: [.claude: status(.majorOutage)],
            isAuthenticated: { _ in true }, maskEmail: true
        )[0]
        #expect(down.accessibilityLabel.contains("Claude is reporting major outage"))
    }

    // MARK: - Live activity

    @Test func lastActivity_isTheNewestAcrossTrackedSessions() {
        let snap = UsageSnapshotFactory.make(lastActivities: [now.addingTimeInterval(-600), now.addingTimeInterval(-30)])
        #expect(AccountCard.lastActivity(snap) == now.addingTimeInterval(-30))
        #expect(AccountCard.lastActivity(nil) == nil)
        #expect(AccountCard.lastActivity(UsageSnapshotFactory.make()) == nil)
    }

    @Test func isLive_withinFiveMinutesOnly() {
        #expect(AccountCard.isLive(lastActivity: now.addingTimeInterval(-10), now: now))
        #expect(AccountCard.isLive(lastActivity: now.addingTimeInterval(-299), now: now))
        #expect(!AccountCard.isLive(lastActivity: now.addingTimeInterval(-300), now: now))
        #expect(!AccountCard.isLive(lastActivity: now.addingTimeInterval(-3_600), now: now))
        #expect(!AccountCard.isLive(lastActivity: nil, now: now))
    }

    @Test func rows_carryLastActivity_fromTheCardsOwnProvider() {
        let cards = AccountCard.rows(
            accounts: [rec("c1", .claude), rec("x1", .codex)],
            readings: ["c1": windowReading(0.3, 0.2), "x1": windowReading(0.1, 0.1, provider: .codex)],
            statuses: [:],
            snapshots: [.claude: UsageSnapshotFactory.make(lastActivities: [now])],
            isAuthenticated: { _ in true }, maskEmail: true
        )
        #expect(cards[0].lastActivity == now)
        #expect(cards[1].lastActivity == nil)
    }

    // MARK: - The identity an alias covers

    private func aliased(_ id: String, name: String?, identity: String?, provider: AIProvider = .codex) -> AccountRecord {
        AccountRecord(id: id, displayName: name, addedAt: now, provider: provider, discoveredIdentity: identity)
    }

    private func identityCards(_ accounts: [AccountRecord], maskEmail: Bool) -> [AccountCard] {
        AccountCard.rows(
            accounts: accounts,
            readings: Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, windowReading(0.1, 0.1, provider: $0.provider)) }),
            statuses: [:], isAuthenticated: { _ in true }, maskEmail: maskEmail
        )
    }

    /// The card's name stays the alias — it is the header line at 275pt. The identity
    /// behind it comes back separately, for its own line under the gauges.
    @Test func rows_carryTheIdentityAnAliasCovers_whenUnmasked() {
        let cards = identityCards([aliased("x1", name: "API Rates", identity: "kyle@example.com")], maskEmail: false)
        #expect(cards[0].identity == "API Rates")
        #expect(cards[0].hiddenIdentity == "kyle@example.com")
    }

    @Test func rows_dropTheIdentityWhenMasked() {
        let cards = identityCards([aliased("x1", name: "API Rates", identity: "kyle@example.com")], maskEmail: true)
        #expect(cards[0].hiddenIdentity == nil)
    }

    /// Without an alias the header already *is* the identity; a second line would
    /// print it twice.
    @Test func rows_haveNoHiddenIdentityWithoutAnAlias() {
        let cards = identityCards([aliased("x1", name: nil, identity: "kyle@example.com")], maskEmail: false)
        #expect(cards[0].identity == "kyle@example.com")
        #expect(cards[0].hiddenIdentity == nil)
    }

    /// Claude's discovered identity is a workspace name, not an email — never masked by
    /// `maskedEmail`, but still the answer to "which account is this?".
    @Test func rows_coverAClaudeWorkspaceToo() {
        let cards = identityCards([aliased("c1", name: "Work", identity: "Ringier Workspace", provider: .claude)], maskEmail: false)
        #expect(cards[0].hiddenIdentity == "Ringier Workspace")
    }

    /// A signed-out card is exactly where "which account is this?" bites hardest — it
    /// is the one you are about to sign back in.
    @Test func rows_keepTheIdentityOnASignedOutCard() {
        let cards = AccountCard.rows(
            accounts: [aliased("x1", name: "API Rates", identity: "kyle@example.com")],
            readings: [:], statuses: [:], isAuthenticated: { _ in false }, maskEmail: false
        )
        #expect(cards[0].state == .signedOut)
        #expect(cards[0].hiddenIdentity == "kyle@example.com")
    }

    @Test func accessibilityLabel_speaksTheIdentityAfterTheName() {
        let cards = identityCards([aliased("x1", name: "API Rates", identity: "kyle@example.com")], maskEmail: false)
        #expect(cards[0].accessibilityLabel.hasPrefix("Codex account API Rates, kyle@example.com"))
    }
}
