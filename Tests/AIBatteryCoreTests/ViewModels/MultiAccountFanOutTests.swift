import Foundation
import Testing
@testable import AIBatteryCore

// End-to-end coverage for the multi-account menu bar fan-out orchestration
// (`MultiAccountFanOut.resolve`) and its shared eligible-account filter
// (`AccountStore.multiAccountDisplayIDs`). The orchestration runs the real
// concurrent `TaskGroup` against mock dependencies, so seed dedup, toggle-off
// clearing, and missing-token handling are exercised for real — not just the
// pure render path that `MenuBarMultiAccountTextTests` already covers.

@MainActor
@Suite("MultiAccountFanOut")
struct MultiAccountFanOutTests {
    // MARK: - Mocks

    /// Records every account ID it is asked to fetch, so tests can assert seed dedup.
    @MainActor
    final class MockRateLimitFetcher: RateLimitFetching {
        var resultsByID: [String: RateLimitUsage]
        /// Per-minute limits for API-key accounts (no windows).
        var standardByID: [String: StandardRateLimits] = [:]
        private(set) var fetchedIDs: [String] = []

        init(resultsByID: [String: RateLimitUsage], standardByID: [String: StandardRateLimits] = [:]) {
            self.resultsByID = resultsByID
            self.standardByID = standardByID
        }

        func fetch(accessToken: String, accountId: String) async -> APIFetchResult {
            fetchedIDs.append(accountId)
            return APIFetchResult(rateLimits: resultsByID[accountId], standardLimits: standardByID[accountId], profile: nil)
        }
    }

    @MainActor
    final class MockAccountProvider: MultiAccountTokenProviding {
        var displayIDs: [String]
        var tokensByID: [String: String]

        init(displayIDs: [String], tokensByID: [String: String]) {
            self.displayIDs = displayIDs
            self.tokensByID = tokensByID
        }

        func multiAccountDisplayIDs() -> [String] {
            displayIDs
        }

        func accessToken(for accountId: String) async -> String? {
            tokensByID[accountId]
        }
    }

    // MARK: - Helpers

    private static func usage(_ fiveHour: Double, overallStatus: String = "allowed") -> RateLimitUsage {
        RateLimitUsage(
            representativeClaim: RateLimitUsage.fiveHourWindow,
            fiveHourUtilization: fiveHour,
            fiveHourReset: nil,
            fiveHourStatus: "allowed",
            sevenDayUtilization: 0,
            sevenDayReset: nil,
            sevenDayStatus: "allowed",
            overallStatus: overallStatus
        )
    }

