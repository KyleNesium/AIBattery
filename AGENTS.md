# AI Battery — AI Agent Guide

macOS menu bar app showing Claude and Codex (OpenAI) usage at a glance — up to 3 accounts per provider. Built with Swift 6 / SwiftUI, SPM, macOS 13+.

This file is for working **on** the code. If you only need to describe or install AI Battery,
read [`llms.txt`](llms.txt) instead — it indexes the repo, and
<https://aibattery.dev/install.md> is the install runbook. Don't build from source to install.

## Spec-Driven Workflow

The `spec/` folder is the single source of truth.

1. **Spec first** — describe the desired state in the relevant spec file
2. **Code second** — update code to match the spec
3. **Never diverge** — if you find spec/code drift, fix the spec first
4. **Before any push to main** — ensure all spec files and `README.md` reflect the current state of the code. No merge goes out with stale docs.

| File | Covers |
|------|--------|
| `spec/ARCHITECTURE.md` | App structure, data flow, project tree, build config |
| `spec/DATA_LAYER.md` | Models, services, algorithms, ViewModel |
| `spec/UI_SPEC.md` | Views, layout, colors, typography, ASCII mockup |
| `spec/CONSTANTS.md` | Every hardcoded value: thresholds, URLs, timings |

## Build & Run

```bash
swift build -c release

# Universal (arm64 + x86_64) by default; AIBATTERY_ARCHS=arm64 for a faster local build.
# Local smoke-test bundle. The release binary links Sparkle.framework via
# @executable_path/../Frameworks, so a bare "copy the binary into an .app"
# bundle aborts at launch (dyld: Library not loaded). Always use the script:
./scripts/build-app.sh && open .build/AIBattery.app

# The same script is the full signed bundle CI/release ships: entitlements,
# Sparkle.framework, codesign, zip + dmg
./scripts/build-app.sh
```

## Testing

```bash
# Run all tests (requires Xcode for the Swift Testing framework).
# `--no-parallel` is NOT optional: AppKit's one-time init deadlocks when raced
# from Swift Testing's parallel pool, so a bare `swift test` hangs until it is
# killed rather than failing. Both CI workflows pass it for the same reason.
swift test --no-parallel
```

1821 tests across 139 files, using `import Testing` + `@testable import AIBatteryCore`.

The package has 3 SPM targets:
- **AIBatteryCore** (`.target`, path `AIBattery/`) — all logic: models, services, views, utilities
- **AIBattery** (`.executableTarget`, path `AIBatteryApp/`) — thin `@main` entry point, imports AIBatteryCore
- **AIBatteryCoreTests** (`.testTarget`) — unit tests, `@testable import AIBatteryCore`

