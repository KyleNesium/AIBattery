# Constants & Configuration

Every hardcoded value in the app. When changing a threshold, URL, or price, update here first.

## Timing

| Constant | Value | File |
|----------|-------|------|
| Polling interval | 120 sec default (configurable 30–300s via Settings) | UsageViewModel |
| File watcher debounce | 2 sec | FileWatcher |
| FSEvent latency | 2.0 sec | FileWatcher |
| Fallback timer | 60 sec | FileWatcher |
| Stats-cache retry (base) | 60 sec, exponential (doubles per retry), cap 300 sec, max 10 retries — `RetryPolicy.fileWatch` | FileWatcher |
| API request timeout | 15 sec | RateLimitFetcher |
| Status request timeout | 5 sec | StatusChecker |
| Status backoff (base) | 60 sec, exponential (doubles per failure), cap 300 sec, ±20% jitter — `RetryPolicy.statusCheck`; a cancelled request (`SecureNetworking.isCancellation`) never counts as a failure | StatusChecker (one state per feed: Claude, Codex) |
| Codex usage-endpoint backoff | Same `RetryPolicy.statusCheck` curve, per account; transport errors / 5xx record a failure, 2xx / 429 / 401 / 403 clear it, a **cancelled** request records nothing; while backing off the session-log fallback is served without a request. Backoff state + auth-failure counter are dropped by `clearCache` (sign-out) and `pruneAccounts` (launch sweep) | CodexRateLimitFetcher |
| Claude usage-endpoint backoff | Same `RetryPolicy.statusCheck` curve, per account. Armed only when a whole cycle yielded nothing (usage endpoint `.unavailable` **and** no probe model answered), so a working Messages-probe fallback keeps it disarmed; a success on either path clears it. While backing off, `fetch` returns the cache without a single request | RateLimitFetcher |
| Codex session-log fallback gate | Used only when ≤ 1 ChatGPT-backed Codex account exists, **or** with ≥ 2 the newest rollout's head-read `creator_account_id` matches the requesting account; **and** the rollout's mtime is newer than the cached endpoint reading, **and** the rollout is no older than `codexFallbackMaxAge` (`shouldUseSessionLogFallback`) | CodexRateLimitFetcher |
| `codexFallbackMaxAge` | 7 × 86 400 s (7 days) — a rollout reading older than this is refused on both the fresh-scan path and the cached `.codexSessionLog` result (`cachedOrEmpty` returns `nil` rate limits past this age; endpoint-sourced cache is exempt) | CodexRateLimitFetcher |
| `sessionMetaMaxLineBytes` | 1 MB — cap on the rollout's first line when reading `creator_account_id` for the fallback gate; see JSONL Processing | CodexSessionRateLimitScanner |
| Codex usage request timeout | 30 sec | CodexRateLimitFetcher |
| Codex OAuth callback timeout | 180 sec — abandoned sign-in releases port 1455 | CodexAuthSession |
| Codex session-log tail scan | 256 KB of the newest rollout | CodexSessionRateLimitScanner |
| Codex newest-rollout walk TTL | 60 s (`newestFileCacheTTL`) — the fallback runs on every poll for the whole endpoint backoff, so the directory walk is memoized; invalidated by FileWatcher on a Codex write | CodexSessionRateLimitScanner |
| Codex reader discovery TTL | 60 sec (+ root-dir mtime check) | CodexSessionLogReader |
| Codex reader retention horizon | 13 months (`CodexSessionLogReader.retentionHorizonMonths`) — one past the aggregator's 12-month reach so the boundary month is read whole; skips older `YYYY`/`YYYY/MM` folders at discovery. No Claude counterpart: the Codex CLI never prunes, Claude Code prunes at ~45 days | CodexSessionLogReader |
| Codex line pre-filter head | 512 bytes (`CodexSessionLogParser.relevanceHeadBytes`) | CodexSessionLogParser |
| OpenAI API-key validation | `GET https://api.openai.com/v1/models`, 15 s timeout — **401** invalid, 2xx/429 valid, else (incl. 403) unknown → key added with an "it's checked on the first refresh" note | CodexRateLimitFetcher |
| OpenAI API-key shape check | `sk-` prefix + ≥ 20 chars (`OAuthManager.looksLikeOpenAIAPIKey`) — run locally before any network | OAuthManager+Codex / AuthView |
| Codex callback connection timeout | 10 sec per connection (`CodexCallbackServer.connectionTimeout`) — a connection that sends nothing is cancelled rather than held to the session timeout | CodexCallbackServer |
| Codex sign-in abandon timeout | 180 sec (`CodexAuthSession.abandonTimeout`) — cancelled as soon as a callback is delivered | CodexAuthSession |
| Rate limit cache expiry | Never expires (stale data preferred over empty bars; individual windows cleared at their reset via `withClearedExpiredWindows`) | RateLimitFetcher |
| Token expiry buffer | 300 sec (5 min) — refresh early to avoid clock-skew 401s | OAuthManager |
| Fallback token lifetime | 3600 sec (1 hour) — assumed when the access token carries no decodable `exp` claim (`OAuthManager.fallbackTokenLifetime`, shared by the Claude and Codex refresh paths) | OAuthManager / OAuthManager+Codex |
| Token endpoint retry | 2 retries, exponential backoff (1s, 2s) on 5xx, ±20% jitter — `RetryPolicy.oauth` | OAuthManager |
| Keychain read retry | A failed launch read (any status but `errSecUserCanceled` -128 / `errSecAuthFailed` -25293) keeps the account signed in and is re-read off main from `getAccessToken(for:)`, one read in flight per account; a read that fails again arms the token refresh failure backoff below | OAuthManager |
| Token refresh failure backoff | Same `RetryPolicy.statusCheck` curve (60 s → 300 s, ±20% jitter), per account. Armed only by a **transient** failure; an auth failure signs out instead. Cleared by any successful refresh and by `signOut`. While backing off, `getAccessToken(for:)` returns nil without touching the endpoint — previously every poll re-ran all 3 attempts with their 1 s + 2 s sleeps | OAuthManager |
| Token endpoint timeout | 30 sec | OAuthManager |
| Adaptive polling threshold | 3 unchanged cycles | AdaptivePollingState |
| Adaptive polling escalation | Progressive doubling: base × 2^(cycles past threshold) | AdaptivePollingState |
| Adaptive polling max | 300 sec (5 min) | AdaptivePollingState |
| Notification batch delay | 500 ms | NotificationManager |
| Identity timeout | 3600 sec (1 hour) — pending account identity | UsageViewModel |
| Retry-After max delay | 30 sec (caps parsed Retry-After header) — `RetryPolicy.rateLimit` | RateLimitFetcher |
| Initial poll delay | 2 sec — fast first data without blocking launch | UsageViewModel |
| Rate limit stale TTL | 86400 sec (24 hours) — hold unified header data through overnight sleep | UsageViewModel |
| Sleep pause / wake resume | Immediate (NSWorkspace notifications) | UsageViewModel |
| Idle-suspend threshold | 300 sec (5 min) — skip the poll cycle while the system is idle this long | IdleSuspendPolicy |
| Menu bar countdown tick | 1 sec when <60 s remain, 10 sec otherwise (adaptive `Timer.scheduledTimer`) | StatusBarManager.startCountdownTimer |
| 5-hour aggregation window | 18000 sec (5 × 3600) | UsageAggregator |
| 24-hour trailing window | 86400 sec | UsageAggregator |
| Insights chart bucket count | 20 (fifteen-minute buckets over 5 hours) | UsageAggregator |
| Insights chart bucket duration | 900 sec (15 min) | UsageAggregator |
| 7-day window bucket count | 168 (`UsageSnapshot.sevenDayBucketCount` = 7 × 24) — hourly, so `sevenDayWindowTokens(resetsAt:)` can drop only the partial bucket the window started inside instead of a whole calendar day | UsageAggregator / UsageSnapshot |
| 7-day window bucket duration | 3600 sec (1 hour) — `UsageSnapshot.sevenDayBucketDuration` | UsageAggregator / UsageSnapshot |
| Aggregation fingerprint time bucket | 900 sec (15 min) — `fingerprintTimeBucket`; `now` quantised to this is part of the redundant-aggregation fingerprint, so an idle provider re-aggregates at most once per bucket instead of serving a time-stale snapshot indefinitely | UsageAggregator |

## URLs

