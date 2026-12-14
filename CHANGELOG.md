# Changelog

## [Unreleased]

### Fixed
- **The Insights 7D "Peak" names the tallest day on the chart.** It used to name the
  busiest weekday averaged over all history, by messages, so "Peak: Mondays" could sit
  under a week whose tallest bars were Saturday and Sunday. It now reads the seven days
  the chart plots ("Peak: Sat"), as 12M already did for its months.

## [3.6.1] — 2026-12-13

### Fixed
- **The "live" dot no longer costs CPU.** While a CLI was in use, the breathing dot made
  the app redraw the whole popover every frame: 61% of a CPU core with the popover open,
  and about 5% with it closed. It now breathes through Core Animation, which costs the
  app nothing, open or closed. The update arrow no longer breathes for the same reason.
- **The overview no longer opens blank after launch.** Its cards waited for a fresh fetch
  that runs only after the Keychain read and a full scan of the local session logs — 10+
  seconds with large logs. They now open on each account's last reading, marked cached,
  and update when the fetch lands.
- Two once-a-minute timers in the Context section kept firing after the popover closed;
  they now stop with it. A clock that first appears while the popover is closed (a reading
  that lands after you close it) no longer ticks until the next time you close it.

### Changed
- **Codex is white, not green.** OpenAI's mark is monochrome, so the Codex mark, live dot,
  card wash and hover glow are now white (black in light mode).
- **Quieter popover.** System typeface with tabular digits in place of the monospaced one,
  thinner rounded bars, switches in Settings, one edge for every section of the detail
  view, range tabs in Insights that match the tabs above, and percentages that roll to
  their new value. "Throttled: 0×" is no longer shown, hover glows are softer, and a
  plan name that doesn't fit beside an account's name is hidden instead of cut off. The sign-in
  screen drops a paragraph that repeated its own heading. Model rows in Insights use the
  same type as Projects rows, a card with one bar no longer prints its percentage twice,
  and a trend reads "↓ 50%" rather than "↓ -50%". The Codex Credits bar ends on its
  percentage like every other bar, and the Context section drops a bracketed hint that
  repeated the warning under it.
- **Light mode has its own colours.** macOS's green and orange are tuned for dark
  backgrounds: on the light popover the bars' green was as bright as their grey track, and
  orange and green text was hard to read. Light mode now uses deeper greens, golds,
  oranges and reds on a much lighter track, so every bar and warning reads clearly.
- **One style throughout.** Every section title has the same weight, the sign-in screen's
  Claude | Codex picker matches the tabs above the bars, and the detail view's footer has
  the same ↻ refresh as the overview's (the one hidden inside Context is gone).
  Settings → About drops the licence sentence under its links: the License link opens
  the notice.
- **The popover fades in** over a tenth of a second instead of popping (not under Reduce
  Motion).
- **One-row footer.** Usage, Status, last update and Quit. Logout is gone from the footer:
  remove an account with the × beside it in Settings, which now takes two clicks.

## [3.6.0] — 2026-12-12

