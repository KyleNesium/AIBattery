<div align="center">

<img src="screenshots/icon.png" width="128" alt="AI Battery icon" />

# AI Battery

**Get the most out of your Claude and Codex subscriptions.**

[aibattery.dev](https://aibattery.dev)

Rate limits, context health and token usage for Claude Code **and** OpenAI Codex, every account on one screen, always visible in your macOS menu bar.

[![Swift](https://img.shields.io/badge/Swift-6.0-orange?logo=swift&logoColor=white)](https://swift.org)
[![macOS](https://img.shields.io/badge/macOS-13%2B-blue?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![License](https://img.shields.io/badge/License-GPL--3.0-green.svg)](NOTICE)
[![CI](https://github.com/KyleNesium/AIBattery/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/KyleNesium/AIBattery/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)
[![GitHub stars](https://img.shields.io/github/stars/KyleNesium/AIBattery?style=social&cacheSeconds=3600)](https://github.com/KyleNesium/AIBattery/stargazers)
[![Downloads](https://img.shields.io/github/downloads/KyleNesium/AIBattery/total?logo=github&label=Downloads&cacheSeconds=3600)](https://github.com/KyleNesium/AIBattery/releases)

<br/>

<img src="screenshots/overview-dark-light.png" width="574" alt="AI Battery's multi-account overview in dark and light mode: a Claude Team card with 5-hour and 7-day bars, tokens and its reset countdown, and a Codex Business card with its credits budget" />

<p><strong>Every account's limits at a glance. Drill into any one for context health and usage trends.</strong></p>

</div>

## Install

**Homebrew** (recommended)

```bash
brew install --cask kylenesium/tap/aibattery
```

Use the full name: Homebrew 7 refuses casks from a tap it doesn't trust, and the full name taps and trusts it in one step.

<details>
<summary><strong>Quick install</strong> (paste in Terminal)</summary>

```bash
curl -sL https://github.com/KyleNesium/AIBattery/releases/latest/download/AIBattery.zip -o /tmp/AIBattery.zip && ditto -x -k /tmp/AIBattery.zip /Applications && xattr -cr /Applications/AIBattery.app && open /Applications/AIBattery.app
```

</details>

<details>
<summary><strong>DMG download</strong></summary>

Download from [Releases](https://github.com/KyleNesium/AIBattery/releases/latest), open `AIBattery.dmg` and drag **AI Battery** to **Applications**. macOS blocks the first launch because the app is not notarized: open **System Settings → Privacy & Security** and click **Open Anyway**, or run `xattr -cr /Applications/AIBattery.app`.

</details>

<details>
<summary><strong>Build from source</strong></summary>

```bash
git clone https://github.com/KyleNesium/AIBattery.git && cd AIBattery
./scripts/build-app.sh
open .build/AIBattery.app
```

</details>

Requires **macOS 13+** on Apple Silicon or Intel, and [Claude Code](https://docs.anthropic.com/en/docs/claude-code) and/or the [Codex CLI](https://github.com/openai/codex). First-launch prompts (Gatekeeper, Keychain) are explained in the [FAQ](docs/FAQ.md).

## Update

AI Battery checks for updates once a day. When one is waiting, an arrow appears beside the Settings gear and stays until you install. Click it to update through [Sparkle](https://sparkle-project.org/), or right-click for release notes. The same controls live in **Settings → About**.

| Method | How |
|---|---|
| **In-app** (recommended) | Click the update arrow. Sparkle downloads, verifies, replaces and relaunches. |
| **Homebrew** | `brew upgrade --cask kylenesium/tap/aibattery` |
| **DMG** | Download from [Releases](https://github.com/KyleNesium/AIBattery/releases/latest) and drag to Applications |

Settings and signed-in accounts carry over. Updates are user-initiated only; nothing downloads in the background.

## Sign in

OAuth 2.0 with PKCE for both providers, the same flows Claude Code and the Codex CLI use. Up to **3 Claude accounts** and **3 Codex accounts** side by side.

| Step | Claude | Codex |
|:---:|---|---|
| **1** | Launch AI Battery and pick **Claude** at the top of the sign-in screen | Pick **Codex** |
| **2** | **Sign In** opens Anthropic's sign-in page in your browser | **Sign In with ChatGPT** opens OpenAI's |
| **3** | Copy the authorization code and paste it into AI Battery | The browser redirects back to AI Battery on `localhost:1455`. Or skip the browser with **Import Codex CLI login**, which reads `~/.codex/auth.json` once |

**Codex plans.** ChatGPT subscriptions (Free, Plus, Pro, Team) show 5-hour and weekly windows plus any purchased-credit balance. Business and Enterprise spend-control plans show one **Credits** budget bar. API-key mode (`codex login --api-key`, or paste a key in the app) shows OpenAI's per-minute request and token limits and your real spend at API rates.

**Which account am I looking at?** The header chip shows the provider mark and the account identity: the alias you set in Settings, otherwise your sign-in email (both providers; Claude's comes from the OAuth profile, with the workspace name as a fallback), otherwise "Claude 1" or "Codex 2". Emails are masked by default (`k•••@domain`; **Settings → Display → Show account email** shows them in full). Click the chip to switch accounts or add one. Rate limits and identity are per account. Local token data (Insights, Projects, Context Health) is per provider, because every Codex account reads the same `~/.codex/sessions` and every Claude account the same `~/.claude`.

## All accounts at a glance

With two or more accounts the popover opens on an overview: one card per account.

<div align="center">
<img src="screenshots/overview.png" width="360" alt="Multi-account overview: Claude Team card with 5-hour and 7-day bars, tokens used and reset countdown; Codex Business card with a credits budget bar and tokens used today; footer with Settings, refresh and freshness, and Quit" />
</div>

| On each card | |
|---|---|
| **Headline %** | The account's worst window, the same number the menu bar shows for it |
| **Bars** | 5-hour and 7-day (or Weekly) with tokens used in each window. Business plans show one **Credits** bar; API keys show per-minute limits with tokens used today |
| **State line** | Time to limit at the current burn rate, reset countdowns, **Limit reached**, **Throttled**, or **Cached** when the last fetch failed |
| **Live dot** | Breathes beside the name while that provider's CLI is in use (activity in the last 5 minutes) |
| **Status dot** | Appears only when the provider's status page reports degraded performance or an outage |

Click a card, or press `1`–`6`, to open that account. The **‹** chevron beside the account name goes back. The popover remembers where you were between opens. `R` refreshes every account; `Esc` steps back, then closes. With one account there is no overview and the popover opens straight on that account.

## Metrics

A minimal API fetch reads Claude Code account metadata for 5-hour and 7-day usage; Codex accounts read the ChatGPT usage endpoint, falling back to the newest Codex CLI session log. Local JSONL session logs (`~/.claude/projects`, `~/.codex/sessions`) provide token counts and context health, **never your message content**. Everything in the account view follows the active account's provider, and the footer **Usage** link opens that provider's usage dashboard.

The tab picker selects which metric drives the menu-bar colour. With two or more accounts the menu bar instead shows each account's worst window.

| Mode | Tracks | Best for |
|---|---|---|
| **5-Hour** | Burst rate limit | Knowing when you will be throttled |
| **7-Day** | Sustained rate limit | Pacing usage across the week |
| **Context** | Session context fullness | Knowing when to start fresh |
| **(A) Auto** | Whichever is most urgent | Always seeing the most critical limit |

**Auto mode** glows blue when active and follows whichever metric has the highest percentage. Clicking any tab switches back to manual.

> [!NOTE]
> The 5-hour and 7-day bars come from Anthropic's sliding-window account data. They can differ from Claude Code `/usage`, which uses different plan-usage semantics and reset timings. See the [FAQ](docs/FAQ.md#why-does-ai-battery-differ-from-claude-code-usage).

<div align="center">
<img src="screenshots/dashboard.png" width="360" alt="AI Battery dashboard showing 5-hour and 7-day rate limits with reset countdowns" />
</div>

## Context health

Shows your five most recent sessions with project name, git branch, duration and last activity. Browse with the `< 1/5 >` chevrons or swipe. Sessions idle for more than 30 minutes carry an amber **Idle** badge. The session line also shows what share of output was thinking (Claude) or reasoning (Codex) and the configured effort.

Percentages are relative to the model's full context window: 1M tokens for current Claude models, about 258K for GPT-5-family models via Codex. Keep 20–40% free for best results.

| Colour | Range | Meaning |
|---|---|---|
| Green | below 60% | Plenty of room |
| Orange | 60–80% | Quality may degrade |
| Red | above 80% | Start a fresh session |

<div align="center">
<img src="screenshots/context.png" width="360" alt="Context health view showing session context window fullness, model, and turn count" />
</div>

What context is, why it matters and what to do at orange or red: [FAQ → Context health](docs/FAQ.md#context-health).

## Activity and insights

Interactive charts across three windows:

| Mode | Window | Shows |
|---|---|---|
| **5H** | Trailing 5 hours | 15-minute token buckets, vs-yesterday trend, throttle count, peak hour |
| **7D** | Rolling 7 days | Daily activity, weekly trend, the busiest of the seven days |
| **12M** | Rolling 12 months | Monthly activity, month-over-month trend, busiest month. The current month is extrapolated to full-month pace, drawn dashed and labelled *(projected)* |

Below the chart: API-equivalent cost per model, throttle count (counted per account) and all-time totals (messages, sessions, longest session, date range).

With two or more ChatGPT-backed Codex accounts, each account's charts, Projects and Context Health show that account's own turns, attributed by the account id the Codex CLI stamps on each rollout. Turns from older CLI versions carry no stamp and are hidden rather than guessed; the caption says how many. Overview cards always show the provider's full totals.

<div align="center">
<img src="screenshots/activity.png" width="360" alt="7-day activity chart with the weekly trend, peak day, and API-equivalent cost breakdown by model" />
</div>

## API cost equivalent

Dollar amounts show what your usage **would have cost on the provider's pay-per-token API**, not your bill. Pro, Max and Team subscribers (and ChatGPT Plus, Pro, Team and Business Codex users) pay a flat fee. When the API equivalent exceeds that fee, the subscription is paying for itself. Pricing uses Anthropic's and OpenAI's published per-million-token rates.

The one exception is a **Codex API-key account**, where the costs are a real bill at OpenAI's rates and are shown without the `~` prefix.

<div align="center">
<img src="screenshots/projects.png" width="360" alt="Per-project token usage breakdown with costs" />
</div>

<details>
<summary><strong>How token and project tracking work</strong></summary>

AI Battery reads Claude Code's session logs (`~/.claude/projects/`) and stats cache (`~/.claude/stats-cache.json`), and the Codex CLI's rollouts (`~/.codex/sessions/`). It never writes to either tool's files and never reads message content, only token counts.

A persistent ledger (`~/Library/Application Support/AIBattery/token-ledger.json`) keeps a high-water mark per model so totals never drop when Claude Code rebuilds its cache. Codex has no stats cache, so its all-time figures start from the date AI Battery first scanned the logs.

**Projects** groups usage by the directory you ran the CLI in: every `.jsonl` log is scanned, deduplicated by message id, grouped by working directory and priced per project. Paths are resolved through symlinks, and a worktree folds into the repository it belongs to, so one project is one row. Project data appears after your first session.

</details>

## Settings

Open Settings from the gear in the header, or **Settings** in the overview footer.

| Setting | What it does |
|---|---|
| **Add Claude / Codex account** | Connect another account of either provider, up to 3 per provider |
| **Account names** | Alias per account, shown in the header chip. The placeholder shows the sign-in email or workspace so you know which is which |
| **Auto mode** | Always show the most urgent metric |
| **Refresh** | Poll interval from 30 s to 5 min, per account. Claude costs about 3 tokens per refresh; Codex ChatGPT accounts cost nothing; Codex API keys spend about 16 output tokens per refresh at API rates |
| **Idle** | Hide sessions idle longer than 30 min to 8 h from Context Health, or never |
| **Show account email** | Show sign-in emails unmasked (masked by default, safer when screen-sharing) |
| **Colorblind** | Blue, cyan, amber and purple palette. macOS's own **Differentiate without colour** switches it on by itself |
| **All accounts in menu bar** | List every account's percent in the menu bar (`42% \| 23%`). An account at its limit shows its reset countdown in its own place; the star's colour follows the worst account |
| **Alerts** | Notify on provider status-page outages |
| **Rate limit** | Notify when usage crosses a threshold (60/70/80/90%) |
| **Launch at login** | Start automatically |
| **About** | App version, **Check for Updates**, **Install**, **Release notes** |

<div align="center">
<img src="screenshots/settings.png" width="360" alt="Settings panel with Claude and Codex account names, refresh interval, idle session cutoff, display options, alerts, and launch at login" />
</div>

> [!TIP]
> Click any stat value (percentages, token counts, costs) to copy it.

## Privacy and security

| | |
|---|---|
| **Local only** | Reads Claude Code and Codex CLI JSONL for token counts, never message content (Codex `response_item` lines are never decoded). `~/.codex` is read-only |
| **Keychain** | OAuth refresh tokens live in the macOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`). Access tokens are memory-only |
| **Network** | `api.anthropic.com`, `console.anthropic.com`, `status.claude.com`; with a Codex account `chatgpt.com`, `auth.openai.com`, `status.openai.com`; with an API-key account `api.openai.com`; `api.github.com` (update check, daily) and `kylenesium.github.io` (Sparkle appcast) |
| **No tracking** | No analytics, no telemetry, no data collection |
| **Open source** | Every line is auditable, GPL-3.0 licensed |
| **Release checks** | Each tagged release runs [`verify-release.sh`](scripts/verify-release.sh): codesign, Sparkle signatures, version consistency and bundle integrity, before the GitHub release is published |

Vulnerability reports: see [SECURITY.md](SECURITY.md).

## Accessibility

VoiceOver labels and hints on every interactive element, full keyboard navigation and a three-step walkthrough on first launch. The menu-bar item speaks what its number means: the metric name, each account as a list item, "no data" rather than a dash, and a reached limit announced as one.

macOS accessibility settings are followed without you having to find a preference of its own. **Differentiate without colour** turns on the colorblind palette; **Reduce Motion** drops the brand-mark hover gesture, the live dot's breathing, the popover's fade-in and the marquee scroll while keeping the glow and the full text. Usage bars meet the WCAG 3:1 non-text contrast ratio against their own track in light mode, and the **Colorblind** switch in Settings is still there for turning the palette on by itself.

## Architecture

```
AIBattery/
  Models/       — Data structs (AIProvider, UsageSnapshot, RateLimitUsage, TokenHealthStatus, ...)
  Services/     — OAuth, rate-limit fetchers, session-log readers, status checker (one per provider where it matters)
  ViewModels/   — UsageViewModel (@MainActor), routing by the active account's provider
  Views/        — SwiftUI popover, menu-bar label, sign-in screen
  Utilities/    — TokenFormatter, ModelNameMapper, ThemeColors, AppLogger
spec/           — Authoritative specs: ARCHITECTURE, DATA_LAYER, UI_SPEC, CONSTANTS
docs/           — FAQ and deferred work
```

One dependency, [Sparkle 2](https://sparkle-project.org/), for auto-update. Everything else is Apple frameworks. The `spec/` folder is the source of truth and is kept in sync with the code on every merge: [`ARCHITECTURE.md`](spec/ARCHITECTURE.md), [`DATA_LAYER.md`](spec/DATA_LAYER.md), [`UI_SPEC.md`](spec/UI_SPEC.md), [`CONSTANTS.md`](spec/CONSTANTS.md).

## Uninstall

```bash
brew uninstall --cask kylenesium/tap/aibattery
```

Or quit from the menu bar and drag **AI Battery** from Applications to the Trash. To remove stored tokens, preferences and the token ledger as well, see [FAQ → Uninstall completely](docs/FAQ.md#uninstall-completely).

## Contributing and support

Read the [contributing guide](CONTRIBUTING.md) first. Version history is in [CHANGELOG.md](CHANGELOG.md); open questions and deferred work are in [docs/TODOS.md](docs/TODOS.md). Troubleshooting lives in the [FAQ](docs/FAQ.md).

AI Battery is free and open source. If it helps you get more out of your subscription, consider [sponsoring the project](https://github.com/sponsors/KyleNesium).

## For AI agents

Everything an agent needs is machine-readable and versioned — nothing here requires scraping a
rendered page.

| Want | Read |
|---|---|
| **This repository, indexed** | [`llms.txt`](llms.txt) — what the project is, where the specs and docs live, how to build and test |
| **To work on the code** | [`AGENTS.md`](AGENTS.md), then the relevant file in [`spec/`](spec/) — the spec is the source of truth, change it first |
| **To install the app** | The [install runbook](https://aibattery.dev/install.md) — a check per step, and it names the two things only a person can do (the macOS launch prompt and the provider sign-in) |
| **Version, downloads, checksums** | [`app.json`](https://aibattery.dev/app.json) — version, download URLs, byte sizes, SHA-256, install commands |
| **The product documentation** | [`llms.txt`](https://aibattery.dev/llms.txt) for the index, [`llms-full.txt`](https://aibattery.dev/llms-full.txt) for every page in one file |
| **To cite the project** | [`CITATION.cff`](CITATION.cff) |

Every page on [aibattery.dev](https://aibattery.dev) has a Markdown twin: append `.md` to the
path, or request the HTML URL with `Accept: text/markdown`.

## Test Coverage

**1821 tests** across 139 test files.

| Area | Tests | What's covered |
|------|-------|----------------|
| Models | 436 | Context windows by model generation, rate-limit parsing for Claude and Codex (including spend-control credits and credit-budget runway), usage snapshots, spike and rollover filters, account readings and the fan-out gate, overview cards, popover mode and Escape routing, pricing tables (retired-model rows included, with real model ids driven through them), provider and account records, Claude plan labels from the OAuth profile, window-token bucketing, the clock-skew rollover guard, the sign-in identity a card shows under its gauges, the Claude OAuth profile's plan and email |
| Services | 754 | Sign-in lifecycle (the launch read of saved sign-ins off the main thread so the icon never waits on the Keychain prompt, a rejected sign-in keeping its account and moving the popover to a signed-in one, a signed-out account making room at the per-provider cap (a Claude sign-in waits for its identity, so signing back into a kept account removes none), every sign-in announced so the add-account overlay closes, a 400/401/403 final only with an OAuth error body for both providers), The single Keychain item for refresh tokens (old per-account items adopted, never written before it is read, a change queued behind a prompt never lost, a removal that sticks when the old item cannot be deleted, a failed write or an unread vault retried on its own but never after a refusal, an all-or-nothing copy for an account changing id, which moves only once its token is stored, a refresh that acts only on the sign-in it started with, one failed read answering every account, one round trip through the real Keychain), session-log readers for both providers (streaming, caching, oversized lines, concurrency, the exact cost of a warm discovery and the TTL that catches a missed invalidation, two files changed in one cycle merging without duplicates, symlinked logs skipped even inside the tree), Codex per-account attribution and fallback gating, token ledger high-water marks and key migration, aggregation (one pass, two snapshots; two passes over identical entries agree field for field, and rows level on tokens order by identifier), OAuth managers (PKCE, refresh, error classification), rate-limit fetchers and backoff, Keychain, secure networking, the status feeds (component filtering, the endpoint that actually lists every Codex component, and decoding a page that omits the incidents key or the page-level status entirely rather than sending empty ones), notifications, Sparkle updates, the Codex callback server's CSRF and one-shot rules, account-id-keyed storage migration, project identity (symlinks and worktrees), the incremental tail parse on BOTH readers — Codex restoring its running parser state across the resume offset — (appends, tool-call coalescing across the resume offset, an unterminated trailing line across seven consecutive write cycles, a dangling line that grows before it is terminated, a rewritten file, many chunk boundaries, an oversized line before the offset), the Claude plan fetcher (including that its log line names the plan but never the sign-in email it carries), Keychain read failures and the signed-in retry, the sign-in identity an alias covers and where it is revealed |
| Views | 256 | The licence link in About opening NOTICE, Menu-bar text and headline percent (a limited account counts down in its own slot), panel refit trigger, header and back control, overview content, footer and its provider-scoped status tooltip (naming other affected OpenAI services), the launch check on the menu bar item, activity chart transforms and trends, context-health display including thinking and effort text, Codex all-time captions, collapsible sections, settings hints, update arrow and About button states, transition bans for the headless runner, the menu bar's spoken description, each brand mark's own hover gesture (Claude's under-damped spring, Codex's sixth of a turn, with the OpenAI mark rendered to prove it lands where it started) and the Reduce Motion fallback, the copyable highlight bleeding past a row's outer edge instead of insetting off it |
| ViewModels | 103 | Multi-account fan-out (routing, carry-forward, generation stamp, launch paint from cache), refresh interval and adaptive polling, throttle tracking per account, stale rate-limit expiry, auth-error reconnect, cross-account refresh races, provider switching, off-main aggregation |
| Utilities | 272 | Token and duration formatting, percent display, model-name mapping, reasoning vocabulary, theme colours (provider tints, colorblind palette, the hover wash's fill-vs-edge balance, provider-tint softening), the rate limit alert stops and the snap that carries legacy thresholds onto them, menu-bar icon rendering and cache, date formatters, JSONL newline scanning and the reused read buffer, email masking, logging redaction |

## License

[GNU GPL v3](LICENSE) with one additional term, in [NOTICE](NOTICE): a work built on AI Battery keeps the line "Based on AI Battery by KyleNesium" in its README and its About screen. To use the code on other terms (closed source, or without the credit), ask the author for a commercial licence. Versions up to 3.5.0 were MIT-licensed and stay so.

The Claude and OpenAI marks in the account badge (`AIBattery/Resources/*.svg`) come from [Simple Icons](https://simpleicons.org) (CC0 1.0). The logos remain trademarks of Anthropic and OpenAI respectively; AI Battery is not affiliated with either.