| Constant | Value |
|----------|-------|
| OAuth Usage (primary) | `https://api.anthropic.com/api/oauth/usage` |
| Messages API (fallback) | `https://api.anthropic.com/v1/messages?beta=true` |
| Claude Code Client Data | `https://api.anthropic.com/api/oauth/claude_cli/client_data` |
| OAuth Profile (Claude plan) | `https://api.anthropic.com/api/oauth/profile` — `ClaudePlanFetcher`, once per Claude account per launch |
| Status API | `https://status.claude.com/api/v2/summary.json` |
| Usage Dashboard | `https://claude.ai/settings/usage` |
| Status Page | `https://status.claude.com` |
| Codex usage endpoint | `https://chatgpt.com/backend-api/wham/usage` (headers `Authorization: Bearer`, `ChatGPT-Account-Id`) |
| Codex OAuth authorize | `https://auth.openai.com/oauth/authorize` — redirect `http://localhost:1455/auth/callback` |
| Codex OAuth token | `https://auth.openai.com/oauth/token` |
| OpenAI Status API | `https://status.openai.com/api/v2/components.json` — **not** `summary.json`, which truncates to 25 components and omits every Codex row (see Statuspage Component IDs) |
| OpenAI Status Page | `https://status.openai.com` |
| Codex Usage Dashboard | `https://chatgpt.com/codex/settings/usage` (ChatGPT accounts) / `https://platform.openai.com/usage` (API-key accounts) |
| OpenAI API-key probe | `POST https://api.openai.com/v1/responses` — `{"model": <gpt-5-nano → gpt-5-mini → gpt-5>, "input": ".", "max_output_tokens": 16, "reasoning": {"effort": "minimal"}, "store": false}` (minimal effort so reasoning doesn't eat the cap; `store: false` keeps probes out of the user's dashboard logs; ≈ $0.000007 per probe); limits read from `x-ratelimit-limit/remaining/reset-requests|tokens` (Go-duration resets incl. `ms`/`µs`/`ns`). Next probe model on a header-less **400 / 403 / 404** (`probeShouldTryNextModel`); **401 only** is an auth failure |
| Codex OAuth token-endpoint statuses | 400 / 401 / 403 **with** an OAuth error body → `AuthError.codexSignInRejected` (final; on refresh it ends the sign-in, account kept); 400 / 401 / 403 **without** one, 5xx **and any other status** (429, 408, CDN 4xx) → `.serverError(code, provider: .codex)` (transient, retried) — `CodexTokenClient` |
| Claude OAuth token-endpoint statuses | 2xx decodable → success; 2xx undecodable → `.serverError(code)` (transient); 401 / 403 **with** an OAuth error body → `.expired` / `.invalidCode` (final); 401 / 403 **without** one → `.serverError(code)` (transient); 400 **with** an OAuth error body → `.expired` / `.unknownError("Auth failed: …")` (final); 400 **without** one → `.serverError(400)` (transient, since 3.6.0); 429, 5xx, anything else → `.serverError(code)` (transient) — `OAuthManager.interpretTokenResponse` |
| GitHub Releases | `https://api.github.com/repos/KyleNesium/AIBattery/releases/latest` |
| License (Settings → About) | `https://github.com/KyleNesium/AIBattery/blob/main/NOTICE` (`AboutSection.licenseURL`) — the link is the GPL notice; no notice text in the app |
| Release notes (Settings → About) | `https://github.com/KyleNesium/AIBattery/releases` (`AboutSection.releasesURL`); "Download" after a Sparkle failure → `…/releases/latest` (`AboutSection.latestReleaseURL`) |
| Sparkle Appcast | `https://kylenesium.github.io/AIBattery/appcast.xml` |

## API Configuration

| Constant | Value |
|----------|-------|
| Anthropic version header | `2023-06-01` |
| Probe models (fallback order) | Date-stamped IDs; see `RateLimitFetcher.probeModels` for current values (remembers last working model per account) |
| Probe content | `"."` |
| Probe max_tokens | `1` |
| User-Agent | `AIBattery/{version} (macOS)` (dynamic from bundle) |
| Keychain service (OAuth) | `"AIBattery"` — one item, account `refreshTokens` (`RefreshTokenVault.itemName`): a JSON object `{storage key: refresh token}`, storage key `<accountId>` (Claude) / `codex_<accountId>` (Codex). Pre-3.5 items `refreshToken_<storage key>` are adopted into it and deleted |
| `RefreshTokenVault.failureShareWindow` | 5 sec — a failed read of the item is reused for this long, so one Deny or one cancelled prompt answers every account instead of raising a prompt for each |
| `RefreshTokenVault.firstRetryDelay` / `maxRetryDelay` | 30 sec, doubling to 300 sec — how long after a failed write of the item the vault tries again on its own. No timer after a refusal (`errSecUserCanceled`, `errSecAuthFailed`) |
| `OAuthManager.identityMoveRetryInterval` | 300 sec — after an account-id move that the Keychain did not take, how long `resolveAccountIdentity` waits before trying again (it is called after every API call while an account is pending) |
| `StatusItemCheck.delay` | 10 sec — after setup, when the one launch log line about the menu bar item is written |
| `RefreshTokenVault.appBundleIdentifier` | `com.KyleNesium.AIBattery` — only a process with this bundle id opens the real item; any other (the test runner) gets an in-memory store. Pinned to `Info.plist` by a test and to the built bundle by `verify-release.sh` |
| Max accounts | 3 **per provider** (`AccountStore.maxAccountsPerProvider`) |
| Codex OAuth client-id | `app_EMoamEEZ73f0CkXaXp7hrann` (Codex CLI's public client, from `codex-rs`) |
| Codex OAuth callback port | `1455` (127.0.0.1 only) |
| Codex OAuth scopes | `openid profile email offline_access api.connectors.read api.connectors.invoke` (verbatim from codex-rs; `originator=codex_cli_rs`) |
| Codex rate-limit persistence key | `aibattery_codexRateLimits_{accountId}` |
| Provider glyphs | `✦` U+2726 (Claude), `⬡` U+2B21 (Codex) — `AIProvider.glyph` |
| Secondary window label | "7-Day" / `7D` (Claude), "Weekly" / `WK` (Codex) — `AIProvider.secondaryWindowLabel` / `secondaryWindowShortCode`; "Credits" / `CR` for a Codex credit budget (`RateLimitUsage.isCreditBudget`) |
| Codex credit budget source | `wham/usage` → `spend_control.individual_limit` (`limit`, `used`, `remaining`, `used_percent`, `reset_at`, `unit`), `spend_control.reached`, `credits.has_credits` / `unlimited`. `rate_limit: null` with **no** `individual_limit` → `CodexCreditBudget.uncapped = true` (rendered "no cap" / "—" / "No spend cap on this plan"); `RateLimitUsage.isCreditBudget = limit > 0 \|\| uncapped` |
| Rollover-artifact filter scope | `isRolloverArtifact` is false when `elapsed < -RateLimitUsage.clockSkewTolerance` (reset further away than the window length plus the skew allowance); `withClearedRolloverArtifacts` is a no-op when `isCreditBudget` |
| Clock-skew tolerance | 300 sec (5 min) — how far this Mac's clock may sit behind the provider's before a just-rolled window stops being recognised as one (`RateLimitUsage.clockSkewTolerance`) |
| Codex model-ID prefix | `gpt-` (`UsageAggregator.isTrackedModel`); Claude `claude-` |
| Codex API-key account id | `openai-api-` + first 24 hex chars of SHA-256(key) (`OAuthManager.apiKeyAccountId`) |
| Codex plan label | `AccountRecord.billingType` ← `plan_type` (`"api"` for API-key accounts), rendered "· Plus" / "· ChatGPT Team" / "· API" in the picker menu rows and Settings rows (`AccountStore.planLabel`); omitted from the collapsed picker label |
| Claude plan label | `AccountRecord.billingType` ← `/api/oauth/profile` `organization.organization_type` (+ `rate_limit_tier` for Max), the mapping Claude Code itself uses: `claude_pro` → `"pro"` ("Pro"), `claude_max` + `default_claude_max_5x` → `"max_5x"` ("Max 5×"), `claude_max` + `default_claude_max_20x` → `"max_20x"` ("Max 20×"), other `claude_max` → `"max"` ("Max"), `claude_team` → `"team"` ("Team"), `claude_enterprise` → `"enterprise"` ("Enterprise"); anything else → no plan. Labels via `ClaudePlan.label`, which shows only those six values (a legacy `aibattery_plan` string is never displayed). Shown wherever the Codex plan is: overview card suffix, chip menu rows, Settings rows, VoiceOver label (`AccountStore.planLabel(for:)`) |
| Claude plan lookup cadence | Once per account per launch (`ClaudePlanFetcher`, fire-and-forget from the fan-out tail). 2xx and 401/403/404 settle it; 429/5xx/no response leave the plan unknown and retry — but behind a per-account `EndpointBackoff` on the shared `RetryPolicy.statusCheck` curve (60s → 300s, jittered), since `syncPlans` runs at the tail of every fan-out and an unsettled account would otherwise be retried on every poll for the rest of the launch. A success or a rejection clears it. Only a recognised plan is written (an unrecognised answer never erases a stored one) |
| Quota throttle threshold | `0.95` (`RateLimitFetcher.quotaExhaustionThreshold`) — binding utilization at/above which a header-less 429 is still treated as a quota throttle. Below this, headers reporting `"allowed"` are trusted and the 429 is presumed upstream / per-minute / IP-block. |
| Rollover artifact utilization threshold | `0.95` (`RateLimitUsage.rolloverArtifactUtilizationThreshold`) — dual role. (1) Rollover artifacts: a window reading at/above this is treated as a stale rollover artifact (not a genuine limit) when the window also just started (see grace period below). (2) Spike filter near-full threshold: `UsageViewModel.spikeConfirmedRateLimits` treats a fresh reading at/above this as "near-full" — held at the previous displayed value until the spike sequence is confirmed (see minimum age below; no window-age condition). Tuning this value changes both behaviors. |
| Spike-filter confirmation minimum age | `600` sec / 10 min (`UsageViewModel.spikeConfirmationMinimumAge`) — an unconfirmed (non-throttled) near-full spike is held at the previous displayed value until the SAME window instance has stayed near-full for this much wall-clock time of consecutive fresh polls (`NearFullMemory.firstSeen` is preserved across held polls). Time-based, not poll-count-based: the 2026-08-11 incident showed the server's eventual-consistency glitch spanning multiple polls, which defeated the old 2-consecutive-polls rule. Genuine throttles bypass the hold entirely; an accepted reading marks its memory `confirmed` so continuations never re-hold. Cost: a genuine limit crossing (reported as 100% + `"allowed"`) alarms up to this much later. |
| Near-full reset match tolerance | `60` sec (`UsageViewModel.nearFullResetMatchTolerance`) — a remembered near-full spike vouches only for the same window instance: its stored reset must match the fresh reading's reset within this tolerance (absorbs server rounding jitter without letting a post-rollover window inherit the old instance's confirmation). |
| Rollover artifact grace period | `600` sec / 10 min (`RateLimitUsage.rolloverArtifactGracePeriod`) — a near-full reading on a window whose reset implies it started less than this ago is the previous window's usage lingering across the reset boundary; `withClearedRolloverArtifacts` zeroes that utilization (keeps the new reset). You cannot consume ~all of a 5h/7d quota in the first few minutes of a window. |
| Auth-failure threshold | `3` consecutive 401/403 (`RateLimitFetcher.authErrorThreshold`) — at or above this the returned `APIFetchResult.authError` flips to `true` and the popover footer surfaces *"Authentication failed — please log out and reconnect this account."* |