### Fixed
- **The menu bar icon appears before the Keychain prompt.** After every update macOS asks
  once for your Keychain password, and until now AI Battery waited for that answer before
  it put its icon in the menu bar, so the app looked broken, or missing on macOS 27. The
  icon now appears straight away with your last numbers, and they refresh as soon as you
  answer. (#214)
- **An account whose sign-in ends stays in the list.** When Anthropic or OpenAI rejected an
  account's saved sign-in, the app removed the account: it disappeared from the overview,
  the "session expired" message showed only when no other account was signed in, and its
  history was dropped at the next launch. The account now stays, marked "Signed out · click
  to sign in", with its name and history, and macOS shows a "sign in again" notification if
  alerts are on. With three accounts of one provider, a sign-in to a new account replaces
  a signed-out one instead of failing. (#214)
- **A network glitch no longer signs you out.** A 400, 401 or 403 from the sign-in server
  now counts as a rejection only when it carries an OAuth error. The same status from a
  proxy, a captive portal or a CDN is retried like any other temporary error. On
  2026-11-18 one such 400, seconds after the Mac woke from sleep, signed an account out.
  Codex follows the same rule, and logs the error code when it does sign out. (#214)
- **GPT-6.2 costs.** `gpt-6.2-sol` and `gpt-6.2-astra` had no price row and were costed at the
  GPT-6 family rate: Sol's cached input at twice its real price, Astra at a quarter of its
  price. Both now use OpenAI's published rates. (#214)

### Added
- **Intel Macs.** The app is universal (Apple Silicon and Intel). CI and the release
  workflow launch the Intel build under Rosetta, and `verify-release.sh` fails an app
  without both. The download grows from 3.7 MB to 5.9 MB. (#214)

### Changed
- **License: GNU GPL v3 with an attribution term**, instead of MIT. Anyone may use, change
  and share AI Battery; a work built on it must stay under the GPL and keep the line
  "Based on AI Battery by KyleNesium" in its README and About screen (`NOTICE`). A
  commercial licence is available for other terms. Versions up to 3.5.0 remain MIT.
  Settings → About shows the copyright, a link to the licence and that there is no
  warranty, as the GPL asks of an app with a user interface. (#214)
- Release steps (`spec/ARCHITECTURE.md`): push the tag by its full ref, and date a release
  by the UTC day GitHub publishes it, which is the date the website shows. (#214)

## [3.5.0] — 2026-11-19

### Fixed
- **One account at its limit no longer hides the others in the menu bar.** With "All
  accounts in menu bar" on, an account that hit its limit replaced the whole list with its
  reset countdown, so the menu bar showed a red star and "5H 2h 15m" while your other
  accounts still had room. The countdown now takes only that account's place:
  `42% | 5H 2h 15m`. (#213)
- **Signing in again while a sign-in renewal is still in progress no longer signs you out.**
  Renewing a session can take a minute when the network is slow. If you signed in again to
  the same account in that time and the old renewal then failed, the app signed out the
  new sign-in and deleted it. A renewal now acts only on the sign-in it started with. (#213)
- **The Context bar uses the right window for Claude 4.5-generation models.** Every 4.x model
  was assumed to have a 1M-token context window. Anthropic lists 200K for Opus 4.5, Sonnet
  4.5, Haiku 4.5 and everything earlier, so a session on one of them read as a fifth as full
  as it was and the warning thresholds never fired. The window now follows one rule (1M from
  the 4.6 generation on, 200K before it) on the version read from the model id, so a new
  model needs no table entry. (#213)
- **Claude Fable 5.2 is billed at its own rate.** It had no row in the price table, so it was costed as Fable 5: $10 / $50 per million tokens with cache reads at $1.00, against a published $8 / $40 and $0.20. Cache reads make up most of a Claude Code session, so the API-equivalent cost shown for Fable 5.2 was about double the published one (2.1× on ten days of real logs). Claude Mythos 5.2 gets the same row, and the bare `fable` alias bills at the 5.2 rate. Costs are recomputed from token counts, so past and all-time figures correct themselves. (#213)
- **A Claude model newer than the app is billed at its nearest known predecessor.** The price
  lookup was a substring scan, which is how Fable 5.2 came to be costed as Fable 5: any new
  minor version matched its generation's first release, and a version matching nothing fell
  to a per-family constant that had not been updated (an unlisted Haiku 5.x would have cost
  ten times Haiku 5.5). A model is now billed at the newest listed version of its family
  that is not newer than it, so the next release from Anthropic shows a close figure until
  the app adds its exact rate, instead of a figure that can be several times off. Amazon
  Bedrock model ids resolve to their exact rate too. (#213)
- **`gpt-6.1-terra` is billed at its own rate** — $1 / $5 per million tokens with cached input at $0.05 — instead of the gpt-6 family rate, which is double. (#213)
- **The Codex status tooltip says what it covers.** The Codex dot follows only the five Codex components on OpenAI's status page, so an incident elsewhere (on 2026-11-13, the ChatGPT Microsoft 365 connector) correctly leaves it green. The tooltip still read "All systems operational" while OpenAI's page said "Partial System Degradation". It now reads "Codex: All systems operational". (#213)
- **macOS 27: help for a menu bar icon that doesn't appear.** macOS 27 Golden Gate hides menu
  bar items that don't fit behind an arrow at the right end of the menu bar, which makes a
  running AI Battery look missing. The FAQ has a checklist and a command to run when the icon
  is missing. The checklist starts with the Keychain prompt: after an update the icon appears
  only once that prompt is answered. Ten seconds after launch the app writes one line to the
  system log saying whether its menu bar item reached the screen, which is what a bug report
  needs. (#213)

### Changed
- **An update now asks for your Keychain password once, not once per account.** macOS ties
  a Keychain item to the exact build that wrote it, and every release is a new build, so
  each item raises its own prompt after an update. AI Battery kept one item per account;
  with three accounts that was three password prompts per update. Every account's refresh
  token now lives in a single item, so an update asks once however many accounts you have.
  - **The first launch of 3.5.0 still asks once per account**, one last time, while it moves
    each token into the new item. Click **Always Allow** each time. The old item is deleted
    only after the new one has been written and read back.
  - Nothing is written to the item before it has been read, so a prompt that is cancelled or
    denied can never cost another account its sign-in. One Deny now signs every account out
    until the next launch, where it used to sign out one.
  - A copy of AI Battery older than 3.5.0 will show those accounts as signed out afterwards:
    it looks for the old per-account items, which are gone.
  - Four older code paths deleted a token before its replacement was safely in place, so
    a crash between the two steps lost it: a one-time accessibility migration, the fallback
    after a failed Keychain update, the move of a new account from its temporary id to its
    real one, and the migration from the original single-account layout. The first is gone
    (the move into the single item does its job by writing the new copy first), a failed
    update now leaves the existing item alone, and the other two write the new copy and
    register the account before they remove anything.
  - A sign-in is no longer lost because the Keychain was briefly unusable. A new account
    keeps its temporary id until its token is safely stored, and a change made while the
    Keychain cannot be read is saved as soon as it can. Nothing you refused on a prompt is
    ever tried again on its own.
  - A Keychain write that fails is retried on its own, 30 seconds later and then at
    longer intervals. Before, the new token stayed in memory until some later token change
    happened to save it, and a quit in between lost the sign-in. This matters most for a
    token that rotates while the Mac is in dark wake, when the Keychain cannot be used.
  - We tested whether signing releases with our own certificate would remove the prompt
    altogether. It does not: macOS keys the item to the build, not the certificate, unless
    the certificate is an Apple Developer ID. (#213)
- **The Codex status tooltip names other OpenAI services that are degraded or down**, up to
  three of them: "Codex: All systems operational. Also affected at OpenAI: Sora." The dot
  still follows Codex only, so a green dot during an OpenAI incident now explains itself. (#213)
- **The OpenAI logo turns more gently on hover.** It turned a full circle, which read as
  spinning. It now turns a sixth of a circle in the same time, one strand of its six-strand
  knot, so it ends exactly where it started. (#213)
- **Sparkle 2.10.0 → 2.10.1** — patch update within the existing `2.6.0..<3.0.0` range. It fixes an update being installed early when the app sits in an NFC-encoded path, and adds translations. Its appcast fixes don't apply: AI Battery writes its own appcast (`scripts/generate-appcast.sh`) and uses no `releaseNotesLink`. No app-facing change. (#213)
- **Swift 6 language mode** on all three targets (was Swift 5 with strict concurrency). The macOS 13 target didn't block it after all: no isolated `deinit` is needed. Fixes were few: `nonisolated` on five constants and pure helpers (and two test fixtures), and `Sendable`-safe captures in the Codex sign-in listener. The build is now warning-free. Swift 6 also checks actor isolation at runtime, so a main-actor callback the system invokes off the main thread now stops the app instead of running. Every system callback (dispatch sources, FSEvents, notification observers, KVO, the network monitor) already runs on `.main` or hops there explicitly. (#213)
- **Built with Xcode 26.6 (the macOS 26 SDK).** Releases were built with Xcode 16.4 on a macOS
  15 runner while the app was tested by hand with Xcode 26, so what shipped was not what had
  been tested. Releases and CI now use the macOS 26 runner with Xcode 26.6. On macOS 26 and
  later, standard controls take the current system look. (#213)
- **CI also runs on macOS 27**, on GitHub's preview image with Xcode 27: build, tests, and a
  launch of the built app. A failure there is shown on its job without failing the run,
  because preview images can queue or be unstable. (#213)
- **Ready for Xcode 27.** Its Swift 6.4 builds packages with Swift Build by default, which
  puts build products in a different folder and lays resource bundles out as standard macOS
  bundles. On the first macOS 27 run the provider logos were not found (14 test failures).
  The logo lookup now reads both layouts, `build-app.sh` asks SwiftPM where the products
  are instead of assuming `.build/release`, and three `Sendable` conformances that Swift 6.4
  warns about moved into their classes' own files. Releases stay pinned to Xcode 26.6 until
  Xcode 27 is chosen on purpose. CI and `verify-release.sh` now check that both logos are
  inside the built app, since a missing one only shows as a fallback symbol. (#213)
- CI and the release workflow: the built app is launched and must stay up for 20 seconds (`scripts/smoke-launch.sh`). A signed bundle that died at launch — a missing `Sparkle.framework`, or a Swift 6 isolation trap in a launch-path callback — used to pass every check. In `release.yml` the check runs on the bundle about to be published, before anything is. (#213)
- `verify-release.sh` checks that the built bundle's id is the one `RefreshTokenVault` requires before it opens the real Keychain item. A mismatch would keep every token in memory and sign every user out at each launch. (#213)
- Dependabot opens monthly pull requests for the pinned GitHub Actions and the Swift package dependency (`.github/dependabot.yml`). (#213)
- Cleared the seven SwiftLint warnings in app code: five force unwraps and two orphaned doc comments. (#213)

## [3.4.0] — 2026-11-03

### Added
- **A hovered account card has a crisper edge.** The orange or green wash that fills the card under the pointer is unchanged — past a certain strength it reads as a coloured panel laid over the bars rather than a highlight under them — but its hairline outline is stronger, and that outline, not the fill, is what gives the card its shape.
- **Hover highlights elsewhere are fainter.** Buttons, chevrons, section headers and the click-to-copy highlight all sit on a lighter wash now. A hover should hint that something is clickable, not paint a block over the panel.
- **Bigger logos on the overview cards.** 14pt instead of 12pt. The slot around them is unchanged, so every column still lines up; the header chip and Settings rows keep the smaller mark.
- **The brand marks come alive on hover.** Point at an account card or the header chip and its logo lifts and glows in the provider's own colour — then does whatever its own shape asks for. Claude's sunburst springs: it sails past its size, snaps back and wobbles into place. The OpenAI knot turns a full revolution. The whole card is the target, not the 12pt logo. Reduce Motion keeps the glow and drops the movement.
- **The provider colours are softer.** The terracotta and green are the only saturated colours in the popover, and at full strength they pulled the eye before the numbers did. Everything tinted with them — logo, glow, live dot, card highlight, chevron — softens together.

### Fixed
- **A window that just reset no longer reads "Limit reached".** If this Mac's clock sits a few minutes behind the provider's — common right after wake — the rollover filter stopped recognising a window that had just rolled, and the lagging near-full reading was shown as a real limit. It now tolerates up to five minutes of skew; a reset further away than the window is long is still left alone.
- **The token count under each bar counts only the window.** The 5-hour figure included up to 15 minutes of pre-window usage, and the 7-day figure counted its first calendar day whole — up to a day of tokens belonging to the previous window. Both now count only the buckets that lie entirely inside the window, the 7-day one at hourly resolution.
- **Pressing Esc no longer empties the context gauge.** A session ending on one of Claude Code's `<synthetic>` interrupt entries reported 0% context and green, even at 700K of 1M used. Context is read from the last entry that carries real usage.
- **Context over the window reads as over the window.** Exceeding the model's context used to widen the window to the next tier, halving the percentage exactly when it mattered — 199K/200K (red) became 201K/500K (green). The reading now saturates at 100%, red.
- **Insights throttle counts are per account.** "Throttled: N×" was a single global list, so a Codex account's panel reported throttles that only ever happened on a Claude account.
- **Projects shows one row per project.** Rows group by the resolved path, with git worktrees folded into their parent repository, so a worktree no longer splits a project in two; the full path is in the tooltip and in what VoiceOver reads.
- **The 12-month chart marks its projection.** The current month is extrapolated to full-month pace; it is drawn dashed and the tooltip says "(projected)" instead of stating tokens that have not been spent.
- **A trivially small previous day no longer prints ">999% vs yesterday".** The threshold that suppresses meaningless comparisons is relative to the day's own volume instead of a fixed token count.
- **Peak hour, busiest weekday, the session list and the Projects list stop reshuffling.** Rows that tied — and several projects sitting at zero cost is the ordinary case, not an edge one — had the tie broken by dictionary order, so they visibly swapped places between polls.
- **An unreadable `token-ledger.json` is kept, not overwritten.** It is renamed `.corrupt-<timestamp>` with a warning — it is the only copy of the all-time high-water history.
- **Settings no longer shows an empty row at the account cap.** With both providers full, the whole add-account row goes rather than leaving a bare gap above the caption.
- **The email toggle is named for what it does.** "Full account email in popover" is now **Show account email**, and it covers both providers: a Claude account's sign-in email is masked in the popover like a Codex one, since the plan lookup now discovers it.
- **An uncapped Codex plan shows "Credits: unlimited"** even when the provider reports no balance.
- **Adding an API key offline no longer flashes a red error.** An inconclusive check is not a failure; the next poll reports the real state.
- **Claude 3 Haiku bills at its own retired rate** ($0.25/$1.25 per million) instead of the current Haiku rate, which was 4× too high on the oldest history.
- **A Codex sign-in cannot be hijacked by another local process.** The callback listener accepts an authorization code only when the CSRF state matches, compares it in constant time before anything else happens, binds to the loopback address alone, times out idle connections, and stops its 180-second clock as soon as the browser comes back.
- **The Codex status indicator works.** Every check of OpenAI's status page had been failing since Codex support shipped, so the dot never appeared and no OpenAI outage ever raised a notification — the page omits fields the app insisted on, and the summary it was reading lists only the first 25 components while all five Codex entries sit past that cut-off. It now reads the endpoint that carries them.
- **The sign-in email is no longer written to the system log.** Looking up a Claude account's plan logged the whole profile, which included the account's email address, where any app able to read the unified log could see it. The line now names the plan only.
- **The popover stops redrawing when nothing changed.** Two reads of identical data could disagree in the last decimal place of a cost, which counted as a change and republished everything behind it.
- **VoiceOver can open an account card again.** The overview cards announced themselves as buttons but did nothing when activated.
- **Settings action rows no longer collide.** "Add Claude Account…", "Add Codex Account…" and "Check for Updates" each wrapped to two lines when shown side by side.
- **Values on the edge of a bar line up with it.** The click-to-copy highlight pushed "96% remaining", "Resets in 3h" and each headline percentage a few points inside the bar they label, and out of line with the states that share that slot.
- **The live dot sits after the plan** instead of between the account name and it, where it read as a second separator.

### Changed
- **Cold scans use a fraction of the memory.** Both session-log readers read through one reused buffer instead of allocating per 64 KB chunk — the measured launch footprint peak came almost entirely from that.
- **A growing session file is read from where the last read stopped.** The file your current session is writing to was re-read from the start every time it changed, for both Claude and Codex. Appending to it now costs about a millisecond instead of tens of them — 0.4 ms against 25 ms on a 28 MB Claude log, and 1.1 ms against 36 ms on a 69 MB Codex rollout, which is the larger of the two in everyday use. Anything that is not a plain append still re-reads in full.
- **A provider outage no longer means a request every poll.** Looking up a Claude account’s plan retried on every refresh for the whole launch while the endpoint was down. It now backs off on the same curve as the usage and status checks, and clears the moment a lookup succeeds.
- **The app goes quiet when the popover is closed.** The incident ticker and the "Updated N ago" clocks kept running behind a hidden panel; they stop and resume with it. Codex rollouts older than 13 months are no longer re-scanned.
- **VoiceOver says what the menu-bar number means.** It reads the metric name, the account list as a list, "no data" instead of a dash, and announces a reached limit — and the countdown carries its window code on multi-account bars, the only non-colour cue that the bar has switched away from percentages.
- **Usage bars pass WCAG non-text contrast in light mode.** Every bar fill was under 3:1 against its own track; the track is darker.
- **The colourblind palette follows the system setting.** Turning on "Differentiate without colour" in macOS is enough; the app's own checkbox still works.
- **The Projects "beta" badge says what it actually means.** It used to read "per-project attribution is still being refined", which described work that has now shipped. The badge stays, because two limits are structural rather than unfinished, and the tooltip now names them: local logs are machine-wide per provider, so a project's usage cannot be split per account; and the CLIs prune their own session logs, so only sessions still on disk are counted.
- **Release builds will enable library validation** once a Developer ID certificate is configured; ad-hoc builds keep the exemption they need.
- **The updater inside the app is signed with the app.** Sparkle's nested helper was left on its original signature by the packaging script — signing the framework around it only seals it in place. Local builds are unaffected, but a signed release would have carried a component that did not match the rest of the bundle.
- **Repository cleanup.** Agent planning scratch (`.planning/`, `.superpowers/`, `.wrangler/`), internal review reports and session plans (`docs/reviews/`, `docs/superpowers/`), the unused XcodeGen `project.yml` and the 1024 px icon export are removed from the tree; all of it remains in history (`git show 8f3d600:<path>`). `AGENTS.md` is a symlink to `CLAUDE.md`. `TODOS.md` moved to `docs/TODOS.md` with completed items dropped. The README is shorter, with plain headings; troubleshooting, the context explainer and the Gatekeeper/Keychain notes moved to `docs/FAQ.md`. GitHub releases older than v2.6 were deleted (tags kept; every version stays in this changelog).

## [3.3.0] — 2026-10-22

### Added
- **An update arrow instead of a banner.** When a newer release exists, an arrow breathes beside the Settings gear in both the account view and the overview; click it to update, right-click for the release notes. The banner that pushed the whole popover down, and the badge on the gear, are gone. There is no dismiss — the arrow is small enough not to need one and disappears once the update is installed.
- **Thinking and effort in the Context row.** The session line now shows what share of output was thinking (Claude) or reasoning (Codex) and the configured effort or fast mode; Insights model tooltips carry the share too.
- **Credits bar names the plan limit.** The Codex credits tooltip shows the limit name OpenAI reports (e.g. the Business plan's budget) instead of the bare plan type.
- **Credit budgets get a runway.** Spend-control plans show "~N d to limit" from the pace observed within the current period, once an hour of observation exists.
- **Codex All-Time says since when.** The Insights All-Time tooltip and chart caption name the date AI Battery first scanned the Codex logs, so the ledger and the chart stop looking like they disagree. Series that already existed before this release carry no date (nothing is backdated); the date appears for series that start fresh, and when an account crosses the two-ChatGPT-accounts threshold its Codex series starts a new, separately keyed history.
- **Each Codex account sees its own sessions.** With two or more ChatGPT-backed Codex accounts, Insights, Projects and Context show the active account's turns only (current Codex CLI versions stamp every rollout with the account). Turns from older CLI versions carry no stamp and are hidden rather than guessed — the Insights caption says how many. Overview cards keep showing the provider's total. Verified with fixtures; if you run two accounts, please report what you see.

### Changed
- **Settings → About highlights a waiting update.** After Check for Updates, the button turns into a yellow "Install vX.Y.Z" when a release is available.
- **Menu bar marks are a touch larger and hover glows a touch stronger.** Provider marks beside the percentages are drawn at 1.2× the text's cap height; the chevron and update-arrow glow is now 95% opaque.

### Fixed
- **A week-old Codex rollout reading no longer stands in for the usage endpoint.** The session-log fallback refuses readings older than 7 days, and with two ChatGPT accounts only the account stamped on the newest rollout uses it.

## [3.2.0] — 2026-10-18

### 🩹 Fixed: a barely-used week could read as a full one

A reported bug: claude.ai said "Fresh week. 1% of your weekly limit used" while AI
Battery showed the 7-Day bar full and red. The usage endpoint reports utilization as a
percentage, and the parser was guessing the unit — correct for every value above 1 and
inverted below it, so `1` (one percent) was read as the fraction 1.0 and drawn as 100%.
The error was largest exactly where it mattered most: an almost untouched window
reported as exhausted. Confirmed against the live endpoint and pinned by tests across
the whole sub-1% range.

This release is otherwise a sweep: a full code review of every layer, the fixes it
found, and the performance work that came with them.

### Fixed
- **A fresh week no longer reads as a full one.** Any 7-Day or 5-Hour figure at or below
  1% was multiplied a hundredfold; 1% showed as 100% with the alarm armed.
- **Tool-call counts were roughly 25× too low.** Claude Code writes one log line per
  content block and they share a message id, so the first line won per message — usually
  a thinking block, not a tool call. One real session counted 7 of its 187 tool calls.
- **Every project directory counts now.** A filter meant to skip other tools' sessions
  could never match, because Claude Code encodes `.` and `/` the same way. Nothing was
  actually being excluded; the filter is gone rather than repaired, since making it work
  would have dropped worktree sessions too.
- **The active session's Context reading came from its oldest turn.** Any session older
  than the idle cutoff showed the first turn's context instead of the newest, reported no
  duration, and raised a spurious "rapid token consumption" warning.
- **A Codex plan with a purchased-credit balance** showed "Credits 0%" on its overview
  card and in the menu bar instead of its real 5-hour and weekly windows.
- **Auto mode reordered the tabs but not the sections** beneath them.
- **One rounding rule across every surface.** 99.6% read "100%" on cards and in the menu
  bar but "99%" in the detail bar. Everything truncates now, so "100%" means 100.
- **Switching accounts logged phantom throttle events** into the Insights trend, because
  one tracker was shared across every account.
- **"Idle Nm" and "Xm ago" froze** while the popover stayed open, on labels whose whole
  job is to count.
- **The 12-month total and peak** folded every month ever recorded while the chart above
  them plotted twelve, so the two disagreed for anyone keeping more than a year of logs.
- **The activity chart could show stale buckets** under a live "Now" axis after an idle
  spell, claiming recent work that happened hours earlier.
- **The footer's incident ticker stopped scrolling** whenever the incident list changed.
- **A junk response no longer signs you out of Claude.** An unparseable 200 from a
  captive portal, or a 403 from a WAF, was treated as a dead credential and deleted the
  stored refresh token.
- **Signing out during a token refresh** could resurrect the account and recreate its
  Keychain item.
- **Adding or removing an account** no longer drops Codex into a multi-minute backoff and
  freezes its status dot.
- **Redirects are refused.** The app followed 3xx by default, which would replay an
  `Authorization` header to whatever host the redirect named. The 2 MB response cap is
  now enforced while the body streams rather than after it is already in memory.
- An account switch landing mid-refresh could publish the previous account's readings,
  errors or alerts under the new account.

### Changed
- **The `active` badge is gone from the overview cards.** It marked nothing you could act
  on: clicking any card makes that account active, so it only recorded the last card you
  opened, and it changed no number on any card or in the menu bar. The live dot stays —
  it answers which CLI is working right now — and the detail header still names the
  account you are viewing.

### Performance
- **Codex log discovery no longer re-walks its whole tree** on every file-system event.
  It had been re-reading every directory and resolving every file path a few times a
  second during an active session; a warm tree now re-reads nothing.
- **Three endpoints learned to back off.** The Claude usage endpoint, which previously
  turned an outage into a burst across two further endpoints every poll; token refresh,
  which re-ran three requests with sleeps for every expired account every cycle; and both
  already-backing-off fetchers now share one implementation.
- **No cycle spends a second request on the active account.** An API-key account was
  being probed twice per poll, and the second probe was billed.
- **Idle and locked machines stop re-aggregating.** A long unattended run kept rebuilding
  usage every couple of seconds into a popover nobody had open.
- **A file-system event only re-aggregates the provider that changed**, instead of both.
- Lighter log reading and rendering throughout: the message-id set is reused between
  cycles, directory timestamps no longer bridge a full attribute dictionary, overview
  cards share one clock, menu-bar brand marks are tinted once, and the account alias
  field saves on commit rather than on every keystroke.

### Internal
- A full written review of every layer lives in `docs/reviews/2026-10-16-full-review.md`,
  including the items deliberately left and why.
- A notarized release would have shipped an update signature for a file that had already
  been replaced, and its disk image would have lost the volume icon and window layout.
- The CI pass floor had fallen far enough behind the suite that a crash partway through
  could have reported as a clean run.
- `UsageViewModel` and `OAuthManager` are back under the project's size ceiling, and the
  test suite is at 1504.

## [3.1.0] — 2026-10-15

### ✨ Added: multi-account overview

With more than one account the popover now opens on **all of them at once** — a card
per account with its bars, tokens and resets — instead of whichever one you last used.
One account sees no change.

### Added
- **Multi-account overview.** With two or more accounts the popover opens on a card
  per account: its headline percent (the worst window), quota bars with the tokens
  spent in each window, time to limit and the reset countdown. Clicking a card — or
  pressing `1`–`6` — opens that account; the back chevron beside its name, or Escape,
  returns; `R` refreshes every account. A signed-out account appears as a sign-in card
  rather than disappearing, and a provider's status dot shows only when that provider
  is actually degraded or down. A small dot breathes beside an account's name while
  its provider's CLI is actually in use, so the list also says which account you are
  hitting right now. The popover remembers where you were: drill into an account,
  click away, reopen, and you are still in that account. Going in and coming back
  slide a few points in the direction of travel, and the navigation chevrons light
  up in the account's own colour on hover. One account sees no change at all.
- **The menu bar agrees with it.** With two or more accounts the bar leads with the
  account closest to a limit — the same number its card shows — rather than whichever
  metric tab happens to be selected, so the two can no longer disagree. A
  single-account menu bar still follows the tabs.
- **Codex API-key accounts in the multi-account menu bar.** Their slot shows the busier per-minute limit (requests or tokens) instead of being left out; a transient fetch failure keeps the previous reading for every account rather than blanking its slot.

### Fixed
- **Settings no longer clips.** Opening Settings, or changing content inside it,
  sometimes left the popover at its previous height with the content centred
  and cut off at the top and bottom (header off-screen, About/footer hidden).
  The panel refit was only triggered by AppKit's window auto-resize side effect,
  which did not always fire; it now keys off SwiftUI's own intrinsic-size
  invalidation as well. (#196)

### Changed
- Settings → Refresh shows the real per-account poll cost ("×N accounts") once the
  fan-out is running, and the menu-bar toggle's hint explains that the popover already
  shows every account.
- **Projects is marked beta.** Per-project attribution is derived from session working
  directories and doesn't yet cover every case, so its header now says so.
- README and website screenshots refreshed for the v3.0.0 UI. (#195)
- CI: the release job retries the DMG detach before forcing it. (#194)
- **Sparkle 2.9.6 → 2.10.0** — minor update within the existing `2.6.0..<3.0.0` range. Sparkle now requires macOS 12 (AI Battery already requires 13) and drops CocoaPods (AI Battery uses SPM); no app-facing change. (#199)

## [3.0.0] — 2026-10-11

**Major release: Codex (OpenAI) accounts.** AI Battery becomes a two-provider
battery: up to 3 Claude **and** 3 Codex accounts, switchable from the account
chip in the header (each provider's brand mark in its own colour). Existing
Claude accounts, Keychain items and settings carry over unchanged.

### Added
- **Account chip header.** The popover header is now the account: a compact
  chip with the provider's brand mark in its own colour and the account
  identity on one line (a quiet up/down switcher glyph is the only control hint), which opens the switch/add menu (grouped by
  provider, plan per row, Add… disabled at the cap).
  "AI Battery", the version and the manual update check moved to a new
  Settings → **About** section; a dismissed update banner badges the ⚙️ gear.
- **Real account names.** Instead of "User 1", an account without an alias shows
  the Codex sign-in email or the Claude workspace name, numbered per provider
  ("Claude 1", "Codex 2") when neither is known. Emails are masked
  (`k•••@domain`) unless Settings → Display → "Full account email in popover"
  is on; Settings placeholders always show the full identity.
- **Codex accounts** via ChatGPT sign-in (browser round-trip, no code to paste),
  one-click import of the Codex CLI login, or an OpenAI API key.
- **Three Codex billing models**, each with its own layout: subscriptions
  (5-hour + Weekly windows, purchased-credit balance), Business/Enterprise
  spend controls (one Credits budget bar), and API keys (per-minute OpenAI
  request/token limits, costs shown as a real bill at API rates).
- **Codex Insights**: token usage, per-model API-equivalent cost, Projects and
  Context Health rebuilt from `~/.codex/sessions` rollouts (token counts only).
- `gpt-5.x` / `gpt-6-astra` pricing, GPT display names, OpenAI status feed
  filtered to Codex components, plan name in the account menu rows.

### Changed
- Cold JSONL scans are 3–10× faster for both providers (memchr newline search,
  head-only Codex line pre-filter): Claude 8.6 s → 2.3 s and Codex 15.3 s → 1.5 s
  on the reference machine.
- Every popover label, link and error follows the active account's provider
  ("Weekly" instead of "7-Day" for Codex; OpenAI status and usage links).
- Rate-limit window lengths reported by the provider now drive the rollover
  guard and burn-rate estimate (Claude defaults unchanged).
- **Sign-in screen** offers a Claude | Codex segmented picker instead of a
  footnote link; the offered provider persists and follows the account you
  last signed out of, and an app-initiated sign-out (rejected refresh token)
  explains itself in a caution line.
- **API-key entry**: the key's shape is checked locally before any network,
  an unverifiable key (offline) is added with a note and checked on the first
  refresh, and a "Use ChatGPT sign-in instead" link leads back.
- Settings account rows use the header chip's order, numbering and provider
  badge; the chip shows identity only (plan per menu row) so it never
  truncates; plan labels handle `chatgpt_team` ("ChatGPT Team").
- Footer "Cached" tooltip explains the Codex session-log / endpoint-backoff
  case; the refresh-rate hint states the real per-poll cost per provider
  (Claude ~3 tokens, Codex ChatGPT none, Codex API key ~16 output tokens).
- Tutorial step 1 matches the account's quota shape (windows / Credits /
  API Limits); key `2` selects the single budget tab on Credits / API-key
  accounts; Test alerts fire the active provider's component names.
- Uncapped Business/Enterprise credit plans render "no cap" instead of
  "0 remaining"; the API-key menu-bar percent follows the tighter of the
  per-minute request / token limits, and API-key accounts no longer occupy a
  permanent "—" slot in the multi-account menu bar.

> **Your cost figures will change when you upgrade.** API-equivalent cost is
> recomputed from token counts on every launch — nothing stale is stored — so the
> corrections below apply retroactively to all history. Expect totals to rise
> (Claude 5 models and `gpt-6.1-*` were previously costed at $0) while individual
> Opus 4.5–4.8 figures fall by about two thirds (they were billed at the retired
> Opus 4 rate). Token counts themselves are unchanged.

### Fixed
- **Claude 5 usage was costed at $0.00.** The Anthropic pricing table stopped at
  the 4.x generation, and lookup is a substring match on the display name — so
  `Opus 5`, `Sonnet 5`, `Fable 5.1` and every other 5-family model matched no row,
  returned no pricing, and contributed nothing to Insights cost, per-project cost
  or the all-time total. On a real history that was the overwhelming majority of
  usage reading as free. The table now carries the full published rate card, and
  an unlisted minor version falls back to its family's rate instead of nil, so a
  model released after a given build can never silently cost zero again.
- **`gpt-6.1-*` and any future OpenAI minor version costed $0.** The OpenAI table
  matched a row only when the id began with that exact prefix, so a new minor
  version of a known family (`gpt-6.1-sol` against a `gpt-6-sol` row) matched
  nothing and its whole usage was free — the same bug class as the Claude 5 one
  above. Both tables now fall back to the family rate, and `gpt-6.1-sol` has its
  own row (cached input $0.10, half the gpt-6 family rate).
- **Opus 4.5–4.8 were billed at 3x their real rate**, and Haiku 4.5 at the
  Haiku 3.5 rate. The single "opus 4" row applied the retired Opus 4/4.1 price
  ($15/$75) to the whole 4.x generation, which bills at $5/$25. Cache-write and
  cache-read rates are now taken from the published figures per model rather than
  derived as a fixed multiple of input — they stopped being one with the 5 family.
- **Adding or removing an account showed the previous account's bars under the new
  account's name.** Only the account *picker* reset the view model; the add paths
  and account removal change the active account directly, so the old snapshot
  survived and the new account's first header-less poll resolved the previous
  account's limits through the 24-hour stale-data window. Across providers that
  meant Anthropic 5h/7d percentages rendered under a Codex chip.
- **The Codex session-log fallback never worked for Business/Enterprise plans** —
  the one plan shape it exists to cover. Those rollouts write both rate-limit
  windows as null and carry the budget flat on the same object, where the parser
  only looked for the nested `wham/usage` layout, so every parse failed and the
  bars stayed empty for the whole endpoint outage.
- **A finite, 85%-consumed credit budget could be labelled "unlimited."** The badge
  was reading the purchased-credit balance flag rather than the spend cap it sits
  next to, so the header contradicted every number beside it. It also no longer
  shows "no cap" and "Credits exhausted" at the same time.
- **A Claude workspace name containing "@" was rendered as a fake masked email** —
  `Acme @ Scale` became `A•••@ Scale` in the header chip and every account menu row.
  Only Codex identities are emails; masking now requires an actual domain.
- **A new API-key account showed a selected but empty "API Limits" tab** until its
  first probe landed, with nothing to explain the blank space. It now says what it
  is waiting for, and says so explicitly when OpenAI returns no rate-limit headers.
- **The menu bar could show a red star, or start a countdown, for an account with no
  visible percentage** — the icon scanned every known account while the text showed
  only the displayed ones.
- **Concurrent refresh cycles could publish an older reading over a newer one.**
  Waking a locked Mac starts two on its own; the slower one finished last and
  overwrote the fresher snapshot, re-ran the spike filter against already-updated
  state, and could write its stale value back to the cache. Cycles now coalesce,
  per account: switching accounts always gets its own fetch instead of joining the
  previous account's still-running cycle and leaving the new one on an empty spinner.
- **A Codex sign-in error stayed on screen after switching the sign-in picker to
  Claude** (and a half-typed API key survived a round trip). Toggling the provider
  now clears the sign-in screen's transient state.
- **Signing out left the account's cached limits and fired-alert latch behind.**
  Claude's cache was only swept at the next launch, and the alert latch was never
  cleared at all, so re-adding the same account in one session could inherit a stale
  throttled reading and stay silent at a threshold it had already crossed.
- **Codex token counts were inflated ~10%.** The CLI re-emits a `token_count`
  event carrying the *previous* turn's usage verbatim whenever it refreshes rate
  limits. Each repeat has its own `ordinal`, so the reader's message-id dedup let
  it through and the same turn was counted again — measured at ~7% of events and
  ~10% of the tokens in a real rollout tree, which flowed into Insights, costs
  and the all-time high-water ledger. The parser now drops a `token_count` whose
  cumulative total has not advanced.
- **A duplicate account record could crash the app on every launch.** The
  status-bar refresh built a provider lookup with a dictionary initializer that
  traps on duplicate keys, while the persisted accounts blob was only
  de-duplicated when adding or updating. One bad blob would have been an
  unrecoverable launch loop. Duplicates are now dropped on load, and that call
  site no longer traps.
- **A bad network hop could sign a Codex account out.** A 2xx token response
  whose body wouldn't parse (truncated reply, captive portal, proxy HTML) was
  treated as a final answer and deleted the account's Keychain entry. It is now
  retried like every other transient failure.
- **Cancel now really cancels.** Clicking Cancel while a Codex sign-in was
  exchanging its code, or while an API key was being validated, still registered
  and activated the account when the response arrived. Both paths check for
  cancellation before persisting anything, and starting a second sign-in no
  longer has the first one clear its session.
- **Rate-limit alerts are per account.** The "already fired" latch was global, so
  switching accounts could clear another account's alert and re-fire it on
  return — or swallow a second account's alert entirely.
- **A Codex write followed closely by a Claude write stopped refreshing Codex
  data.** Both filesystem events coalesce into one 2-second debounce, which kept
  only the last event's cache invalidations; the Codex reader stayed on stale
  entries until the next Codex write.
- **Fixed, smaller:** an expired window in a session-log fallback reading is
  cleared before display; a spike correction no longer persists a days-old CLI
  snapshot as the account's restored-on-launch data; a backward clock jump no
  longer wedges the Codex endpoint in backoff; a response without OpenAI's
  request-rate headers no longer reads as "requests exhausted"; a held credit
  budget stays consistent with the windows it mirrors; the `~/.codex` stand-in
  watcher is released on deinit; the rollout content boundary also rejects a
  `response_item` written with whitespace after the colon; OAuth secrets fail
  loudly rather than silently falling back to predictable bytes; the sign-in
  `state` is compared in constant time; an imported `~/.codex/auth.json` account
  id must look like an account id; and an error message from the loopback
  callback can no longer be arbitrary attacker-supplied text attributed to
  OpenAI.
- **Codex 100% is "at capacity", not a throttle.** `CodexUsageParser` no longer
  synthesizes `"throttled"` from `used_percent ≥ 100` — only an explicit
  `rate_limit_reached_type` (or a real HTTP 429) does. The synthesized status
  bypassed the near-full confirmation hold, so one wrong ~100% reading from
  `wham/usage` painted the broken star and recorded a false throttle event; it
  now goes through the same time-based guard as Claude readings. (Found by the
  pre-release Codex review.)
- **Credit budgets roll over in the popover, not just the menu bar.** Once a
  Business/Enterprise budget period's reset passed, the mirrored windows were
  cleared but the Credits bar kept reading the stale budget object ("Budget
  reached", old used / remaining) until the next successful fetch.
- **API-key per-minute limits no longer stick at 100% past their own reset.**
  A cached `remaining: 0` served during probe backoff or offline is restored to
  the full allowance once its one-minute reset passes (runtime cache, launch
  restore and the snapshot fallback).
- **Codex session logs: the content boundary is enforced before parsing.**
  `response_item` lines (message content) are rejected from their head bytes
  and never deserialized — previously a `response_item` whose head mentioned
  `token_count` / `rate_limits` was fully parsed before its `type` was checked.
  A token_count with a missing or malformed timestamp is now counted corrupt
  instead of being stamped "now" (a cold scan of old rollouts could drop
  historical turns into the current windows and today's chart).
- **Installing the Codex CLI after launch is noticed.** With `~/.codex` present
  but no `sessions` directory yet, AI Battery watches the parent and switches to
  the sessions stream when the first rollout lands; a fallback-timer tick now
  also invalidates the reader whose watcher is missing (it served its
  fingerprint cache forever before).
- **Cancelling an add-account overlay cancels the Codex browser sign-in** that is
  still waiting on the callback port, so a late redirect can no longer register
  an account after "Cancel".
- **`~/.codex/auth.json` is read only on the explicit Import click.** Opening
  the Codex sign-in screen used to read and parse the credential file just to
  decide whether to offer the button; it now checks for the file's presence.
- **Codex API-key "real bill" framing only when it can be attributed.** The
  CLI's rollouts carry no auth mode; with a ChatGPT-backed Codex account also
  signed in, the cost rows keep the "~" API-equivalent framing instead of
  labelling subscription sessions as the key's bill.
- **Claude-only local-estimate calibration.** Codex snapshots no longer update
  the 429 auto-calibration token counters — Codex never uses the local estimate,
  and stale Codex counts could have seeded a Claude limit on a header-less 429
  right after switching accounts.
- Insights "All Time" tooltip under Codex now says what the number is: a
  high-water mark since AI Battery first scanned the session logs (survives log
  rotation; nothing earlier is recoverable) — it used to claim the opposite.
- A Business account at 96% credits used could show **0%** in the menu bar:
  the 5h/7d rollover-artifact filter zeroed the monthly budget. Credit budgets
  now skip that heuristic, and a reset further away than the window length is
  never treated as "a window that just started".
- A Business/Enterprise workspace **without** an individual spend cap
  (`rate_limit: null`, no `individual_limit`) parsed as an outage and triggered
  backoff + "Unable to reach OpenAI"; it is now a healthy uncapped reading.
- OpenAI token-endpoint 429s and unexpected 4xx no longer sign the account out
  and delete its Keychain entry — they are transient and retried. Refresh
  responses without `id_token` are accepted (only the code exchange needs it).
- The Codex CLI session-log fallback can no longer overwrite a newer endpoint
  reading (bars dropping mid-outage) and is skipped when more than one
  ChatGPT-backed Codex account exists (the CLI's rollout can't be attributed).
- API-key probe: only 401 is an auth failure; a 403 (model / region /
  verification restriction) moves on to the next probe model, and a 403 from
  `/v1/models` no longer rejects a valid key.
- Signing out and back into the same Codex account no longer inherits the
  previous session's endpoint backoff window or auth-failure count.
- Codex sign-in errors speak for OpenAI: a cancelled browser flow is silent,
  timeouts / declined sign-ins / malformed redirects have their own copy, and
  token failures no longer mention "Anthropic's server" or an "authorization
  code".
- A credit budget fires one threshold alert instead of two identical ones
  batched as "Multiple alerts"; a first-run Codex user whose endpoint call
  failed is told OpenAI is unreachable instead of "start a Codex session".
- The session rate-limit scanner applies the reader's symlink and
  regular-file guards to `~/.codex/sessions`.

### Security
- Codex OAuth callback binds to 127.0.0.1 only; API keys live in the Keychain
  under a hashed account id and are never sent to chatgpt.com.

## [2.6.1] — 2026-09-01

Fixes another false "Limit reached" variant and ships a security fix in the
auto-updater itself.

### Fixed
- **No more false "7-Day 100% / Limit reached" from a multi-poll server glitch.**
  The `/api/oauth/usage` endpoint can return a wrong ~100% for a window
  (server-side eventual consistency) across **several consecutive polls** — observed
  live 2026-08-11: 7-Day painted 100%/"Limit reached" while the account was at 2%.
  v2.6's confirm-before-alarming filter held such a spike for one poll and trusted
  the second consecutive reading; that poll-count rule is now **time-based**: a
  non-throttled near-full spike stays held at the previous real value until the same
  window instance has stayed near-full for 10 minutes of consecutive fresh polls.
  Genuine throttles still alarm instantly; a genuine quota crossing (which the API
  reports as 100% + "allowed") now alarms up to 10 minutes later — the accepted
  cost of never alarming falsely.
- **Test-suite hang root-caused and fixed** (the long-standing main-push CI flake:
  orphaned test processes killed at the 19-minute job timeout, plus intermittent
  local hangs). `sample` showed the runner's main thread parked in
  `-[NSAlert runModal]` inside Sparkle: touching `SparkleUpdateService.shared` in
  tests started a real updater whose failure alert froze every `@MainActor` test
  behind a modal dialog. The Sparkle tests now use a never-started controller via
  the testable init (which applies the identical configuration), so no updater —
  and no modal — ever exists in the test process.

### Security
- **Sparkle 2.9.4 → 2.9.6** — patch-level updates within the existing
  `"2.6.0"..<"3.0.0"` declared range, picking up two upstream security
  releases: 2.9.5 hardens delta-file patching against a symbolic link at the
  destination path (the complete fix for the symlink issue 2.9.2 only
  partially addressed, sparkle-project/Sparkle#2891); 2.9.6 hardens the
  installer's handling of the downloaded archive, fixes a privilege
  escalation affecting Sparkle processes running as root, and rejects
  package-based installs when signing validation fails
  (sparkle-project/Sparkle#2895, #2897, #2898).

### Tooling
- **GitHub Actions bumped** across `ci.yml`, `lint.yml`, and `release.yml`
  (deferred from the v2.6 release): `actions/checkout` v6.0.2 → v7.0.1,
  `actions/cache` v5.0.5 → v6.1.0, `softprops/action-gh-release`
  v3.0.0 → v3.0.2. All SHA-pinned. No workflow config changes required —
  the majors are ESM/runtime migrations, and checkout v7's behavioral
  change (blocking fork-PR checkout under `pull_request_target`) doesn't
  apply to these workflows.

## [2.6] — 2026-07-04

Fixes a false "5-Hour limit reached" that could appear on wake or after returning from idle,
changes the display model (the bars now always show the real API percentage, never a local
token estimate), and cuts idle CPU/network usage during active Claude sessions.

### Performance
- **File changes no longer trigger network fetches.** Every debounced JSONL/stats write ran
  the full refresh — an API round-trip every ~2 seconds during an active Claude session —
  and reset the poll timer each burst (which could starve timed polls entirely). File events
  now re-aggregate local data only, with the currently displayed rate limits; network
  polling stays exclusively on the poll timer.
- **The hidden popover no longer re-renders its heavy sections.** Closing the panel hides
  the window but keeps the SwiftUI tree alive, so Projects/Insights (including Swift
  Charts) kept re-evaluating invisibly on every poll. The heavy sections now collapse on
  panel dismiss and re-arm one frame after reopen (same deferred-first-paint behavior as
  launch). Together these were the ~10% CPU spikes every couple of seconds.

### Fixed
- **No more false "5-Hour 100% / Limit reached" on wake or return-from-idle.** Two things
  could paint a false red "Limit reached" on a window that was actually low:
  - *A stale reading treated as confirmed.* A fetch can complete without fresh rate-limit
    data (cache-served after a failure, or a header-less fallback probe), reusing the
    last-known limits. The
    alarm now gates on `rateLimitsFresh || throttled` — a bare ≥100% requires genuinely
    fresh headers this cycle (killing the false alarm), while a real throttle still alarms
    across header-less polls without flickering. Rollover-artifact clearing also runs on
    the wake/cold-start instant-paint and launch restore.
  - *A fresh-but-wrong reading.* The usage endpoint can briefly return a stale ~100% for a
    window right after wake (server-side eventual consistency); because that response *is*
    fresh, the freshness gate trusted it. A bare near-full reading (≥95%, not an explicit
    throttle) that jumps up is now **held at the previous value until a second consecutive
    fresh poll confirms it** — a one-off spike shows the last-known-good reading, never a
    false maxed bar. A genuine throttle is authoritative and shown immediately; a sustained
    limit is confirmed on the next poll. The hold also gates notifications and the
    multi-account seed, and the near-full memory resets on wake / unlock / idle / account
    switch so a pre-absence reading can't auto-confirm a post-absence glitch. Throttled
    windows still count as near-full for tracking, so the poll right after a genuine
    throttle clears (still ~96%, now allowed) is shown as-is rather than held — and a
    held window never inherits a previous "throttled" status, so a hold can never
    re-display a throttle the server just cleared. When a spike is held, the corrected
    value is also written back to the on-disk cache, so the glitch can't resurface on a
    later launch or wake instant-paint. The confirmation memory is keyed to each window
    *instance* (its reset time), so a near-full remembered from before a window rollover
    — e.g. an endpoint outage spanning the reset — can never vouch for the new window;
    on a true cold start nothing is held (the fresh reading is the only real value, and
    a fabricated 0% would be a false low); and a hold at a just-reset 0% baseline is
    never written to disk over the real server value.
- **Exhausted bars roll over the moment their countdown ends.** Previously a window that
  hit 100% kept showing "100% / Limit reached" after "Resets in…" reached zero, until the
  next poll happened to land (up to 5 minutes). A one-shot timer now fires at the reset
  instant and clears the rolled-over window immediately; expired windows are also cleared
  on the file-event path, the offline path, and per-account in the multi-account fan-out
  (a cached throttle that expired during sleep no longer counts as a live throttle).
- **Return-from-idle and screen unlock now drop the stale freshness flag.** Only the wake
  path repainted from cache with the alarm gated; a long screen lock (window can reset
  mid-lock) briefly kept the pre-lock "Limit reached" armed after unlock. All
  return-from-absence paths now share the wake path's cached repaint.
- **File-event refreshes can no longer revert a just-completed poll.** A JSONL burst that
  raced a timed poll could re-publish the pre-poll rate limits (including un-doing a
  spike correction) and stick until the next poll; the local path now drops its result
  when the poll published newer limits mid-flight.
- **Offline shows the corrected value.** The offline path re-published the raw last fetch
  — which could still carry a held spike glitch — instead of the corrected displayed
  value. It now aggregates what's actually displayed, with expired windows cleared, so a
  throttle whose reset passes while offline stops alarming.
- **The displayed percentage is always the real API value — never a local estimate.** When
  rate-limit data is present the bar shows the API utilization (fresh, or the last-known
  held value on a header-less-but-successful poll); a token-derived estimate is no longer
  substituted when the data isn't fresh. Freshness gates the *alarm*, not the *number* —
  so a successful fetch always shows real data. The local estimate remains only for
  accounts with no unified rate-limit data at all (standard API keys).

## [2.5.1] — 2026-06-15

Hotfix for a false "Limit reached" that could appear in the popover on stale data.

### Fixed
- **No more false "Limit reached" in the popover on stale data.** The menu bar already
  suppresses a throttle/limit alarm while showing cached/unconfirmed data (a stale
  percentage is fine; a stale alarm is not) — but the popover's 5-Hour/7-Day bars did
  not, so a cached reading could render "Limit reached" / "Throttled" (and clamp to
  100%) on a window that was actually fine, until the first fresh poll corrected it.
  The popover bars now honor the same fresh-data gate. Separately, a `pending-<uuid>`
  account's first-fetch rate-limit blob was never migrated to its resolved org id (only
  the token ledger was) nor pruned on launch, so an old pending blob with a high
  7-day/throttled reading lingered in the cache and could surface that false alarm; the
  rate-limit cache now migrates on identity resolution and prunes orphans at launch,
  exactly as the token ledger does.

## [2.5.0] — 2026-06-15

Engineering-review hardening release: multi-account correctness (cross-account refresh race, per-account calibration), stale-data notification gating, Keychain migration safety, and faster auth-failure recovery.

### Fixed
- **Account switching mid-refresh can no longer mix up accounts' data.** A poll now
  requests the token for the exact account it started with (instead of whichever
  account is active by the time the request fires), and a fetch whose account was
  switched away mid-flight is discarded before *any* state is updated. Previously a
  mid-poll switch could fetch account B's usage with account A's identity — caching
  and persisting B's rate limits under A's key — and briefly paint stale
  cross-account data in the menu bar.
- **Stale cached data can no longer fire rate-limit notifications.** After wake or
  an offline stretch, a cached near-limit reading (e.g. a pre-sleep 85%) could fire
  a real macOS notification even though the menu bar itself refuses to alarm on
  unconfirmed data. Notifications now use the same fresh-data gate as the menu bar:
  cached results never alert; the first confirming fetch does.
- **Keychain migrations can no longer silently destroy a login.** The one-time
  migration that re-creates Keychain items with device-only accessibility deleted
  each refresh token before re-adding it, ignored the result of the re-add, and
  marked itself complete unconditionally — a failed write meant a permanently
  signed-out account with no retry. Every Keychain write in the migration paths is
  now verified by reading the value back, retried once, and the migration only
  marks itself done when every account verified (otherwise it retries on the next
  launch). The legacy single-account migration likewise keeps the old entries until
  the new one is confirmed.
- **Faster, cleaner reconnect prompt when a login actually expires.** A 401/403 from
  the primary usage endpoint was silently ignored — the app then probed the Messages
  API with the same dead token (a guaranteed second 401, one per model candidate)
  and only counted auth failures there. Auth failures are now recognized and counted
  at the primary endpoint, the redundant probe is skipped, and the "please reconnect"
  prompt still appears after 3 consecutive failures — with less wasted traffic per
  poll while signed out.
- **Local usage estimates are now calibrated per account.** Calibration previously
  lived in global keys, so with multiple accounts on different plan tiers, one
  account's calibration silently mispriced the other's fallback estimates (e.g. a
  Max 20× calibration making a Pro account look barely used). Each account now
  keeps its own calibrated limits; the existing calibration migrates to the active
  account on first launch. The plan-tier fallback also prefers an account's own
  API-reported billing type over the globally selected tier, and a 429 on a
  background (non-active) account can no longer seed its limit from the active
  account's token counts.

### Internal
- **Menu bar redraws only when something visible changed.** During a throttle
  countdown the ticker fires every 10 seconds but the displayed text ("2h 15m")
  only changes about once a minute — each tick still re-rendered the full
  menu-bar image. `updateButton` now keys the render on what's actually visible
  (text, whole-percent bucket, color, broken/sparkle state, appearance) and skips
  the image rebuild when nothing changed, eliminating ~85% of redundant
  NSAttributedString+NSImage allocations during countdowns.
- `StatusBarManager` (731 lines) split into focused extension files
  (`+ButtonUpdate`, `+Countdown`, `+Panel`) per the v2.4.0 UsageViewModel
  precedent — pure file moves, no behavior change.
- Multi-account fan-out now logs why an account was skipped (no token vs no rate
  limits returned) — previously a failed account rendered "—" in the menu bar with
  zero diagnostic.
- `KeychainHelper.set` now reports success/failure instead of returning silently.
- OAuth token-endpoint retry loop is now contract-tested via an injectable
  transport: exactly 3 attempts on 5xx/timeout, immediate failure on 401 /
  `invalid_grant`, recovery on a transient failure mid-sequence.
- First real-Keychain test coverage for `KeychainHelper` and `OAuthTokenStorage`
  (roundtrips, per-account isolation, access-token-never-persisted invariant).
- Launch-time rate-limit cache restore hardened with recovery tests: a corrupt
  persisted blob self-heals (removed, other accounts unaffected) and a future
  timestamp from a backwards clock jump is clamped — both paths now pinned by tests
  via an injectable `UserDefaults` seam.
- `RateLimitUsage`: the six copy-pasted binding-window switches collapsed into one
  `bindingValue(fiveHour:sevenDay:)` helper (pure refactor, behavior locked by the
  existing test suite).
- New guard tests: a stored-property tripwire pinning `UsageSnapshot`'s hand-written
  `==` (catches silently-uncompared new fields), and boundary tests for the
  idle-session binary-search cutoff (exactly-at-cutoff is excluded, empty/all-before/
  all-after edges).
- Dead menu-bar animation machinery deleted: the pulse-step frame system
  (`breathFactor`, scale/alpha ranges, 8-frame sparkle rotation, the unused
  `MenuBarIcon` SwiftUI view) had no runtime driver — production only ever
  rendered frame 0. The static frame-0 output is now baked in directly
  (pixel-identical icons), and the icon cache shrinks from 184 to 23 possible
  entries per color variant.
- New `AppPaths.applicationSupport()` replaces the Application Support guard
  duplicated in `SingleInstanceGuard` and `TokenLedger`; panel positioning's
  duplicated button-rect conversion collapsed into one `buttonScreenRect` helper.

## [2.4.3] — 2026-06-05

Fixes a false "Limit reached" flash right after waking your Mac, plus internal hardening.

### Fixed
- **No more false "Limit reached" right after waking your Mac.** On wake, the menu bar instantly repaints the last-known usage so the bars are never empty — but if you were near or at a limit before sleep, that briefly showed the throttled "Limit reached" alarm (broken star + countdown) for a poll cycle or two until the first post-wake refresh confirmed the real state. The menu bar now shows the last-known **percentage** on unconfirmed/cached data and only raises the throttle alarm once a fresh fetch confirms it — a stale number is fine, a stale "you're blocked" alarm is not. Also prevents a spurious recovery sparkle on wake.

### Internal
- Multi-account menu-bar fan-out extracted into a standalone, fully unit-tested unit (covered end-to-end through its real concurrent fetch; 1038 tests total). A signed-out account no longer leaves a phantom "—" slot in the multi-account display.
- Token-ledger hygiene: per-model history now follows an account when its identity resolves (pending → real org id) instead of orphaning, and stale ledger entries (resolved-pending, removed, or stray) are pruned at launch. Fixed a test that wrote to the real ledger file.
- Accuracy pass across all `spec/` docs and `CLAUDE.md` to match the shipped code; removed two stale planning docs.

## [2.4.2] — 2026-05-31

Fixes a transient rate-limit display bug, plus CI maintenance.

### Fixed
- **No more false "Limit reached" right after a window resets.** When a 5-hour or
  7-day window rolls over, Anthropic's usage endpoint can briefly return the
  *previous* window's near-full utilization paired with the *new* window's reset
  timestamp (server-side eventual consistency). The app trusted it and showed
  "100% / Limit reached" with a fresh ~5h countdown on a window that had just
  started — self-healing only on the next poll (up to a few minutes later). A new
  `RateLimitUsage.withClearedRolloverArtifacts` guard suppresses any window reading
  that is ≥95% utilized but whose reset says the window started less than 10 minutes
  ago — physically impossible, since you can't consume a whole multi-hour quota in
  minutes. The stale utilization is zeroed (the valid new reset is kept, so the
  countdown still runs); genuine end-of-window limit-hits are untouched. Applied to
  both the active account and the multi-account menu bar. A suppression is logged at
  `notice` level, and every fresh poll now logs its raw utilization/reset reading at
  `info` level for diagnosis.

### Tooling
- **CI action pins bumped** — `actions/checkout` v5 → v6.0.2, `actions/cache` →
  v5.0.5, `softprops/action-gh-release` v2 → v3.0.0 (Node 24 runtime).
- **Test suites annotated `@MainActor`** where they exercise `@MainActor`-isolated
  statics, plus minor test cleanups (`@discardableResult` on two
  `SessionLogReaderDiscoveryTests` helpers, two dead `let` bindings removed, two
  ambiguous `#require` checks rewritten as `== true`). Groundwork for the Swift 6
  `.v6` language-mode flip, which remains deferred — it surfaces SDK-version-dependent
  isolation/data-race errors on the CI runner that don't reproduce on newer local
  SDKs, so it needs iterative CI validation in its own PR.

## [2.4.1] — 2026-05-27

Throttle-accuracy fixes plus UI polish.

### Added
- **Menu bar shows which window throttled you.** When throttled, the menu-bar
  countdown is prefixed with the binding window code (`5H` / `7D`) — e.g.
  `5H 2h 5m` — so you can tell at a glance whether you're waiting hours or a day+
  without opening the popover.
- **Copy session details.** Right-click a Context Health session card → **Copy
  Session Details** to put the full session breakdown (model, project, branch,
  exact token counts, turns, duration, warnings) on the clipboard.
- **Structured throttle-state logging.** One `AppLogger.network` line is emitted
  on each throttle on/off transition (binding window, reset timestamp, source),
  so a stuck or false throttle state is diagnosable after the fact.

### Fixed
- **100% utilization is no longer treated as "throttled".** A window is shown as
  throttled (red "Throttled" label, ⚠️ icon, broken menu-bar star) only on a
  genuine throttle signal — an explicit API `"throttled"` status or a real HTTP
  429 (via `markedThrottled`, gated at 95%). Hitting 100% of your allotment now
  shows an honest **"Limit reached" / at-capacity** state with a solid red
  (non-broken) menu-bar star. Three independent code paths were conflating the
  two: `RateLimitUsage.parse(clientData:)` synthesized a throttled status at
  utilization ≥ 1.0; `MenuBarMultiAccountText` drove the broken star from
  `percent >= 100`; and `ThrottleTracker` recorded false entries in the 30-day
  throttle-event history. All three now key off the genuine throttle signal only.
- **Unbounded (reset-less) throttle no longer sticks.** A genuine quota throttle
  always carries a reset timestamp; a throttle with no reset could never be aged
  out and would persist on the cache / stale-fallback path until a fresh fetch
  landed (which can take a while — unified headers arrive on only ~10% of polls).
  `withClearedExpiredWindows` now drops a reset-less throttle flag (keeping the
  last-known utilization) so the bar stops claiming "Throttled".
- **Local-estimate calibration is less twitchy at the edges.** The fallback
  `LocalUsageEstimate.calibrate()` band tightened from 5–95% to **20–80%**.
  Dividing by a tiny utilization magnified measurement error (a 1% error at 5%
  utilization → ~20% error in the derived limit), which could make the local
  fallback read ≥100% when the API would report well under.
- **No more "No activity" flash on launch.** The activity chart previously showed
  "No activity" for a beat on cold start — before the first usage snapshot loaded —
  even when there was activity. It now distinguishes "loading" from "genuinely
  empty" and reserves the space quietly until data arrives.

## [2.4.0] — 2026-05-26

Internal hygiene release. No user-visible behavior change beyond a Sparkle
patch bump; the work was concentrated on making the codebase ready for the
Swift 6 language-mode flip and on splitting two files that had grown past
the project's 800-line cap.

### Tooling
- **Swift 6 strict-concurrency diagnostics enabled** at warning level.
  `swift-tools-version` bumped 5.9 → 6.0; the `StrictConcurrency` upcoming
  feature is on across all three SPM targets; production code now compiles
  with **zero warnings, zero errors** under strict-concurrency. The
  `.swiftLanguageMode(.v6)` flip is deferred — it requires `isolated deinit`
  on the three `@MainActor` classes that own `Timer` / observer state
  (`UsageViewModel`, `FileWatcher`, `StatusBarManager`), and adopting
  `isolated deinit` deadlocked the Swift Testing parallel runner on this
  codebase in empirical testing. The `nonisolated(unsafe)` annotations
  added on the affected stored properties document the locations that the
  follow-up will revisit. See PR #170 for the deadlock evidence.
- **Sparkle 2.9.0 → 2.9.2** — patch-level update within the existing
  `"2.6.0"..<"3.0.0"` declared range. Picks up upstream fixes between
  Mar 2026 and 17 May 2026.

### Refactored
- **`UsageViewModel.swift` 761 → 457 lines** via three same-type extension
  files (`+Statics`, `+Lifecycle`, `+FanOut`). No behavior change; each
  extracted method group has a single inline narrative comment explaining
  what's in it and why it moved. `spec/ARCHITECTURE.md` updated to reflect
  the new layout.
- **`RateLimitFetcher.swift` 743 → 494 lines** via three same-type
  extension files (`+UsageEndpoint`, `+ClientData`, `+Persistence`).
  The pure `interpret*` functions pinned by v2.3.2's 15 contract tests
  move with the rest of their endpoint logic; tests still address them
  via the canonical class namespace, so no test rewrites.
  `spec/ARCHITECTURE.md` and `spec/DATA_LAYER.md` updated.

### Fixed
- **Midnight-rollover test flake in `SessionInfoFormatter.formatSessionTime`.**
  The formatter called `Date()` and `calendar.isDateInToday(date)` internally,
  so `formatSessionTime_todayShowsTime` (which passed a 2h-earlier session)
  flaked between 00:00 and ~02:00 local: "2 hours ago" crossed the day
  boundary, the formatter (correctly) returned `"Yesterday HH:MM"`, the test
  asserted `"Today"` → fail. Caught running the v2.4.0 verification suite at
  00:07 local. Fix injects `now: Date = Date()` (same pattern
  `UsageAggregator.aggregate(now:)` adopted in v2.3.2); the production path
  is unchanged (default param). The test now pins `now` to noon-on-today,
  and a symmetric `formatSessionTime_yesterdayShowsYesterday` test pins
  the other branch.

### Tests
- 1000 → **1002 tests** across 67 files. The new tests are the
  yesterday-symmetric formatter coverage above; one absolute count is also
  the existing midnight-rollover test now running deterministically.

## [2.3.2] — 2026-05-25

Bug-fix release. Closes the "menu bar stayed depleted past the actual reset"
symptom, ships the contract-test architecture that would have caught it, and
fixes the insights-trend overflow that surfaced "+47999% vs yesterday" after a
quiet weekend. Seven commits, four user-visible fixes, no behavioral changes
beyond the fixes themselves.

### Fixed
- **Insights trend showed nonsense percentages like "+47999% vs yesterday" after a quiet day.**
  `ActivityTrendComputation.percentChangeInfo` divided current by previous with
  only a `previous > 0` guard, so a weekend with stray tokens (e.g. 100 from a
  background hook) followed by a normal Monday rendered as a five-digit spike
  that overflowed the trend row layout and misled rather than informed. Added
  a `meaningfulPreviousThreshold` (1000 tokens — below this the trend is
  suppressed entirely; the user reads the absolute number from the chart) and
  a `maxDisplayedPercent` cap of 999% (above this the label shows `>999%`
  rather than the raw multi-digit figure). Applies to `vs yesterday`,
  `vs last week`, and `vs last month`. 3 new tests pin the threshold,
  cap, and below-threshold suppression behaviors.
- **7-day rate-limit count was biased high by up to 24h of stale tokens.**
  `UsageAggregator.sevenDaysAgo` used calendar-day arithmetic
  (`Calendar.date(byAdding: .day, value: -7, to: today)`) for both the per-model
  weekly UI breakdown *and* the 5h/7d local rate-limit token count. Anthropic's
  7-day quota window is rolling 7×86400, not calendar-day. Split into two
  cutoffs: a new `sevenDayRateLimitCutoff` (rolling 7×86400) drives
  `sevenDayTokens`; calendar-day `sevenDaysAgo` continues to drive
  `weekTokenMap` (where calendar-day semantics are intentional for UI). The
  inflated 7d count had been feeding directly into `LocalUsageEstimate.calibrate`'s
  derived-limit math, where a 24h bias produces a too-low calibrated limit that
  later reads ≥100% even when the API would report well under.
- **OAuth usage endpoint silently dropped 429 responses, never surfacing the throttle.**
  `RateLimitFetcher.fetchUsageEndpoint`'s status-code guard rejected any non-2xx
  response *before* the `markedThrottled`-if-429 normalization could run, making
  that branch unreachable. When the dedicated `/api/oauth/usage` endpoint returned
  429 with quota data in the body, the fetcher returned nil and fell through to
  the Messages API probe instead of using the throttle signal already in hand.
  Brought the guard in line with the sibling `fetchClaudeCodeClientData` path
  (which always allowed 429 through), so the two endpoint handlers now agree on
  status-code semantics. Caught by adversarial review of today's depletion bug
  fix — same code area, different latent bug.

### Refactored
- **Extracted pure response interpreters for both OAuth endpoints.**
  `RateLimitFetcher.interpretUsageEndpoint(statusCode:data:headers:cachedProfile:)`
  and `RateLimitFetcher.interpretClaudeCodeClientData(...)` are now `nonisolated static`
  pure functions. The async `fetchUsageEndpoint` / `fetchClaudeCodeClientData`
  wrappers just do the HTTP call, run diagnostic logging, and delegate. The
  status-code / payload / 429-normalization contract is now testable without
  mocking URLSession. 14 new contract tests pin both interpreters: 2xx success,
  429 with quota-throttle (markedThrottled fires), 429 with low utilization (must
  NOT mark), 401/403/500, malformed body, no rate_limits field, profile cache
  fallback, header-vs-body precedence on client_data.
- **Injected `now: Date = Date()` into `UsageAggregator.aggregate(...)`.**
  Production callers unchanged (default parameter); tests now pin
  window-boundary behavior with deterministic timestamps.

- **Menu bar stayed depleted ("100%" + broken star) past the actual 5h/7d window reset.**
  Anthropic returns unified rate-limit headers on only ~10% of polls, so the snapshot
  falls back to the previously-cached `RateLimitUsage` for up to 24h (`rateLimitStaleTTL`).
  That stale value still reported `fiveHourPercent` (or `sevenDayPercent`) `= 100` and
  `overallStatus = "throttled"` after its `fiveHourReset` / `sevenDayReset` had passed,
  because `withClearedExpiredWindows` only ran inside `RateLimitFetcher.restorePersistedRateLimits`
  at app launch — not on the runtime fallback. Both `UsageViewModel.effectiveRateLimits`
  and `RateLimitFetcher.cachedOrEmpty` now normalize their returned `RateLimitUsage`
  through `withClearedExpiredWindows(now:)`, so a window that has already reset
  immediately drops to `0` / `"allowed"` and the menu bar clears the broken-star
  state on the next display tick (no need to wait for a fresh-headers fetch).
- Regression test in `UsageViewModelTests` pins the stale + expired-binding-window
  scenario; companion test in `RateLimitFetcherTests` pins the cache-hit path on
  cold start / wake from sleep.

## [2.3.1] — 2026-05-17

Popover polish sweep. Two visible bug-fixes, eight design-token /
component refactors, ten accessibility wins, and the spec/code
realignment that goes with it. No data-flow or auth changes.

### Fixed
- **Header alignment** — the account picker no longer sits visibly below "AI Battery". The header HStack used `.firstTextBaseline`, which baseline-aligned the larger title (`sectionHeader`) with the smaller picker (`caption`) and pushed the picker's visual center down. Switched to `.center`. (`PopoverHeaderView.swift`)
- **Settings toggle no longer "jumps down"** — clicking the gear used to combine an `.opacity + .move(edge: .top)` transition with an NSPanel that re-anchors to the menu bar while resizing. The slide and the panel resize fought each other and the whole popover read as jumping. Switched `MotionConstants.expandTransition` (and the one direct call site) to plain `.opacity`. Same fix root-cause-applied to TokenHealthSection's session swap, which was using asymmetric `.move(edge: .trailing/.leading)`.
- **Colorblind-safe status dot** — the footer status dot encoded operational/degraded/partial-outage/major-outage/maintenance with color only on a 6pt circle. Non-operational dots now overlay a small white SF Symbol so the severity is distinguishable without color (`exclamationmark`, `xmark`, `wrench.adjustable`). Operational and unknown stay plain dots.
- **Update-banner dismiss icon size** — the xmark.circle.fill used `Typography.heroTitle`, making it optically larger than the sibling install-update and version icons. Dropped to `Typography.bodyLabel` to match the row.

### Accessibility
- VoiceOver labels added to icon-only buttons that previously read as a generic "button": local-estimate info button, Sparkle Download, Sparkle-error dismiss, update-check button, release-notes link, Install Update, project sort/clear-search, AuthView cancel buttons, TokenHealthSection prev/next session arrows, SettingsRow remove-account `x`, banner dismiss.
- Hints added to every label that was missing one — VoiceOver now announces what activating the control will do, not just what the control is named.
- LocalEstimateSection percent text now anchors with the metric name ("5-Hour usage 73 percent" instead of bare "73 percent").
- InsightsTrendCostSection per-model rows now combine into a single VoiceOver element with active-state context; decorative throttle glyph hidden from a11y; active-model "▶" gets an explicit "Active model" label; copyText includes "active" suffix.

### Design system
- **Extracted `GaugeRow`** — `UsageBar` (5h/7d) and `StandardLimitBar` (per-minute fallback) shared the same VStack[Header HStack + GaugeBar + TimelineView footer] shape with subtle drift. Both now build on the same shell via `headerLeading` / `headerTrailing` / `footer` ViewBuilders.
- **Extracted `LinkActionButton`** — four ad-hoc "small text-styled link button" implementations (Add Account / Test / Download / Install Update) collapsed into one component with `Size.standard` (settings) and `Size.compact` (in-banner) variants. Standardizes color, font, icon-to-label spacing, and a11y-label fallback.
- **`FooterLink` carries Logout and Quit** — both buttons used to re-implement FooterLink's hover-underline pattern inline. `FooterLink` now accepts `showsExternalArrow` (false for inline actions) and `foregroundOverride` (state-driven coloring). Drops ~30 lines of duplicate styling and picks up `@FocusState` for free.
- **`FooterLink` hover and focus unified** — previously, mouse users saw an underline-only signal and keyboard users saw a color-only signal. Both now produce both cues.
- **New `ThemeColors` tokens** — `inactiveStroke` (= `.secondary`) for unselected/inactive outlines; `shadowColor` (= `.black`) for elevated-control shadows. Replaces raw color references in MetricToggleView, TutorialOverlay.
- **`MotionConstants.expandTransition` documented** — token doc-comment now explains why `.move(edge:)` is banned inside the popover (NSPanel resize race), so the slide isn't re-added later.
- **MarqueeText tokenized** — pause/hold/restart/fade-settle durations, scroll speed, and animation curve all moved out of inline literals into `MotionConstants.marquee*` tokens with a `marqueeScroll(travelPoints:)` builder. Default font and color flipped from raw `.caption2` / `.secondary` to `Typography.tinyLabel` / `ThemeColors.secondaryLabel`.
- **`CollapsibleSectionHeader` focus ring via token** — `Color.accentColor` → `ThemeColors.action`.
- **`AuthView` tint via token** — `.tint(.accentColor)` → `.tint(ThemeColors.action)` on both `.borderedProminent` CTAs.

### Spec
- `spec/ARCHITECTURE.md`, `spec/UI_SPEC.md`, `spec/CONSTANTS.md` updated to match the new component list, ThemeColors tokens, MotionConstants tokens, header alignment, session-swap transition, FooterLink contract, and status-dot SF Symbol overlay.

## [2.3.0] — 2026-05-16

### Tooling
- **SwiftLint + SwiftFormat enforced in CI** — added `.swiftlint.yml`, `.swiftformat`, and a new `lint.yml` workflow that runs on every PR. SwiftFormat enforces a uniform style baseline (107 files normalized in this commit). SwiftLint runs conservatively: 0 errors, force-unwrap as advisory warning, plus a custom rule banning `Timer.publish` (regression class documented in `MEMORY.md` and `spec/ARCHITECTURE.md`) to prevent the freeze it caused in v1.9.4.
- **Removed redundant `@available(macOS 13.0, *)`** from `LaunchAtLoginManager.swift` (3 sites). The package's deployment floor is already `macOS 13`, so these attributes were no-ops.

### Refactored
- **Extracted `RetryPolicy`** — a pure, `Sendable`, `nonisolated` struct that consolidates four hand-rolled exponential-backoff implementations (`OAuthManager`, `StatusChecker`, `FileWatcher`, `RateLimitFetcher.parseRetryAfter`) into a single tested utility with presets (`.oauth`, `.statusCheck`, `.fileWatch`, `.rateLimit`). Includes injectable RNG for deterministic jitter testing. 20 new tests, including parity tests pinning the historical formulas to prevent semantic drift. Behaviour is bit-identical to the prior inline math; only the implementation moved.
- **`StatusChecker` HTTP path moved off `@MainActor`** — `fetchAndParse(url:timeout:)` is now `nonisolated static` and returns a `Sendable FetchOutcome`. `parseStatus` and `jsonDecoder` follow. `fetchStatus()` keeps MainActor ownership of cache/backoff state with no `await` between read and write. 2 new concurrency tests pin the structural guarantee (detached-task callability + MainActor-non-blocking).
- **`RateLimitFetcher` actor isolation hygiene** — pure header helpers (`containsStandardRateLimitHeaders`) now explicitly `nonisolated`. Inline doc on `fetch(accessToken:accountId:)` clarifies the suspension model: every `await SecureNetworking.data(for:)` already releases MainActor for the duration of the network call (Swift suspension semantics), so a 30s URLSession timeout cannot freeze the UI. 4 new concurrency tests assert the `nonisolated` promise holds at call sites in detached tasks. Structural extraction of the per-model probe loop is deferred to Phase 4 (where `RateLimitProbeSequence` will be lifted out as part of the file split).
- **`OAuthManager.postToken` moved off `@MainActor`** — token-endpoint HTTP (`exchangeCode` and `refreshAccessToken` callers) now runs in a `nonisolated static` worker. `tokenURL` is `nonisolated private static let`. `TokenResult` and `AuthError` now explicitly conform to `Sendable` so the result can cross the actor boundary. MainActor caller still owns all side effects (Keychain writes, account creation, `isAuthenticated` flips). Documented the concurrent-refresh serialization invariant on `getAccessToken(for:)` — concurrent callers for the same account piggyback on a single in-flight `Task<String?, Never>` via `refreshTasks[accountId]`, with a generation counter to avoid stale-task cleanup. 6 new tests pin Sendable conformance, the transient-vs-auth `isTransient` classifier (the contract that decides "log out vs retry on flaky network"), and a sanity check that 10 concurrent `getAccessToken(for:)` calls for an unknown account never deadlock.
- **Extracted `OAuthTokenStorage` from `OAuthManager`** — the Keychain + UserDefaults persistence layer is now isolated in its own type. `OAuthManager` keeps the auth-flow orchestration; the storage type owns the layout decisions (only refresh tokens in Keychain, expiry timestamps in UserDefaults, access tokens never persisted). One thin typealias keeps the existing OAuthManager body reading naturally.

### Partially completed
- **Phase 4 file splits** — only `OAuthTokenStorage` shipped this milestone. The other 4 planned splits (`UsagePollingCoordinator`, `StatusBarAnimationController`, `RateLimitProbeSequence`, `UsageAggregator+Periods`) require restructuring private members across file boundaries — material refactors that need their own scoped milestones to do carefully. The structural extraction of `RateLimitFetcher.tryFetch` (deferred from Phase 3b) is therefore still outstanding.

### Build hygiene (extended verification)
- **0 build warnings (down from 144)** after a clean release build flushed out Swift 6 strict-concurrency warnings. Five fixes:
  - `OAuthManager.maxRetries` is now `nonisolated private static let` — Phase 3c regression where `Self.maxRetries` was referenced from the `nonisolated postToken` worker but still MainActor-isolated. Would have been a hard error in Swift 6.
  - Removed dead `activeIsExhausted` local from `StatusBarManager.updateButton` (orphaned by the v2.2.1 menu-bar resolver refactor).
  - Wrapped `deactivationObserver`'s closure body in `MainActor.assumeIsolated`, mirroring the resize closure right above it.
  - Added `@preconcurrency import Dispatch` to `StatusBarManager` (compiler-suggested fix for the `DispatchWorkItem` capture pattern).
  - Fixed flaky `observedModels_defaultsToEmpty` test — was breaking under test parallelism because `restoreWorkingModels`'s prefix scan would pick up other tests' UserDefaults keys before their `defer` cleanup ran. Now clears the `aibattery_observedModels_*` prefix explicitly.

### Notes
- Pure tooling/formatting/refactor change. No behaviour change. All 922 tests pass unchanged.

## [2.2.1] — 2026-05-11

### Fixed
- **Menu bar rendered "— | —" instead of percentages with multi-account display on** — v2.2.0's polish pass gated the multi-account branch on the count of *authenticated* accounts (so a slot whose fan-out hadn't landed would show as `—`), but the gate fired before the initial fan-out completed, leaving both slots em-dashed indefinitely on first launch with the toggle on (and persistently when the fan-out failed entirely on transient network/auth issues). Reverted the gate to `perAccountRateLimits.count >= 2` (count of accounts with fetched data). The active account's percent now renders immediately from the snapshot via the single-account path, and the menu bar upgrades to the multi-account strip the moment the fan-out lands. Trade-off acknowledged: in the brief transient window where account A has data but account B's fan-out is still pending, the user sees A's single-account display rather than `A% | —` — strictly better than the broken `— | —` v2.2.0 shipped with.

### Changed
- **Extracted the menu-bar text/percent/countdown decision into `MenuBarMultiAccountText.resolveDisplay(...)`** — a pure, fully-testable function. The v2.2.0 regression was a wiring bug at the `StatusBarManager.updateButton` call site that no unit test could reach. By collapsing the wiring (gate, builder, countdown composition, single-account fallback) into one deterministic function, every reachable display state is now covered by end-to-end tests against the resolver itself — empty `perAccount`, partial fan-out, healthy multi, throttled multi, single-account throttled, worst-percent flooring, single-account-only edge case — making the v2.2.0 mistake unrepresentable.
- **`MenuBarMultiAccountText.shouldRender(toggleOn:accountCount:)` renamed to `shouldRender(toggleOn:fetchedAccountCount:)`** so the parameter name names the contract.

### Tests
- 12 new tests: 10 end-to-end resolver scenarios + 2 explicit v2.2.0 regression pins. Total: **922 tests across 62 suites** (up from 910).

## [2.2.0] — 2026-05-10

### Added
- **"All accounts in menu bar" Display setting** — when enabled with ≥2 connected OAuth accounts, the menu bar text becomes a per-account percent strip (e.g. `42% | 23%`) instead of a single percentage. Off by default; preserves single-account behaviour bit-identically. Star color, breath, broken-star state, and countdown reset are driven by the **worst** account so one icon still communicates the most actionable signal. Per-account fan-out is `O(N)` requests per refresh: the active account's just-fetched data is reused as a seed instead of triggering a duplicate network call. Toggle flips propagate within ~150 ms via a `UserDefaults.didChangeNotification` observer (no need to wait for the next refresh tick). New `MenuBarMultiAccountText` builder is pure (no AppKit) and unit-tested for ordering, missing slots (em-dash fallback), worst-percent selection, throttle detection, metric-mode handling, and rendering gates.

### Fixed
- **Doubled divider above settings footer** — when the settings panel was open, an extra `StyledDivider` rendered just above the always-present footer divider, creating a visible double-line. Removed the redundant divider; the footer's own divider already provides separation.

### Changed
- **Display settings layout** — the "Colorblind" toggle and the new "All accounts in menu bar" toggle now stack vertically under a single `Display` label so the second toggle aligns flush with the first.
- **`OAuthManager.isAuthenticated(accountId:)`** — new public predicate so the multi-account fan-out can filter by per-account auth state without leaking the private `tokens` map.
- **Multi-account countdown semantics** — the multi-account branch only enters countdown mode when **at least one account is actually exhausted** (throttled or 100%+ on a window). `StatusBarManager` reuses the existing `countdownResetDate(for:now:)` per account and picks the minimum, so healthy accounts with normal future resets never pin the menu bar into countdown mode and hide the new `42% | 23%` text. The multi-account gate also keys on the authenticated account count rather than the per-account map size, so a second account whose fan-out hasn't completed yet still shows as `—` instead of dropping back to single-account mode.

### Tests
- 17 new tests across the multi-account text builder (914 → 910 after removing 4 obsolete `worstResetDate` tests; the per-account countdown selection is already covered by `StatusBarCountdownResetDateTests`). Final total: **910 tests across 60 files**.

### Docs
- **`spec/ARCHITECTURE.md`** — registers `MenuBarMultiAccountText.swift` and notes the multi-account text path on `StatusBarManager`.
- **`spec/UI_SPEC.md`** — documents multi-account text format (`X% | Y%`), order rules, worst-account icon semantics, missing-slot em-dash, mode fallbacks, and the new "exhausted-only" countdown rule.
- **`spec/CONSTANTS.md`** — adds `aibattery_showAllAccountsInMenuBar` UserDefaults key.
- **`spec/DATA_LAYER.md`** — documents `UsageViewModel.perAccountRateLimits`, `fetchAllAccounts(seed:)`, and the `UserDefaults.didChangeNotification` observer.
- **`README.md`** — Display settings table gains a row for the new toggle; test count + Views breakdown updated.

## [2.1.8] — 2026-05-07

### Fixed
- **False "Throttled" display when the API returns a non-quota 429** — `RateLimitFetcher` previously called `markedThrottled()` unconditionally on any HTTP 429, even when the parsed unified headers reported the binding window as `allowed` with low utilization. The active Anthropic incident "Connection failures for organizations restricting GitHub access by IP address" was returning 429s on probe requests, and the 5-Hour bar locked into a fake `Throttled` / `100%` state with `7-Day` simultaneously at `0%` (the smoking gun). New helper `RateLimitFetcher.quotaThrottleLikely(_:)` only treats a 429 as a quota throttle when headers explicitly say so or the binding utilization is ≥ 95% (`quotaExhaustionThreshold`). Applied at all four 429 call sites.
- **Stale persisted `throttled` flag survived across launch** — `restorePersistedRateLimits()` always restored the cached `RateLimitUsage` verbatim, including a `fiveHourStatus: "throttled"` left over from before a long absence. New helper `RateLimitUsage.withClearedExpiredWindows(now:)` normalizes any window whose reset is in the past to utilization 0 / status "allowed", so the bar reflects reality on first launch instead of waiting for the first fresh fetch.
- **`LocalUsageEstimate.calibrateFrom429()` silently ratcheted precise calibrations down** — when a 429 fires without rate-limit headers (which is exactly the case where we have no signal it's a quota throttle), the function previously overwrote the existing calibrated limit with a guess derived from local tokens. Policy change: only seed *uncalibrated* limits (== 0). Once `calibrate()` has run against real utilization headers, that number is treated as authoritative and never overwritten by a header-less 429.
- **Persistent Messages API auth failures were silent** — when the Messages API rejected the access token (token revoked server-side, org access changed) but OAuth refresh kept succeeding, the user saw stale data forever with no signal that they needed to reconnect. `RateLimitFetcher` now tracks consecutive 401/403s per account; at or above `authErrorThreshold` (3), the returned `APIFetchResult.authError = true` and the popover footer shows: *"Authentication failed — please log out and reconnect this account."*
- **Marquee initial pause** — the footer incident banner paused 2.0s before scrolling, long enough that a screenshot or quick glance caught the static truncated head of a long incident name (e.g., the GitHub-IP-restriction one truncating mid-word). Pause shortened to 0.5s.

### Changed
- **`.gitignore`** — added `.build-local/`, `.claude/`, `.gstack/`, and `.planning/quick/` so local agent + planning scratch dirs no longer surface in `git status` on every checkout.
- **Swift 6 warnings cleared** — `LocalUsageEstimate.fiveHourLimitKey` / `sevenDayLimitKey` are now `nonisolated`, matching the nonisolated getters that read them (4 main-actor isolation warnings silenced).

### Tests
- 17 new tests across 4 suites (893 total, +17): `RateLimitUsageTests` (5 cases for `withClearedExpiredWindows`), `LocalUsageEstimateTests` (4 cases for the calibration policy, new file), `RateLimitFetcherTests` (6 cases for `quotaThrottleLikely`), `UsageViewModelTests` (2 cases for the `authError` reconnect message).

### Docs
- **`spec/CONSTANTS.md`** — added `quotaExhaustionThreshold` (0.95) and `authErrorThreshold` (3).
- **`spec/DATA_LAYER.md`** — documented `RateLimitUsage.withClearedExpiredWindows`, `RateLimitFetcher.quotaThrottleLikely`, and the new `APIFetchResult.authError` field.
- **`README.md`** — test count + per-area breakdown brought back in sync with code (also reconciles drift that pre-dated this release).

## [2.1.7] — 2026-04-19

### Fixed
- **Menu bar star invisible on light backgrounds** — the 50–80% usage band used `systemYellow`, which washes out against a light or wallpaper-tinted menu bar. A dedicated `menuBarGold` (#B88F00) now renders when `isDarkMenuBar` is false; dark menu bars and colorblind mode retain their existing system colors
- **Menu bar colors wrong on wallpaper-tinted bars** — `MenuBarIcon` derived light/dark mode from `NSApp.effectiveAppearance` (system-wide), which doesn't reflect the actual menu bar backdrop. All icon rendering now uses `button.effectiveAppearance` from the status item, matching the real bar appearance
- **Timestamp edge cases** — `dateFromUnix()` rejects timestamps ≤ 0 or > 8 days in the future (longest rate limit window is 7 days); `restorePersistedRateLimits()` clamps `fetchedAt` to `Date()` when the system clock has drifted backward; daily activity bucketing uses fixed 86400s intervals instead of `Calendar.date(byAdding: .day)` to avoid DST boundary misalignment

### Changed
- **Design system consistency** — replaced 31 uses of `.foregroundStyle(.secondary)` across 12 view files with `ThemeColors.secondaryLabel` for better contrast on light backgrounds (black 70% vs system secondary). Interactive hover states intentionally keep hierarchical `.secondary`
- **`Layout.borderWidth`** — new 1.5pt design token replaces hardcoded `lineWidth` in auto-mode button stroke and collapsible-section focus ring

### Accessibility
- **Decorative icons hidden from VoiceOver** — added `.accessibilityHidden(true)` to clipboard feedback, info/warning, search, state, and auth icons that duplicated adjacent text labels
- **Missing labels added** — "Clear search" on project filter clear button, "Retry" on error state retry button

### Docs
- **Spec drift** — removed phantom "Tokens" section from UI_SPEC (referenced nonexistent `TokenUsageSection.swift`); added `LocalEstimateSection` and `StandardLimitsSection` fallback view specs; updated menu bar spec to match single-combined-image implementation (`button.effectiveAppearance`, no stroke, `.statusBar` panel level); documented `menuBarGold` in CONSTANTS.md and DATA_LAYER.md
- **`.secondary` references** — UI_SPEC updated to `ThemeColors.secondaryLabel` for account picker, update banner, dismiss button, clipboard icon, tutorial skip

## [2.1.6] — 2026-04-15

### Changed
- **Tighter menu bar pill** — text and the star are now baked into a single `NSImage` via `MenuBarIcon.combinedStatusBarImage(...)` with `button.title = ""`, which eliminates AppKit's bezel padding around a separate `title + image` layout. `statusItem.length` is set to exactly `image.size.width` (makes `NSButtonCell.imageRect(forBounds:)` return `origin.x = 0`, flush against both edges), and the icon's canvas trim bumped 3pt → 4pt on each side (star still fully visible; only ~0.6pt of the red-band halo's outermost <15% alpha ring is clipped). A further 16pt of `NSStatusBarWindow` chrome (8pt per side) is enforced by AppKit for third-party status items and cannot be removed via public API — documented in `spec/UI_SPEC.md`

### Fixed
- **Menu bar `"soon"` text** — when a rate-limit window hit 100% the countdown ticked to `"soon"`, which truncated to `"so"` in the narrow menu bar; `DurationFormatter` now returns `"0s"` for zero/negative durations, and `StatusBarManager` filters past reset dates and refreshes the display on expiry instead of setting a stale countdown title
- **`TokenLedger` write race** — `flushForTesting()` always wrote the file even when no merge had mutated state, and raced the async `save()` Task which also wrote unconditionally; both paths now share a `flushIfDirty()` helper gated on an `isDirty` flag, so back-to-back no-op merges stop touching the file twice
- **`TokenLedger` silent data loss on write failure** — `flushIfDirty()` cleared `isDirty` before the atomic write, so a transient disk-full / permissions / FS error left the flag false and every subsequent `save()` became a no-op until the next merge mutated state, silently dropping high-water marks on restart; write failures now re-acquire the lock and restore `isDirty = true` so the next flush retries
- **Dual-exhausted countdown regression** — in `countdownResetDate`, when both 5-hour and 7-day windows were exhausted the code applied `min(fiveHourReset, sevenDayReset)` *before* filtering past dates, so once the earlier 5-hour reset fired the menu bar dropped to `"100%"` instead of handing off to the still-valid 7-day countdown; the helper now filters past dates per-window before selecting the earliest future reset
- **Menu bar text colour stale on appearance change** — `combinedStatusBarImage` bakes the text colour (black / white) from `NSApp.effectiveAppearance` at render time, and the `appearanceObserver` only repainted the popover panel, so switching light / dark or "Increase Contrast" while the app was idle left the baked text in the wrong colour until the next VM poll; the observer now also rebuilds the status-bar image via `updateButton(...)` and hops onto MainActor via `Task { @MainActor in ... }` instead of `MainActor.assumeIsolated { }` — the KVO callback isn't contractually on main, so an explicit hop is safer than an assertion
- **`TokenLedger` flush ordering race** — two rapid merges could race: flush A encodes state A and releases the lock, merge B mutates state to B, flush B encodes and writes state B, then flush A's later atomic write overwrites the disk with the older snapshot. All flushes now run on a dedicated serial `DispatchQueue` ("TokenLedger.write"), so encoding order == write order — the latest state always lands last on disk
- **Force-unwrap crash risks** — replaced `SessionLogReader` `discoveredFiles!` and `PopoverFooterView` `alternateText!` with guarded paths that fall through cleanly instead of crashing

### Docs
- **Spec drift** — `CONSTANTS.md` token-endpoint timeout corrected 15s → 30s (matches `OAuthManager.swift:359`); OAuth usage URL added as the primary fetch URL with the Messages API entry re-labelled `(fallback)`; `DATA_LAYER.md` `DurationFormatter` docs now match code (`"soon"` → `"0s"`, `"1m" minimum` → `"Xs" (min "1s")`)
- **`RateLimitUsage.countdownText()` docstring** — updated to reflect the `"0s"` behaviour
- **`UI_SPEC.md` / `ARCHITECTURE.md`** — menu bar section rewritten to describe the single-combined-image approach (previous `button.image + button.title` description drifted from code)
- **Countdown refresh cadence** — `CONSTANTS.md` and `UI_SPEC.md` updated from "Per polling cycle (10–60 sec)" to the actual behaviour (`Timer.scheduledTimer` ticking every 1 s when <60 s remain, 10 s otherwise) so future readers don't expect a slower refresh
- **`project.yml`** — `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` bumped 2.1.3 → 2.1.6 to match `Info.plist` (the Xcode-project generator config had drifted three releases behind)

### Tests
- **16 pre-existing drift failures repaired** — `TokenHealthConfig` / `TokenHealthMonitor` rescaled for 1M context windows + `usableContextRatio` 0.8 → 1.0; `ActivityChartData` month-key format corrected (daily → month lookup); `Typography` font sizes updated (10pt mono, 9pt icon)
- **Test isolation** — `RateLimitFetcherTests.setObservedModels_updatesInMemoryList` now uses a unique account ID + defer cleanup so `["model-a", "model-b"]` no longer leaks into the `aibattery_observedModels_*` fallback used by three downstream tests; `MenuBarIconTests.contextHealthColor_matchesHealthBandThresholds` relocated into the `.serialized` `ThemeColorsTests` suite so it no longer races parallel colorblind-flag flips
- **`claude-sonnet-4-6-20250929` coverage** — added to `TokenHealthConfigTests.contextWindow_allKnownModels_4x`; it was present in `TokenHealthConfig.contextWindows` but untested
- **`countdownResetDate` handoff regression pinned** — new `StatusBarCountdownResetDateTests` suite (11 tests) locks in dual-exhausted past/future handoff, throttled binding-reset handling, and nil edge cases. The static helper on `StatusBarManager` is now `nonisolated` so the tests can call it synchronously
- **`TokenLedger` write-failure retry pinned** — new `flush_retriesAfterWriteFailure` test creates a ledger with a missing parent directory, merges, flushes (write fails), creates the dir, flushes again, and verifies the merge actually persisted on retry — catching any future regression of the "silent no-op after failure" bug
- **866 tests across 58 files — all 12 new tests pass individually**; a clean full-suite run was verified before the pre-landing polish fixes

## [2.1.5] — 2026-04-13

### Fixed
- **Popover detaching from the menu bar** — after expanding Settings (or any content resize) the popover sometimes floated mid-screen instead of staying pinned to the menu bar icon; the resize observer now re-derives the top anchor from the status button's current position each time instead of relying on a cached value
- **Crash risks from force unwraps** — replaced three `!` sites (`StatusBarManager` global mouse monitor, `SingleInstanceGuard` + `TokenLedger` Application Support lookups) with guarded paths that fail loudly instead of crashing silently

### Changed
- **Token-accumulation dedup** — `UsageAggregator` collapses nine identical `(input + output + cacheRead + cacheWrite)` blocks into two `accumulate()` overloads, and `RateLimitFetcher` replaces three duplicate header-parse paths with a shared `buildHeaderResult()` helper
- **Named time constants** — `5 * 3600`, `86400`, `900`, `19` replaced with `fiveHourSeconds`, `oneDaySeconds`, `fifteenMinuteSeconds`, `maxBucketsPerDay`
- **Shared mode ordering** — `MetricMode.orderedModes(current:)` replaces duplicated inline "current first" ordering in `MetricToggleView` and `UsagePopoverView`
- **Refresh interval constants** — `UsageViewModel` exposes `defaultRefreshInterval` / `minRefreshInterval` / `maxRefreshInterval` / `initialPollDelay` as `nonisolated` statics to keep `clampedRefreshInterval` warning-free under Swift 6 isolation

### Docs
- **Spec drift** — `CONSTANTS.md` cache-write pricing corrected (six entries were 10× too low; code had been right since 2.1.4), `DATA_LAYER.md` `rateLimitStaleTTL` fixed (300s → 86,400s), `ARCHITECTURE.md` now includes `IdleSuspendPolicy.swift` in the Utilities tree, `README.md` concurrency-fix version reference corrected (v1.2.3+ → v2.0.3+)
- **New helpers documented** — `TokenMap` typealias, `accumulate()` overloads, `buildHeaderResult()`, and `MetricMode.orderedModes(current:)` now appear in the relevant specs

### Tests
- **Suite compiles again** — repaired 13 test files against recent model-layer changes: `estimatedCost` on `ModelTokenSummary`, `standardLimits` on `UsageSnapshot`, `content` on `SessionEntry.SessionMessage`, internal visibility on `RateLimitFetcher.init()`, renamed `addJSONLFileToProject` helper
- **Test hygiene** — removed stale `MenuBarIcon.brokenStarFragments` test (API deleted), updated `ModelPricingTests` to seed non-zero `estimatedCost`

## [2.1.4] — 2026-04-08

### Fixed
- **Consistent token counting** — all display areas (charts, summaries, model breakdown, projects, All Time) now use the same token counting method (all 4 types: input, output, cache read, cache write), fixing massive discrepancies where 7D chart showed 200K while the summary said 515.9M
- **"vs yesterday"/"vs last week" compared messages, not tokens** — trend comparisons now use token counts matching the charts
- **12M stat showed current month only** — now shows full 12-month total to match 5H/7D pattern
- **Projects could exceed All Time** — added JSONL floor guarantee so All Time is never less than Projects
- **Billion formatting** — TokenFormatter and chart axes now handle billion-scale values (previously 1.5B displayed as "1500M")

### Added
- **Token totals on rate limit bars** — 5-Hour and 7-Day bars show total tokens consumed in the active window, aligned to the actual rate limit boundary so the count resets with the window

## [2.1.3] — 2026-04-08

### Fixed
- **7-day false throttle state** — when Anthropic reports an overall throttled state without explicit per-window statuses, the app now marks only the binding window as throttled instead of showing both 5-hour and 7-day as blocked
- **Footer source rotation** — the footer now stays on `Updated …` / `Cached …` instead of alternating to `Via Anthropic API`

### Changed
- **Menu bar pill spacing** — tightened the trailing icon inset so the menu bar capsule hugs the content more closely

## [2.1.1] — 2026-04-04

### Added
- **Local token usage estimation** — when Anthropic's unified rate limit headers are unavailable, the app estimates 5-hour and 7-day usage from local JSONL session data (input + output tokens)
- **Auto-calibration** — when API headers return, the app derives and persists token limits so future estimates show accurate percentages
- **5-hour token chart** — Insights chart now shows 20 x 15-minute token buckets with clock-time x-axis labels (replaces 24H message chart)
- **LocalUsageEstimate model** — calibration storage for derived 5h/7d token limits with manual override support

### Changed
- **Insights charts show tokens** — all three chart modes (5H, 7D, 12M) now display token counts instead of message counts
- **Chart windows** — segmented control changed from 24H|7D|12M to 5H|7D|12M, aligning with rate limit windows
- **All Time row** — shows input + output tokens (excluding cache) instead of message count
- **Project totals** — display input + output tokens (excluding cache) for consistent numbers
- **Mode selector works with estimates** — 5H/7D/Context toggle and auto-mode all function with local token estimates
- **All sections always visible** — 5-hour, 7-day, and context health sections render regardless of selected mode

### Fixed
- **Stale rate limit treadmill** — API returning nil rate limits no longer carries forward stale data indefinitely; TTL-based expiry (5 min) transitions to local estimates
- **Aggregator cache fingerprint** — added standardLimits and rateLimitSource to the cache-skip comparison so changes in fallback data trigger snapshot rebuilds
- **All Time < Projects bug** — model tokens now include all uncached JSONL dates, not just today's; previously missed weeks of data when stats-cache was stale
- **Bare 429 handling** — API returning 429 with no headers now returns immediately instead of cycling through all probe models
- **Token display consistency** — all user-facing token counts use input + output only, excluding cache read/write inflation

## [2.1.0] — 2026-04-03

### Added
- **Standard rate limit fallback** — when Anthropic's unified 5-hour / 7-day usage headers are unavailable, the app now parses standard per-minute API rate limit headers and displays request and token utilization bars as a fallback
- **Standard limits persistence** — standard rate limits survive app restarts and are shown instantly on launch

### Improved
- **Client data diagnostic logging** — the Claude Code client_data endpoint now logs response status and body preview for easier debugging of API format changes
- **Smarter cache display on launch** — cached standard limits show immediately on wake/restart, even when unified 5h/7d data is unavailable

### Fixed
- **Warning suppression with standard limits** — "Claude Code usage unavailable" warning no longer shows when the app has standard rate limit data to display
- **Client data fallback preserves standard limits** — the client_data fallback path no longer drops standard rate limit headers parsed from the original Messages API response

## [2.0.9] — 2026-04-02

### Improved
- **Rate-limit semantics messaging** — the app now keeps Anthropic API header semantics explicit without permanently occupying the top of the popover; the note rotates in the footer alongside the refresh timestamp

### Fixed
- **False resetting state** — partially used windows no longer show `Resetting…` when the reset timestamp is stale or rolling over
- **Claude `/usage` mismatch framing** — 5-hour and 7-day bars now describe Anthropic API header semantics more clearly so the UI does not imply exact parity with Claude Code `/usage`

## [2.0.8] — 2026-04-01

### Fixed
- **Case-insensitive Anthropic header parsing** — rate limit and organization headers now parse correctly even when `HTTPURLResponse.allHeaderFields` returns mixed-case header names
- **429 throttle state fallback** — when Anthropic returns a real `429` but the unified rate-limit headers lag behind or are partially missing, the app now forces the binding window into a throttled state instead of reusing a normal `99%` display
- **Rate limit diagnostics** — when profile data arrives without parseable unified rate-limit headers, the app now surfaces an explicit API-format warning and logs the header names present for debugging

## [2.0.7] — 2026-04-01

### Added
- **Smart Auto Mode** — deterministic 4-tier escalation ladder (Throttle > RL>=80% > Context>=60% > Binding RL) replaces urgency scoring for auto metric selection
- **Hysteresis** — 10pp de-escalation band prevents mode flip-flopping (e.g., RL holds until 70%, context holds until 50%)
- **Stale data indicator** — footer shows "Cached Xm ago" in orange when rate limits come from cache instead of fresh API data

### Fixed
- **Empty bars after sleep** — rate limit cache no longer expires; stale data persists across app restarts and long sleep/wake cycles
- **Idle suspension not resuming** — clicking the menu bar icon now resumes polling even without Accessibility permission
- **Reset countdown for past timestamps** — shows "Resetting..." instead of negative countdown when API reset time is in the past
- **Headerless 429 recovery** — when Anthropic returns 429 without rate limit headers, the app now tries lighter probe models instead of giving up
- **Usage link** — footer "Usage" link now points to `claude.ai/settings/usage`

### Known Issues
- **Stale API rate limit headers** — Anthropic's `anthropic-ratelimit-unified-*` headers may return frozen utilization values that don't match the claude.ai dashboard. This is an API-side issue affecting all consumers.

## [2.0.6] — 2026-03-31

### Fixed
- **24H chart empty in morning** — chart data source only included entries from midnight today; now uses a trailing 24-hour window so yesterday evening's activity displays correctly
- **Cursor flashing on error state** — `NSCursor.push()/pop()` stacked on SwiftUI re-renders causing rapid cursor flashing; replaced with underline-on-hover pattern
- **Division by zero crash** — `TokenHealthMonitor` percentage now guards against zero usable window
- **Root path project name** — `cwd: "/"` now maps to "Other" instead of creating a project named `/`
- **Loading spinner inconsistency** — unified loading spinner from 12pt to 10pt across all states

### Improved
- **Complete design token system** — all hardcoded spacing, corner radius, opacity, and frame values replaced with named tokens (27 Layout, 11 Spacing, 10 opacity tokens across 32 view files)
- **Tooltips everywhere** — all settings controls, rate limit bars (%, binding status, reset time), and interactive elements now show contextual tooltips on hover
- **Keyboard shortcut hints** — tooltips show `(R)` for refresh, `(1, 2, 3)` for metric tabs, `(← →)` for session browsing
- **Empty state polish** — SF Symbol icons for empty (`tray`), idle (`moon.zzz`), and monthly chart (`calendar.badge.clock`) states
- **Accessibility** — GaugeBar height scales with Dynamic Type via `@ScaledMetric` (capped at 1.5x)
- **Throttle count** — removed background pill for cleaner visual weight
- **Removed `contentTransition(.numericText())`** — from infrequently-updating values to reduce rendering overhead

### Added
- **ClaudeSystemStatusTests** — 11 tests for status indicator parsing, severity ordering, display names
- **TokenHealthMonitor tests** — 2 new tests for zero-tokens and unknown model safety

## [2.0.5] — 2026-03-30

### Improved
- **Metric tab picker redesign** — replaced native `NSSegmentedControl` with a custom tab bar matching the app's design language; selected tab shows a raised pill with subtle shadow, unselected tabs use secondary text with hover highlights
- **CI hardening** — pinned GitHub Actions to immutable commit SHAs to prevent supply chain attacks
- **Sparkle update verification** — added EdDSA public key to Info.plist for cryptographic signature verification of auto-updates
- **Reproducible builds** — `Package.resolved` now tracked in version control for deterministic dependency resolution

## [2.0.4] — 2026-03-28

### Fixed
- **Idle resume stuck** — after 5 minutes of inactivity, polling suspended and never restarted because the idle check only ran inside the timer callback it just killed; now installs a global NSEvent monitor that resumes on the first mouse/keyboard event
- **Monthly chart crash** — Swift Charts `EXC_BREAKPOINT` when rendering an empty 12M chart with axis stride configuration; guarded with empty-state fallback

## [2.0.3] — 2026-03-27

### Fixed
- **Menu bar countdown desync** — countdown timer in the menu bar lagged behind the popover by up to 60s because it only updated on API refresh cycles; now ticks independently (10s normally, 1s when <60s remain)
- **Launch at Login lost after updates** — ad-hoc re-signing during Sparkle updates invalidated the SMAppService registration; now re-registers on every launch when the preference is enabled
- **TokenLedger data race** — concurrent `Task.detached` calls could race on dictionary mutation causing EXC_BAD_ACCESS crashes; added NSLock
- **SwiftUI AttributeGraph crash** — conditional Binding swap in MetricToggleView caused use-after-free during view teardown; replaced with a single stable binding that routes internally

### Improved
- **Dark mode panel background** — panel now uses a custom `TransparentHostingView` to suppress NSHostingView's default opaque background, matching the darker tone of native macOS panels (Battery, Wi-Fi)
- **Health warning severity** — added `.info` tier for low-priority warnings (extended conversation, high input ratio) so they're visually distinct from actionable `.mild`/`.strong` warnings
- **Design system tokens** — consolidated hardcoded values into `ThemeColors.hoverFill`, `disabledOpacity`, `Layout.settingsLabel`, `Typography.stateIcon`, `panelBackground`
- **Throttle badge** — throttle count in Insights now shows warning icon with colored pill background

## [2.0.2] — 2026-03-25

### Fixed
- **Settings panel overflow** — settings pushed metric sections off-screen, clipping the panel and making the gear icon unreachable; settings now hide metrics while open
- **StatsCacheReader data race** — `invalidate()` on main thread raced with `read()` on background aggregation thread; added NSLock
- **SessionLogReader data race** — `pendingInvalidation` flag written without lock protection; replaced with lock-protected AtomicBool
- **Wrong account model list** — `observedModels` restored from arbitrary account on launch instead of active account
- **Stale section order** — toggling auto metric mode didn't recompute section display order until next manual mode change
- **Unbounded project search** — filtered project list ignored the 10-item cap, returning all matches for broad queries

## [2.0.1] — 2026-03-25

### Fixed
- **Settings panel blank space** — opening settings, then dismissing the popover (click outside, Escape, app switch) left a large blank area at the top when reopening. Root cause: settings state wasn't reset on dismiss, and the panel preserved the expanded frame. Fixed with a dismiss notification that collapses settings immediately, plus a panel refit on show.

## [2.0.0] — 2026-03-25

### Performance
- **CPU usage eliminated** — idle CPU dropped from 83% to 0.0% (was consuming an entire core scanning 3,103 JSONL files every polling cycle)
- **Memory footprint reduced 8×** — RSS dropped from 409 MB to 52 MB by evicting parsed entries for inactive sessions after merge
- **Aggregation 100× faster** — from seconds to under 100ms via incremental dirty-flag rebuild (only changed files re-parsed)
- **Chart hover optimized** — replaced Calendar.dateComponents() with TimeInterval comparison in hover snap-to-nearest (fires on every mouse move)
- **Calendar caching** — cached Calendar.startOfDay() across sorted entries in aggregate loop, avoiding ICU lock contention per-entry

### Added
- **Incremental JSONL scanning** — per-file fingerprint cache (modDate + fileSize) skips unchanged files entirely; only new or modified session logs are re-parsed
- **Per-directory discovery** — directory modification dates tracked so unchanged project directories skip enumeration; 60s TTL fallback for filesystems where directory mtime doesn't update
- **Entry eviction** — after merge into the authoritative array, raw entry arrays are released for files not modified today; fingerprints and message IDs retained for incremental rebuilds
- **Integration tests** — 8 new tests covering the full incremental scanning and aggregation pipelines end-to-end

### Changed
- **Cache architecture** — LRU cap of 200 files removed (was causing 94% eviction on a real 3,103-file dataset); cache is now unbounded per-file with fingerprint-only storage after eviction
- **Test coverage** — 756 → 784 tests across 52 → 54 files

### Fixed
- **Dead code removed** — legacy `renderBrokenIcon` and supporting geometry (103 lines) replaced by `renderThrottledIcon` in v1.14 but never cleaned up
- **Stale spec** — CONSTANTS.md still referenced the removed 200-file LRU cache cap
- **Duplicate comment** — removed repeated doc comment line in MenuBarIcon sparkle section
- **Comment typo** — fixed duplicate word "hardcoded" in RateLimitFetcher

## [1.9.9] — 2026-03-25

### Fixed
- **Crash: use-after-free (EXC_BAD_ACCESS)** — concurrent `Task.detached` aggregation calls raced on `UsageAggregator`'s mutable cached state, corrupting reference counts during SwiftUI view teardown. Added NSLock to guard cached state and task serialization in `UsageViewModel` to prevent overlapping background work
- **"~0s to limit" at 100%** — when a rate limit window hit 100% before the API reported throttled, the bar showed "soon to limit" instead of indicating the limit was reached. Now shows "Limit reached" in red
- **Menu bar icon still animated at 100%** — breathing animation continued when a window was exhausted but not yet throttled. Icon now shows a static broken star when any window reaches 100%

### Changed
- **Breathing animation removed** — the pulsing glow effect at ≥95% usage is replaced by a static broken star icon when exhausted/throttled. Zero CPU wakeups for icon animation; the distinct 12-pointed star shape communicates the state without motion
- **Design system colors** — 22 hardcoded `.blue`/`.green`/`.yellow`/`.red` values replaced with semantic `ThemeColors` tokens (`action`, `success`, `updateAvailable`, `danger`, `caution`), restoring colorblind-safe palette support across the entire UI
- **Design system tokens** — added `Spacing.micro` (1pt), `Spacing.xsmall` (3pt), `MotionConstants.fadeOut`/`dialog`/`spin`, `Typography.authIcon`/`largeIcon`; replaced 11 raw padding values, 7 raw animation durations, and 2 raw font sizes with tokens
- **Microcopy** — "Loading..." replaced with contextual messages ("Fetching usage data…", "Updating…"); chart empty state now includes a call-to-action
- **Accessibility** — status dot and health badge dot now have accessibility labels

## [1.9.8] — 2026-03-24

### Added
- **Idle/lock detection** — all timers (polling, FileWatcher fallback) suspend after 5 minutes of system idle or when the screen is locked; resume on wake or unlock with an immediate refresh to catch up on missed events
- **IdleSuspendPolicy** — pure enum for idle threshold logic, fully testable without system dependencies

### Improved
- **Sleep/wake lifecycle** — consolidated timer pause/resume into shared `suspendTimers()`/`resumeTimers()` methods, used by sleep, wake, lock, and unlock observers
- **Visual hierarchy** — reduced 5-Hour/7-Day bar label weight from bold to medium so they match the visual weight of collapsible section headers

## [1.9.7] — 2026-03-21

### Improved
- **Typography system** — 19 tokens with documented minor-third scale (9pt icons → 10pt base → 11pt body → 12pt emphasis → 14pt hero); icon floor unified at 9pt; all inline `.system(size:)` calls in views replaced with tokens
- **Design token coverage** — 7 spacing tokens (added `inner` 4pt), 11 layout tokens (added `autoModeSize`, `bannerCornerRadius`, `costColumn`, `tokenColumn`), 4 motion tokens (added `smooth` 0.4s, `expandTransition` slide+fade)
- **Interaction states** — hover feedback on all interactive elements: section headers (subtle fill), footer buttons (underline), gear/update icons (brighten), auto mode button (stroke + fill), sort button (underline + brighten), refresh button (brighten), "Show more" link (underline)
- **Motion polish** — gauge bars animate fill width and color transitions; sections slide+fade on expand/collapse; chart modes crossfade; context health percentage uses numeric text transition; health dot animates color changes
- **Keyboard shortcuts** — `1`/`2`/`3` switch metric modes, `←`/`→` navigate sessions, `R` refreshes data
- **Responsive layout** — popover width scales with macOS text size via `@ScaledMetric` (capped at 130%); panel frame tracks SwiftUI content width; account picker widened 80→100pt; cost column widened 38→46pt to handle 5-digit values; project names use middle truncation
- **Panel positioning** — right-aligns to status item when near screen edge instead of clamping

### Fixed
- **Double divider below Insights** — removed duplicate `StyledDivider` between Insights section and footer
- **Stray divider above metric toggle** — removed redundant divider between header and grey toggle band (background fill provides separation)
- **Hardcoded panel width** — replaced 3 literal `275` values in StatusBarManager with `Layout.popoverWidth`
- **"Show more" link color** — changed from orange (data color) to blue (action color) for semantic consistency

## [1.9.6] — 2026-03-20

### Fixed
- **16-second main thread stall** — `SessionLogReader.invalidate()` blocked on `NSLock` while a background JSONL scan (57K+ entries) held it. Now uses `tryLock()` with atomic pending-invalidation flag — FileWatcher on main never blocks
- **JSONL I/O still on main thread** — moved `UsageAggregator`, `SessionLogReader`, `StatsCacheReader`, and `TokenLedger` off `@MainActor`. Aggregate runs entirely in `Task.detached`; only snapshot assignment and two property updates hop back to main
- **Multiple concurrent refreshes** — `$isAuthenticated` publisher and polling timer both triggered `refresh()` at startup, causing redundant 19-second JSONL scans fighting over the lock

### Changed
- **Auto mode button** — "A" glow color changed from green to blue

## [1.9.5] — 2026-03-20

### Fixed
- **Panel freeze on open** — JSONL session log scanning (16+ seconds of file I/O) was running on the main thread via `@MainActor`, starving the run loop and blocking all user interaction. Moved to background thread via `Task.detached` with `NSLock`-protected caching
- **Panel dismissed immediately after opening** — click-outside monitor was treating the status bar click itself as an "outside click" on LSUIElement apps. Now checks click location against the status item button frame
- **NSApp.activate blocking** — removed `NSApp.activate(ignoringOtherApps:)` entirely from the panel show path. Menu bar panels use `.statusBar` window level + `orderFrontRegardless()` instead, matching the pattern used by Ice, Bartender, and other production menu bar apps

### Improved
- **Panel appears above all windows** — window level raised from `.floating` to `.statusBar`, with `.moveToActiveSpace` and `.fullScreenAuxiliary` collection behaviors
- **SwiftUI pre-warm** — panel is briefly shown offscreen at launch to pay the first-layout cost upfront instead of on first click
- **Click debounce** — rapid clicks within 100ms are dropped to prevent toggle state thrashing

## [1.9.4] — 2026-03-20

### Added
- **Design token system** — Typography (15 tokens), Spacing (6), Layout (7), MotionConstants (2) centralize all font, spacing, and animation values — no more inline literals scattered across views
- **StyledDivider component** — unified divider styling (opacity 0.3, tight padding) replaces 19 inconsistent `Divider()` calls
- **Section animations** — smooth opacity fade on expand/collapse, digit-rolling transitions on rate limit percentages
- **Snapshot tests** — 28 new tests locking design token constant values against regression

### Improved
- **Popover snappiness** — panel now shows before app activation (removed ~200ms blocking `NSApp.activate` delay)
- **File structure** — UsagePopoverView split from 666→210 lines (4 sub-views), ActivityChartView from 711→185 lines (3 extension files); no view file exceeds 400 lines
- **Spec sync** — ARCHITECTURE.md, CONSTANTS.md, and UI_SPEC.md updated to reflect all structural changes
- **Minimum font size** — two 6pt accessibility violations bumped to 8pt floor
- **Consistent outer padding** — all popover sections use uniform horizontal/vertical spacing

### Fixed
- **Popover hang on open/close** — removed `.transition(.opacity)` inside `TimelineView` that fired on every 10-second tick, blocking the main thread with animation renders
- **Animation pipeline overhead** — removed unnecessary `contentTransition(.numericText())` from infrequently-changing values (project tokens, health percentages) to reduce SwiftUI render cost

## [1.9.3] — 2026-03-19

### Fixed
- **Context window detection** — removed downward tier adjustment that incorrectly showed 200K for 1M-context sessions (any session under 500K tokens was wrongly downgraded)
- **API Equivalent label** — removed summary row from cost section; per-model breakdown remains
- **Projection threshold docs** — corrected stale 50% references to 20% in DATA_LAYER and UI_SPEC

### Improved
- **Dynamic probe model list** — rate limit probes now use models observed in JSONL sessions instead of a hardcoded list; self-heals when Anthropic deprecates model IDs
- **JSONL tool call counting** — today's tool calls now sourced from JSONL (supplements stale stats-cache via max() merge)
- **Probe model persistence** — working model saved on all success paths (429, 400+headers, retry-after), eliminating redundant re-probing
- **Adaptive polling** — FileWatcher no longer resets the backoff counter; interval only resets when data actually changes
- **JSONL discovery TTL** — 60-second fallback re-enumeration catches new files even when directory mod-time is unchanged
- **Performance regression tests** — 6 new tests codifying write-batching and aggregation-skip guarantees

### Changed
- **Auto mode button** — green glow instead of blue, matching website theme
- **Spec sync** — all 4 spec files updated to reflect current codebase (ThrottleTracker, AccountStore, dynamic probes, tool call merge, discovery TTL)

## [1.9.2] — 2026-03-17

### Fixed
- **Cache write pricing** — rates were 10x too low (0.125x input instead of 1.25x), all API-equivalent cost estimates underreported. Opus $1.875→$18.75, Sonnet $0.375→$3.75, Haiku $0.10→$1.00
- **Subagent JSONL discovery** — now scans UUID session directories for subagent files (`project/UUID/subagents/*.jsonl`). Previously all subagent token usage was invisible
- **Probe model fallback** — added older models (`claude-3-5-sonnet`, `claude-3-haiku`) as fallbacks when newer model IDs return 404 via OAuth. Persists last working model to UserDefaults; uses the user's active Claude Code model as first probe
- **400 response handling** — generic 400 errors from the Messages API now try the next model instead of stopping (was treating all 400s as network errors)
- **Sleep/wake recovery** — show cached rate limits immediately on wake, bypass NWPathMonitor network check (was reporting offline for minutes), 3s WiFi reconnect delay
- **Inline error with retry** — when rate limits unavailable, shows orange warning with copiable message and Retry button instead of silent empty bars
- **Auto mode button** — removed shadow animation that caused visual bouncing; static shadow only
- **Menu bar grey-out removed** — icon never dims, matching macOS Battery/WiFi behavior
- **Equatable completeness** — added 11 missing fields to UsageSnapshot equality check
- **Double-hyphen filter** — decodes directory path to check for hidden components instead of false-positive raw `--` match
- **Session ID copy** — full UUID in both collapsed and expanded context health views
- **Context windows** — Claude 4.x models updated to 1M (was 200K), usable ratio 1.0. Auto-detects from token usage if hardcoded value is too low
- **Launch lag** — show cached rate limits instantly from UserDefaults, delay full JSONL refresh 2s. Panel opens immediately on first click
- **Panel close** — click-away and app-switch now dismiss the panel reliably

### Improved
- **JSONL discovery** — single recursive enumerator per project dir instead of per-directory calls (469→215 syscalls)
- **No background animations** — removed all data-driven `.animation()` and `.contentTransition()` that ran on every poll cycle even with panel closed
- **Debounced Combine** — StatusBarManager button updates coalesced by 200ms
- **Loading indicator** — tiny spinner in footer instead of large centered spinner

### Changed
- **"Account" → "User"** — shorter label in header picker and settings
- **Header spacing** — tighter icon-to-title gap, user name truncates with `...` instead of wrapping

### Removed
- Dead code: `copyDetailsButton`, `detailsCopied`, `showCostEstimate` key, `tokensCollapsed` key, staleness grey-out logic

## [1.9.1] — 2026-03-17

### Added
- **Instant rate limits on launch** — persists last rate limit data per account to UserDefaults. On restart, 5-hour and 7-day bars appear immediately from cache while the API call runs in the background.

### Fixed
- **Throttle display** — restored correct condition: "Throttled" only shows when the API confirms throttling, not just at 100% usage. Fixes reset celebration being blocked.
- **Idle slider sync** — slider position stays in sync when the idle setting changes externally.

## [1.9.0] — 2026-03-16

### Added
- **Insights section** — merged Tokens + Activity into a unified section with activity chart, time-windowed API-equivalent cost breakdown, and cumulative stats (Period, Longest, All Time)
- **Windowed cost breakdown** — per-model API-equivalent cost filtered by chart time window (24H = today, 7D = this week, 12M = this month)
- **Per-project token usage** — Projects section groups tokens by working directory with sort (tokens/cost/name), search, and expand/collapse
- **Copy session details** — clipboard button in Context Health copies full session info
- **Pre-computed project totals** — `totalProjectTokens` and `totalProjectCost` on `UsageSnapshot`
- **README project tracking docs** — explains how Claude stores JSONL data per project and how totals are calculated

### Improved
- **Panel crash fix** — `DispatchQueue.main.async` in frame observer prevents re-entering SwiftUI constraint update cycle
- **Activity chart hover** — tooltip renders as floating overlay, preventing layout shifts
- **Equatable conformances** on 5 model types for efficient SwiftUI diffing
- **KeychainHelper extraction** from OAuthManager (650→590 lines)
- **Breath timer optimization** — red band uses 4 wakeups/cycle instead of 8
- **`formatCompactCost` fix** — ≥$1000 shows `"$1.2K"` format
- **Selective FileWatcher invalidation** — only invalidates affected caches
- **Menu bar font** — 12pt → 11pt to match macOS Battery percentage size
- **Projects** — top 5 default (was 6), expand to 10, show more + sort on same line

### Changed
- **Token Usage section removed** — merged into Insights as API-equivalent cost block
- **"Activity" → "Insights"** — renamed to reflect combined scope
- **Cost always visible** — removed settings toggle, API-equivalent cost shown everywhere
- **Header logo** — white sparkle SF Symbol matching website icon (was plain text `✦`)
- **Metric toggle** — tinted background, tighter layout
- **Insight rows reordered** — Period → Longest → All Time (at bottom)

## [1.8.5] — 2026-03-12

### Improved
- **Native dark mode** — panel background uses `controlBackgroundColor` matching macOS Battery, Clipy, and other menu bar apps in both light and dark mode
- **Static throttle icon** — broken star frozen at peak intensity when throttled (no breathing animation), saving CPU wake-ups and image renders
- **Panel stability** — collapse/expand sections no longer causes panel to drift downward; resize observer uses fixed top anchor

### Changed
- **Removed NSVisualEffectView** — replaced with system `controlBackgroundColor` for reliable appearance across all macOS display modes (translucent, opaque, high contrast)

## [1.8.4] — 2026-03-11

### Added
- **Collapsible Insights** — Insights section now collapses like other sections, with 5 expanded rows: Today, All Time, Longest Session, Tools, and data Period (date range)
- **Two-tap logout** — logout button requires confirmation tap (auto-reverts after 3s) to prevent accidental sign-out
- **"Updated X ago" timestamp** — footer shows relative time since last fetch (refreshes every 10s); replaced by incident banner when active
- **Star-shaped glow system** — menu bar icon uses severity-based visual effects: no glow below 80%, static star glow at 80–95%, breathing star glow at 95%+, starburst rays when throttled
- **Time-proximity boost** — auto mode urgency scoring now factors in estimated time to rate limit, not just percentage
- **Shared components** — extracted `CollapsibleSectionHeader`, `FooterLink`, and `RefreshButton` into reusable views
- **Date range formatter** — `DateFormatters.formatDateRange` with same-year/cross-year handling + 2 tests
- **Activity collapsed summary** — shows vs-yesterday change indicator inline with header
- **Copyable estimates** — time-to-limit and reset countdown values are now click-to-copy

### Improved
- **Menu bar layout** — text-first icon layout (imageTrailing) with 12pt monospaced digits matching macOS battery indicator
- **Panel behavior** — dynamic height resizing, Cmd+Q support, left-aligned to status item
- **Loading/error states** — centered vertical layout with retry icon, clearer "Fetching usage data..." message
- **Accessibility** — VoiceOver announcements for auto mode toggle, accessibility hints on account picker, loading spinner, and quit button
- **CI workflow** — skip doc-only changes, skip draft PRs, added manual workflow_dispatch trigger
- **Unified colors** — menu bar icon and in-app views now share the same ThemeColors palette
- **Animation efficiency** — timer stopped below 80% usage (no visible effect), orange band uses static glow without timer

### Fixed
- **Insights abbreviation** — collapsed summary now shows "sessions" instead of unrecognizable "sess" abbreviation

## [1.8.3] — 2026-03-10

### Added
- **Idle-filtered empty state** — shows "No active sessions" when all sessions are filtered out by the idle cutoff setting
- **Relative timestamps** — context health sessions show "just now", "5m ago" etc. instead of absolute times for recent activity

### Improved
- **VoiceOver** — collapsible sections (Tokens, Activity, Context Health) now announce expanded/collapsed state; copy actions announce confirmation
- **Lazy chart computation** — chart data is only computed for the active mode; other modes load on first switch (reduces initial render work)
- **Token ledger resilience** — save failures now log warnings instead of silently failing
- **Panel height** — increased to accommodate expanded content without scrolling

### Removed
- **Copy JSON button** — removed from Insights section (all values are already click-to-copy via `.copyable()`)

## [1.8.2] — 2026-03-10

### Added
- **Persistent token ledger** — token totals now survive Claude Code stats-cache rebuilds via a high-water-mark ledger at `~/Library/Application Support/AIBattery/token-ledger.json`; per-model, per-account, per-token-type maximums are preserved forever
- **Seconds countdown** — rate limit reset timers now count down in seconds below 60s (e.g. "42s", "3s") instead of showing "1m"
- **Reset celebration** — green sparkle "Reset" indicator when a rate limit window resets after being exhausted; "Resets soon" fallback when timer expires but API hasn't confirmed
- **Session hash on collapse** — collapsed Context Health shows the 8-char session ID (copyable) next to the health badge
- **Observer session filter** — MCP observer sessions (hidden path components) are now excluded from context health display
- 9 new TokenLedger tests, 3 new DurationFormatter tests — 564 total

### Improved
- **Compact layout** — reduced section padding (12→8pt), header/footer padding (10→6pt), and VStack spacing (8→6pt) across all sections
- **Metric picker** — labels changed from "5h/7d/Ctx" to "5 Hour/7 Day/Context"; auto mode now highlights the selected segment; removed "Showing X" subtitle
- **Performance** — consolidated trend data computation (single Date/Calendar/throttleCount per render instead of duplicated); single Date() call per rate limit bar; cached chart transforms; fingerprint-first aggregation; async ViewModel init; reduced animation fps (16→8 pulse steps)
- **Week-over-week comparison** — now compares same days (Mon vs Mon, Mon–Tue vs Mon–Tue) instead of requiring Wednesday for a full-week comparison
- **Token section** — individual values copyable instead of whole rows
- **Auto mode** — picker selection syncs to auto-resolved mode via read-only binding

### Fixed
- **7-day stats hidden** — reset celebration/soon states no longer incorrectly trigger on normal low-usage windows where the rolling reset timestamp is in the past

## [1.8.1] — 2026-03-09

### Improved
- **Instant panel open** — removed utility window fade-in animation and reordered app activation before panel display, eliminating perceived delay when clicking the menu bar icon
- **Code organization** — extracted `MetricMode`, `TrendDirection`, and `ClaudeSystemStatus` types into dedicated model files (were inlined in service/aggregate files)
- **Y-axis deduplication** — consolidated identical Y-axis configuration across 3 chart modes into shared `sharedYAxis` computed property
- **MenuBarIcon accessibility** — replaced per-frame `accessibilityDisplayShouldIncreaseContrast` polling with notification-based observer (updates only when system settings change)

### Added
- 7 new edge case tests: auto mode tie-breaking, 95% threshold boundary, nil rate limits, negative percentage clamping, urgency score consistency, reset-in-past, exact-threshold — 549 total

## [1.8.0] — 2026-03-09

### Added
- **Collapsible sections** — Context Health, Tokens, and Activity sections now collapse/expand with a rotating chevron; state persists across restarts
- **Activity collapsed summary** — collapsed Activity header shows "vs yesterday" change at a glance

### Removed
- **Daily Pace metric** — removed the Pace metric mode; picker reduced from 4 to 3 segments (5h / 7d / Ctx)
- **Show/hide settings toggles** — replaced by inline collapse on each section header

### Improved
- **Menu bar performance** — breathing animation timer now only runs at ≥80% usage, throttled, or sparkle active; saves 4 wake-ups/sec during normal operation
- **Dead code cleanup** — removed orphaned `showTokens`/`showActivity` UserDefaults keys

## [1.7.2] — 2026-03-08

### Improved
- **Defensive rate limit parsing** — utilization values clamped to [0.0, 1.0] on parse, preventing >100% or negative UI percentages from unexpected API responses
- **Build reliability** — PlistBuddy key injection is now idempotent (Set with Add fallback), notarization retries 3× with 30s backoff
- **Sparkle version pin** — dependency constrained to 2.x to prevent breaking major-version upgrades
- **Menu bar accessibility** — VoiceOver now reads "AI Battery" with current percentage on the status bar button
- **Chart data testability** — extracted daily/hourly/monthly transformations from view into pure static functions with 14 new tests
- **Hourly chart safety** — added missing lower bounds check in axis label rendering
- **Cache eviction** — `SessionLogReader` uses O(n) min-find instead of O(n log n) sort for single-entry eviction
- **Spec updates** — documented all rate limit header names in CONSTANTS.md

## [1.7.1] — 2026-03-06

### Fixed
- **Throttle event tracking** — throttle counter now detects per-window throttle status, not just overall. Previously, a window-level throttle (e.g. 5h "throttled") could go unrecorded if the overall status hadn't updated yet
- **Token exchange resilience** — malformed 200 responses from the token endpoint now retry instead of hard-failing
- **Crash on corrupt stats-cache** — duplicate dates in `dailyActivity` no longer crash the aggregator (was using `Dictionary(uniqueKeysWithValues:)` which fatally traps on duplicates)
- **Missing model in context windows** — added `claude-haiku-3-5-20241022` alias to prevent fallback to default if context windows ever diverge

### Improved
- **12M chart performance** — replaced 4× full scans of daily activity with single-pass month aggregation shared between chart and trend summary
- **Activity merge** — daily activity merge and delta computation consolidated into a single pass, eliminating a redundant dictionary and second loop
- **Keychain code** — extracted shared base query to reduce duplication across set/get/delete
- **Status parsing** — consolidated 3-pass component parsing into single pass
- **CI reliability** — retry logic for flaky macOS runner crashes (signal 11)

## [1.7.0] — 2026-03-06

### Added
- **Animated menu bar star** — 3 render modes: breathing glow (scales with usage), broken star (throttled), and recovery sparkle (30s celebration when throttle clears)
- **Context health color** — star color matches health band thresholds (green/orange/red at 60/80%) when in context health mode
- **Countdown at 100%** — menu bar shows time until capacity returns when any rate limit window is exhausted (not just when throttled)
- **Trailing 12-hour activity chart** — chart now shows last 12 hours instead of fixed 24-hour window
- **3-account support** — monitor up to 3 Claude orgs simultaneously (was 2)

### Changed
- **Auto mode priority** — rate limits at ≥95% now unconditionally beat context health (was ≥90% and only when higher than context)

### Improved
- **Smoother animation** — 16-step breathing cycle (250ms ticks) with sine-wave easing; `MainActor.assumeIsolated` eliminates async dispatch overhead
- **Code quality** — extracted settings sections into dedicated views, removed dead code, cleaned up imports
- **Keychain consolidation** — deduplicated Keychain logic, fixed task leak in iteration helpers

### Fixed
- **Throttled bar visibility** — usage bars at 100% now show "Rate limited" state when overall throttled, even if per-window status header doesn't say "throttled"
- **Recovery sparkle visibility** — boosted sparkle alpha (0.7), arm length (1.6pt), and 2-3 sparkles per frame for a more visible celebration effect
- **"Throttled" vs countdown** — menu bar shows countdown only for non-throttled 100% windows; throttled state shows "soon" when reset date has passed
- **Cache key collision** — broken and normal star icons at 100% no longer share cache keys
- **Test stability** — fixed timezone-dependent activity stats test, flexible elementCount assertions for macOS 15.5

## [1.6.8] — 2026-03-05

### Improved
- **Duration formatting** — `LongestSession.durationFormatted` now uses shared `DurationFormatter.compact` (0ms shows "soon", sub-minute shows "1m", durations ≥24h get "Xd Yh")
- **Defensive coding** — replaced force-unwraps in monthly chart data with guard-let early return; guarded request body serialization in `RateLimitFetcher` with log + error return
- **Error logging** — `AccountStore` and `SingleInstanceGuard` now log warnings on previously silent failures (JSON encode, directory creation)
- **View performance** — eliminated duplicate `TokenFormatter.format` / `ModelPricing.formatCost` calls in `TokenUsageSection` and `TokenHealthSection` (stored in `let` bindings)

### Removed
- **Dead code** — removed `StatusComponent.fireKey` alias (was identical to `alertKey`), removed trivial `formatDuration` passthrough wrapper in `UsageBar`

## [1.6.7] — 2026-03-05

### Changed
- **Lock file location** — moved from `~/.claude/` to `~/Library/Application Support/AIBattery/` (sandbox-writable path, App Store ready)
- **Appearance tracking** — replaced private `DistributedNotificationCenter` API with KVO on `NSApp.effectiveAppearance` (documented API)

### Removed
- **Quarantine detection** — removed `checkQuarantine()` alert (irrelevant for App Store; Sparkle handles direct-download codesigning)

### Added
- **Network entitlement** — `com.apple.security.network.client` (required when sandbox is enabled, no effect while off)
- **Marketing icon** — 1024×1024 PNG for App Store Connect (`screenshots/icon-1024.png`)
- **README app icon** — logo in header, updated tagline, sponsor section, badge cache fixes

## [1.6.6] — 2026-03-05

### Fixed
- **Context health double-counting** — output tokens for context calculation now uses latest entry only (was summing all entries, inflating usage percentage)
- **Session deduplication** — messageId fallback uses stable composite key instead of random UUID (fixes count inflation after LRU cache eviction)
- **Throttle indicator color** — throttle trend now shows orange/caution instead of green
- **Add-account detection** — tracks account count at flow start to detect actual additions
- **Idle session visibility** — current session always appears in session browser even when idle past cutoff
- **Trend direction** — requires 14 days of data for symmetric 7-vs-7 comparison (was 8)
- **Duration formatting** — exactly 24 hours now shows "1d 0h" instead of "24h 0m"
- **Token formatting** — 999,999 displays as "1.0M" instead of "1000K" (both TokenFormatter and chart labels)
- **Multi-monitor positioning** — panel positioned relative to status item's screen, not primary screen
- **Negative remaining** — usage bars clamp remaining percentage to 0 instead of showing negative values
- **Monthly projection** — skips projection for first 3 days of month (insufficient data for meaningful estimate)
- **Monthly accessibility** — uses actual message total instead of projected data for a11y labels
- **Quarantine alert** — path is now quoted in the fix command text

### Improved
- **Click-outside dismiss** — panel closes when clicking outside or switching apps (standard menu bar behavior)
- **Adaptive polling** — progressive exponential backoff (2x → 4x → 8x) instead of fixed 2x doubling
- **FileWatcher fallback** — starts fallback timer when either watcher fails (was requiring both to fail)
- **Session list reset** — selectedIndex resets when sessions list shrinks past current position
- **Locale-aware times** — session timestamps use user's locale formatting instead of POSIX 24h
- **MarqueeText** — text width updates on geometry change, not just on appear
- **7D chart labels** — shows day abbreviation for all days (removed special "Today" label)

### Added
- 4 new tests: progressive doubling, 24h boundary, 13-day trend, idle session inclusion — 475 total across 35 files

## [1.6.5] — 2026-03-05

### Fixed
- **Activity charts showing stale data** — 7D and 12M charts now merge JSONL entries for all dates (not just today) into `dailyActivity`, filling gaps between the last stats-cache rebuild and the present. Fixes charts showing a cliff to zero after the cache rebuild date.
- **All Time stats double-counting** — `totalMessages`/`totalSessions` dedup now iterates all dates instead of only today, preventing inflation when stats-cache already includes recent data.
- **24H chart using all-time data** — hourly chart now uses `todayHourCounts` (today's JSONL only) instead of cumulative `hourCounts` from stats-cache.
- **Token totals lower than dashboard** — removed 72-hour model recency filter that was excluding older models from `modelTokens` and `totalTokens`.

### Added
- **Mode-aware trend summary** — Activity chart trend stats change per selected mode: 24H shows vs-yesterday + peak hour; 7D shows weekly trend + avg/day + busiest day; 12M shows vs-last-month (projected) + busiest month.
- **Throttle tracking** — records rate limit events on each not-throttled→throttled transition (one count per throttle session). 30-day retention. Trend summary shows "0 throttles today/this week/this month" or "N× throttled" per chart mode.
- **12M current month projection** — current month extrapolated to full-month pace (`total × daysInMonth / dayOfMonth`) for fair comparison with completed months.
- **Y-axis labels** — all three chart modes now show 3 trailing Y-axis marks with compact labels ("2K", "3M") and tick marks.
- **Menu bar icon glow** — star icon now has a subtle glow effect behind the fill (usage-colored, 0.35 alpha, 2.5pt blur).
- **Auth view app icon** — sign-in screen displays the real app icon instead of a text sparkle.
- 13 new tests: throttle recording/counting (6), aggregator accuracy (7) — 471 total across 35 files

## [1.6.4] — 2026-03-04

### Changed
- **Simplified alerts** — replaced 5 per-component status toggles with a single Status on/off. When enabled, notifies on any component outage (claude.ai, Console, API, Code, Gov).
- **Idle session filter** — replaced "Models" time window (1–7d) with "Hide idle" session cutoff (30m–8h or Never). Hides stale sessions from context health instead of filtering token history.
- **Settings layout** — Status and Rate Limit alerts on same row. Launch at Login moved below alerts.

### Fixed
- **Thread safety** — added `@MainActor` to `FileWatcher`, `SessionLogReader`, `StatsCacheReader`, `UsageAggregator`. Fixed nested lock in `ModelPricing` (could deadlock with `ModelNameMapper`). Inlined `FileWatcher.deinit` cleanup (nonisolated deinit can't call actor methods).
- **ThemeColors** — changed `secondaryLabel`/`tertiaryLabel`/`trackFill`/`badgeFill` from computed to `static let` (dynamic `NSColor` adapts at draw time, no need for recomputation).

### Improved
- **UsageViewModel** — extracted 3 static helpers (`clampedRefreshInterval`, `refreshErrorMessage`, `hasDataChanged`) for testability. Removed dead code (`metricMode`, `menuBarPercent`, `hasData`).
- **Alert migration** — one-time migration consolidates all legacy per-component keys into unified `alertStatus` toggle.

### Added
- 22 new tests: ViewModel helpers (15), migration (4), status component catalog (3) — 458 total across 35 files

## [1.6.3] — 2026-03-04

### Fixed
- **Auto mode context health** — auto mode now uses the highest context health percentage across all tracked sessions, not just the most recent. Fixes menu bar showing wrong metric when an older session had higher context usage.
- **Light mode colors** — bar gauge colors (gold, orange) now use system palette in both modes. The opaque light-mode background provides sufficient contrast, so the custom dark variants are no longer needed.

### Improved
- **Cache race windows** — `ModelPricing` and `ModelNameMapper` caches use atomic `withLock {}` instead of manual lock/unlock pairs, closing a double-checked locking race window.
- **TokenHealthMonitor performance** — pre-filters stale sessions before `Dictionary(grouping:)` to avoid allocating dictionary buckets for months of inactive sessions. Binds timestamps once in `assess()` to avoid repeated optional chain traversals.
- **StatsCacheReader** — collapsed `fileExists` + `attributesOfItem` into a single `stat()` syscall per read.
- **FileWatcher** — removed redundant `DispatchQueue.main.async` hop in FSEvent callback (already dispatched on `.main`).
- **NotificationManager** — `hasFired` uses `Set<String>` instead of `[String: Bool]` for clearer intent.
- **UsageViewModel** — single account lookup in `resolveAccountIdentity` (was scanning twice).
- **TokenHealthSection** — removed redundant `max(idx, 0)` guard (index is always non-negative).

### Added
- 4 new auto mode / context health tests (436 total across 34 test files)

## [1.6.2] — 2026-03-03

### Changed
- **Native notifications** — replaced `osascript display notification` with `UNUserNotificationCenter`. Notifications now show the AIBattery app icon instead of Script Editor. First toggle prompts macOS notification permission dialog.
- **DurationFormatter** — extracted shared compact duration formatting (`"2h 5m"`, `"1d 1h"`, `"soon"`) into a dedicated utility, replacing 4 duplicate implementations across views and models.

### Improved
- **Code quality** — simplified `StatsCacheReader`, named `FileWatcher` magic constants, removed redundant nil initializers, fixed `ModelNameMapper` data race with `nonisolated(unsafe)` cache
- **Reduced redundant work** — extracted `buildModelTokens` helper in `UsageAggregator`, cached dictionary lookup in `RateLimitFetcher.tryFetch`, eliminated double account lookup and cached `systemIndicator` in `UsagePopoverView`
- **Removed dead code** — `applescriptQuoted` helper and 6 associated tests

### Added
- 10 new `DurationFormatter` tests (410 total across 34 test files)

## [1.6.1] — 2026-03-03

### Fixed
- **Light mode readability** — popover now has a solid opaque background in light mode (no desktop bleed-through). Dark mode retains the translucent vibrancy material.
- **Adaptive text colors** — replaced all `.tertiary` / `.quaternary` foreground styles with `ThemeColors.tertiaryLabel` (55% black in light, 35% white in dark) for much better contrast on light backgrounds.
- **Orange text contrast** — caution/warning orange uses a deeper `(0.85, 0.45, 0.0)` in light mode instead of system orange which washes out on white. Affects usage bars (80–94%), context health bands, status indicators, and warning labels.
- **Adaptive bar/badge fills** — bar gauge tracks use 14% black (light) / 10% white (dark); badge fills use 9% black (light) / 6% white (dark) instead of hardcoded opacity values.
- **Gold replaces yellow** — 50–80% usage bars use a darker gold `(0.75, 0.58, 0.0)` in light mode for ≥4.5:1 contrast ratio against white; system yellow in dark mode.
- **Chart area gradient** — bottom opacity increased from 5% to 10% for visibility on white backgrounds. Chart accent uses deeper orange in light mode.
- **Panel appearance tracking** — popover follows system light/dark appearance changes in real time.

## [1.6.0] — 2026-03-03

### Added
- **Menu bar throttle countdown** — when rate-limited, menu bar shows countdown to reset (e.g., "2h 15m", "45m") instead of "100%". Updates on each polling cycle, overrides metric mode while throttled.
- **Live activity chart** — 7D and 12M charts now merge today's live JSONL messages into `dailyActivity`, showing current-day usage even when `stats-cache.json` is stale.
- 7 new tests: countdown formatter (6), throttled header parsing (1) — 421 → 428 total

### Changed
- **StatusBarManager rewrite** — replaced SwiftUI `MenuBarExtra` with native AppKit `NSStatusItem` + floating `NSPanel`. Menu bar button uses native `button.image` + `button.title` with system monospaced-digit font (matches macOS battery indicator). Removed `PanelAccessor.swift` and `MenuBarLabel.swift`.
- **Context health sorted by usage** — sessions ordered by highest context consumption (position 1 = most-consumed) instead of recency.
- **Improved context health navigation** — chevron buttons enlarged to 22pt hit targets with press highlight for easier clicking.

### Fixed
- **Popover stays open** — panel no longer dismisses when mouse moves away or focus shifts. `PopoverPanel` overrides `hidesOnDeactivate` getter to always return `false`, with a deactivation observer fallback. Only closes on status item click or Escape key.
- **Blank menu bar icon** — `NSHostingView` inside `NSStatusBarButton` doesn't render; replaced with native AppKit properties (`button.image`, `button.title`).
- **Rate limit bars vanishing when throttled** — 429 responses now parse rate limit headers directly instead of discarding them. Usage bars and reset times remain visible while rate-limited.
- **7D activity chart empty** — chart showed "No activity data" because today's JSONL messages weren't included in `dailyActivity`. Now merged before snapshot construction.

## [1.5.5] — 2026-03-03

### Added
- **Defense-in-depth security hardening** — ephemeral URLSession (no disk cache/cookies), 2 MB response size guard, 10 MB stats-cache file size guard, symlink boundary check for JSONL discovery, Keychain accessibility migration (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`)
- **Performance caching** — ModelNameMapper result cache, UsageAggregator redundant aggregation skip (fingerprint-based), StatsCacheReader exposes `lastModificationDate` for change detection
- **NotificationManager concurrency** — `@MainActor` annotation, structured concurrency batching (replaces DispatchSource timer), `shouldAlert` marked `nonisolated`
- 13 new tests (408 → 421 total): SecureNetworking, SessionLogReader symlink boundary, StatsCacheReader file size guard, UsageAggregator redundant skip, ModelNameMapper result cache

## [1.5.4] — 2026-03-02

### Fixed
- **Popover mouse pass-through** — hovering over the popover no longer interacts with windows beneath it. Configured the MenuBarExtra NSPanel (`becomesKeyOnlyIfNeeded = false`, `acceptsMouseMovedEvents = true`) and added `contentShape(Rectangle())` to close SwiftUI hit-testing gaps.

## [1.5.3] — 2026-02-26

### Fixed
- **Sparkle update Keychain prompts** — reduced Keychain items from 3 to 1 per account (refresh token only). Access token is now memory-only (re-derived on launch), expiry timestamp moved to UserDefaults. Sparkle updates now trigger at most 1 Keychain prompt instead of 3.

### Added
- One-time migration (`migrateStaleKeychainItems`) cleans up legacy `accessToken` and `expiresAt` entries from Keychain on first launch after upgrade

## [1.5.2] — 2026-02-26

### Improved
- **Wake/sleep lifecycle** — polling pauses on sleep, immediate refresh on wake, adaptive polling resets
- **Network awareness** — skip API calls when offline via NWPathMonitor, show cached data with "No internet" message
- **SwiftUI redraw optimization** — decomposed SettingsRow into 3 focused sub-views; toggling a display setting no longer redraws unrelated sections
- **Deprecated API fix** — replaced `lockFocus`/`unlockFocus` with `NSImage(size:flipped:drawingHandler:)`
- **Testability** — extracted `AdaptivePollingState`, `parseRetryAfter`, and `TokenHealthConfig` thresholds into testable units
- **Centralized date formatters** — shared `DateFormatter` instances allocated once and reused
- **Activity chart accessibility** — added VoiceOver labels to chart data points

### Added
- 26 new tests (382 → 408 total): DateFormatters, AdaptivePollingState, parseRetryAfter, rapid consumption detection, custom health thresholds, Retry-After parsing

## [1.5.1] — 2026-02-26

### Fixed
- **Stale update banner after upgrade** — `VersionChecker` now validates the cached update version against the current app version on startup, discarding stale entries (e.g. "v1.4.1 available" no longer shows after upgrading to v1.5.0)
- **Release workflow Homebrew step** — appcast deploy checked out `gh-pages`, losing the source tree for the subsequent Homebrew cask update step; added checkout restore

## [1.5.0] — 2026-02-25

### Added
- **Sparkle auto-update** — in-app download, verify, and install via Sparkle 2. Click "Install Update" in the update banner to update without leaving the app. Falls back to GitHub release page if Sparkle is not ready.
- **Update banner redesign** — bordered card with version link (opens release page), Install Update button, and dismiss (✕). Yellow icon re-shows the banner after dismiss.
- **EdDSA signing** — release pipeline signs zips and generates appcast.xml, deployed to gh-pages for Sparkle feed
- `SparkleUpdateServiceTests` — 8 tests for Sparkle configuration verification

### Changed
- Build script bundles Sparkle.framework into `.app/Contents/Frameworks/` with proper rpath and codesigning
- Release workflow deploys appcast.xml to gh-pages branch on each tagged release

## [1.4.1] — 2026-02-25

### Fixed
- **Layout jump bug** — sections no longer jump to top-left on state changes. Root causes: `.animation()` was scoped to the entire VStack instead of just the ForEach; `withAnimation(.repeatForever)` for auto-mode glow leaked a global repeating animation transaction; `withAnimation` on update check caused global layout animation.

### Improved
- **Gate views** — `TokenUsageGate` and `ActivityChartGate` now own their `@AppStorage` toggles, preventing parent view redraws when display settings change
- **TutorialOverlay** — self-managing visibility via own `@AppStorage(hasSeenTutorial)`, parent passes only `hasData: Bool`
- **Auto-mode glow** — uses scoped `.animation()` modifiers on stroke/shadow views instead of global `withAnimation(.repeatForever)`

## [1.4.0] — 2026-02-25

### Improved
- **Update button indicator** — replaced the "vX.Y.Z available" banner below the header with persistent button color states: yellow when an update is available (click opens release page), green flash when up to date, gray default

### Removed
- Update banner and "Up to date" text block below header (button color now communicates state)

## [1.3.0] — 2026-02-23

### Added
- **Auto mode** — (A) button on metric toggle automatically selects whichever metric (5h/7d/context) has the highest percentage, applied to both popover and menu bar
- **Incident marquee** — scrolling `MarqueeText` view in footer cycles through active incident names with cross-fade transitions and severity-colored text
- `OAuthManagerTests` — 10 tests (AuthError user messages, transient error classification)
- `UsageAggregatorTests` — 2 additional tests (stats+JSONL merge, all-time mode)

### Improved
- **UsageSnapshot stored properties** — `totalTokens`, `dailyAverage`, `trendDirection`, and `busiestDayOfWeek` pre-computed at construction via static factory methods (avoids per-render iteration in SwiftUI body recomputation)
- **SessionLogReader statics** — `assistantMarkers`, `usageMarker`, `jsonDecoder`, and `isoFormatter` promoted to static lets (avoids per-file allocation)
- **StatsCacheReader static decoder** — shared `JSONDecoder` instance avoids per-read allocation
- **UsageAggregator static formatters** — `DateFormatter` and `ISO8601DateFormatter` created once at load time
- **ModelNameMapper native string ops** — replaced `NSRegularExpression` with manual character iteration for date stripping (eliminates ObjC bridging overhead)
- **ModelPricing lookup cache** — `pricingCache` dictionary avoids repeated `displayName` + linear scan on every call
- **MenuBarIcon band caching** — NSImage cached by color band (4 bands × 2 colorblind modes), only re-rendered when band changes
- **DailyActivity static formatter** — shared `DateFormatter` for `parsedDate` computed property
- **SessionLogReader buffer compaction** — leftover Data slices re-allocated to drop references to old backing buffers
- **Auto mode color** — changed from cyan to blue for better visual consistency

### Fixed
- **Auto mode button hit target** — added `.contentShape(Circle())` so the full 20pt circle is tappable, not just the "A" glyph
- **Rate limit slider tick marks** — added missing 95% endpoint label
- **Tutorial overlay backdrop** — changed from `Color.primary.opacity(0.35)` to `Color.black.opacity(0.4)` (primary is white in dark mode, making backdrop invisible)

### Removed
- `PlanTier` model type (billing type now stored directly as string via `aibattery_plan` UserDefaults key)

## [1.2.3] — 2026-02-23

### Fixed
- **Runtime crash (app disappears after running)** — removed `Task.detached` data race between background aggregation and main-thread cache invalidation; aggregation now runs on the main actor
- **Sleep/wake crash** — replaced unsafe `signal(SIGTERM)` handler (used `DispatchQueue.main.async`, which can deadlock during sleep/wake) with `DispatchSource.makeSignalSource`
- **Dual-launch race condition** — `SingleInstanceGuard` now uses POSIX file lock (`flock`) as primary mechanism instead of kill-based detection; atomic and race-free
- **Weekday bounds safety** — `busiestDayOfWeek` now guards against out-of-range weekday indices from non-Gregorian calendars
- **StatusChecker backoff jitter** — stored computed backoff instead of re-randomizing on every check (was undermining exponential backoff)
- **OAuthManager retry efficiency** — moved `URLRequest` construction outside the retry loop in `postToken()`

### Improved
- **Quarantine detection** — new `checkQuarantine()` alert on launch when macOS quarantine xattr is detected, with "Copy Fix Command" button
- **Update indicator moved to header** — "vX.Y.Z available" now shows below the title (yellow arrow icon + View link), matching "Up to date" placement; removed footer update banner
- **ClaudePaths static let** — converted computed `var` properties to stored `let` (avoids repeated URL construction)
- **TokenHealthMonitor single-pass** — new `assessSessions()` groups entries once, returns current + top N in a single pass (was doing two separate grouping passes)
- **UsageAggregator Date consolidation** — captured `Date()` and `Calendar.current` once at top of `aggregate()` instead of 5+ separate calls
- **SessionLogReader optimizations** — use prefetched `isDirectoryKey` instead of redundant stat; guard nonexistent subagents dirs; compact leftover Data slices to release backing buffer
- **UsageSnapshot weekday lookup** — replaced `DateFormatter` with `Calendar.current.weekdaySymbols` for busiest-day-of-week calculation

### Added
- `RateLimitFetcherTests` — 6 tests (cache expiry, stale marking, multi-account isolation)
- `StatsCacheReaderTests` — 12 tests (decode, caching, invalidation, full payload)
- `UsageAggregatorTests` — 8 tests (empty state, stats-only, JSONL-only, rate limit pass-through, model filtering, windowed tokens, deduplication)

## [1.2.1] — 2026-02-22

### Improved
- **Session carousel** — lower drag threshold (20pt) with velocity detection for snappier swipe navigation
- **VoiceOver session navigation** — added adjustable action (increment/decrement) for accessible session browsing
- **Empty chart placeholder** — icon + text instead of plain text label
- **Account switch reliability** — identity resolution now runs after stale-result guard, preventing unnecessary Keychain writes
- **PKCE state validation** — rejects missing or empty state parameters (previously only checked mismatches)
- **429 Retry-After** — OAuthManager now honors `Retry-After` header on rate-limited token requests
- Corrected README test counts to match actual (335 tests across 25 files)

### Removed
- **Settings export/import** — removed (OAuth tokens are Keychain-bound and can't be exported; a clipboard-only preferences backup wasn't useful)
- **Staleness indicator** — removed "Updated just now" label from popover footer (menu bar staleness dimming still works)

## [1.2.0] — 2026-02-22

### Added
- **Launch at login** via SMAppService
- **Click-to-copy** on stat values (percentages, tokens, costs) with clipboard icon feedback
- **Rate limit approaching alerts** with configurable threshold (50–95%, default 80%)
- **API cost estimation** — optional display of what token usage would cost at API rates
- **Adaptive polling** — polling interval doubles after 3 unchanged cycles (up to 5 min), resets on data change or file watcher trigger
- **Predictive rate limit estimate** — "~Xh Ym to limit" shown when utilization exceeds 50%, based on current burn rate
- **Usage projections** — trend arrow (↑/↓/→) comparing this week vs last, busiest day of the week
- **Session anomaly detection** — warnings for zero-output sessions, rapid token consumption, and stale idle sessions
- **JSONL corruption tracking** — counts and logs skipped/failed decode lines per scan
- **Batch notifications** — multiple alerts within 500ms combined into a single notification
- **Help tooltips** — `.help()` modifiers across all view sections for hover descriptions
- **Expanded session details** — hover tooltip shows full session info; stale sessions get amber "Idle Xm" badge
- **Swipe navigation** — horizontal drag gesture to browse between sessions in Context Health
- **Colorblind mode** — blue/cyan/amber/purple palette via centralized `ThemeColors`
- **First-launch tutorial** — 3-step walkthrough overlay (Rate Limits, Context Health, Settings)
- **Manual update check** — arrow button in header to force-check for new versions, with "Up to date" feedback
- **Update checker** — footer banner when new GitHub release available, with skip option
- **Tokens/Activity/Cost display toggles** in Settings
- **Smooth animations** for settings toggle, metric mode change, account switch, progress bars
- **VoiceOver accessibility** labels across all sections

### Improved
- **Exponential backoff with jitter** in StatusChecker (base 60s, doubles per failure, caps at 5 min, ±20% jitter)
- **429 retry handling** in OAuthManager token endpoint (parses `Retry-After` header)
- **Account identity timeout** — warns after 1 hour if pending identity hasn't resolved
- Removed organization name from menu bar and account picker — accounts now show user-editable display names only
- Cleaned up menu bar label to show only percentage and version
- CI now caches SPM dependencies and skips redundant builds
- Build script uses canonical Info.plist instead of inline heredoc
- Extended test coverage

## [1.1.0] — 2026-02-21

### Added
- **Multi-account support** — connect up to 2 Claude accounts (separate orgs) and switch between them from the header dropdown
- `AccountRecord` model and `AccountStore` service for per-account identity persistence
- Per-account Keychain token storage (prefixed entries: `accessToken_{accountId}`, etc.)
- Account picker dropdown in header — always visible, shows active account with switch and "Add Account" options
- Per-account name editing in Settings (replaces global Name/Org fields)
- Per-account rate limit caching and model fallback in `RateLimitFetcher`
- Pending identity resolution — new accounts start as `"pending-<UUID>"` and resolve to real org ID after first API call
- Duplicate account detection and merge (same org authed twice)
- Legacy migration — existing single-account Keychain entries automatically migrate to the new prefixed format
- Stale-result guard in `UsageViewModel` — discards API results if active account changed mid-flight
- 35 new unit tests (AccountRecord, AccountStore)

### Removed
- Manual refresh button from header (data refreshes automatically via polling + file watchers)

## [1.0.3] — 2026-02-20

### Fixed
- **Frequent logouts** — transient server errors (5xx) during token refresh no longer trigger logout; auth state is preserved and retried next cycle
- **"Server returned status 500" during auth** — token endpoint now retries up to 2 times with exponential backoff (1s, 2s) on 5xx errors
- **Clock-skew logouts** — access tokens now refresh 5 minutes before expiry, preventing 401s from timing mismatches
- **Concurrent refresh races** — multiple polling cycles seeing an expired token now share a single in-flight refresh instead of firing parallel requests
- **OAuth PKCE state reuse** — state parameter is now generated separately from the PKCE verifier (prevents verifier leakage via redirect URLs)
- **API 400 fallthrough** — non-model 400/404 errors no longer silently fall through to success with no data
- **DateFormatter locale safety** — fixed-format date formatters now use `en_US_POSIX` locale to prevent incorrect parsing on non-Gregorian calendars
- **Empty sessions crash** — TokenHealthSection now guards against empty session arrays
- **Zombie processes** — osascript notifications now reap child processes via background `waitUntilExit()`
- **Force-unwrap removals** — replaced remaining force-unwraps with safe alternatives

### Added
- `ClaudePaths` utility for centralized Claude Code file paths
- JSONL leftover buffer capped at 1MB (prevents unbounded memory growth from malformed data)
- `TokenHealthStatus.empty` placeholder for defensive code paths
- `SessionLogReader.makeUsageEntry(from:)` shared helper (DRY)
- `AuthError.serverError(Int)` with `isTransient` classification
- 23 new unit tests (ClaudePaths, APIFetchResult, UsageSnapshot, TokenFormatter boundaries, ModelNameMapper edge cases)

## [1.0.2] — 2026-02-18

### Added
- App icon — sparkle star matching the menu bar icon, generated at build time
- DMG volume icon for a polished install experience
- `scripts/generate-icon.swift` for reproducible icon generation

### Fixed
- Install instructions now include Gatekeeper approval steps (System Settings → Privacy & Security → Open Anyway)

## [1.0.1] — 2026-02-18

### Fixed
- Ad-hoc codesign the app bundle so macOS Keychain can identify the app — eliminates repeated Keychain access prompts on launch

### Removed
- Dead `KeychainReader.swift` (unused Claude Code API key reader)

## [1.0.0] — 2026-02-18

Initial public release.

- OAuth 2.0 authentication with PKCE (same protocol as Claude Code)
- Real-time rate limit monitoring (5-hour burst + 7-day sustained windows)
- Context health tracking across your 5 most recent sessions
- Per-model token breakdown (input, output, cache read, cache write)
- Activity charts (24H hourly, 7D daily, 12M monthly)
- Today's stats: messages, sessions, tool calls
- System status integration via status.claude.com
- Outage notifications for Claude.ai and Claude Code (via osascript)
- VoiceOver accessibility labels on all interactive elements
- Structured logging via os.Logger
- Unit test suite with ~130 test cases
- GitHub Actions CI (build → test → bundle)