    private static func tokens(_ ids: [String]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: ids.map { ($0, "token-\($0)") })
    }

    // MARK: - Orchestration

    @Test("Toggle off returns nil (caller clears its map) and fetches nothing")
    func toggleOffReturnsNil() async {
        let fetcher = MockRateLimitFetcher(resultsByID: ["a": Self.usage(0.42)])
        let provider = MockAccountProvider(displayIDs: ["a", "b"], tokensByID: Self.tokens(["a", "b"]))

        let result = await MultiAccountFanOut.resolve(
            enabled: false, seed: nil, provider: provider, fetcher: fetcher
        )

        #expect(result == nil)
        #expect(fetcher.fetchedIDs.isEmpty)
    }

    @Test("Toggle on, two accounts: fetches both and populates both")
    func twoAccountsPopulated() async {
        let fetcher = MockRateLimitFetcher(resultsByID: ["a": Self.usage(0.42), "b": Self.usage(0.23)])
        let provider = MockAccountProvider(displayIDs: ["a", "b"], tokensByID: Self.tokens(["a", "b"]))

        let result = await MultiAccountFanOut.resolve(
            enabled: true, seed: nil, provider: provider, fetcher: fetcher
        )

        #expect(Set(result?.keys ?? [:].keys) == ["a", "b"])
        #expect(Set(fetcher.fetchedIDs) == ["a", "b"])
        #expect((result?["a"]?.windows?.fiveHourPercent ?? -1) == 42)
        #expect((result?["b"]?.windows?.fiveHourPercent ?? -1) == 23)
    }

    @Test("Seed dedup: the seeded active account is NOT re-fetched")
    func seedDedup() async {
        let fetcher = MockRateLimitFetcher(resultsByID: ["b": Self.usage(0.23), "c": Self.usage(0.99)])
        let provider = MockAccountProvider(displayIDs: ["a", "b", "c"], tokensByID: Self.tokens(["a", "b", "c"]))

        let result = await MultiAccountFanOut.resolve(
            enabled: true,
            seed: (accountId: "a", reading: AccountReading(windows: Self.usage(0.42), apiLimits: nil, fetchedAt: .now, isCached: false, source: nil)),
            provider: provider,
            fetcher: fetcher
        )

        // "a" comes from the seed, never the network.
        #expect(Set(fetcher.fetchedIDs) == ["b", "c"])
        #expect(fetcher.fetchedIDs.contains("a") == false)
        #expect(Set(result?.keys ?? [:].keys) == ["a", "b", "c"])
        #expect((result?["a"]?.windows?.fiveHourPercent ?? -1) == 42)
    }

    @Test("Seed only (no other eligible accounts): seeds without any fetch")
    func seedOnly() async {
        let fetcher = MockRateLimitFetcher(resultsByID: [:])
        let provider = MockAccountProvider(displayIDs: ["a"], tokensByID: Self.tokens(["a"]))

        let result = await MultiAccountFanOut.resolve(
            enabled: true,
            seed: (accountId: "a", reading: AccountReading(windows: Self.usage(0.42), apiLimits: nil, fetchedAt: .now, isCached: false, source: nil)),
            provider: provider,
            fetcher: fetcher
        )

        #expect(fetcher.fetchedIDs.isEmpty)
        #expect(Set(result?.keys ?? [:].keys) == ["a"])
    }

    @Test("Missing token: that account is skipped without crashing")
    func missingTokenSkipped() async {
        let fetcher = MockRateLimitFetcher(resultsByID: ["a": Self.usage(0.42), "b": Self.usage(0.23)])
        // Only "a" has a token; "b" has none.
        let provider = MockAccountProvider(displayIDs: ["a", "b"], tokensByID: Self.tokens(["a"]))

        let result = await MultiAccountFanOut.resolve(
            enabled: true, seed: nil, provider: provider, fetcher: fetcher
        )

        #expect(Set(result?.keys ?? [:].keys) == ["a"])
        #expect(fetcher.fetchedIDs == ["a"]) // "b" returned before reaching fetch (nil token)
    }

    @Test("Fetch without rate limits: that account is excluded from the map, others kept")
    func nilRateLimitsSkipped() async {
        // "b" has a valid token and IS fetched, but the fetch yields no rate
        // limits (auth failure / endpoint down with empty cache). It must drop
        // out of the map — the menu bar renders "—" for it — without taking
        // "a" down with it.
        let fetcher = MockRateLimitFetcher(resultsByID: ["a": Self.usage(0.42)])
        let provider = MockAccountProvider(displayIDs: ["a", "b"], tokensByID: Self.tokens(["a", "b"]))

        let result = await MultiAccountFanOut.resolve(
            enabled: true, seed: nil, provider: provider, fetcher: fetcher
        )

        #expect(Set(result?.keys ?? [:].keys) == ["a"])
        #expect(Set(fetcher.fetchedIDs) == ["a", "b"]) // unlike the no-token case, "b" WAS fetched
    }

    @Test("No eligible accounts and no seed returns nil")
    func emptyReturnsNil() async {
        let fetcher = MockRateLimitFetcher(resultsByID: [:])
        let provider = MockAccountProvider(displayIDs: [], tokensByID: [:])

        let result = await MultiAccountFanOut.resolve(
            enabled: true, seed: nil, provider: provider, fetcher: fetcher
        )

        #expect(result == nil)
        #expect(fetcher.fetchedIDs.isEmpty)
    }

    // MARK: - Shared eligible-account filter (Finding 3)

    private static func record(_ id: String) -> AccountRecord {
        AccountRecord(id: id, displayName: nil, billingType: nil, addedAt: Date())
    }

    @Test("Display IDs exclude pending and unauthenticated accounts, preserve order")
    func displayIDsFilter() {
        let accounts = [Self.record("pending-x"), Self.record("org-a"), Self.record("org-b")]
        // org-a authenticated, org-b not.
        let ids = AccountStore.multiAccountDisplayIDs(
            accounts: accounts,
            isAuthenticated: { $0 == "org-a" }
        )
        #expect(ids == ["org-a"]) // pending-x excluded (pending), org-b excluded (unauthenticated)
    }

    @Test("Display IDs follow store order when all eligible")
    func displayIDsOrder() {
        let accounts = [Self.record("org-a"), Self.record("org-b"), Self.record("org-c")]
        let ids = AccountStore.multiAccountDisplayIDs(accounts: accounts, isAuthenticated: { _ in true })
        #expect(ids == ["org-a", "org-b", "org-c"])

        let reordered = [Self.record("org-c"), Self.record("org-a"), Self.record("org-b")]
        let ids2 = AccountStore.multiAccountDisplayIDs(accounts: reordered, isAuthenticated: { _ in true })
        #expect(ids2 == ["org-c", "org-a", "org-b"])
    }

    // MARK: - AccountReading routing (overview)

    @Test("API-key account lands in apiLimits; a failed fetch keeps the previous reading as cached")
    func routesStandardLimits_andCarriesPrevious() async throws {
        let std = try #require(StandardRateLimits.parse(openAIHeaders: [
            "x-ratelimit-limit-requests": "100", "x-ratelimit-remaining-requests": "20",
            "x-ratelimit-limit-tokens": "1000", "x-ratelimit-remaining-tokens": "900",
        ], now: .now))
        let fetcher = MockRateLimitFetcher(resultsByID: [:], standardByID: ["api-1": std])
        let provider = MockAccountProvider(displayIDs: ["api-1", "dead"], tokensByID: Self.tokens(["api-1", "dead"]))
        let previous: [String: AccountReading] = [
            "dead": AccountReading(windows: Self.usage(0.5), apiLimits: nil, fetchedAt: .now, isCached: false, source: nil),
        ]

        let result = await MultiAccountFanOut.resolve(
            enabled: true, seed: nil, previous: previous, provider: provider, fetcher: fetcher
        )

        #expect(result?["api-1"]?.apiLimits?.peakPercent == 80)
        #expect(result?["api-1"]?.windows == nil)
        #expect(result?["dead"]?.isCached == true)
        #expect(result?["dead"]?.windows?.fiveHourPercent == 50)
    }

    @Test("Without a previous reading, a failed fetch drops the slot")
    func failedFetchWithoutPrevious_dropsSlot() async {
        let fetcher = MockRateLimitFetcher(resultsByID: ["a": Self.usage(0.1)])
        let provider = MockAccountProvider(displayIDs: ["a", "dead"], tokensByID: Self.tokens(["a", "dead"]))
        let result = await MultiAccountFanOut.resolve(enabled: true, seed: nil, provider: provider, fetcher: fetcher)
        #expect(Set(result?.keys ?? [:].keys) == ["a"])
    }

    // MARK: - Status feeds for every provider on screen

    @Test("otherProviders lists providers with an eligible account other than the active one")
    func otherProviders_excludesActive_andDeduplicates() {
        let claude1 = AccountRecord(id: "c1", addedAt: Date(), provider: .claude)
        let claude2 = AccountRecord(id: "c2", addedAt: Date(), provider: .claude)
        let codex = AccountRecord(id: "x1", addedAt: Date(), provider: .codex)

        #expect(MultiAccountFanOut.otherProviders(eligible: [claude1, codex], active: .claude) == [.codex])
        #expect(MultiAccountFanOut.otherProviders(eligible: [claude1, codex], active: .codex) == [.claude])
        // Several accounts of the same provider yield one entry.
        #expect(MultiAccountFanOut.otherProviders(eligible: [claude1, claude2, codex], active: .codex) == [.claude])
        // Single-provider account sets have nothing extra to poll.
        #expect(MultiAccountFanOut.otherProviders(eligible: [claude1, claude2], active: .claude).isEmpty)
        #expect(MultiAccountFanOut.otherProviders(eligible: [], active: .claude).isEmpty)
    }
}