## User-Facing Copy (provider-aware)

Exact strings that differ per provider or per Codex account kind. Change here first, then in code.

| Surface | String | Source |
|---------|--------|--------|
| Sign-in server error (Claude) | `Anthropic's server returned {code}. This is a temporary issue on their end — please try again in a moment.` | `AuthError.serverError(_, provider: .claude)` |
| Sign-in server error (Codex) | `OpenAI's sign-in server returned {code}. This is a temporary issue on their end — please try again in a moment.` | `AuthError.serverError(_, provider: .codex)` |
| Codex sign-in rejected | `OpenAI rejected the sign-in (HTTP {code}). Please try again.` | `AuthError.codexSignInRejected` |
| Codex sign-in cancelled | *(empty — nothing shown)* | `AuthError.cancelled` |
| Codex callback timeout | `Sign-in timed out after 3 minutes. Please try again.` | `AuthError.codexCallbackFailure(.providerError("timeout"))` |
| Codex callback declined | `OpenAI declined the sign-in ({reason}). Please try again.` | `AuthError.codexCallbackFailure(.providerError(reason))` |
| Codex callback malformed | `The browser redirect was malformed. Please try again.` | `AuthError.codexCallbackFailure(.missingCode / .missingState / .notCallbackPath)` |
| Session expired (Claude) | `Your Claude session expired or was revoked — sign in again to continue.` | `OAuthManager.sessionExpiredReason(for: .claude)` → `lastSignOutReason` |
| Session expired (Codex) | `Your Codex (ChatGPT) session expired or was revoked — sign in again to continue.` | `OAuthManager.sessionExpiredReason(for: .codex)` → `lastSignOutReason` |
| Malformed API key | `That doesn't look like an OpenAI API key (expected sk-…).` | `AuthError.malformedAPIKeyMessage` |
| API key rejected | `OpenAI rejected this API key. Check it at platform.openai.com/api-keys.` | `AuthView` (`.invalid`) |
| API key unverified | `Couldn't verify the key right now (offline?). Added anyway — it's checked on the first refresh.` | `AuthView` (`.unknown`) |
| Codex endpoint unreachable | `Unable to reach OpenAI. Check your internet connection and try again.` | `UsageViewModel.refreshErrorMessage` (`endpointUnavailable`) |
| Poll-cost hint (Claude) | `~3 tokens/poll · API data kept until next update` | `RefreshSettingsSection.pollCostHint` |
| Poll-cost hint (Codex ChatGPT) | `Reads OpenAI's usage endpoint · no tokens spent · data kept until next update` | `RefreshSettingsSection.pollCostHint` |
| Poll-cost hint (Codex API key) | `~16 output tokens/poll, billed at API rates · data kept until next update` | `RefreshSettingsSection.pollCostHint` |
| Cached tooltip (Claude sources) | `Rate limits may be stale — API is rate-limiting probes. Last fresh: {time}` | `PopoverFooterView.staleTooltip` |
| Cached tooltip (`.codexUsageEndpoint`) | `Showing cached values — OpenAI's usage endpoint is unreachable or backing off after an error. Last fresh: {time}` | `PopoverFooterView.staleTooltip` |
| Cached tooltip (`.codexSessionLog`) | `Showing the last reading from your Codex CLI session log — OpenAI's usage endpoint is unreachable. Last fresh: {time}` | `PopoverFooterView.staleTooltip` |
| Tutorial step 1 (`.windows`) | **Rate Limits** — `The 5-hour and 7-day (Weekly for Codex) bars show your current usage against your provider's sliding window limits. The "binding" badge marks whichever window is constraining you.` (`chart.bar.fill`) | `TutorialOverlay.rateLimitStep` |
| Tutorial step 1 (`.credits`) | **Credits** — `The Credits bar shows how much of this period's spend budget your workspace has used, with the remaining credits and when the budget resets.` (`creditcard.fill`) | `TutorialOverlay.rateLimitStep` |
| Tutorial step 1 (`.apiLimits`) | **API Limits** — `The Requests and Tokens bars show OpenAI's per-minute limits for your API key. Costs below are your real bill at API rates.` (`key.fill`) | `TutorialOverlay.rateLimitStep` |
| Uncapped credits | badge `no cap`, value `—` (help `No individual spend cap on this plan`), footer `No spend cap on this plan` | `CreditBudgetSection` |
| Metric-toggle help | `Select primary metric (keys: 1, 2, 3)` / collapsed kinds: `Select primary metric (keys: 1, 3)` | `MetricToggleView` |

## Rate Limit Headers

Legacy Claude Code-style usage headers still accepted by the app:

| Header | Type | Notes |
|--------|------|-------|
| `anthropic-ratelimit-unified-status` | String | `"allowed"` or `"throttled"` — overall status |
| `anthropic-ratelimit-unified-representative-claim` | String | `"five_hour"` or `"seven_day"` — binding constraint |
| `anthropic-ratelimit-unified-5h-utilization` | Double | 0.0–1.0 (clamped on parse) |
| `anthropic-ratelimit-unified-5h-reset` | Unix timestamp | Seconds since epoch |
| `anthropic-ratelimit-unified-5h-status` | String | `"allowed"` or `"throttled"` |
| `anthropic-ratelimit-unified-7d-utilization` | Double | 0.0–1.0 (clamped on parse) |
| `anthropic-ratelimit-unified-7d-reset` | Unix timestamp | Seconds since epoch |
| `anthropic-ratelimit-unified-7d-status` | String | `"allowed"` or `"throttled"` |

Current public Anthropic API responses may instead expose standard `anthropic-ratelimit-*` headers (request/token oriented, often with RFC 3339 reset timestamps). These are detected for diagnostics but are not mapped onto the app's Claude Code 5-hour / 7-day bars.

## Statuspage Component IDs

Exposed as `StatusFeedConfig.claude.knownComponents` (legacy alias `StatusChecker.knownComponents`) and `StatusFeedConfig.codex.knownComponents` — arrays of `StatusComponent` structs with `id`, `name`, `alertKey`.

**Claude** (`status.claude.com`, no component filter — every component on the page counts):

| Component | ID | Alert Key |
|-----------|-----|-----------|
| claude.ai | `rwppv331jlwc` | `claudeAI` |
| Console | `0qbwn08sd68x` | `console` |
| Claude API | `k8w3r06qmzrp` | `claudeAPI` |
| Claude Code | `yyzkbfz2thpt` | `claudeCode` |
| Claude for Gov | `0scnb50nvy53` | `claudeForGov` |

**Codex** (`status.openai.com`, read 2026-09-21; **filtered** — only these five drive the indicator, incidents count only when they name one of them).

> **All five ids re-verified against the live page on 2026-11-02 — but only via `components.json`.**
> `summary.json` is capped at the first **25** components by `position` and every Codex row sits at 30–33, so four of the five were absent from every response that endpoint could return. That is why the Codex feed reads `components.json` (37 components) and the Claude feed still reads `summary.json`. The Codex `name`s above are the ones the settings alert list shows and stay qualified where the API's own are bare — it returns `"CLI"` and `"VS Code extension"`, which read as unrelated products in a list that also carries Claude components. Matching is by id, so the difference is cosmetic.

