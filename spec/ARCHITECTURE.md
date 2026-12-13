# Architecture

## App Entry Point

```
@main AIBatteryApp: App
  └─ AppDelegate (NSApplicationDelegateAdaptor)
       └─ StatusBarManager.setup(viewModel:oauthManager:)
            ├─ NSStatusItem: native button with a single combined button.image (text + star baked in)
            └─ PopoverPanel (floating NSPanel, borderless)
                 └─ NSHostingView → PopoverContentView (controlBackgroundColor background)
                      └─ Group { UsagePopoverView | AuthView }
```

`StatusBarManager` owns the `NSStatusItem` and a floating `NSPanel` directly, bypassing SwiftUI's `MenuBarExtra`. The panel uses `hidesOnDeactivate = false`, `isFloatingPanel = true`, and `.statusBar` window level so it stays open regardless of focus changes — only closes on status item click or Escape.

Single `UsageViewModel` owns all state. Views read `viewModel.snapshot`.

Auth gating: `isAuthenticated` drives whether UsagePopoverView or AuthView is shown. Multi-account add-account flow is handled inline by UsagePopoverView (shows AuthView as overlay, parameterised by `AIProvider`).

**Two providers, one pipeline.** Every account carries an `AIProvider` (`.claude` / `.codex`). The architecture is "provider seams on the existing pipeline" (original design spec kept in history: `git show 8f3d600:docs/superpowers/specs/2026-09-02-codex-support-design.md`): one `AccountStore`, one `UsageViewModel`, one `UsageSnapshot`/UI. Provider dispatch happens at exactly these boundaries, always keyed off the **active account's provider**:

| Boundary | Claude | Codex |
|---|---|---|
| Auth | `OAuthManager` paste-code PKCE flow | ChatGPT: `CodexAuthSession` + `CodexCallbackServer` (localhost:1455 redirect) + `CodexTokenClient`; API key: `registerCodexAPIKey` (Keychain, no refresh); one-click `CodexAuthFileImporter` from `~/.codex/auth.json` (either mode) |
| Token storage | The one Keychain item `refreshTokens`, key `<accountId>` | Same item, key `codex_<accountId>` (`OAuthManager.tokenStorageKey`) |
| Rate limits | `RateLimitFetcher` (`/api/oauth/usage` → probes) | `CodexRateLimitFetcher`: subscriptions → windows, Business/Enterprise → credit budget (`chatgpt.com/backend-api/wham/usage` → session-log fallback); API keys → per-minute `x-ratelimit-*` via `api.openai.com/v1/responses` probe; per-account endpoint backoff |
| Local data | `SessionLogReader` (`~/.claude/projects`) + `StatsCacheReader` | `CodexSessionLogReader` (`~/.codex/sessions`, no stats cache) — both implement `UsageEntrySource` |
| Aggregation | `UsageAggregator(provider: .claude)` | `UsageAggregator(provider: .codex)` — same class, `gpt-` model filter, JSONL-derived `firstSessionDate` |
| Pricing / names / context | Claude tables | `OpenAIModelPricing`, `gpt-` branch in `ModelNameMapper`, `TokenHealthConfig.openAIDefaultContextWindow` |
| Status feed | `StatusChecker.shared` (`StatusFeedConfig.claude`) | `StatusChecker.codex` (`StatusFeedConfig.codex`, filtered to Codex components) |
| File watching | FSEvents on `~/.claude/projects` + DispatchSource on `stats-cache.json` | second FSEvents root on `~/.codex/sessions` |
| UI vocabulary | "7-Day", ✦ glyph, `claude.ai/settings/usage`, `status.claude.com` | "Weekly", ⬡ glyph, `chatgpt.com/codex/settings/usage`, `status.openai.com` |
| Attribution | Always `.all` — no per-account split | Decided in `UsageViewModel.aggregateOffMain`, applied in `UsageAggregator.aggregate` (one pass, `AggregateResult.detail` / `.providerWide`): the active detail view is attributed only with ≥ 2 ChatGPT-backed Codex accounts, never for the overview's background pass |

Local logs are machine-wide per provider: every Codex account shows the same `~/.codex/sessions` analytics (exactly as multiple Claude accounts share `~/.claude`).

**Per-account readings.** The multi-account fan-out (`MultiAccountFanOut.resolve`) returns one `AccountReading` per eligible account — windowed limits (Claude, Codex ChatGPT, credit budgets) *or* per-minute API-key limits — and runs whenever the menu-bar toggle is on **or** ≥ 2 eligible accounts exist (`FanOutGate`), because it is also the data source of the multi-account overview.

## Data Flow

```
                         ┌──────────────────┐
                         │  UsageViewModel   │  active account → AIProvider
                         │  (refresh loop)   │
                         └────────┬─────────┘
                                  │ dispatch by provider
        ┌─────────────────────────┼─────────────────────────┐
        ▼                         ▼                         ▼
 RateLimitFetcher /        StatusChecker.shared /    UsageAggregator(.claude) /
 CodexRateLimitFetcher     StatusChecker.codex       UsageAggregator(.codex)
 → APIFetchResult          (status.claude /          (merge local data → UsageSnapshot.provider)
   (rateLimits +           status.openai, filtered)          │
    provider tag)                              ┌─────────────┴─────────────┐
                                               ▼                           ▼
                                   Claude: StatsCacheReader +    Codex: CodexSessionLogReader
                                           SessionLogReader              (~/.codex/sessions JSONL)
                                           (~/.claude)
```

`refresh()` runs: gets active account + token from `OAuthManager`, resolves the account's provider once, and passes the token to that provider's fetcher (`RateLimitFetcher.fetch` or `CodexRateLimitFetcher.fetch`). The provider's status check runs concurrently. After fetch, Claude accounts resolve pending identity / update metadata (Codex identities are fixed at auth time from the ID token). Aggregation runs off-main in the provider's aggregator; `UsageSnapshot.provider` tells the views which vocabulary and links to use.