// MARK: - Active-account exclusion (N+1 / double-billing)

@MainActor
@Suite("MultiAccountFanOut active-account exclusion")
struct MultiAccountFanOutExclusionTests {
    private static func usage(_ fiveHour: Double) -> RateLimitUsage {
        RateLimitUsage(
            representativeClaim: RateLimitUsage.fiveHourWindow,
            fiveHourUtilization: fiveHour,
            fiveHourReset: nil,
            fiveHourStatus: "allowed",
            sevenDayUtilization: 0,
            sevenDayReset: nil,
            sevenDayStatus: "allowed",
            overallStatus: "allowed"
        )
    }

    private static func perMinute(requestsRemaining: Int) -> StandardRateLimits {
        StandardRateLimits(
            requestsLimit: 100,
            requestsRemaining: requestsRemaining,
            requestsReset: nil,
            tokensLimit: 1_000,
            tokensRemaining: 1_000,
            tokensReset: nil
        )
    }

    /// An API-key account's probe returns `rateLimits: nil` (its limits live in
    /// `standardLimits`), so it could never produce a windowed seed. Before the fix the
    /// active key was therefore left in `idsToFetch` and probed a SECOND time every
    /// cycle — a real, billed `/v1/responses` request per poll.
    @Test("API-key active account seeds from apiLimits and is never re-probed")
    func apiKeyActiveAccountSeeds() async {
        let fetcher = MultiAccountFanOutTests.MockRateLimitFetcher(
            resultsByID: ["b": Self.usage(0.23)]
        )
        let provider = MultiAccountFanOutTests.MockAccountProvider(
            displayIDs: ["key", "b"],
            tokensByID: ["key": "token-key", "b": "token-b"]
        )
        let seedReading = AccountReading(
            windows: nil, apiLimits: Self.perMinute(requestsRemaining: 40),
            fetchedAt: .now, isCached: false, source: nil
        )

        let result = await MultiAccountFanOut.resolve(
            enabled: true,
            seed: (accountId: "key", reading: seedReading),
            excluding: "key",
            provider: provider,
            fetcher: fetcher
        )

        #expect(fetcher.fetchedIDs.contains("key") == false)
        #expect(Set(fetcher.fetchedIDs) == ["b"])
        #expect(result?["key"]?.apiLimits?.peakPercent == 60)
    }