| Component | ID | Alert Key |
|-----------|-----|-----------|
| Codex API | `01KMP3KP5MGE23B80K1EK4S8PV` | `codexAPI` |
| Codex CLI | `01KMKFAMWKNQ84Z1766MV08ZDE` | `codexCLI` |
| Codex in ChatGPT Desktop | `01KMKFAMWKQ81YWSE1Z18R6VHR` | `codexDesktop` |
| Codex Web | `01JVCV8YSWZFRSM1G5CVP253SK` | `codexWeb` |
| Codex VS Code extension | `01KMP3KP5M8X0EBTVW6KN327EE` | `codexVSCode` |

## Context Windows

`TokenHealthMonitor.assess` prefers the per-record window (`AssistantUsageEntry.contextWindow`, e.g. Codex's `model_context_window` on every `token_count`) over this table — the table below is only the **fallback** used when a record carries no window (Claude logs never do).

| Model | Window |
|-------|--------|
| Any Claude model from the 4.6 generation on (Opus 4.6+, Sonnet 4.6+, Haiku 5.5, Fable / Mythos, and any later model) | 1,000,000 — `TokenHealthConfig.defaultContextWindow` |
| Any Claude model before 4.6 (Opus 4.5 / 4.1 / 4, Sonnet 4.5 / 4, Haiku 4.5, every 3.x) | 200,000 — `TokenHealthConfig.legacyContextWindow` |
| A Claude id with no recognisable family or version | 1,000,000 |
| `gpt-*` (any) | 258,400 — `TokenHealthConfig.openAIDefaultContextWindow`, the **fallback** used only when a record has no `contextWindow`; normally superseded by the per-record `model_context_window` Codex CLI 0.152 reports in `token_count` events for the gpt-5.x family |
| Default fallback | 1,000,000 |

The Claude rows are one rule, `version < TokenHealthConfig.longContextFromVersion` (`[4, 6]`), on the version `ModelNameMapper.claudeFamilyAndVersion(of:)` reads from the model id — the same parsing the price lookup uses — so a new model needs no entry. Source: Anthropic's models overview (platform.claude.com/docs/en/about-claude/models/overview), checked 2026-11-14. Until 3.5.0 a table of ids gave every 4.x model 1M, so a Haiku 4.5 or Sonnet 4.5 session read as a fifth as full as it was.

## Health Thresholds

| Threshold | Default | Notes |
|-----------|---------|-------|
| Usable context ratio | 1.0 | Percentages are calculated against the full context window (1M windows make the full window usable — no compaction reservation) |
| Green ceiling | 60% | Below = optimal (of context window) |
| Red floor | 80% | Above = critical (of context window) |
| Turn count mild | 15 | Triggers mild warning |
| Turn count strong | 25 | Triggers strong warning |
| Input/output ratio | 20:1 | Triggers ratio warning (includes cache tokens) |
| Safe minimum divisor | 5 | usableWindow / 5 for hint |
| Stale session idle | 30 min | Triggers stale warning if band != green |
| Zero output turns | 3 | Triggers warning if outputTokens == 0 |
| Rapid consumption seconds | 60 sec | `config.rapidConsumptionSeconds` |
| Rapid consumption tokens | 50,000 | `config.rapidConsumptionTokens` |
| Velocity min duration | 60 sec | `config.velocityMinDuration` |
| Auto mode rate limit escalation | 80% | Rate limit ≥ threshold triggers Tier 2 escalation in `autoResolvedMode` |
| Auto mode context escalation | 60% | Context health ≥ threshold triggers Tier 3 escalation in `autoResolvedMode` |
| Session staleness interval | 30 min | Sessions idle longer are excluded from context health escalation |
| Hysteresis de-escalation band | 10pp | Mode must drop this far below its escalation threshold before releasing |

## Rate Limit Alerts

| Constant | Value |
|----------|-------|
| Rate limit alert | `aibattery_alertRateLimit` (Bool, default false) |
| Threshold | `aibattery_rateLimitThreshold` (Double, default 80, stops 60/70/80/90, step 10; legacy values snap to the nearest stop via `AlertThreshold.snapped`) |
| Dedup keys | `rateLimit5h`, `rateLimit7d` (provider-neutral); `rateLimitCredits` — the single alert for a Codex credit budget (label "Credits", `sevenDayPercent`) |
| Window labels | `NotificationManager.windowLabels(for:)` — "5-Hour" + "7-Day" (Claude) / "Weekly" (Codex) |
| Delivery | Same `UNUserNotificationCenter` mechanism as status alerts |
| Deduplication | Fires once when crossing threshold, resets when dropping below |

## Status Alerts

Single toggle: `aibattery_alertStatus` (Bool, default false). When enabled, alerts fire for any tracked component of the **active account's provider** feed (5 Claude or 5 Codex components).

| Constant | Value |
|----------|-------|
| Key | `aibattery_alertStatus` |
| Identifier prefix | `aibattery-status-` |
| Delivery | `UNUserNotificationCenter` (native macOS) |
| Sound | `default` |
| Deduplication | Fires once per component per outage, resets when service recovers |
| Migration | One-time (v2): any legacy per-component key enabled → enables `alertStatus` |

## Cost Estimation

| Constant | Value |
|----------|-------|
| Show cost | Always visible — API-equivalent cost shown in Projects header/rows and Insights cost section. No toggle. |
| Context collapsed | `aibattery_contextCollapsed` (Bool, default false) |
| Projects collapsed | `aibattery_projectsCollapsed` (Bool, default false) |
| Activity collapsed | `aibattery_activityCollapsed` (Bool, default false) |
| Format | `"$X.XX"` (full) or `"$X"` (compact, ≥$1), `"$X.XK"` (compact, ≥$1000), or `"<$0.01"` for sub-penny |
| Note | Shows what the same token usage would cost at API rates — Pro/Max/Teams subscribers aren't billed per-token |

Pricing per million tokens:

| Key (match order) | Input | Output | Cache Write | Cache Read |
|-------|-------|--------|-------------|------------|
| `fable 5.2` | $8 | $40 | $10 | $0.2 |
| `mythos 5.2` | $8 | $40 | $10 | $0.2 |
| `fable 5.1` | $10 | $50 | $12.5 | $0.25 |
| `mythos 5.1` | $10 | $50 | $12.5 | $0.25 |
| `fable 5` | $10 | $50 | $12.5 | $1 |
| `mythos 5` | $10 | $50 | $12.5 | $1 |
| `opus 5.5` | $4 | $20 | $5 | $0.2 |
| `opus 5` | $5 | $25 | $6.25 | $0.5 |
| `opus 4.8` | $5 | $25 | $6.25 | $0.5 |
| `opus 4.7` | $5 | $25 | $6.25 | $0.5 |
| `opus 4.6` | $5 | $25 | $6.25 | $0.5 |
| `opus 4.5` | $5 | $25 | $6.25 | $0.5 |
| `opus 4` | $15 | $75 | $18.75 | $1.5 |
| `opus 3` | $15 | $75 | $18.75 | $1.5 |
| `sonnet 5.5` | $2 | $10 | $2.5 | $0.1 |
| `sonnet 5` | $2 | $10 | $2.5 | $0.2 |
| `sonnet 4` | $3 | $15 | $3.75 | $0.3 |
| `sonnet 3.5` | $3 | $15 | $3.75 | $0.3 |
| `sonnet 3` | $3 | $15 | $3.75 | $0.3 |
| `haiku 5.5` | $0.1 | $0.5 | $0.125 | $0.01 |
| `haiku 4` | $1 | $5 | $1.25 | $0.1 |
| `haiku 3.5` | $0.8 | $4 | $1 | $0.08 |
| `haiku 3` | $0.25 | $1.25 | $0.3 | $0.03 |

A key is a family and a version. A Claude model is billed at **the newest row of its family
that is not newer than it** (`ModelPricing.claudePricing(for:)`, on the family and version
`ModelNameMapper.claudeFamilyAndVersion(of:)` reads from the id):

| Model | Row used | Why |
|-------|----------|-----|
| A listed version (`claude-opus-5-5`) | its own | |
| A later minor (`claude-fable-5-3`) | `fable 5.2` | nearest predecessor, never the generation's base row |
| A later generation (`claude-opus-6`) | `opus 5.5` | the family's newest row |
| A retired minor (`claude-opus-4-1`) | `opus 4` | its generation's row |
| No version (`fable`) | `fable 5.2` | the family's newest row |
| Older than every row (`claude-opus-2`) | `opus 3` | the oldest row |
| No known family | none | no cost shown rather than a made-up one |

The version is the first dotted number after the family name, so a suffix does not disturb
it, and a Bedrock id (`global.anthropic.claude-fable-5-2`) resolves to the same row. Within
a family the rows must run **newest first**; a test asserts it.

A model with no row is therefore approximate, not exact, until its row is added: prices
have moved between neighbouring versions (Fable 5.1 → 5.2 fell 20%). Add the row in the
release that follows a new model. Until 3.5.0 the lookup was a substring scan with a table
of family constants behind it: Fable 5.2 matched the `fable 5` base row and showed about
double its published cost, and an unlisted Haiku 5.x would have fallen to a $1/$5 constant,
ten times Haiku 5.5's rate. Retired models keep their own published rates (Opus 3/4 $15/$75,
Claude 3 Haiku $0.25/$1.25).