`providerSnapshots: [AIProvider: UsageSnapshot]` (the multi-account overview cards' data source) is published **only** from inside `UsageViewModel.aggregateOffMain`, as `result.providerWide` from the same one-pass `AggregateResult` that produces the (possibly attributed) `snapshot` the detail view reads. It is never derived from, or mirrored off, `snapshot` — that would leak a per-account attributed total onto a provider-wide card.

## Refresh Triggers

| Trigger | Interval | Source | Scope |
|---------|----------|--------|-------|
| Timer | refreshInterval (default 120s, user-configurable 30–300s) | UsageViewModel.pollingTimer | Full `refresh()` (network + aggregation) |
| Stats cache write | 2 sec debounce | FileWatcher (DispatchSource on stats-cache.json) | **Local-only** `refreshLocalData()` — re-aggregates JSONL with the currently displayed rate limits; no network fetch, no poll-timer reset |
| JSONL file change | 2 sec FSEvent latency | FileWatcher (FSEventStream on ~/.claude/projects/) | **Local-only** `refreshLocalData()` (same as above) |
| Codex rollout write | 2 sec FSEvent latency | FileWatcher (second FSEventStream on ~/.codex/sessions/, only when the directory exists) | **Local-only** `refreshLocalData()` — invalidates only `CodexSessionLogReader` |
| Fallback | 60 sec | FileWatcher fallback timer | **Local-only** `refreshLocalData()` (same as above) |
| Account switch | On click | Account picker in header | Full `refresh()` |
| Sleep/wake | Immediate on wake | NSWorkspace.willSleepNotification / didWakeNotification | Full `refresh()` (after cached instant-paint) |
| Network recovery | On connectivity restored | NetworkMonitor (NWPathMonitor) | Full `refresh()` |
| Adaptive extension | Doubles interval (up to 5 min) after 3 unchanged cycles; local JSONL changes since the last poll count as "changed" so active use never backs off | AdaptivePollingState | Timer cadence only |

## Project Tree

```
AIBatteryApp/
  AIBatteryApp.swift              — @main, imports AIBatteryCore, AppDelegate + Settings { EmptyView() }, initializes StatusBarManager
AIBattery/
  Info.plist                      — LSUIElement = YES (no Dock icon)
  AIBattery.entitlements          — Direct-download entitlements (sandbox disabled)
  AIBattery-AppStore.entitlements — App Store entitlements (sandbox + network.client + .claude/ read)
  PrivacyInfo.xcprivacy           — Privacy manifest (UserDefaults + FileTimestamp API declarations)
  Resources/                      — SPM resources (`.copy("Resources")`): claude.svg, openai.svg brand marks (Simple Icons, CC0)
  Models/
    AIProvider.swift              — `.claude` / `.codex` enum: display name, glyph (✦ / ⬡, menu bar only), SF-symbol fallback, secondary-window label ("7-Day" / "Weekly")
    AIProvider+Mark.swift         — Brand marks for the header badge: `markResourceName`, `markURL(for:)`, cached template `markImage` from Resources/*.svg
    AccountRecord.swift           — Per-account identity record (Codable, Identifiable); `provider` decodes as `.claude` for pre-Codex records
    APIFetchResult.swift          — Combined result from a single Messages API call
    APIProfile.swift              — Organization info from API response headers
    RateLimitUsage.swift          — The 5h/7d window model and its normalisation helpers (expired-window clearing, rollover-artifact suppression, spike confirmation); provider tag + optional window minutes (Codex payloads)
    RateLimitUsage+Parsing.swift  — Parsing it out of the wire formats: unified response headers and the Claude Code `client_data` JSON with its path tables. Pure functions, no state
    CodexUsageParser.swift        — Parses `wham/usage` JSON (windows, credit budget, plan — one pass) and session-log `rate_limits` snapshots into RateLimitUsage
    CodexDisplayKind.swift        — windows / credits / apiLimits layout selector
    CodexAccessMode.swift         — chatgpt / apiKey account access mode
    CodexCreditBudget.swift       — Spend-control budget + purchased-credit balance
    OpenAIModelPricing.swift      — `gpt-5.x` pricing table (longest-prefix match on the raw model ID)
    StatsCache.swift              — Codable for stats-cache.json
    SessionEntry.swift            — Codable for JSONL lines + AssistantUsageEntry (`creatorAccountId` from `session_meta`, context window, reasoning tokens, effort)
    UsageSnapshot.swift           — UsageSnapshot (carries `provider`), ModelTokenSummary
    ProjectTokenSummary.swift     — Per-project token totals + cost from JSONL cwd
    MetricMode.swift              — MetricMode enum (5h / 7d / context); `inForce` collapses a persisted 7d mode onto the one budget tab
    AccountCard.swift             — One overview card's reading: identity, plan, windows, `isLive(lastActivity:now:)`, `hiddenIdentity`; pure
    AccountReading.swift          — Per-account fan-out result (windows | per-minute API limits, `isCached`, `worstPercent`)
    PopoverMode.swift             — Overview / detail face selector + `onShow(remembered:)` and Escape routing
    TrendDirection.swift          — TrendDirection enum (up / down / flat)
    ClaudeSystemStatus.swift      — ClaudeSystemStatus (provider-neutral despite the name), StatusIndicator, StatusComponent
    TokenHealthConfig.swift       — Health thresholds + context window lookup
    TokenHealthStatus.swift       — HealthBand, HealthWarning, TokenHealthStatus (Identifiable by sessionId)
    ModelPricing.swift            — Per-model pricing lookup + cost calculation
    LocalUsageEstimate.swift      — Fallback token estimation when unified headers unavailable (calibration + plan tier)
    PlanTier.swift                — Claude plan tiers (Pro/Max 5×/Max 20×/Team) with estimated 5h/7d limits
    ClaudePlan.swift              — Anthropic OAuth profile → Claude plan (`billingType` "max_20x" etc.) + its label ("Max 20×"); pure
    RateLimitSource.swift         — Enum tracking where rate limit data came from (API / local estimate / standard)
    StandardRateLimits.swift      — Standard per-model request/token rate limits from API headers
  Services/
    AccountStore.swift            — Multi-account registry (UserDefaults persistence, max 3 per provider; Claude-first `displayOrdered`)
    OAuthManager.swift            — OAuth 2.0 PKCE flow, auto-refresh; `postToken` is `nonisolated static` so the network call releases MainActor cleanly. Concurrent-refresh serialization preserved via `refreshTasks[accountId]`
    OAuthManager+Codex.swift      — Codex provider routing: `tokenStorageKey`, `startCodexAuthFlow` / `completeCodexAuthFlow` / `cancelCodexAuthFlow`, `registerCodexAccount` (cap-guarded, returns Result)
    OAuthManagerTokenEndpoint.swift — The Anthropic token endpoint: `TokenResult` and `postToken`, which performs the exchange and classifies the outcome (`nonisolated static`, so the network suspension stays off the main actor; transport + retry policy injected)
    ProjectIdentity.swift         — `ProjectIdentityResolver`: cwd → project (symlink-resolved; a worktree folds into its parent repo by reading its `.git` file). Process-cached
    AccountIdentityRegistry.swift — The one list of account-id-keyed UserDefaults key shapes (calibration bases, observed-model and probe-model prefixes, the Codex rate-limit prefix) plus `migrate(from:to:)`, called from `resolveAccountIdentity` so a resolved id leaves no orphans. Stores with in-memory state keep their own `migrate`
    OAuthManagerMigrations.swift  — The two one-time launch Keychain migrations (legacy single-account layout → prefixed per-account entries, stale `accessToken_`/`expiresAt_` sweep). The third, a delete-and-re-add for `ThisDeviceOnly` accessibility, was removed in 3.5.0: `RefreshTokenVault` reaches the same end without a window that could lose the token. Each is gated by its own done-flag so a launch costs no Keychain calls once applied. Split out when `OAuthManager.swift` passed the 800-line ceiling
    OAuthManager+AuthError.swift  — `AuthError` (why a sign-in or refresh failed, and its copy), split out to keep OAuthManager.swift under 800 lines
    OAuthManager+SignInExpiry.swift — `expireSignIn` (a rejected sign-in keeps its account, as a sign-in card), `moveOffSignedOutActiveAccount`, and `hasRoomForSignIn` / `makeRoomForSignIn` (a signed-out account makes room at the per-provider cap)
    OAuthErrorBody.swift          — The recognisable parts of an OAuth error body, shared by both token clients: only a body like this makes a 400/401/403 final; `logCode` is the one part either client logs publicly
    CodexOAuth/
      CodexOAuthConstants.swift   — client-id, port 1455, scopes, authorize/token URLs lifted from codex-rs
      CodexAuthSession.swift      — In-flight PKCE state; awaits the redirect through `OneShotMailbox`
      OneShotMailbox.swift        — Main-actor one-shot mailbox (buffers a redirect that lands before the UI awaits it)
      CodexCallbackServer.swift   — One-shot NWListener on 127.0.0.1:1455, parses the OAuth redirect (`CodexCallbackParser`); delivers only on a constant-time state match (`disposition(for:expectedState:)`), 10 s per-connection deadline
      CodexTokenClient.swift      — Code exchange (form-encoded) + refresh (JSON) against auth.openai.com
      CodexAuthFileImporter.swift — Read-only import of `~/.codex/auth.json` (ChatGPT mode only) to seed the first Codex account
    CodexRateLimitFetcher.swift   — `chatgpt.com/backend-api/wham/usage` fetch, per-account cache/persistence (`aibattery_codexRateLimits_`), auth-failure counter, endpoint backoff, session-log fallback
    CodexSessionRateLimitScanner.swift — Tail-scans the newest rollout for the last `rate_limits` snapshot (fallback source, always `isCached`)
    UsageEntrySource.swift        — Protocol both session-log readers implement (readAllUsageEntries / invalidate / lastCorruptLineCount)
    CodexSessionLogParser.swift   — Per-file state machine: session_meta → identity, turn_context → model, token_count.last_token_usage → AssistantUsageEntry
    CodexSessionLogReader.swift   — (incremental tail parse: resumes at the last newline, restoring the parser state snapshotted before the trailing line) Streaming reader over `~/.codex/sessions/YYYY/MM/DD/*.jsonl` (fingerprint cache, eviction, symlink boundary)
    StatusFeedConfig+Codex.swift  — `StatusFeedConfig.codex`: status.openai.com filtered to the five Codex components
    OAuthTokenStorage.swift       — Keychain (refresh token) + UserDefaults (expiry) persistence layer extracted from OAuthManager
    RefreshTokenVault.swift       — Every account's refresh token in one Keychain item: read once, never written unread, adopts the pre-3.5 per-account items
    RateLimitFetcher.swift        — Main orchestration: `fetch()` entry point, `cachedOrEmpty` / `setCachedResult` public API, observed/working-model bookkeeping, Messages-API path (`buildHeaderResult` + `tryFetch`), and the pure helpers `parseRetryAfter` / `quotaThrottleLikely` (`nonisolated static`)
    RateLimitFetcher+UsageEndpoint.swift  — Dedicated `/api/oauth/usage` primary path: `interpretUsageEndpoint` (pure) + async `fetchUsageEndpoint` wrapper
    RateLimitFetcher+ClientData.swift     — Claude Code `/api/oauth/claude_cli/client_data` fallback path: `interpretClaudeCodeClientData` (pure), async `fetchClaudeCodeClientData` wrapper, and `containsStandardRateLimitHeaders` (`nonisolated static`, called from the Messages path too)
    ClaudePlanFetcher.swift       — Once-per-launch `GET /api/oauth/profile` per Claude account → `billingType`, behind a per-account `EndpointBackoff`; `interpret` + `accountsNeedingPlan` are pure
    RateLimitFetcher+Persistence.swift    — UserDefaults-backed per-account cache: `PersistedRateLimits` (file-private), `persistRateLimits` (called by `fetch` on success), `restorePersistedRateLimits` (called from init; runs `withClearedExpiredWindows()` so a stale `"throttled"` flag from before a long absence is dropped)
    StatsCacheReader.swift        — Reads + decodes stats-cache.json
    SessionLogReader.swift        — Claude JSONL streaming reader (`ChunkedFileReader`, one reused 64KB buffer; incremental tail parse keyed on a SHA-256 head digest)
    FileWatcher.swift             — DispatchSource + two FSEventStreams (~/.claude/projects, ~/.codex/sessions) for live updates
    UsageAggregator.swift         — Merges a provider's data sources → UsageSnapshot (one instance per provider); one pass (`AggregationPass`) yields an `AggregateResult` with both an attributed/detail snapshot and a provider-wide snapshot, keyed by `Attribution`
    Attribution.swift             — `Attribution` enum (`.all` / `.account(_:)`) + `partition(_:)`: splits a provider's entries into the active account's turns and everyone else's (Codex `creatorAccountId` only; Claude entries are always `.all`)
    TokenHealthMonitor.swift      — Analyzes session tokens → health status (single + top N sessions)
    TokenLedger.swift             — Persistent per-model token high-water marks (Application Support); series keyed `<id>` (provider-wide/default), `<id>#attributed` (per-account Codex detail), `codex#all` (provider-wide Codex, namespaced away from any single account's key)
    NetworkMonitor.swift          — NWPathMonitor connectivity observer (triggers refresh on recovery)
    StatusChecker.swift           — Feed-configurable Statuspage client (`StatusFeedConfig`; `.shared` = Claude, `.codex` = OpenAI); HTTP fetch + decode + parse via `nonisolated static func fetchAndParse(config:timeout:)` returning a `Sendable FetchOutcome`; optional component filter
    SingleInstanceGuard.swift     — POSIX flock single-instance guard, SIGTERM handler
    NotificationManager.swift     — Status outage + rate limit alerts, and "sign in again" when a provider ends a sign-in, via UNUserNotificationCenter (delivered only in the app process)
    LaunchAtLoginManager.swift    — SMAppService launch-at-login toggle
    VersionChecker.swift          — GitHub Releases update checker (24h cadence)
    SparkleUpdateService.swift     — Sparkle 2 wrapper for user-initiated auto-update
    SparkleUpdateDelegate.swift   — SPUUpdaterDelegate: error tracking + update cycle logging
  ViewModels/
    UsageViewModel.swift          — @MainActor ObservableObject, single source of truth (published state + init + `refresh()` coalescing + `aggregateOffMain` + account switching + deinit); owns one `UsageAggregator` per provider and routes every fetch/aggregate/status call by the active account's provider
    UsageViewModel+Refresh.swift  — The refresh cycle itself: `performRefresh` (network + aggregate + publish), `refreshLocalData` (file-system, local-only), and the publish helpers `updateSnapshot` / `updateAdaptivePolling` / `handlePostFetchAlerts` / `scheduleRolloverClear`. Split out when the main file passed the 800-line ceiling; the state it touches is declared without `private` because Swift's `private` is file-scoped
    UsageViewModel+Throttle.swift — Throttle-transition bookkeeping, kept next to its storage (the per-account `ThrottleTracker` map is a stored static, so it does not belong in the pure-helper file)
    UsageViewModel+Statics.swift  — `nonisolated static` pure helpers: refresh-interval clamping, error-message string, change detection, TTL-guarded effective rate-limits / values
    UsageViewModel+Lifecycle.swift — File watcher setup, sleep/wake/screen-lock observers, idle-suspend + activity-monitor resume, polling timer (start/restart/updateInterval)
    UsageViewModel+FanOut.swift   — Thin wrapper: `scheduleFanOut` + `fetchAllAccounts(seed:excluding:)` delegate to `MultiAccountFanOut.resolve` and assign the result to `perAccountReadings`. The active account is always excluded, seeded or not, so no cycle spends a second request on it
    MultiAccountFanOut.swift      — Multi-account fan-out orchestration → `[String: AccountReading]` (windows | per-minute apiLimits; previous reading carried forward on failure)
    ProviderDispatchingFetcher.swift — Routes each fan-out fetch: Claude → RateLimitFetcher, Codex ChatGPT → CodexRateLimitFetcher.fetch, Codex API key → fetchAPIKeyLimits (never the ChatGPT endpoint)
    UsageViewModel+ProviderRouting.swift — Aggregator / fetcher-cache / fetch / status routing by the active account's provider + Codex plan-name sync (toggle-gated, coalesced, seeded to avoid an N+1 fetch) + the `RateLimitFetching` / `MultiAccountTokenProviding` dependency seams (singletons in prod, mocks in tests) + the shared `multiAccountDisplayIDs` filter (non-pending AND authenticated). Standalone, not a `UsageViewModel` method, so it's unit-tested end-to-end without spinning up the VM's timers/watchers.
  Views/
    StatusItemCheck.swift         — The one log line after setup saying whether the menu bar item reached the screen (no autosave name: see `UI_SPEC.md`)
    StatusBarManager.swift        — NSStatusItem + floating NSPanel core: stored state, setup (observers/monitors/panel construction), deinit. Split per the UsageViewModel precedent; shared state declared non-private for cross-file extensions
    StatusBarManager+ButtonUpdate.swift — Menu-bar image rendering (`updateButton`), `MenuBarRenderKey` render-skip (image rebuilt only when text/percent-bucket/color/broken/sparkle/appearance changed), recovery sparkle
    StatusBarManager+Countdown.swift — Adaptive countdown ticker (1s/10s) + pure `countdownResetDate(for:now:)` reset selection
    StatusBarManager+Panel.swift  — Panel toggle/positioning (shared `buttonScreenRect`), `PopoverPanel`, `PopoverContentView`, `TransparentHostingView`
    MenuBarIcon.swift             — 4-pointed star NSImage (static): usage-band glow, broken star (throttled), recovery sparkle; quantized cache
    MenuBarIconGeometry.swift     — Star path geometry helpers (starPath, multiPointStarPath) + NSBezierPath→CGPath
    MenuBarMultiAccountText.swift — Pure builder for multi-account menu bar text (`42% | 23%`); worst-account percent + throttle + reset selection. Unit-tested without AppKit.
    UsagePopoverView.swift        — Thin popover orchestrator: wires sub-views via init params, owns state
    PopoverHeaderView.swift       — Header row: account chip, update arrow (when available) + gear
    UpdateArrowButton.swift       — Header/overview-footer arrow shown only when `availableUpdate` is set; click installs via Sparkle, right-click opens a context menu (release notes / check for updates); replaces the old update banner + gear badge
    SettingsGearButton.swift      — Gear icon opening Settings
    AccountChipView.swift         — Compact account chip (brand badge + provider + identity) whose click pops the AppKit switch/add NSMenu
    OverviewContentView.swift     — The multi-account face: one card per account, inset dividers, its own footer
    AccountCardView.swift         — One overview card: whole row is a Button, provider-tinted hover wash, brand-mark gesture, live dot, bar columns
    CreditBudgetSection.swift     — Codex credit-budget bar (spend-control plans) + Credits | Context toggle
    MetricToggleView.swift        — Segmented metric picker + auto mode button
    PopoverStateViews.swift       — PopoverErrorView, PopoverEmptyView, PopoverIdleFilteredView
    PopoverFooterView.swift       — One-row footer: provider-aware Usage/Status links, status indicator, refresh + freshness, Quit
    UsageGateViews.swift          — ProjectUsageGate, InsightsGate — data-availability wrappers
    Settings/
      SettingsRow.swift           — Inline settings container: account names + sub-sections
      RefreshSettingsSection.swift — Refresh interval slider + sliderMarks() helper
      DisplaySettingsSection.swift — Display toggles + idle session cutoff slider
      AlertSettingsSection.swift  — Status alerts + rate limit alerts
      LaunchAtLoginSection.swift  — Launch at Login toggle
      AboutSection.swift          — App name + version, Check for Updates / Install, release notes, licence link (opens NOTICE), Sparkle error
    AuthView.swift                 — OAuth login screen, parameterised by provider: Claude paste-code flow / Codex browser round-trip + "Import Codex CLI login"
    TutorialOverlay.swift         — First-launch 3-step walkthrough overlay
    Components/
      GaugeBar.swift              — Reusable progress gauge bar (single GeometryReader, clamps percent 0–100, uses Layout + ThemeColors)
      GaugeRow.swift              — Shared "labelled gauge row" shell: VStack[Header HStack + GaugeBar + TimelineView footer]. Accepts headerLeading / headerTrailing / footer ViewBuilders. Owns accessibility wiring and timeline schedule. Backs UsageBar (5h/7d) and StandardLimitBar.
      PanelPeriodicView.swift     — `TimelineView(.periodic)` that ticks only while the panel is on screen (`orderOut` never fires `onDisappear`); renders once with the current date while hidden; a view inserted while the panel is hidden starts from `PanelVisibility.isVisible` (set where `.panelDidShow` / `.panelDidDismiss` are posted) instead of ticking until the next dismiss
      ProviderBadge.swift         — The provider's bare brand mark, centred in an 18pt slot; owns the hover gesture per `AIProvider.markHoverMotion` (Claude blooms, Codex turns) and the Reduce Motion fallback
      LiveDot.swift               — Provider-coloured dot shown while a provider's CLI is active; breathes with a Core Animation layer animation (no per-frame app work), static under Reduce Motion
      BetaBadge.swift             — Small "beta" chip with an explanatory tooltip (Projects section)
      MiniTabs.swift              — Segmented choice in the metric tabs' style (Insights 5H | 7D | 12M; prominent: sign-in Claude | Codex)
      RollingDigits.swift         — `View.rollingDigits(_:)`: headline percentages roll to a new value (`numericText` content transition)
      SettingsToggle.swift        — Settings on/off row: mini system switch followed by its label
      LinkActionButton.swift      — Inline link-styled action button (Size.standard for settings, .compact for in-banner). One canonical implementation for Add Account, Test, Download, Install Update — all routed through ThemeColors.action with consistent icon/label spacing.
    UsageBarsSection.swift        — FiveHourBarSection + SevenDayBarSection rate limit bars; UsageBar.AlarmState gates throttle/limit alarm on confirmed (fresh) data
    LocalEstimateSection.swift    — Local token estimate display when unified headers unavailable (window label follows provider vocabulary)
    StandardLimitsSection.swift   — Standard per-model API rate limit display (fallback)
    AwaitingAPILimitsSection.swift — Spinner + "Waiting for the first API-limit probe…" placeholder for a Codex API-key account before its first `/v1/responses` probe lands
    TokenHealthSection.swift      — Context health gauge + warnings + multi-session chevron toggle
    TokenHealthSessionInfo.swift  — Session detail computation: label parts, tooltip, idle detection, time formatting, clipboard export
    ProjectUsageSection.swift     — Per-project token breakdown with cost (top 5 default, expand to 10)
    ActivityChartView.swift        — InsightsView core: struct declaration, @State/@AppStorage, cache logic, fingerprinting, and body
    InsightsCharts.swift           — extension InsightsView: areaGradient, chartLineStyle, sharedYAxis, dailyChart, hourlyChart, monthlyChart
    InsightsTrendCostSection.swift — extension InsightsView: trendSummary, trendRowTop/Bottom, windowedModelTokens, costSection
    InsightsRowsAndHover.swift     — extension InsightsView: insightRows, hover helpers, static formatters (formatHourLabel, compactCount, monthAbbrev)
    ActivityChartData.swift       — Chart data transformation layer (daily/hourly/monthly points)
    ActivityChartTrend.swift      — Trend computation: vs-yesterday/week/month comparisons + copy text
    CollapsibleSectionHeader.swift — Shared collapsible header with rotating chevron, used by 3 sections (Context, Projects, Insights)
    StyledDivider.swift            — Standardized divider: Divider() at 0.3 opacity, Spacing.tight vertical padding
    FooterLink.swift              — Footer link button with hover underline and external arrow
    RefreshButton.swift           — Refresh button with brief spin animation
    CopyableText.swift            — ViewModifier for click-to-copy: full CopyableModifier + lightweight LightCopyableModifier for dense areas
    MarqueeText.swift             — News-ticker scrolling text, supports multi-text cycling with cross-fade
  Utilities/
    TokenFormatter.swift          — Format tokens ("18.9M")
    ModelNameMapper.swift         — "claude-opus-4-6-20250929" → "Opus 4.6"; "gpt-5.6-sol" → "GPT-5.6 Sol"
    UserDefaultsKeys.swift        — Centralized @AppStorage / UserDefaults key constants
    DateFormatters.swift          — Shared DateFormatter / ISO8601DateFormatter instances (allocated once)
    Data+Newline.swift            — `firstNewlineIndex(from:)`: memchr-backed newline search shared by both JSONL readers
    ChunkedFileReader.swift       — `read(2)` into ONE reused 64KB buffer, shared by both JSONL readers (a `Data` per chunk was the launch footprint spike)
    AdaptivePollingState.swift    — Pure struct state machine for adaptive polling interval logic
    EndpointBackoff.swift         — Per-endpoint, per-account failure backoff on `RetryPolicy.statusCheck` (60s → 120s → 240s, 5 min cap, jitter); `shouldSkip` tolerates a backward clock jump
    FileStat.swift                — Modification date via `resourceValues` (9× cheaper than `attributesOfItem`), dropping NSURL's value cache first so a changed file never keeps its old fingerprint
    PercentFormat.swift           — Percent display rules for the bars and the menu bar (`display(_:)`)
    AppLogger.swift               — Structured os.Logger instances by category
    AlertThreshold.swift          — The rate limit alert slider's stops (60/70/80/90) + `snapped()` for pre-v3.4 values
    ClaudePaths.swift             — Centralized file paths for all Claude Code data locations
    CodexPaths.swift              — `~/.codex/sessions`, `~/.codex/auth.json` (read-only)
    JWTDecoder.swift              — Unverified-claims decode of the Codex ID/access token (account id, email, expiry)
    OAuthPKCE.swift               — Shared PKCE S256 verifier/challenge + state generation for both providers
    AppPaths.swift                — AIBattery's own Application Support directory (shared by SingleInstanceGuard + TokenLedger)
    SecureNetworking.swift        — Ephemeral URLSession + response size guard (2 MB limit) + resource timeout (30s)
    DurationFormatter.swift       — Compact time duration formatting ("2h 5m", "1d 1h", "soon")
    ThemeColors.swift             — Centralized color theming with colorblind-safe palette
    ThrottleTracker.swift         — Pure value type tracking throttle event transitions for trend display
    IdleSuspendPolicy.swift       — Pure idle-suspension policy (5-min threshold) — used by UsageViewModel to skip polling when machine idle
    Typography.swift              — Named font style tokens (sectionHeader, monoValue, tinyLabel, decorativeIcon, etc.) — caseless enum namespace
    Spacing.swift                 — Spacing/Layout/MotionConstants enums — caseless enum namespaces co-located
    KeychainHelper.swift          — Low-level macOS Keychain CRUD (extracted from OAuthManager); `read` tells found / not found / failed apart, `set` never deletes an item it failed to update, `delete` reports whether the item is gone
    RetryPolicy.swift             — Pure value-type exponential-backoff + jitter policy with `nonisolated static` API. 4 presets (`oauth`, `statusCheck`, `fileWatch`, `rateLimit`) carry historical values from CONSTANTS.md. Used by OAuthManager, StatusChecker, FileWatcher, RateLimitFetcher
    ReasoningVocabulary.swift     — "Thinking" vs "Reasoning" label by model prefix (Claude vs Codex/GPT)
Tests/AIBatteryCoreTests/
  MetricToggleViewTests.swift     — orderedModes ordering, allCases completeness, stable remaining order
  Utilities/
    TokenFormatterTests.swift     — format() for 0, 500, 1K, 2.5K, 15K, 1M, 3.2M, 150M, 1B, 3.2B, 10B + negatives + boundaries
    ModelNameMapperTests.swift    — displayName() for all model families, edge cases, empty, multi-hyphens
    UserDefaultsKeysTests.swift   — prefix validation, uniqueness
    ClaudePathsTests.swift        — path suffixes, URL↔path consistency, absolute paths
    ThemeColorsTests.swift        — Color theme tests (both modes, all bands)
    DateFormattersTests.swift     — format strings, round-trips, locale pinning
    AdaptivePollingStateTests.swift — threshold, doubling, cap, reset, constants
    SecureNetworkingTests.swift   — Ephemeral session config, singleton, size limit constant
    DurationFormatterTests.swift  — compact format, boundaries, days/hours/minutes
    RetryPolicyTests.swift        — exponential growth at multiple multipliers, cap behaviour, jitter bounds (200-sample fuzz), Retry-After parsing edge cases, preset value pinning, parity tests against pre-refactor OAuth/StatusCheck/FileWatch formulas
    ThrottleTrackerTests.swift    — Throttle transition detection, timestamp parsing, pruning, counting
    IdleSuspendPolicyTests.swift  — idle threshold, suspend policy edge cases
    MenuBarIconTests.swift        — cache key collisions, cache identity, boundary values
    SpacingTests.swift            — spacing constant values
    TypographyTests.swift         — typography token values
  Models/
    AccountRecordTests.swift      — Codable round-trip, pending identity, equatable
    MetricModeTests.swift         — rawValues, labels, allCases
    RateLimitUsageTests.swift     — parse() with full/partial/missing headers; computed properties
    APIProfileTests.swift         — parse() with both/one/no headers
    APIFetchResultTests.swift     — defaults, explicit cached flag, profile preservation
    TokenHealthConfigTests.swift  — contextWindow() exact/prefix/fallback; default thresholds
    StatsCacheTests.swift         — DailyActivity.parsedDate, LongestSession.durationFormatted, Codable round-trip
    ModelTokenSummaryTests.swift  — totalTokens sum
    ProjectTokenSummaryTests.swift — totalTokens sum
    TokenHealthStatusTests.swift  — suggestedAction per band, HealthBand rawValues
    SessionEntryTests.swift       — Codable decode from real JSONL, minimal entry, round-trip
    UsageSnapshotTests.swift      — totalTokens, percent(for:), projections, trends, busiest day
    ModelPricingTests.swift       — pricing lookup, cost calculation, formatCost, edge cases
    ClaudeSystemStatusTests.swift — status indicator parsing, severity, display names
    StandardRateLimitsTests.swift — standard rate limit header parsing + computed properties
    LocalUsageEstimateTests.swift — calibration band policy, predictive estimate thresholds
  Services/
    AccountStoreTests.swift       — Add/remove/update/merge, persistence, migration
    StatusIndicatorTests.swift    — from() all status strings, severity ordering, displayName
    StatusCheckerParsingTests.swift — incident impact escalation, component ID constants
    StatusCheckerConcurrencyTests.swift — nonisolated `fetchAndParse` callable from detached task; doesn't block MainActor
    SessionLogReaderTests.swift   — SessionEntry decoding, AssistantUsageEntry construction
    SessionLogReaderSymlinkTests.swift — Symlinked logs skipped (outside the tree and inside it); regular files kept
    SessionLogReaderDiscoveryTests.swift — TTL-based discovery fallback, cache expiry
    SessionLogReaderIntegrationTests.swift — End-to-end JSONL scanning + merge behavior
    SessionLogReaderRealDataTests.swift / CodexSessionLogReaderRealDataTests.swift — Opt-in (env-gated) full-scale scans of the developer's real trees: timing + ordering/uniqueness/cache invariants
    CodexSessionLogParserTests.swift — Codex rollout line state machine + AssistantUsageEntry field mapping (real-fixture lines)
    CodexSessionLogReaderTests.swift — Nested date-dir discovery (exact warm-walk cost, TTL expiry), fingerprint cache, eviction, deletion, partial tail, symlinked rollouts skipped
    ReaderIncrementalCacheTests.swift — Both readers: two files changed in one dirty cycle merge without duplicates; a deleted file's ids can come back from a new file (Claude)
    CodexTestDates.swift          — Helper, not tests: `thisMonth` (`YYYY/MM`) for rollout fixtures, so they never age past the retention horizon
    CodexRateLimitFetcherTests.swift / CodexRateLimitFetcherBackoffTests.swift — wham/usage interpretation, spike write-back, endpoint backoff
    CodexSessionRateLimitScannerTests.swift — session-log rate_limits fallback
    CodexAuthFileImporterTests / CodexCallbackParserTests / CodexOAuthConstantsTests / CodexTokenClientTests / OAuthManagerCodexRoutingTests / OneShotMailboxTests — Codex auth pieces
    StatusCheckerComponentFilterTests.swift / OpenAIStatusFeedTests.swift — feed config + Codex component filter
    TokenHealthMonitorTests.swift — band classification, overflow guards, turn warnings, velocity, rapid consumption, custom config
    TokenLedgerTests.swift        — high-water-mark merge, historical model restoration, per-account isolation, persistence, sort, file size guard
    NotificationManagerTests.swift — shouldAlert() pure function threshold tests
    VersionCheckerTests.swift     — semver comparison, tag stripping, cache behavior, persistence
    SparkleUpdateServiceTests.swift — Sparkle configuration verification via the never-started testable init (auto-check disabled; NEVER touches .shared — a started updater's failure alert hangs the suite)
    RateLimitFetcherTests.swift   — cache expiry, stale marking, multi-account isolation, Retry-After parsing, pending→resolved cache migration + launch orphan pruning
    RateLimitFetcherConcurrencyTests.swift — nonisolated header helpers (`parseRetryAfter`, `quotaThrottleLikely`) callable + actor-independent
    StatsCacheReaderTests.swift   — decode, caching, invalidation, full payload, file size guard
    UsageAggregatorTests.swift    — empty state, stats-only, JSONL-only, model filtering, dedup, project grouping
    UsageAggregatorIntegrationTests.swift — Full pipeline integration tests
    OAuthManagerTests.swift       — AuthError user messages, transient error classification
    OAuthManagerConcurrencyTests.swift — `postToken` callable from detached task; TokenResult/AuthError Sendable conformance; `isTransient` classifier pins the auth-vs-transient invariant; 10 concurrent `getAccessToken` calls don't deadlock
  ViewModels/
    UsageViewModelTests.swift     — Refresh interval clamping, error messages, effective value guard
    UsageViewModelIdleTests.swift — Idle threshold constants, suspend policy
    MultiAccountFanOutTests.swift — Fan-out orchestration (seed dedup, toggle-off clear, missing-token skip, API-key routing, carry-forward) + eligible-account filter
  Views/
    ActivityChartDataTests.swift  — 5H/7D/12M chart data transforms
    ActivityChartIsEmptyTests.swift — Empty state detection for chart modes
    ActivityTrendTests.swift      — Token-based trend computation (vs-yesterday/week/month)
    DeferredRenderingTests.swift  — Deferred rendering state machine
    GaugeBarTests.swift           — Percent clamping, bar rendering edge cases
    UsageBarAlarmStateTests.swift — Popover bar throttle/limit alarm gated on confirmed data (no false "Limit reached" on cached)
    InsightsViewFormatterTests.swift — Insights section formatting helpers
    SessionInfoFormatterTests.swift — Session detail formatting, idle detection, time
    StatusBarToggleTests.swift    — Status bar show/dismiss state transitions
    StatusBarCountdownResetDateTests.swift — Countdown reset-date selection (throttle/100%)
    MenuBarMultiAccountTextTests.swift — Multi-account text builder + display resolver
    LinkActionButtonTests.swift   — Link action button behavior
    PopoverFooterStatusSymbolTests.swift — Footer status symbol mapping and the provider-scoped status tooltip
    MoveTransitionBanTests.swift  — Guards against `.move(edge:)` transitions in the popover
docs/
  FAQ.md                          — Troubleshooting, context-health explainer, Gatekeeper/Keychain notes
  TODOS.md                        — Deferred work, grouped by area and ordered by priority
.github/
  dependabot.yml                  — Monthly PRs for the pinned Actions and the Swift package; ci.yml does not run on them, dispatch it by hand
.github/workflows/
  ci.yml                          — Build + test + bundle + launch smoke test on push/PR: `macos-26` (Xcode 26.6, blocking) and `xcode-27` (macOS 27 + Xcode 27, GitHub's image generally available since 2026-11-23; `continue-on-error`)
  lint.yml                        — SwiftFormat + SwiftLint on PRs targeting main (macos-15)
  release.yml                     — Release: build → launch smoke test → verify → GitHub Release → update Homebrew cask (macos-26, Xcode 26.6)
scripts/
  build-app.sh                    — Build release binary + .app bundle + zip/dmg
  update-homebrew.sh              — Auto-update KyleNesium/homebrew-tap cask (version + SHA256)
  generate-appcast.sh            — Generate appcast.xml for Sparkle update feed
  generate-icon.swift             — Generate AppIcon.icns (sparkle star, all macOS sizes)
  verify-release.sh               — Pre-release verification checks
  smoke-launch.sh                 — Start the built app, fail if it exits within 20 s (CI; see its header before running locally)
Package.swift                     — SPM manifest: AIBatteryCore, AIBattery, AIBatteryCoreTests
CHANGELOG.md                      — Release notes per version
```

## Build Configuration

- **SPM**: swift-tools-version 6.0, Swift 6 language mode (`.swiftLanguageMode(.v6)`) on all targets, 3 targets: AIBatteryCore (library), AIBattery (executable), AIBatteryCoreTests (tests). No isolated `deinit` is needed, so the macOS 13 target doesn't block it: state that a `@MainActor` class's `deinit` tears down is `nonisolated(unsafe)` (`UsageViewModel`, `StatusBarManager`). Until 3.5.0 CI compiled with an older toolchain than a current local Xcode (Swift 6.1.2 on `macos-15`), and the first flip, in May 2026, was reverted for isolation errors only that SDK raised. CI and releases now use `macos-26` with Xcode 26.6 (pinned with `xcode-select`), the same toolchain as a current local build, plus a non-blocking `xcode-27` job (macOS 27, Xcode 27), which is where a newer SDK's new errors now show up first. Xcode 27's Swift 6.4 builds with Swift Build by default: products leave `.build/release` (`scripts/build-app.sh` asks `swift build --show-bin-path`) and resource bundles take the standard macOS layout (`AIProvider.resourceFolderPaths` reads both).
- **Platform**: macOS 13+ (Ventura)
- **Sandbox**: Disabled (needs Keychain + filesystem access)
- **Codesigning**: Ad-hoc by default (`codesign --sign -`), parameterized via `CODE_SIGN_IDENTITY` env var for Developer ID signing. Hardened runtime (`--options runtime`), entitlements embedded, bundle identifier sealed — gives the app a stable identity for Keychain ACL whitelisting. Entitlements file selected automatically (`AIBattery-AppStore.entitlements` when `APP_STORE_BUILD` is set)
- **Signed inside-out, every nested bundle included**: Sparkle's XPC services (`Downloader.xpc`, `Installer.xpc`) **and its nested `Updater.app`**, then the framework, then the app. Never `--deep` on the outer bundle — it would rewrite nested identifiers, and macOS requires an XPC service's codesign identifier to equal its `CFBundleIdentifier` (verified after signing, for the helper app too). Signing the framework only *seals* its nested app, so `Updater.app` needs its own `codesign` call: without it the bundle verified fine locally (everything ad-hoc) and would have carried a nested foreign signature into notarization on the first real-identity build
- **Library-validation preflight**: when the exemption has been stripped (any real identity, see CONSTANTS.md), the script asserts the condition that strip depends on rather than assuming it — the signed app must really lack the entitlement, must have a Team ID at all, and every nested signed bundle must report the *same* Team ID. Any mismatch fails the build with the `KEEP_LIBRARY_VALIDATION_EXEMPTION=1` escape hatch named. Without this a non-Apple identity (no Team ID) produced a bundle whose Sparkle could never load, and nothing before launch said so
- **Notarization**: Optional — when `APPLE_ID` + `APPLE_TEAM_ID` + `APPLE_APP_PASSWORD` env vars are set, `build-app.sh` submits to `notarytool`, staples the ticket, and re-packages zip/DMG. Skipped when unset (current default)
- **App icon**: Generated at build time via `scripts/generate-icon.swift` (sparkle star, all macOS sizes). Embedded in `Contents/Resources/AppIcon.icns` and used as DMG volume icon.
- **Dock icon**: None (LSUIElement = true)
- **Dependencies**: Sparkle 2 (SPM, auto-update framework) — all other dependencies are Apple frameworks only (SwiftUI, Charts, Security, Foundation, AppKit, ServiceManagement)
- **Compiler flag**: `ENABLE_SPARKLE` — defined in all 3 SPM targets via `swiftSettings`. Guards all Sparkle imports/usage. Remove the define to build without Sparkle (App Store variant)
- **Compiler flag**: `ENABLE_VERSION_CHECKER` — always defined by all 3 SPM targets; view-side references (`UpdateArrowButton`, `availableUpdate` properties) are unguarded, so removing the define does not compile — kept for the service files' `#if` only
- **Compiler flag**: `APP_SANDBOX` — NOT defined by default. Reserved for future App Store sandbox support. Only set for App Store builds
- **Privacy manifest**: `PrivacyInfo.xcprivacy` bundled as SPM resource, also copied to `Contents/Resources/` by build script
- **Universal binary**: `scripts/build-app.sh` builds `--arch arm64 --arch x86_64` (override: `AIBATTERY_ARCHS`), so products land in `.build/apple/Products/Release`; the script asks SwiftPM (`--show-bin-path`) instead of assuming. `verify-release.sh` and CI fail an app without both slices, and CI and `release.yml` launch the Intel slice under Rosetta (`SMOKE_ARCH=x86_64 scripts/smoke-launch.sh`). Until 3.6.0 releases were arm64-only.
- **SPM resource bundle**: `scripts/build-app.sh` copies `AIBattery_AIBatteryCore.bundle` from the products folder into `Contents/Resources/`; the multi-architecture build lays it out as a standard bundle (`Contents/Resources/Resources/*.svg`), which `AIProvider.resourceFolderPaths` reads. **`Bundle.module` is never used** — SwiftPM's generated accessor only searches `Bundle.main.bundleURL/<bundle>` (the .app root, which codesign's bundle-format rules forbid anyway) and an absolute path on the build machine, then `fatalError`s; it passes on the dev machine and crashes every install. `AIProvider.markURL(for:searchRoots:)` instead walks `Bundle.main.resourceURL` (packaged app) → `Bundle.main.bundleURL` (bare `.build/release` binary) → the loaded module's parent directory (`swift test`) and returns nil when nothing matches, so a missing bundle degrades to the SF-symbol badge instead of a crash. Release smoke test: copy the .app elsewhere, hide `.build/release/AIBattery_AIBatteryCore.bundle`, launch, confirm the brand marks still render.

## Release Pipeline

1. Tag a version from main: `git tag vX.Y.Z && git push origin refs/tags/vX.Y.Z` (the full ref: in 3.4.0 a branch with the same name as the tag made a plain push ambiguous). The CHANGELOG / CITATION.cff / llms.txt release date is the **UTC** day GitHub publishes the release: the website takes `releasedAt` from the release's `published_at`, so a local date one side of midnight UTC makes the two disagree.
2. `release.yml` builds the app, creates a GitHub Release with `.zip` and `.dmg`
3. `scripts/generate-appcast.sh` generates `appcast.xml` with EdDSA signature, pushes to `gh-pages` branch (requires `SPARKLE_EDDSA_KEY` repo secret)
4. `scripts/update-homebrew.sh` auto-updates `KyleNesium/homebrew-tap` — downloads the zip, computes SHA256, commits updated cask formula
5. Requires `HOMEBREW_TAP_TOKEN` and `SPARKLE_EDDSA_KEY` repo secrets (GitHub PAT with `repo` scope for the homebrew-tap repo; Sparkle EdDSA private key for appcast signing)
6. Optional: `CODE_SIGN_IDENTITY`, `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD` secrets enable Developer ID signing + notarization (no-op when unset)

**Important**: Every release must update the Homebrew cask. The automation handles this when the secret is configured.

## Network Calls (exhaustive)

**Claude accounts**

1. `GET https://api.anthropic.com/api/oauth/usage` — **primary** rate-limit fetch (dedicated usage endpoint, no model probe needed; first call every cycle)
2. `GET https://api.anthropic.com/api/oauth/claude_cli/client_data` — Claude Code usage windows + account metadata (fallback)
3. `POST https://api.anthropic.com/v1/messages?beta=true` — legacy unified/public rate-limit headers + org profile (probe fallback, ~10% hit rate)
3a. `GET https://api.anthropic.com/api/oauth/profile` — the account's plan (`organization_type` + `rate_limit_tier`), once per Claude account per launch (`ClaudePlanFetcher`)
4. `GET https://status.claude.com/api/v2/summary.json` — system status (every refresh interval)
5. `POST https://console.anthropic.com/v1/oauth/token` — OAuth token exchange + auto-refresh
6. `GET https://claude.ai/oauth/authorize` — OAuth login (opens in browser, one-time)
7. `GET https://api.github.com/repos/KyleNesium/AIBattery/releases/latest` — update check (once per 24h)
8. `GET https://kylenesium.github.io/AIBattery/appcast.xml` — Sparkle update feed (on user-initiated update check)

**Codex accounts** (only when a Codex account exists / is active)

9. `GET https://chatgpt.com/backend-api/wham/usage` — Codex rate limits (`Authorization: Bearer`, `ChatGPT-Account-Id`); per-account exponential backoff on failure, session-log fallback
10. `GET https://status.openai.com/api/v2/components.json` — OpenAI system status, filtered to Codex components (every refresh interval while a Codex account is active). **Not `summary.json`**: it truncates to 25 components and every Codex row falls outside that window.
11. `GET https://auth.openai.com/oauth/authorize` — Codex OAuth login (opens in browser, one-time; redirects to `http://localhost:1455/auth/callback`)
12. `POST https://auth.openai.com/oauth/token` — Codex token exchange + auto-refresh
13. `POST https://api.openai.com/v1/responses` — **API-key Codex accounts only**: a 16-token nano probe whose response headers carry the per-minute `x-ratelimit-*` limits (the Codex mirror of the Claude Messages probe; no ChatGPT windows exist for API keys)
14. `GET https://api.openai.com/v1/models` — **API-key Codex accounts only**: one request when the key is added, to validate it before the account is registered (if the endpoint is unreachable the account is added with a note, and the first regular `/v1/responses` probe — item 13 — serves as the check)

## Local File Access (exhaustive)

1. macOS Keychain, service `"AIBattery"` — one item, `refreshTokens`, holding every account's OAuth refresh token as JSON (`RefreshTokenVault`; keys `{accountId}` for Claude, `codex_{accountId}` for Codex); access token held in memory, expiry in UserDefaults
2. UserDefaults `aibattery_accounts` + `aibattery_activeAccountId` — Multi-account registry (JSON-encoded [AccountRecord])
3. `~/.claude/stats-cache.json` — historical usage (daily activity, model totals, peak hours)
4. `~/.claude/projects/*/[session-id].jsonl` — per-message token data
5. `~/.claude/projects/*/subagents/*.jsonl` — subagent session data
6. `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl` — Codex CLI rollouts, **token counts only** (`session_meta`, `turn_context`, `token_count`; `response_item` content is never decoded)
7. `~/.codex/auth.json` — read once, on the user's explicit "Import Codex CLI login" click (never watched, never written)
8. UserDefaults `aibattery_codexRateLimits_{accountId}` — persisted Codex rate-limit snapshot (mirror of `aibattery_rateLimits_`)

## App Store Distribution (Future — Blockers)

Not currently planned, but documented here for reference. These are the architectural changes required before an App Store submission would be possible.

| Blocker | Impact | Status |
|---------|--------|--------|
| App Sandbox | Can't read `~/.claude/` — App Store requires sandbox | `AIBattery-AppStore.entitlements` has `user-selected.read-only` + `bookmarks.app-scope`; needs NSOpenPanel + bookmark persistence implementation (behind `APP_SANDBOX` flag) |
| Sparkle framework | App Store rejects third-party update mechanisms | `ENABLE_SPARKLE` flag gates all Sparkle code; remove define for App Store build |
| Version checker | App Store rejects apps that check for updates outside the store (guideline 3.1.1) | `ENABLE_VERSION_CHECKER` flag gates `VersionChecker` and the service-layer update check only; always defined by all three targets, since view-side references (`UpdateArrowButton`, `availableUpdate` properties) are unguarded and removing the define does not compile |
| `disable-library-validation` entitlement | Rejected by App Store review (only needed for Sparkle's dynamic loading) | Not in `AIBattery-AppStore.entitlements` — resolved when Sparkle is disabled |
| SUFeedURL in Info.plist | App Store may flag Sparkle feed URL | `build-app.sh` strips SUFeedURL when `APP_STORE_BUILD` env is set |
| Privacy manifest | Required for App Store submission | `PrivacyInfo.xcprivacy` added (UserDefaults + FileTimestamp) |
| LSApplicationCategoryType | Required App Store metadata | Set to `public.app-category.developer-tools` in Info.plist |
| Apple Developer certificate | App Store requires signed builds ($99/yr) | Enroll in Apple Developer Program |

Remaining blockers are non-trivial and should be addressed as a dedicated effort, not mixed into routine code changes.