CI: build → test → verify signed bundle → launch it (`scripts/smoke-launch.sh`: the app must stay up 20 s; it also prints the app's menu-bar launch check). Two jobs: `macos-26` with Xcode 26.6 (pinned), the same toolchain `release.yml` ships with and the one used locally, which must pass; and `xcode-27`, GitHub's image running macOS 27 with Xcode 27 (generally available since 2026-11-23), whose failure shows on its job without failing the run. Runs on push to `main`, and once when a PR leaves draft — **not** on later pushes to that PR (force a re-run via `workflow_dispatch`). A separate Lint job (SwiftLint + SwiftFormat) runs on every PR push touching `.swift`/lint-config files; run `swiftformat AIBattery/ AIBatteryApp/ Tests/` and `swiftlint` locally before pushing to avoid a red check.

Suites that render NSImages or read dynamic NSColors are `@MainActor` and `.serialized` — AppKit's one-time init deadlocks when raced from the parallel pool (seen locally 2026-10-21). That is belt-and-braces on top of `--no-parallel`, not a substitute for it. The same hazard is why no test asserts on an adaptive `ThemeColors` token directly: resolving a dynamic `NSColor` off the main thread hangs the headless runner, so the wash alphas are named `Double` constants (`ThemeColors.<name>Alpha`) and the tests pin those.

## Code Conventions

- **Singletons**: Services use `static let shared`
- **Models**: Plain structs, `Codable` where needed
- **Views**: Data via init params — no `EnvironmentObject`
- **State**: Three `@MainActor` `ObservableObject`s — `UsageViewModel`, `AccountStore`, `OAuthManager` — injected via `@ObservedObject`
- **Formatting**: `TokenFormatter` for numbers, `ModelNameMapper` for model IDs
- **Dependencies**: Sparkle 2 for auto-update + Apple frameworks only
- **File naming**: One primary type per file, filename matches type name

## Key Design Decisions

These aren't obvious from reading the code — know them before making changes:

- **Two providers, one pipeline.** Every account has an `AIProvider`; the active account's provider drives fetcher, status feed, aggregator, labels and links. Dispatch points are listed in `spec/ARCHITECTURE.md` — add a new provider-specific behaviour at one of those seams, never by branching in a view.
- Codex runs under three billing models and the popover follows `CodexDisplayKind`: subscriptions (windows + optional purchased-credit balance), spend-control plans (credit budget), API keys (per-minute `x-ratelimit-*` from a 16-token `/v1/responses` probe; costs are a real bill, `snapshot.costIsBilled` — only when no ChatGPT-backed Codex account exists, since the CLI’s rollouts can’t be attributed to the key otherwise). API-key accounts store the key as their Keychain "refresh token" and never touch the token endpoint.
- Codex **Business/Enterprise** plans have no 5h/weekly windows — `wham/usage` returns `rate_limit: null` and a `spend_control.individual_limit` credit budget. `CodexUsageParser` maps it to a `RateLimitUsage` with `creditBudget` set (both windows mirror the budget %), the popover shows one Credits bar with a Credits | Context toggle, and nothing Anthropic-specific (plan tiers, local estimates, "7-Day", "Anthropic API" copy) is reachable under a Codex account.
- Codex local data comes from `~/.codex/sessions` rollouts via `CodexSessionLogParser` → the **same** `AssistantUsageEntry`, so `UsageAggregator` is shared (one instance per provider, `claude-`/`gpt-` model filter). Only `session_meta`, `turn_context` and `token_count.last_token_usage` are decoded — `response_item` (message content) is rejected from the head bytes (`isResponseItem`) **before** any JSON parsing, in both the parser and the session rate-limit scanner. Codex has no stats cache: all-time figures are a `TokenLedger` high-water mark since the first scan (survive rollout rotation, nothing earlier) and the Insights tooltip says so. With ≥ 2 ChatGPT-backed Codex accounts the active account's detail view is **attributed** (`creator_account_id` from `session_meta`; unstamped turns hidden and counted); one aggregation pass yields both the attributed and the provider-wide snapshot; ledger series are keyed `<id>`, `<id>#attributed`, `codex#all`.
- **Multi-account overview (v3.1.0).** With ≥ 2 accounts the popover's first open after launch lands on one card per account; after that the face is remembered across opens (`PopoverMode.onShow(remembered:)` on every `.panelDidShow`, in-memory only) — drill in, click away, reopen → still in that account; the back chevron is the way out. The multi-account **fan-out is its data source** and runs when the menu-bar toggle is on OR ≥ 2 eligible accounts exist (`FanOutGate`) — the toggle only controls the menu-bar text. Each account's reading is an `AccountReading` (windows | per-minute API limits, `isCached`); a failed fetch keeps the previous reading. Cards show **provider-wide** totals (`providerSnapshots`, published by `aggregateOffMain`), never an attributed snapshot — only per-provider token totals, never per-account Insights/Projects/Context; the detail view is per-account for Codex with ≥ 2 ChatGPT accounts. Local logs are machine-wide per provider. With ≥ 2 accounts the menu bar leads with each account's `AccountReading.worstPercent` (same number as its card), not the metric tab. Status dots appear only when a provider is degraded or down.
- **Account identity has three tiers** — user alias (`displayName`), provider-discovered identity (`AccountRecord.discoveredIdentity`: Codex id_token email, Claude OAuth-profile email — workspace name only as a fallback), then `"<Provider> N"` numbered *within* the provider (`AccountStore.identityLabel` / `providerIndex`). The header chip (`AccountChipView`) shows identity only, never the plan; emails are masked by default (`maskedEmail`, toggle `aibattery_showFullAccountIdentity`); Settings placeholders are never masked. Keep these three separate — never copy an email into `displayName`.
- **Plan labels are provider-agnostic** (`AccountStore.planLabel(for:)` feeds card, chip menu, Settings, VoiceOver). Codex's plan rides on every usage poll (`plan_type`); no Claude usage endpoint carries one, so `ClaudePlanFetcher` reads `GET /api/oauth/profile` (`organization_type` + `rate_limit_tier`, Claude Code's own mapping) once per Claude account per launch into `billingType` (`"max_20x"`, …), which `PlanTier.effective` also uses for that account's estimates. `ClaudePlan.label` shows only the values it writes.
- Claude Code 5-hour / 7-day usage may come from Claude Code client metadata rather than public `/v1/messages` headers
- Legacy unified `anthropic-ratelimit-unified-*` headers still exist in some paths, but public Anthropic API docs now describe standard `anthropic-ratelimit-*` headers instead
- JSONL must be streamed via `FileHandle` (never load full file into memory); newline search goes through `Data.firstNewlineIndex(from:)` (memchr) resumed per chunk — `Data.firstIndex(of:)` was the cold-scan bottleneck for both readers
- JSONL tokens must not double-count with `stats-cache.json` (see DATA_LAYER.md)
- `OAuthManager.exchangeCode()` returns `Result<Void, AuthError>` — callers handle typed errors. Validates state parameter for CSRF protection.
- `APIFetchResult.isCached` distinguishes fresh API data from stale cache — always check before treating as fresh. The `RateLimitFetcher` cache never expires (stale data beats empty bars); individual rate-limit windows are cleared at their own reset via `withClearedExpiredWindows`.
- OAuth refresh: transient errors (network + server 5xx) keep `isAuthenticated` true (retry next cycle); only an OAuth error body from the provider (`OAuthErrorBody`: a 400/401/403 carrying `error`) ends a sign-in, and then the account stays as a sign-in card (`expireSignIn`); the same statuses without one are transient. Only the user removes an account (`signOut`). Token endpoint retries 5xx up to 2 times with backoff. Token refresh fires 5 min before expiry to avoid clock-skew 401s. Concurrent refresh attempts are serialized via a shared task.
- A failed Keychain read is **not** a sign-out (`KeychainHelper.ReadResult.failed`): the account stays in `unreadableAccounts`, keeps its last reading, and `getAccessToken` re-reads off main on the refresh backoff. Only Deny / Cancel on the prompt (`errSecUserCanceled`, `errSecAuthFailed`) or a missing item leaves it signed out (kept, as a sign-in card). A prompt cancelled by sleep used to strand the app on "Sign in" with both tokens intact. The launch read is off main too (`loadAllTokens`): every account starts in `unreadableAccounts`, so the menu bar icon is up before any Keychain prompt.
- StatusChecker backs off exponentially after failures (60s → 120s → 240s, capped at 5 min, ±20% jitter) — no immediate retries. One `StatusChecker` per feed (`.shared` Claude, `.codex` OpenAI filtered to the five Codex components). `CodexRateLimitFetcher` applies the same backoff curve per account to the `wham/usage` endpoint and serves the session-log fallback meanwhile
- SessionLogReader per-file cache stores fingerprints only (modDate + fileSize); raw entry arrays released after merge into cachedAllEntries. On dirty cycle, only changed files re-parsed — eliminates double-storage. Trailing JSONL lines without closing `}` are skipped; leftover buffer capped at 1MB (oversized lines discarded)
- No SwiftUI `repeatForever` anywhere in the popover. SwiftUI re-runs layout for the whole hosting view on every frame of one: the live dot alone cost a full core in a test window and 61% in the running app while the popover was open, and kept rendering after the panel hid. A continuous animation is a Core Animation layer animation (`LiveDot`; `LiveDotTests` measures CPU open and closed). Timers are different: the popover hides with `orderOut`, so its views get no `onDisappear`, and anything periodic goes through `PanelPeriodicView`, which stops on `.panelDidDismiss` and restarts on `.panelDidShow`
- NotificationManager fires once per outage via `UNUserNotificationCenter`, deduplicates per component, resets on recovery