OpenAI / Codex (`OpenAIModelPricing`, per developers.openai.com/api/docs/pricing 2026-09-21, re-checked 2026-09-29, 2026-10-11, 2026-11-14 and 2026-12-08; cache write billed at the input rate, longest prefix wins):

| Model prefix | Input | Output | Cache Read |
|-------|-------|--------|------------|
| gpt-6.2-astra | $8.00 | $40.00 | $0.40 |
| gpt-6.2-sol | $2.00 | $10.00 | $0.10 |
| gpt-6-astra | $10.00 | $50.00 | $1.00 |
| gpt-6.1-sol | $2.00 | $10.00 | $0.10 |
| gpt-6.1-terra | $1.00 | $5.00 | $0.05 |
| gpt-6-sol | $2.00 | $10.00 | $0.20 |
| gpt-6-luna | $0.10 | $0.50 | $0.01 |
| gpt-5.6-sol | $4.00 | $20.00 | $0.40 |
| gpt-5.6-terra | $2.00 | $12.00 | $0.20 |
| gpt-5.6-luna | $0.20 | $1.20 | $0.02 |
| gpt-5.5 | $5.00 | $30.00 | $0.50 |
| gpt-5.4-mini | $0.75 | $4.50 | $0.075 |
| gpt-5.4-nano | $0.20 | $1.25 | $0.02 |
| gpt-5.4 | $2.50 | $15.00 | $0.25 |
| gpt-5.3-codex | $1.75 | $14.00 | $0.175 |
| gpt-5.2-pro | $21.00 | $168.00 | $21.00 |
| gpt-5.2 | $1.75 | $14.00 | $0.175 |
| gpt-5.1 | $1.25 | $10.00 | $0.125 |
| gpt-5-pro | $15.00 | $120.00 | $15.00 |
| gpt-5-codex | $1.25 | $10.00 | $0.125 |
| gpt-5-mini | $0.25 | $2.00 | $0.025 |
| gpt-5-nano | $0.05 | $0.40 | $0.005 |
| gpt-5 | $1.25 | $10.00 | $0.125 |
| gpt-4.1-mini | $0.40 | $1.60 | $0.10 |
| gpt-4.1-nano | $0.10 | $0.40 | $0.025 |
| gpt-4.1 | $2.00 | $8.00 | $0.50 |
| gpt-4o-mini | $0.15 | $0.60 | $0.075 |
| gpt-4o | $2.50 | $10.00 | $1.25 |

IDs absent from the pricing page fall through to their longest listed prefix (e.g. `gpt-5.1-codex-mini` → the `gpt-5.1` row). Unknown families (`gpt-3.5-turbo`) show no cost. The 4.1 / 4o rows exist for API-key accounts, which can run any model.

## Display Settings