    /// When the active account's own fetch was served from cache there is no seed, but
    /// re-fetching it hits the very endpoint that just failed. Exclude it and carry its
    /// previous reading forward instead.
    @Test("Cached active fetch: active account is not re-fetched, previous reading carried forward")
    func cachedActiveAccountCarriesForward() async {
        let fetcher = MultiAccountFanOutTests.MockRateLimitFetcher(
            resultsByID: ["b": Self.usage(0.23)]
        )
        let provider = MultiAccountFanOutTests.MockAccountProvider(
            displayIDs: ["a", "b"],
            tokensByID: ["a": "token-a", "b": "token-b"]
        )
        let previous: [String: AccountReading] = [
            "a": AccountReading(
                windows: Self.usage(0.77), apiLimits: nil,
                fetchedAt: .now, isCached: false, source: nil
            ),
        ]

        let result = await MultiAccountFanOut.resolve(
            enabled: true,
            seed: nil,
            excluding: "a",
            previous: previous,
            provider: provider,
            fetcher: fetcher
        )

        #expect(fetcher.fetchedIDs.contains("a") == false)
        #expect(Set(fetcher.fetchedIDs) == ["b"])
        #expect((result?["a"]?.windows?.fiveHourPercent ?? -1) == 77)
        #expect(result?["a"]?.isCached == true)
    }

    /// Excluding the only account, with no seed and nothing to carry forward, must not
    /// invent a slot — the caller clears its map.
    @Test("Excluded active account with no seed and no history is simply absent")
    func excludedWithNoHistoryIsAbsent() async {
        let fetcher = MultiAccountFanOutTests.MockRateLimitFetcher(resultsByID: [:])
        let provider = MultiAccountFanOutTests.MockAccountProvider(
            displayIDs: ["a"], tokensByID: ["a": "token-a"]
        )

        let result = await MultiAccountFanOut.resolve(
            enabled: true, seed: nil, excluding: "a", provider: provider, fetcher: fetcher
        )

        #expect(fetcher.fetchedIDs.isEmpty)
        #expect(result == nil)
    }

    // MARK: - Launch paint from cache

    /// The overview's cards open on each account's cached reading instead of waiting
    /// for the first fan-out, which lands only after the Keychain read and a cold scan
    /// of the local logs (10+ seconds with large logs). Accounts with nothing cached,
    /// or no known provider, are left out rather than shown as an empty reading.
    @Test func cachedReadings_seedEveryAccountWithACache_markedCached() {
        let fetchedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let readings = UsageViewModel.cachedReadings(
            accountIds: ["claude-1", "codex-1", "empty", "unknown"],
            providerOf: { $0 == "unknown" ? nil : ($0.hasPrefix("codex") ? .codex : .claude) },
            cache: { _, id in
                id == "empty"
                    ? APIFetchResult(rateLimits: nil, profile: nil)
                    : APIFetchResult(rateLimits: Self.usage(id == "codex-1" ? 0.12 : 0.17), profile: nil, fetchedAt: fetchedAt, isCached: true)
            },
            now: fetchedAt
        )
        #expect(Set(readings.keys) == ["claude-1", "codex-1"])
        #expect(readings["claude-1"]?.isCached == true)
        #expect(readings["codex-1"]?.worstPercent == 12)
    }
}