## Security

- Every account's OAuth refresh token lives in **one** macOS Keychain item: service `"AIBattery"`, account `refreshTokens`, a JSON object keyed by storage key (`<id>` Claude, `codex_<id>` Codex) — `RefreshTokenVault`. Access tokens are memory-only (re-derived from refresh on launch), expiry timestamps in UserDefaults. One item because macOS ties an item to the exact build that wrote it, so each item costs one password prompt after every update. The vault is never written before it has been read (a write replaces the whole item), and the pre-3.5 per-account items (`refreshToken_<key>`) are adopted into it on first read. Only the app's own process opens the real item; a test process gets an in-memory store. Never read the item `refreshTokens` from a test or a script: on a Mac with the app installed that raises a prompt.
- `AccountRecord.discoveredIdentity` (Codex sign-in email / Claude sign-in email or workspace name) is persisted in the `aibattery_accounts` UserDefaults blob, not Keychain — deliberate: it is not a credential, is already readable in `~/.codex/auth.json`, and the popover masks it by default. Never log it unmasked.
- Codex OAuth binds a one-shot listener on **127.0.0.1:1455 only** (never wildcard); `~/.codex` is read-only (`auth.json` is read once on the user's explicit import click)
- Never log token values — mask or redact in error messages
- JSONL reads are token-count-only — never parse, store, or display message content
- Notifications use `UNUserNotificationCenter` — no shell process or string escaping needed
- PKCE (SHA-256) protects the OAuth code exchange — the verifier never leaves the process
- `SecureNetworking` uses an ephemeral `URLSession` (no disk cache/cookies) and caps responses at 2MB, discarding anything larger
- App bundle is codesigned with hardened runtime — ad-hoc locally, Developer ID + notarization in CI release builds — giving Keychain a stable identity for ACL whitelisting
- All network requests use HTTPS with system certificate validation — no custom trust or pinning overrides