| Constant | Value |
|----------|-------|
| Colorblind mode | `aibattery_colorblindMode` (Bool, default false) |
| Auto metric mode | `aibattery_autoMetricMode` (Bool, default false) |
| Tutorial seen | `aibattery_hasSeenTutorial` (Bool, default false) |
| Signed-out provider | `aibattery_signedOutProvider` (String — `AIProvider` raw value, default `"claude"`) — which provider the signed-out sign-in screen offers first; written by `OAuthManager.signOut` (the removed account's provider) and by the sign-in screen's Claude \| Codex picker |
| Show account email | `aibattery_showFullAccountIdentity` (Bool, default false) — when false, a discovered email in the header chip / chip menu is masked (`k•••@domain`, `AccountStore.maskedEmail` — only an email-shaped string: non-empty local part, dotted domain, no whitespace); aliases and workspace names are shown as-is. When true, an alias also gains the identity it covers (`AccountStore.hiddenIdentity`): appended in parentheses before the plan in the chip menu rows, the chip tooltip and its VoiceOver description, and drawn on its **own line** under the gauges on each overview card. Neither the card's name nor the chip face appends it inline — 275pt truncates an appended address mid-domain. Settings placeholders are never masked. The Settings row is always shown, even when no account currently has a maskable email. |
| Show all accounts in menu bar | `aibattery_showAllAccountsInMenuBar` (Bool, default false) — when true and ≥2 authenticated accounts exist, the menu bar shows percentages for every account joined by `\u{00A0}|\u{00A0}` (e.g. `42% | 23%`). Star color and broken-star state are driven by the worst account; an account at its limit shows its own reset countdown in its slot. Each slot shows that account's headline (`headlinePercent`), whatever the metric tab. |

## Dynamic Probe Model Storage

| Constant | Value |
|----------|-------|
| Observed models key | `aibattery_observedModels_{accountId}` ([String], models seen in JSONL sorted by most-recently-seen first) |
| Working model key | `aibattery_probeModel_{accountId}` (String, last model that returned rate limit headers) |

## Throttle Event Storage

| Constant | Value |
|----------|-------|
| Throttle timestamps key | `aibattery_throttleTimestampsByAccount` (`[accountId: [Any]]` — Unix epoch doubles; String/Int entries still parse). The unscoped `aibattery_throttleTimestamps` array it replaces is NOT migrated: a 30-day rolling trend refills itself, and one global array cannot be attributed to an account |
| Pruning window | 30 days (entries older than 30 days pruned on each append) |

## Launch at Login

| Constant | Value |
|----------|-------|
| UserDefaults key | `aibattery_launchAtLogin` (Bool, default false) |
| Framework | SMAppService.mainApp (macOS 13+) |
| Failure mode | Silently fails during dev builds (no .app bundle) |

## Update Checker

| Constant | Value |
|----------|-------|
| GitHub API URL | `https://api.github.com/repos/KyleNesium/AIBattery/releases/latest` |
| Check interval | 86400 sec (24 hours) |
| Request timeout | 10 sec |
| Last check key | `aibattery_lastUpdateCheck` (Double, Unix timestamp) |
| Cached version key | `aibattery_lastUpdateVersion` (String, semver) |
| Cached URL key | `aibattery_lastUpdateURL` (String, release page URL) |
| Persistence | Last check + cached update restored on launch, persisted after each check |

## Sparkle Auto-Update

| Constant | Value |
|----------|-------|
| Appcast feed URL | `https://kylenesium.github.io/AIBattery/appcast.xml` (Info.plist `SUFeedURL`) |
| EdDSA public key | Info.plist `SUPublicEDKey` — injected at build time via `SPARKLE_EDDSA_PUBLIC_KEY` env var (not committed to source) |
| Automatic checks | Disabled (`automaticallyChecksForUpdates = false`) |
| Automatic downloads | Disabled (`automaticallyDownloadsUpdates = false`) |
| Check interval | 0 (no scheduled checks — user-initiated only) |
| Trigger | User clicks "Install Update" in banner (falls back to GitHub release if Sparkle not ready) |
| Pre-activation | `NSApp.setActivationPolicy(.regular)` + `activate(ignoringOtherApps:)`, reverts to `.accessory` after a 60s safety timeout (normally delegate-driven via `didFinishUpdateCycleFor`; LSUIElement workaround) |
| Entitlement | `com.apple.security.cs.disable-library-validation` — required for **ad-hoc** signed builds to load Sparkle.framework (an ad-hoc signature has no Team ID, so library validation could never pass). `build-app.sh` strips it whenever `CODE_SIGN_IDENTITY` is a real identity, since the bundle re-signs Sparkle and its XPC services with that same identity; `KEEP_LIBRARY_VALIDATION_EXEMPTION=1` opts back out. When it is stripped the script **asserts** what the strip relies on — entitlement actually absent, app Team ID present, every nested signed bundle on that same Team ID — and fails the build otherwise, because the failure mode is otherwise a notarized app that cannot load Sparkle at launch |
| CI secrets | `SPARKLE_EDDSA_KEY` (private signing key), `SPARKLE_EDDSA_PUBLIC_KEY` (public verification key injected into Info.plist) |

## Idle Session Cutoff

| Constant | Value |
|----------|-------|
| Cutoff | User-configurable: 30m, 1h, 2h, 4h, 8h, or Never (slider) |
| Default | `0` (Never — uses 24h performance bound) |
| AppStorage key | `aibattery_idleSessionMinutes` |
| Stored values | `30`, `60`, `120`, `240`, `480` (minutes), `0` (never) |
| Effect | Hides sessions idle longer than cutoff from context health view |
| When 0 (Never) | Uses 24h cutoff (performance bound, existing behavior) |

## UI Layout

See also: Design Tokens section for the Swift enum constants (`Layout.*`, `Spacing.*`) backing these values.

| Constant | Value |
|----------|-------|
| Popover width | 275pt |
| Progress bar height | 8pt |
| Bar corner radius | 3pt |
| Section padding H | 16pt |
| Section padding V | 8pt |
| Section VStack spacing | 6pt |
| Header padding V | 6pt |
| Footer padding V | 6pt |
| Menu bar icon canvas | 22×22pt |
| `MenuBarIcon.markScale` | 1.2 — inline provider mark = `ceil(capHeight × 1.2)`, centred on the cap height |
| Star outer radius | 6.5pt |
| Star inner radius | 2.0pt |
| Throttled ("broken") star | Static (`renderThrottledIcon`); not a fragmented/burst glyph. A 12-pt glow (outer 1.3×, inner 0.65×, 0.35 alpha) behind a solid 4-pt star at 1.14× — no fragment offset |
| Recovery sparkle arm length | 1.6pt |
| Recovery sparkle stroke width | 0.7pt |
| Recovery sparkle alpha | 0.7 |
| Recovery sparkle duration | 30 sec (one-shot end timer) |
| Red-band halo alpha | 0.12 (static, ≥95% only) |
| Health dot size | 8pt |
| Status dot size | 6pt |
| Model dot size | 8pt |
| Token type dot size | 6pt |
| Chevron button frame | 22×22pt |
| Chevron icon size | 9pt (bold weight) |
| Chevron corner radius | 4pt |
| Chart height | 50pt |
| Chart modes | 5H (15-min buckets), 7D (daily rolling), 12M (monthly rolling) — `ActivityChartMode` |

## Animations

See also: Design Tokens section for the Swift enum constants (`MotionConstants.standard`, `MotionConstants.snappy`) backing the standard and snappy durations listed below.

| Constant | Value |
|----------|-------|
| Settings toggle | `.easeOut(duration: 0.15)` — `MotionConstants.standard` |
| Settings / collapsible expand transition | `.opacity` — plain cross-fade. `.move(edge:)` is banned in the popover; the NSPanel resizes around the inserting view and the slide reads as a "jump". |
| Metric mode change | `.easeOut(duration: 0.1)` — `MotionConstants.snappy` |
| Account switch | `.easeOut(duration: 0.15)` — `MotionConstants.standard` |
| Copy clipboard icon display | 1.5 seconds (`MotionConstants.clipboardFeedbackNs`), `MotionConstants.standard` (.easeOut 0.15) for both show and hide; `.scale`+`.opacity` transition |
| Progress bar fill | `.easeInOut(duration: 0.4)` on width (UsageBar + TokenHealthSection) |
| Numeric text transition | `.contentTransition(.numericText())`, `.easeInOut(duration: 0.4)` on percentages |
| Copy hover highlight | `ThemeColors.copyableHoverFill` (`copyableHoverFillAlpha`) background, `NSCursor.pointingHand` |
| Auto mode button | Static accent-colored (`ThemeColors.action` = `.accentColor`) fill/stroke/shadow when active — no pulse animation |
| MarqueeText scroll | 30pt/s linear, 0.5s pause at each end (`marqueePauseSeconds`) |
| Brand mark hover | Shared by both marks: a spring lift (`MotionConstants.markLift`) and a `Layout.markGlowRadius` (5) glow at `ThemeColors.markGlowOpacity` (0.2) in the provider's colour, the glow riding the same spring as the scale. The gesture then splits by `AIProvider.markHoverMotion`. **Claude `.bloom`** — an under-damped spring to `Layout.markBloomScale` (1.35), overshooting to roughly 1.48 before wobbling back onto it. The target is larger than the turn's on purpose: a spring can only be as rubbery as the distance it covers, and at 1.18 the overshoot did not register. **Codex `.turn`** — a damped spring to `Layout.markHoverScale` (1.18) plus a sixth of a turn (`ProviderBadge.hoverRotationDegrees` = 60, one `markSymmetryDegrees`) over `MotionConstants.markSpin` (1.6s); 60° on purpose, since the knot looks the same every 60° and nothing unwinds the angle on hover-out (a test renders the mark to prove it). A whole turn, until 3.5.0, read as spinning. Both are driven by the parent's hover (chip, card) so the target is bigger than the 12pt mark. Reduce Motion: glow only. **Rejected, do not retry:** rotating the sunburst (uneven rays → reads as a wobble); an expanding ghost copy (hidden behind an opaque logo → reads as a smudge); and any hand-shaped `f(position)` curve — see `markLift` for why those silently do nothing |
| MarqueeText hold | 3s before cycling to next text (non-scrolling) |
| MarqueeText cross-fade | 0.3s ease-out fade out, 0.3s ease-in fade in |

## Design Tokens

Canonical Swift constants backing the numeric values in the tables above. Defined as caseless enum namespaces in `Utilities/`.

### Typography (`Utilities/Typography.swift`)

| Token | Value |
|-------|-------|
| `sectionHeader` | `.subheadline.bold()` |
| `chevronIcon` | `.system(size: 9, weight: .bold)` |
| `heroTitle` | `.system(size: 14)` |
| `heroValue` | `.system(size: 12, weight: .bold)` |
| `bodyLabel` | `.system(size: 11, weight: .medium)` |
| `caption` | `.caption` |
| `tinyLabel` | `.caption2` |
| `monoValue` | `.system(.headline, weight: .semibold).monospacedDigit()` — every `mono*` token is the system face with **tabular digits**, not SF Mono (changed in 3.6.1: a second typeface on every number read as a developer tool) |
| `monoValueMedium` | `.system(.subheadline, weight: .semibold).monospacedDigit()` |
| `monoCaption` | `.caption.monospacedDigit()` |
| `monoCaptionSmall` | `.caption2.monospacedDigit()` |
| `monoTiny` | `.system(size: 10).monospacedDigit()` |
| `codeCaption` | `.system(.caption, design: .monospaced)` — sign-in code and API key fields; with `codeTiny`, the only monospaced typeface left |
| `codeTiny` | `.system(size: 10, design: .monospaced)` — session-id prefix beside a collapsed Context header |
| `badgeLabel` | `.system(size: 10, weight: .medium)` |
| `buttonLabel` | `.subheadline.weight(.medium)` |
| `iconSmall` | `.system(size: 9)` — icon-only floor for SF Symbols |
| `decorativeIcon` | alias for `iconSmall` |
| `clipboardIcon` | alias for `iconSmall` |
| `trendSymbol` | `.system(size: 11, weight: .semibold)` |
| `trendLabelSmall` | `.system(size: 10, weight: .semibold).monospacedDigit()` |
| `autoModeLabel` | `.system(size: 10, weight: .heavy, design: .rounded)` |
| `stateIcon` | `.system(size: 20)` — medium icon for empty/error state views |
| `clipboardIcon` | `.system(size: 9)` |

### Spacing (`Utilities/Spacing.swift`)

| Token | Value | Usage |
|-------|-------|-------|
| `Spacing.tight` | 2pt | Divider micro-gap, dot gap |
| `Spacing.inner` | 4pt | Internal element spacing within a section |
| `Spacing.small` | 4pt | Badge internal padding, minor offset |
| `Spacing.gap` | 6pt | VStack section spacing, header/footer V padding |
| `Spacing.section` | 8pt | Standard section vertical outer padding |
| `Spacing.sectionHorizontal` | 16pt | Standard section horizontal outer padding |
| `Spacing.overlay` | 24pt | Overlay and tutorial content padding |

### Layout (`Utilities/Spacing.swift`, co-located)

| Token | Value | Usage |
|-------|-------|-------|
| `Layout.popoverWidth` | 275pt | AuthView, StatusBarManager panel width |
| `Layout.chartHeight` | 50pt | ActivityChartView height |
| `Layout.barHeight` | 6pt | `GaugeBar` height (8pt until 3.6.1). Track and fill are capsules; the fill has a white top highlight at `ThemeColors.barHighlightOpacity` (0.22) fading to clear |
| `Layout.barCornerRadius` | 3pt | Corner radius of the "binding" badge (the gauges are capsules) |
| `Layout.chevronFrame` | 22pt | CollapsibleSectionHeader chevron tap target |
| `Layout.dotSize` | 8pt | Health/model status dot diameter |
| `Layout.dotSizeSmall` | 6pt | Token type/status component dot diameter |
| `Layout.autoModeSize` | 20pt | Auto mode "A" button circle diameter |
| `Layout.bannerCornerRadius` | 6pt | Banner corner radius (update banner, search field) |
| `Layout.costColumn` | 46pt | Compact cost column width (Projects, Insights) |
| `Layout.tokenColumn` | 42pt | Token value column width (Projects, Insights) |
| `Layout.borderWidth` | 1.5pt | Standard stroke width for borders and focus rings |
| `Layout.subtleBorderWidth` | 1pt | Subtle stroke width for banner borders and chart ticks |
| `Layout.settingsLabel` | 50pt | Settings label column width (e.g. "Refresh", "Alerts") |
| `Layout.sliderValueLabel` | 28pt | Settings slider value label width (e.g. "60s", "30m") |
| `Layout.appIconSize` | 48pt | App icon size in auth view |
| `Layout.activityModePickerWidth` | 120pt | Insights range tabs (`MiniTabs`) width |
| `Layout.authProviderTabsWidth` | 160pt | Sign-in Claude \| Codex tabs (`MiniTabs`, prominent) width |
| `Layout.indexColumn` | 14pt | Project list index column width |
| `Layout.tutorialCardMaxWidth` | 280pt | Tutorial card max width |
| `Layout.accountChipHeight` | 28pt | Header account chip height; also the gear button hit target |
| `Layout.providerBadgeSize` | 18pt | Square slot the bare provider mark is centred in (header chip + Settings rows) |
| `Layout.accountChipSpacing` | 6pt | Gap between the brand mark and the identity in the header chip (paired with the 3pt name→chevron gap) |
| `Layout.capHeightBaselineOffset` | 4.3pt | Half the 12pt-semibold cap height: centres the header mark + chevron on the capitals via `firstTextBaseline` |
| `Layout.providerMarkSize` | 12pt | Bare brand mark (bundled SVG) in the provider colour, no backing shape |
| `Layout.cardProviderMarkSize` | 14pt | The same mark on an **overview card**. Larger than the chip's: a card is a wider, quieter surface than a title row, and at 12pt the logo read as an afterthought beside the headline percentage. The 18pt slot is unchanged, so text columns still line up. The **resting** mark fits that slot; the bloom does not and must not — 14 × `markBloomScale` 1.35 = 18.9pt, and its spring overshoots past even that. Constraining the bloom to the slot is exactly what left it too little travel to read as a spring, so the real bound is the gap to the identity beside it (`accountChipSpacing`), which `ProviderBadgeTests` pins at both mark sizes |
| `Layout.fallbackSymbolRatio` | 10/12 (≈ 0.833) | How big the SF Symbol fallback runs relative to the mark it replaces when a bundled SVG fails to load. Under 1 because a symbol carries internal padding the SVGs do not; expressing it as a ratio keeps the fallback in step with whichever `markSize` the badge was given |
| `Typography.badgeSymbol` | 10pt bold | Provider SF Symbol fallback in the mark slot (only if the SVG mark fails to load) |
| `Typography.accountTitle` | 12pt semibold | Account identity in the header chip — 11pt read cramped, 13pt too big |
| `Typography.switcherChevron` | 8pt semibold | `chevron.down` switcher glyph hugging the name in the header chip |
| `Typography.headerGear` | 12pt regular | Header Settings gear — same weight/tone as the chip chevron (was `bodyLabel`, visibly heavier) |
| `ThemeColors.providerBadge(_:)` | Claude `(0.85, 0.47, 0.34)` at `providerTintOpacity`; Codex `Color.primary` at full strength | The provider tint. Claude's terracotta is **softened**; Codex is monochrome like OpenAI's own mark (white in dark mode, black in light; a green `(0.06, 0.64, 0.50)` until 3.6.1), so its glow is a soft white bloom and there is no saturation to soften. A literal and a SwiftUI semantic colour, not dynamic NSColors, so they are safe to compare off-main in tests. Everything provider-tinted draws from here — mark, glow, live dot, card hover wash, drill-in chevron — so the one function keeps them in step instead of drifting apart per call site |
| `ThemeColors.providerTintOpacity` | 0.78 | How present Claude's terracotta is. It is the only saturated colour in an otherwise monochrome popover, and at full strength it pulled the eye before the numbers did. Codex's monochrome tint is not softened. Not lower: the tint still has to survive on thin strokes and small marks, so this is a softening, not a fade |
| `ThemeColors.providerBadgeOpaque(_:)` | The same pair at full strength | Escape hatch for a call site that composites onto a known background and needs no softening of its own. `providerBadge` is the default; prefer it |
| `Layout.clipboardIconOffset` | 13pt | Clipboard icon trailing offset (negative for overlay) |

### MotionConstants (`Utilities/Spacing.swift`, co-located)

| Token | Value | Usage |
|-------|-------|-------|
| `MotionConstants.standard` | `.easeOut(duration: 0.15)` | Standard section expand/collapse, settings toggle, account switch |
| `MotionConstants.snappy` | `.easeOut(duration: 0.1)` | Session navigation, metric mode change |
| `MotionConstants.smooth` | `.easeInOut(duration: 0.4)` | Gauge bar fill, chart transitions |
| `MotionConstants.markSpin` | `.easeInOut(duration: 1.6)` | The hovered brand mark's single turn (Codex only — Claude's mark blooms). Deliberately slow — over 3x `spin` — because it is an ornament, not feedback: it should unfold while you look at the card, not snap when the cursor lands. It carries a sixth of a turn (60°), about 40° a second |
| `MotionConstants.markLift(reduceMotion:motion:)` | `.bloom`: `.spring(response: 0.45, dampingFraction: 0.3)`; `.turn`: `.spring(response: 0.75, dampingFraction: 0.7)`; either under Reduce Motion: `.easeOut(duration: 0.45)` | The hovered brand mark's lift, **and its entire character**. The bloom's spring is deliberately under-damped — first overshoot ≈ 37% of the travel — so the mark sails past its target, snaps back under and wobbles onto it. The turn's is well damped: the rotation is already carrying the movement, so the scale settles quietly beneath it. This must stay in the spring: SwiftUI interpolates a modifier's value between states rather than re-running `body` per frame, so a hand-shaped curve read from `@State` only samples its endpoints and never plays |
| `MotionConstants.expandTransition` | `.opacity` (plain cross-fade) | Section / settings expand-collapse content transition. `.move(edge:)` is banned inside the popover — see token doc-comment for the NSPanel resize-race rationale. |
| `MotionConstants.fadeIn` | `.easeIn(duration: 0.3)` | Marquee text fade-in, generic incoming-content fade |
| `MotionConstants.marqueePauseSeconds` | `0.5` seconds | Pause at each end of a marquee scroll; also initial geometry-settle delay |
| `MotionConstants.marqueeHoldSeconds` | `3.0` seconds | Hold a non-scrolling marquee text before cycling to the next |
| `MotionConstants.marqueeRestartSeconds` | `0.1` seconds | Delay after `texts` array changes before restarting cycle |
| `MotionConstants.marqueeFadeSettleSeconds` | `0.6` seconds | Settle delay after fade-in before starting next scroll |
| `MotionConstants.marqueeScrollSpeed` | `30.0` points/second | Horizontal scroll speed for marquee text |
| `MotionConstants.marqueeScroll(travelPoints:)` | `.linear(duration: travelPoints / marqueeScrollSpeed)` | Builder for the marquee scroll animation |
| `MotionConstants.panelFadeIn` | `0.12` s (ease-out, window alpha) | Popover fade-in on show; skipped under Reduce Motion |
| `MotionConstants.removeConfirmNs` | `3_000_000_000` (state timing, non-animation) | How long an account's remove × stays armed after the first click |
| `MotionConstants.clipboardFeedbackNs` | `1_500_000_000` (state timing, non-animation) | Clipboard "copied" feedback icon display duration |
| `MotionConstants.updateCheckMessageNs` | `2_500_000_000` (state timing, non-animation) | Settings → About "Up to date" message display duration |

## Security Guards

| Constant | Value | File |
|----------|-------|------|
| Max API response size | 2,000,000 bytes (2 MB) — drops oversized responses | SecureNetworking |
| Resource timeout | 30 sec — caps total transfer time (slow-drip defense) | SecureNetworking |
| Max stats-cache file size | 10,000,000 bytes (10 MB) — rejects before read | StatsCacheReader |
| Org ID max length | 128 chars — caps organization ID from API headers | APIProfile |
| Org ID allowed chars | ASCII alphanumeric, hyphens, underscores only | APIProfile |

## JSONL Processing

| Constant | Value |
|----------|-------|
| Read buffer size | 64 KB (256 KB measured: no gain), ONE buffer reused for the whole file (`ChunkedFileReader`) |
| Tail-parse head fingerprint | first 256 bytes (`headFingerprintLength`), stored and compared as a SHA-256 digest so no message bytes are retained | SessionLogReader |
| Newline search | `memchr` via `Data.firstNewlineIndex(from:)`, resumed per chunk — both readers |
| Max line size | 1 MB — an oversized line is counted as corrupt once and skipped through to its newline (malformed data protection) |
| Pre-filter marker 1a | `"type":"assistant"` (no space) |
| Pre-filter marker 1b | `"type": "assistant"` (with space) |
| Pre-filter marker 2 | `"usage"` |
| Cache | Unbounded per-file (fingerprint + messageIds retained after entry eviction) |
| Discovery TTL | 60 sec — forces full re-enumeration regardless of dir mod-date (catches new files on filesystems where directory mtime may not update) |

Codex rollouts (`CodexSessionLogReader` / `CodexSessionLogParser`) reuse the 64 KB buffer, 1 MB line cap and 60 s TTL. Pre-filter markers: `"session_meta"`, `"turn_context"`, `"token_count"`. Only those three `type`s are decoded; `response_item` (message content) is rejected on `type` and never parsed.

`CodexSessionRateLimitScanner.creatorAccountId(fromFirstLineOf:)` reads only the rollout's first line, bounded by `sessionMetaMaxLineBytes = 1 MB` (first-line head read for `creator_account_id`; `response_item` rejected from head bytes before any JSON decode; only `type == "session_meta"` yields a value, and only the `creator_account_id` key is read — keys-only, never logged). Memoized next to the 60 s newest-file cache so an outage costs one head read per session, not per poll.

## Activity Chart

| Constant | Value |
|----------|-------|
| AppStorage key | `aibattery_chartMode` |
| Default mode | `"5H"` (`ActivityChartMode.fiveHour`) |
| Persists across sessions | Yes (via `@AppStorage`) |

## File Paths

| Path | Purpose |
|------|---------|
| macOS Keychain, service `"AIBattery"` | OAuth refresh tokens only, all accounts in the one item `refreshTokens`; access token in memory, expiry in UserDefaults (`aibattery_expiresAt_{storageKey}`) |
| `~/Library/Application Support/AIBattery/aibattery.lock` | Single-instance POSIX file lock |
| `~/Library/Application Support/AIBattery/token-ledger.json` | Persistent per-model token high-water ledger (`TokenLedger`); keeps totals from dropping on a stats-cache rebuild |
| `~/.claude/stats-cache.json` | Historical usage aggregates |
| `~/.claude/projects/*/[session-id].jsonl` | Session token data |
| `~/.claude/projects/*/subagents/*.jsonl` | Subagent session data |
| `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl` | Codex CLI rollouts — token counts only (read-only) |
| `~/.codex/auth.json` | Codex CLI login, read once on explicit "Import Codex CLI login" (read-only) |

All paths are centralized in `ClaudePaths` (`Utilities/ClaudePaths.swift`) and `CodexPaths` (`Utilities/CodexPaths.swift`).

## Auto Mode Escalation (Tiers)

Auto mode (`UsageSnapshot.autoResolvedMode`) escalates by **fixed thresholds**, not a
normalized urgency score. There is no `urgencyScore` function. The thresholds are listed
in Health Thresholds above:

| Tier | Trigger | Constant |
|------|---------|----------|
| 2 (rate limit) | Rate-limit utilization ≥ 80% | `rateLimitEscalationThreshold = 80.0` (`UsageSnapshot`) |
| 3 (context) | Context health ≥ 60% | `contextEscalationThreshold = 60.0` (`UsageSnapshot`) |

A 10pp hysteresis de-escalation band (`hysteresisDeescalationBand` on `UsageSnapshot`) prevents flapping — the mode must
drop that far below its escalation threshold before releasing.

## Color Thresholds

### Menu bar icon + Usage bars

| Range | Color |
|-------|-------|
| 0–49% | Green |
| 50–79% | Yellow |
| 80–94% | Orange |
| 95–100% | Red |

### Context health icon (different thresholds)

| Range | Color |
|-------|-------|
| 0–59% | Green |
| 60–79% | Orange |
| 80–100% | Red |

### Colorblind mode palette

| Standard | Colorblind |
|----------|------------|
| Green | Blue |
| Yellow | Cyan |
| Orange | Amber (RGB 1.0, 0.75, 0.0) |
| Red | Purple |

Applied via `ThemeColors` to: usage bars, context health bands, system status dots, menu bar icon.

### Colors (light/dark mode)

Most bar and accent colors use system palette in both modes (the opaque light-mode background provides sufficient contrast). Only text labels and fills use adaptive variants.

| Constant | Light | Dark |
|----------|-------|------|
| Orange (caution, 80–94%, orange band, trend ↑, chart accent) | `lightOrange` #BE4E00 | `.systemOrange` |
| Gold (50–80% bars, update arrow) | `lightGold` #926800 | `.systemYellow` |
| Green (< 50%, success, trend ↓) | `lightGreen` #1A7F37 | `.systemGreen` |
| Red (≥ 95%, danger) | `lightRed` #D00018 | `.systemRed` |
| Colorblind blue / teal / amber / purple | #0064D2 / #007684 / #9C6400 / #9628B4 | system blue / teal / amber / purple |
| Menu bar gold | `menuBarGold` (#B88F00) | `.systemYellow` |
| Menu bar orange | `.systemOrange` | `.systemOrange` |
| Secondary label | black 70% | white 55% |
| Tertiary label | black 55% | white 50% |
| Track fill | `ThemeColors.trackFillLightAlpha` 0.10 (0.30 matched systemGreen's brightness; contrast now comes from the deeper light fills) | `trackFillDarkAlpha` 0.1 |
| Badge fill | `ThemeColors.badgeFillLightAlpha` | `badgeFillDarkAlpha` |
| Hover fill | `ThemeColors.hoverFillAlpha` | same |
| Hover stroke | `ThemeColors.hoverStrokeAlpha` | same |
| Disabled opacity | 0.55 | 0.55 |
| Disabled deep opacity | 0.25 | 0.25 |
| Popover background | `panelBackground` white 0.965 (`panelLightWhite`) | (0.11, 0.11, 0.118) |

The adaptive wash alphas above are **named constants** (`ThemeColors.<name>Alpha`, or `…LightAlpha` / `…DarkAlpha` where the two appearances differ) rather than literals written inline in `adaptive(light:dark:)`. That is deliberate and load-bearing: an inline literal exists only inside a dynamic `NSColor`, resolving one of those off the main thread deadlocks the headless test runner, and so nothing could assert them — six entries in this file drifted out of step with the code before the values had names. `ThemeColorsTests` pins each value and their ordering. Quote the constant here, not the number.

### Context health bands

| Range | Color | Status |
|-------|-------|--------|
| 0–59% | Green | Optimal |
| 60–79% | Orange | Warning |
| 80–100% | Red | Critical |

### System status

| Status | API strings | Color |
|--------|-------------|-------|
| Operational | `none`, `operational` | Green |
| Degraded Performance | `minor`, `degraded_performance`, `elevated` | Yellow |
| Partial Outage | `major`, `partial_outage` | Orange |
| Major Outage | `critical`, `major_outage` | Red |
| Maintenance | `maintenance`, `under_maintenance` | Blue |
| Unknown | (any unrecognized value) | Gray |

**Incident escalation**: When components report `operational` but active incidents exist, the incident `impact` field (`none`, `minor`, `major`, `critical`) is factored in. If impact is `none` but incidents are active, the status escalates to at least Degraded Performance (yellow).

## Compiler Flags

| Flag | Default | Effect |
|------|---------|--------|
| `ENABLE_SPARKLE` | Defined (all 3 SPM targets) | Guards Sparkle imports, `SparkleUpdateService`, and Sparkle-dependent UI. Remove to build App Store variant without Sparkle. |
| `ENABLE_VERSION_CHECKER` | Always defined (all 3 SPM targets) | Guards `VersionChecker` and the service-layer update check (`UsageViewModel+Refresh.swift`, `AboutSection.swift`). View-side references (`UpdateArrowButton`, `availableUpdate` properties) are unguarded, so removing the define does not compile — kept for the service files' `#if` only. |
| `APP_SANDBOX` | NOT defined | Reserved for future App Store sandbox support (security-scoped bookmark for `~/.claude/` access). Only set for App Store builds. |

## Build Environment Variables

| Variable | Default | Effect |
|----------|---------|--------|
| `SPARKLE_EDDSA_KEY` | (unset) | Sparkle EdDSA private key for signing zip artifacts |
| `SPARKLE_EDDSA_PUBLIC_KEY` | (unset) | Sparkle EdDSA public key injected into Info.plist |
| `APP_STORE_BUILD` | (unset) | Strips SUFeedURL from Info.plist; selects `AIBattery-AppStore.entitlements` |
| `CODE_SIGN_IDENTITY` | `-` (ad-hoc) | Signing identity for `codesign --sign`. Set to `"Developer ID Application: ..."` for notarization |
| `APPLE_ID` | (unset) | Apple ID email for `notarytool` submission (notarization skipped when unset) |
| `APPLE_TEAM_ID` | (unset) | Apple Developer team ID for `notarytool` |
| `APPLE_APP_PASSWORD` | (unset) | App-specific password for `notarytool` authentication |

## Sandbox Access (App Store only)

| Constant | Value |
|----------|-------|
| Bookmark key | `aibattery_claudeDirBookmark` (Data, security-scoped bookmark for `~/.claude/`) |
| Active when | `APP_SANDBOX` compiler flag is defined |
| User flow | NSOpenPanel prompts for `~/.claude/` directory; bookmark persisted to UserDefaults |

## Predictive Rate Limit

| Constant | Value |
|----------|-------|
| Minimum utilization | 20% (below this, estimate not shown) |
| Minimum elapsed time | 60 sec (need meaningful burn rate) |
| Shown when | Estimate < remaining time before reset |
| Calibrated 5h limit key | `aibattery_calibrated_5h_limit_{accountId}` (Int, per account) — `LocalUsageEstimate`; bare base key only pre-login |
| Calibrated 7d limit key | `aibattery_calibrated_7d_limit_{accountId}` (Int, per account) — `LocalUsageEstimate`; bare base key only pre-login |
| Calibration timestamp key | `aibattery_calibrated_at_{accountId}` (Double, reference-date timestamp, per account) — `LocalUsageEstimate` |
| Per-account calibration migration flag | `aibattery_calibration_perAccount_migrated` (Bool) — one-time move of legacy global keys to the active account |
| Credit-budget runway minimum observation | `RateLimitUsage.creditRunwayMinObservation` = 3,600 sec (1 h; need a meaningful pace before `CodexCreditBudget.estimatedTimeToExhaustion` shows anything) |
