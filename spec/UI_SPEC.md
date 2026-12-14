# UI Specification

## Popover Layout

275pt wide, VStack layout with fixed header + metric toggle + ordered content sections + fixed footer. No ScrollView (MenuBarExtra `.window` style handles overflow).

## ASCII Mockup

```
┌──────────────────────────────────────┐
│ ⬡ k•••@acme.com ⌄          ↑ ⚙ │  ← ❶ Header (brand mark · identity · switcher, [arrow], gear)
├──────────────────────────────────────┤
│ [Settings panel — collapsible]       │  ← ❶b Settings
│  Accounts [✦] [________] (×)        │     (gear toggle)
│           [⬡] [________] (×)        │
│  + Add Claude account               │
│  + Add Codex account                │
│  Up to 3 accounts per provider.     │
│  Refresh: [slider 30-300s]          │
│  Idle: [slider 30m-8h-∞]           │
│  Alerts: ☐ Claude.ai ☐ Claude Code │
│  About: ✦ AI Battery v3.0.0         │
│    Check for Updates · Release notes│
├──────────────────────────────────────┤
│ (A) [5 Hour|7 Day|Context]             │  ← Metric toggle + auto
│                                        │
├──────────────────────────────────────┤
│ 5-Hour                         12%  │
│ [████████████░░░░░░░░░░░] binding   │  ← ❷ Rate Limits
│ 88% remaining      Resets in 4h 32m │     (5h + 7d)
│                                      │
│ 7-Day                           3%  │
│ [██░░░░░░░░░░░░░░░░░░░░░]          │
│ 97% remaining      Resets in 6d 2h  │
├──────────────────────────────────────┤
│ Context           < 1/5 > ⟳ ● 60%  │  ← ❸ Context
│ Code · main · 4h 45m · Today 14:32   │     health
│ [██████████████░░░░░░░░]             │   (multi-session)
│ ~64K of 200K usable                  │
│ 358 turns · Opus 4.6                 │
├──────────────────────────────────────┤
│ Projects          ↕ by tokens 18.9M │  ← ❹ Projects
│   1 AIBattery    ~$12  8.1M      │   (per-project,
│   2 my-webapp     ~$4  2.3M      │    6 shown, expand)
│   3 scripts        ~$1  1.2M      │
│        ▾ Show all (8)              │
├──────────────────────────────────────┤
│ Insights  515M  [5H] [7D] [12M]     │  ← ❺ Chart
│ ~~~ area chart ~~~                   │
│ HH:MM  HH:MM  HH:MM  (trailing 5h)  │
│   All Time  18.9M tokens · 89 sess │     (insight rows
│   Longest  2h 15m · 42 turns        │      below trend)
│   Period   Nov 6 – Mar 10, 2026    │
├──────────────────────────────────────┤
│ 📊Usage  ●Status     ↻ 4m ago  Quit │  ← ❻ Footer
└──────────────────────────────────────┘
```

## View Hierarchy

```
UsagePopoverView (275px, VStack)
  @ObservedObject viewModel: UsageViewModel
  @ObservedObject accountStore: AccountStore (drives account chip reactivity)
  @AppStorage: metricModeRaw, autoMetricMode (only 2 — other toggles pushed to child views)
├── headerSection
├── Divider
├── SettingsRow (if showSettings — toggled by gear icon)
│   ├── Account name rows (depend on accountStore — stay in parent)
│   ├── RefreshSettingsSection — owns refreshInterval
│   ├── DisplaySettingsSection — owns idleSessionMinutes, colorblindMode, showAllAccountsInMenuBar
│   ├── AlertSettingsSection — owns alertStatus, alertRateLimit, rateLimitThreshold
│   └── LaunchAtLoginSection — owns launchAtLogin
├── Divider
├── metricToggle (auto "A" circle button left + custom tab bar: 5h | 7d | Ctx)
│   (auto mode highlights selected tab via read-only binding)
├── Divider
├── ForEach(orderedModes) ← selected metric first, then others
│   ├── FiveHourBarSection / SevenDayBarSection (if rateLimits)
│   ├── LocalEstimateSection (if !rateLimits && isUsingLocalEstimate)
│   ├── StandardLimitsSection (if !rateLimits && !isUsingLocalEstimate && standardLimits)
│   ├── AwaitingAPILimitsSection (Codex API-key account, standardLimits == nil — first probe pending)
│   └── TokenHealthSection — collapsible (if topSessionHealths or tokenHealth)
│   └── .animation(MotionConstants.snappy, value: metricModeRaw) ← scoped to ForEach only
├── ProjectUsageGate (data check, ProjectUsageSection owns collapsed @AppStorage)
├── InsightsGate (data check, InsightsView owns collapsed @AppStorage)
├── Divider
├── footerSection
└── .overlay { TutorialOverlay(hasData:kind:) } — self-managing visibility via own @AppStorage
```

Conditional states (mutually exclusive with content): Loading | Error | Empty

## Design Tokens

All font sizes, spacing values, layout dimensions, and animation durations are defined as named constants in `Utilities/`:
- **Section titles** — every top-level section title in the detail view uses `Typography.sectionHeader` (subheadline bold): the bar sections (5-Hour, 7-Day / Weekly, Credits, API limits, local estimate) and the collapsible ones (Context, Projects, Insights) alike. The bar titles used `buttonLabel` (medium) until 3.6.1, so the popover had two title weights stacked one under the other with nothing to explain the difference.
- **Typography** — named font styles (e.g., `Typography.sectionHeader`, `Typography.monoValue`, `Typography.tinyLabel`, `Typography.trendSymbol`, `Typography.autoModeLabel`). **One typeface.** The `mono*` tokens are the system face with tabular digits (`.monospacedDigit()`), not SF Mono — until 3.6.1 every number, timestamp and badge was set in a second, monospaced face, which made the popover read as a developer tool. Wherever this spec says "monospaced" for a number it means monospaced digits. A monospaced typeface survives only for text read character by character: `codeCaption` (sign-in code and API key fields) and `codeTiny` (the session-id prefix)
- **Spacing** — 11 spacing constants (`micro` 1pt, `tight` 2pt, `xsmall` 3pt, `inner` 4pt, `small` 4pt, `gap` 6pt, `section` 8pt, `medium` 10pt, `authGap` 12pt, `sectionHorizontal` 16pt, `overlay` 24pt)
- **Layout** — 44 dimension constants (`popoverWidth` 275pt, `chartHeight` 50pt, `barHeight` 6pt, `barCornerRadius` 3pt, `chevronFrame` 22pt, `dotSize` 8pt, `dotSizeSmall` 6pt, `tabCornerRadius` 4pt, `smallCornerRadius` 4pt, `bannerCornerRadius` 6pt, `iconClipRadius` 10pt, `cardCornerRadius` 12pt, `autoModeSize` 20pt, `chartSymbolSize` 12pt, `shadowSmall` 1pt, `glowRadius` 4pt, `borderWidth` 1.5pt, `subtleBorderWidth` 1pt, `costColumn` 46pt, `tokenColumn` 42pt, `insightLabel` 55pt, `marqueeHeight` 14pt, `spinnerSize` 10pt, `stateHeightLoading` 40pt, `stateHeightEmpty` 80pt, `stateHeightError` 100pt, `iconSize` 22pt, `settingsLabel` 50pt, `sliderValueLabel` 28pt, `appIconSize` 48pt, `activityModePickerWidth` 120pt, `indexColumn` 14pt, `tutorialCardMaxWidth` 280pt, `accountChipHeight` 28pt, `accountChipSpacing` 6pt, `capHeightBaselineOffset` 4.3pt, `providerBadgeSize` 18pt, `providerMarkSize` 12pt, `cardProviderMarkSize` 14pt, `fallbackSymbolRatio` 10/12, `clipboardIconOffset` 13pt, `panelInitialHeight` 700pt, `panelMinHeight` 100pt, `menuBarInset` 40pt, `fallbackScreenHeight` 900pt, `chartTickWidth` 0.5pt)
- **ThemeColors** — surface elevation (`surfaceLevel1`, `surfaceLevel2`), semantic strokes (`inactiveStroke` for unselected/idle outlines, `shadowColor` for elevated-control shadows), interactive states (`hoverFill` black/white 0.04 + `hoverStroke` 0.08, `copyableHoverFill` 0.10 — a hover hints that something is clickable rather than painting a block over the panel; the fill stays far under the selected tab's `surfaceLevel2`), opacity tokens (`dividerOpacity` 0.3, `overlayBackdropOpacity` 0.4, `inactiveIndicatorOpacity` 0.45, `subtleBorderOpacity` 0.2, `hoverBorderOpacity` 0.3, `activeLabelOpacity` 0.5, `focusRingOpacity` 0.6, `shadowOpacity` 0.25, `disabledOpacity` 0.55, `disabledDeepOpacity` 0.25, `subtleElementOpacity` 0.12, `subtleStrokeOpacity` 0.35, `chartGradientStartOpacity` 0.3, `chartGradientEndOpacity` 0.1, `activeAccentOpacity` 0.6, `activeElementFillOpacity` 0.15, `enabledControlOpacity` 0.6)
- **MotionConstants** — animation/transition tokens (`standard` 0.15s easeOut, `snappy` 0.1s easeOut, `smooth` 0.4s easeInOut, `fadeOut` 0.3s, `fadeIn` 0.3s, `dialog` 0.2s, `spin` 0.5s, `expandTransition` plain `.opacity` — `.move(edge:)` is forbidden inside the popover because the NSPanel resizes around the inserting view and the slide reads as a "jump"). Marquee timing tokens: `marqueePauseSeconds` 0.5, `marqueeHoldSeconds` 3.0, `marqueeRestartSeconds` 0.1, `marqueeFadeSettleSeconds` 0.6, `marqueeScrollSpeed` 30 pts/s, `marqueeScroll(travelPoints:)` builder.

Full token values are listed in `CONSTANTS.md > Design Tokens`.

All visual section dividers use `StyledDivider` — a shared component rendering `Divider()` at `ThemeColors.dividerOpacity` (0.3) with `Spacing.tight` (2pt) vertical padding.

**Percent text** (`Utilities/PercentFormat.swift`): every percentage the app prints — detail bars, Credits / API-limit bars, local estimate, context health, overview cards, the menu bar (multi-account slots, worst-only and single-account text), tooltips and accessibility strings — goes through `PercentFormat.display(_:)` (`"42%"`), `.spoken(_:)` (`"42 percent"`) or `.remaining(_:)`. The rule is **truncation**: `"100%"` is shown only when the value is really ≥ 100, so a window at 99.6% reads `99%` on every surface and never as a full bar without its "Limit reached" state. (Before v3.1.1 the cards and menu bar rounded while the detail bar truncated, so one reading showed `100%` and `99%` at once.) Inputs are snapped to a millionth before truncating so `0.57 × 100 = 56.999…` still reads `57%`; negative and non-finite inputs read `0%`. `MenuBarRenderKey.percentBucket` uses the same `whole(_:)` so the menu-bar redraw skip flips exactly when the text would.

## Section Specs

### ❶ Header (`PopoverHeaderView`)

One row, `Spacing.sectionHorizontal` × `Spacing.section` padding: the **account chip** (`AccountChipView`, compact, hugs its content on the left), the update arrow when an update is available, and the Settings gear on the right. There is no "AI Battery" title, no version and no manual update button in the header any more — the account identity *is* the title; app name, version and the update actions live in Settings → About (❶b).

- **Account chip** (`AccountChipView`): a **compact** `Button` (`.buttonStyle(.plain)`, height `Layout.accountChipHeight` = 28pt) that hugs its content on the left of the row — **not** a full-width bar (a first cut filled the row and read as one giant button). It has **no pill / fill at all** (a hover-only `hoverFill` rounded rectangle was tried and read as a flat foreign box on the popover backdrop); the affordance is the gear’s: nothing at rest, and on hover — kept while the `NSMenu` is up — the provider caption and the `chevron.down` brighten from `ThemeColors.secondaryLabel` to `.primary`, so the header reads as a title until you reach for it. Clicking pops an **AppKit `NSMenu`** (`menu.popUp(positioning:at:in:)` anchored on an invisible `NSViewRepresentable` in the chip's `.background`; the anchor view is non-flipped, so the menu's top-left goes at `(0, -Spacing.tight)` — just *below* the chip's bottom edge; a positive y overlapped the chip). SwiftUI's `Menu` is deliberately not used: on macOS it sizes its label to the control's intrinsic width and clips the rest, and an overlaid transparent-label `Menu` has no hit area — both were tried. Face, left to right — three quiet elements, like a document title with a logo: **`ProviderBadge`** — the provider's **bare brand mark** drawn in its own colour (`ThemeColors.providerBadge(provider)`: Claude terracotta `(0.85, 0.47, 0.34)`, Codex **`Color.primary`** — white in dark mode, black in light, because OpenAI's own mark is monochrome and has no brand hue; it was a green `(0.06, 0.64, 0.50)` until 3.6.1, which is a colour OpenAI does not use, so its hover glow is now a soft white bloom where Claude's is orange. The terracotta is carried at `ThemeColors.providerTintOpacity` 0.78 — it is the only saturated colour in an otherwise monochrome popover, and at full strength it pulled the eye before the numbers did; the Codex tint is not softened, since it has no saturation to soften and a dimmed white reads as a disabled mark; every provider-tinted element draws from this one function, so mark, glow, live dot, card wash and chevron soften together) at `Layout.providerMarkSize` = 12pt — overview cards draw a larger `Layout.cardProviderMarkSize` = 14pt, since a card is a wider, quieter surface than a title row and at 12pt the logo read as an afterthought beside the headline percentage — centred in an 18pt (`Layout.providerBadgeSize`) slot **whatever the mark's own size**, so every text column stays aligned; **no filled tile behind it** (a tinted rounded square was the one saturated block in a monochrome header and made the chip read as a foreign control). The marks are the Claude starburst / OpenAI blossom bundled as SVG (`AIBattery/Resources/claude.svg`, `openai.svg`; Simple Icons, CC0), loaded once as a template `NSImage` via `AIProvider.markImage`; never the text glyph (renders badly in SwiftUI text), and `AIProvider.symbolName` survives only as the fallback if a resource fails to load — drawn at `markSize × Layout.fallbackSymbolRatio` so it tracks whichever mark size the badge was given, and stays under it because an SF Symbol carries internal padding the SVGs do not. **Hover (`ProviderBadge`, `Views/Components/ProviderBadge.swift`): the mark lifts and glows, then does what its own shape asks for.** Shared by both: a spring lift via `MotionConstants.markLift(reduceMotion:motion:)` and a glow in the provider's colour (`ThemeColors.markGlowOpacity` 0.2 at `Layout.markGlowRadius` 5 — weaker than the chevron's 0.3 because the mark is a dense shape, not a thin glyph, so full strength spills into a halo). The glow rides the same spring as the scale, so it overshoots with the logo rather than fading in flatly behind it. The gesture then splits on `AIProvider.markHoverMotion`, because one gesture flattered only one mark. **Claude is `.bloom`** — it *springs*. A deliberately **under-damped** spring (`response: 0.45, dampingFraction: 0.3`, first overshoot ≈ 37% of the travel) carries it to `Layout.markBloomScale` (1.35): the mark sails past roughly 1.48, snaps back under, and wobbles onto its target. The target is larger than the turn's for a reason beyond size — **a spring can only be as rubbery as the distance it covers**, and at 1.18 there was too little travel for the overshoot to register at all. **Codex is `.turn`** — its knot is one woven loop with no ends, so a turn traces the form: a well-damped spring (`0.75 / 0.7`) to `Layout.markHoverScale` (1.18), with the rotation carrying the movement, plus a sixth of a revolution (`ProviderBadge.hoverRotationDegrees` = 60) over `MotionConstants.markSpin` (1.6s easeInOut), about 40° a second. **A sixth on purpose**: the knot is six identical strands around its centre (`ProviderBadge.markSymmetryDegrees` = 60), so a 60° turn lands on the pixels it started from. Nothing unwinds the angle on hover-out, so an angle that is not a multiple of 60° would leave the mark resting visibly rotated; a test renders the bundled mark at 0° and 60° and compares them, with 30° as the control that must differ. Until 3.5.0 it was a whole revolution over the same 1.6s, which read as the mark spinning rather than turning. Each turn resets the angle unanimated first, then animates forward (the `RefreshButton` idiom), so it never accumulates unbounded; at a multiple of 60° the reset is invisible. The turn's lift stays inside the 18pt slot; **the bloom's does not, and must not** — constraining it to the slot is precisely what left too little travel. The real bound is the gap to the identity beside it (`accountChipSpacing`), which a test pins at both mark sizes. **Three rejected attempts, recorded so they are not retried.** Rotating the sunburst read as a *wobble* — its rays are uneven, so a rotation has no symmetry to trace. An expanding ghost copy read as a *smudge* — behind an opaque logo it is hidden for most of its travel, and what escapes is a faint second starburst between the real rays. And a hand-shaped curve (scale as `f(position)` with `position` animated 0→1) **silently does nothing**: SwiftUI interpolates a modifier's value between its old and new state and does not re-evaluate `body` per frame, so only `f(0)` and `f(1)` are ever sampled — and a pulse, which must return to its start value, therefore animates from one number to the identical number. Anything rubbery has to come from the animation's own physics. `isHovered:` lets a parent drive it from a **bigger target than the 12pt mark** — the chip passes its own hover, and an overview card passes the card's, which is what makes the effect findable; `nil` (default) self-tracks, which is right in a Settings row where the badge stands alone. Under **Reduce Motion** the mark neither moves nor scales and only the glow cross-fades (`.easeOut(0.45)`), so the hover stays legible without movement. The mark is `accessibilityHidden` because the accessibility label carries the provider · **identity** (`Typography.accountTitle` = 12pt semibold — 11pt subheadline read cramped, 13pt body made the header too big; the air comes from the gaps, not size — primary, `lineLimit(1)`, `.truncationMode(.middle)` so an email keeps its domain) — **no provider caption**: it doubled the mark and often the identity itself ("Claude  Claude Team") · **switcher glyph** `chevron.down` (`Typography.switcherChevron`, 8pt semibold, `Spacing.xsmall` = 3pt leading gap so it hugs the name — a wider gap left it floating between name and gear, and the up/down pop-up pair read as a separate widget) — the only hint that the title is a control: `ThemeColors.secondaryLabel` at rest, `.primary` on hover and while the menu is up, the same tone and weight as the gear; nothing else moves. `Layout.accountChipSpacing` (6pt) between mark and identity — paired with the 3pt name→chevron gap (8/3 read lopsided; 6/3 holds as one word-like cluster) — the `HStack` aligned on `.firstTextBaseline` with the mark and chevron offset by `Layout.capHeightBaselineOffset` (4.3pt) so all three centre on the capitals' optical centre rather than the 28pt row (the mark sat a hair high before); **no** inner horizontal padding (the mark sits flush with the section content edge below, and the dropped menu's left edge lines up with it). **The plan never appears in the chip** — it would truncate the identity at 275pt; it lives in the menu rows. With no active account the chip reads "Account". A `Spacer` separates the chip from the gear.
  - **Identity** = `AccountStore.identityLabel(for:providerIndex:maskEmail:)` — precedence: the user's alias (`displayName`, trimmed, non-empty) → `AccountStore.connectingLabel` ("Connecting…") for a pending record → the provider-discovered identity (`AccountRecord.discoveredIdentity`: Codex sign-in email from the id_token, Claude sign-in email from the OAuth profile with the workspace name as fallback), **masked by default** for emails (`AccountStore.maskedEmail`: `kyle@example.com` → `k•••@example.com`; non-emails untouched) → `"<Provider> N"` where N = `AccountStore.providerIndex(of:in:)` + 1, numbered **within the provider** (`Claude 1`, `Codex 1` — adding a Claude account never renumbers Codex). Masking is lifted by the Display toggle "Show account email" (`aibattery_showFullAccountIdentity`); an alias is always shown in full.
  - **Menu** (built from the pure, tested `AccountChipView.menuModel(accounts:activeId:maskEmail:) -> [MenuSection]`): one section per provider (always both) — native section header (`NSMenuItem.sectionHeader` on macOS 14+, a disabled item on 13) titled plain `"Claude"` / `"Codex"` (no glyph), rows = that provider's accounts in `displayOrdered` order, title `AccountStore.displayLabel(showsProviderGlyph: false, includePlan: true, maskEmail: !showFull)` — identity plus the plan suffix from `AccountStore.planLabel(for:)` — Codex "· Plus", "· Business", "· ChatGPT Team", "· API"; Claude "· Pro", "· Max 5×", "· Max 20×", "· Team", "· Enterprise"; none for an unknown plan — `state = .on` (checkmark) on the active row; clicking switches via `viewModel.switchAccount(to:)` inside `withAnimation(MotionConstants.standard)`. Pending rows stay selectable (they are the account the user just signed into). Each section ends with **"Add <Provider> Account…"** (`plus` symbol), **disabled** at the cap with the count appended ("Add Codex Account… (3 of 3)"). Sections are separated by a separator item; `autoenablesItems = false`.
  - Tooltip: the full glyph + identity + plan label. VoiceOver: one sentence from `AccountChipView.accessibilityDescription(for:providerIndex:isActive:maskEmail:)` — "Codex account, k•••@example.com, Business, selected"; hint "Opens the account menu to switch or add accounts".
- **Gear button**: `gearshape`, `Typography.headerGear` (12pt regular — `bodyLabel` rendered it visibly heavier than the chip chevron; both controls share one weight and one tone), hit target `accountChipHeight` square so it aligns with the chip; toggles Settings. Carries no update badge — an available update shows as the arrow beside it instead.
- **Update arrow** (`UpdateArrowButton`, header and overview footer, `ENABLE_VERSION_CHECKER`, when `viewModel.availableUpdate` is non-nil): `arrow.up.circle` in `ThemeColors.updateAvailable`, `Typography.headerGear`, `Layout.accountChipHeight` square hit target, same glow treatment as the back chevron (`ThemeColors.chevronGlowOpacity`, `Layout.glowRadius`), **static**: it breathed until 3.6.1, but a SwiftUI `repeatForever` re-lays out the whole popover every frame (about a core while open), and the colour plus glow already make it noticeable. Appears/disappears with `MotionConstants.expandTransition`. Click runs `AboutSection.installUpdate` (Sparkle when ready, else opens the GitHub release page); right-click opens a context menu with "Release notes" and "Check for Updates". Help text "vX.Y.Z available — click to update"; accessibility label "Update available, version X.Y.Z". Replaces the old dismissible banner and the gear's update badge — there is nothing to dismiss, since the arrow itself is the only indicator and it simply disappears once the update is installed.
- HStack alignment `.center`, `Spacing.inner` gaps; padding H 16 (`Spacing.sectionHorizontal`), V 8 (`Spacing.section`).

### ❶b Settings (`SettingsRow` — private struct, decomposed into sub-views)

Below the account-name rows: one `LinkActionButton` per provider with room — "Add Claude Account…" / "Add Codex Account…" (each gated on `canAddAccount(provider:)`), **stacked** one per line (side by side at 275pt each label wrapped to two lines) The per-provider cap (3) is in each link's tooltip; a caption line under them ("Up to 3 accounts per provider.") was removed in 3.6.1 as standing text nobody needs twice. Every account row ends in a remove control (`xmark.circle`, "Remove {identity}", signs out and removes) — **including the last account**: this is the only place an account is signed out, since the footer has no Logout. It takes **two clicks**: the first arms it (`xmark.circle.fill` in `ThemeColors.danger`, tooltip "Click again to remove {identity}") for `MotionConstants.removeConfirmNs` (3 s), the second removes — one click was too easy beside a text field, with no undo. `onAddAccount: (AIProvider) -> Void`.

Collapsible panel toggled by gear icon. Decomposed into sub-views so each `@AppStorage` toggle only redraws its own section.

**Parent `SettingsRow`**: holds `viewModel`, `accountStore`, `onAddAccount` closure. Contains account name rows (depend on `accountStore`) and delegates sections to child views. Account rows iterate `AccountStore.displayOrdered(accounts)` with the **same per-provider numbering as the header chip menu** (`AccountStore.providerIndex(of:in:)`). The label column reads **"Accounts"** on the first row only and is blank below — there is no "Active" / "Account" / "Name" per-row label any more (with the badge present those read as field names; the badge says which provider a row is and the header chip says which is active). In a mixed-provider setup each row shows the same `ProviderBadge` as the header (bare brand mark in the provider colour, `.help("<Provider> account")`, accessibility label "<Provider> account") before the text field — never the text glyph. The field's placeholder is the row's identity **without the alias and unmasked** (`displayLabel` of the record with `displayName = nil`, `showsProviderGlyph: false, includePlan: true, maskEmail: false` — e.g. `kyle@example.com · Business`, `Ringier Engineering · Team`, or `Codex 2 · API`): Settings is where the user confirms *which* account they are naming, so nothing is hidden there. The remove button's help / accessibility label is "Remove <label>" using the full glyph + plan identity. Subtle dividers (`StyledDivider`) separate account names, refresh, display, alerts, startup and About sub-sections.

**`RefreshSettingsSection`** (owns `refreshInterval`):
- **Refresh**: Slider (30–300s, step 30) → `aibattery_refreshInterval`
  - Calls `viewModel.updatePollingInterval()` on change
  - Marks: 30s, 1m, 2m, 3m, 4m, 5m
  - Tooltip on the slider row, not a visible caption (it was two lines of reference text under the slider until 3.6.1) — `RefreshSettingsSection.pollCostHint(provider:apiKeyAccount:)`, the real per-poll cost for the active account: Claude `"~3 tokens/poll · API data kept until next update"`; Codex ChatGPT `"Reads OpenAI's usage endpoint · no tokens spent · data kept until next update"`; Codex API key `"~16 output tokens/poll, billed at API rates · data kept until next update"`

**`DisplaySettingsSection`** (owns `idleSessionMinutes`, `colorblindMode`, `showAllAccountsInMenuBar`):
- **Hide idle**: Slider (1–6, step 1) → `aibattery_idleSessionMinutes` (30/60/120/240/480 minutes, 0 = Never). Row label is "Hide idle".
  - Display: `"30m"`, `"1h"`, `"2h"`, `"4h"`, `"8h"`, or `"∞"` (Never)
  - Slider positions: 30m, 1h, 2h, 4h, 8h, ∞ (left to right)
  - `.help()` tooltip on hover (no inline hint text)
- **Display**: `SettingsToggle`s (`Views/Components/SettingsToggle.swift`) — a mini system switch followed by its label, used for every on/off row in Settings. A switch, not a checkbox: the stock checkbox drew as a dark square heavier than the label beside it. The switch leads so the labels share one x; the native `Toggle` keeps the label for VoiceOver, and clicking the text toggles
  - "Colorblind" → `aibattery_colorblindMode`. The palette is ORed with the system setting: `ThemeColors.resolveColorblind()` returns true for this toggle **or** `NSWorkspace.accessibilityDisplayShouldDifferentiateWithoutColor`, so someone who already set it system-wide gets the safe palette without finding this toggle.
  - "All accounts in menu bar" → `aibattery_showAllAccountsInMenuBar` (second Display row; `.help()`: shows every connected account's usage, e.g. `42% | 23%`; an account at its limit shows its reset countdown in its own slot, and the star color follows the worst account)
  - "Show account email" → `aibattery_showFullAccountIdentity` (third Display row, default off; `.help()` explains the `k•••@domain` masking and that aliases are always shown in full). Only affects the header chip and its menu — Settings placeholders are always unmasked. On, an unaliased discovered email is unmasked wherever it appears, **and** the chip menu rows (plus the chip tooltip and its VoiceOver description) append the identity an alias is covering — `API Rates (you@example.com) · Business`, via `AccountStore.hiddenIdentity`. The overview card draws it on a line of its own under the gauges (`AccountCard.hiddenIdentity`); the card's *name* and the chip *face* are deliberately left alone, since at 275pt an appended address truncated mid-domain and read worse than the alias by itself. **Claude accounts are included**: the sign-in email comes from the OAuth profile (`ClaudePlanFetcher`, same request as the plan) — no Anthropic usage endpoint carries one, which is why a Claude account used to show a workspace name at best and nothing at all when the usage payload named no workspace. The row is **always shown**: it was briefly gated on "some account has a maskable email", which removed the only setting that controls how accounts are identified from Settings entirely — a setting you cannot find reads as a missing feature, which is worse than one that is a no-op for an account you have named.

**`AlertSettingsSection`** (owns `alertStatus`, `alertRateLimit`, `rateLimitThreshold`):
- **Alerts row**: "Status" toggle + "Rate Limit" toggle + "Test" button (when Status enabled)
  - Status: notifies on any of the 5 tracked status page components of the active provider's feed
  - Test: `NotificationManager.testAlerts(components:)` with the **active provider's** components (`StatusChecker.shared(for:).config.knownComponents`) — a Codex user sees "Codex API is down", not "claude.ai is down"
  - Rate Limit: threshold slider (60/70/80/90%, step 10, default 80%) appears below when enabled

**`LaunchAtLoginSection`** (owns `launchAtLogin`):
- **Startup**: "Launch at Login" toggle → `aibattery_launchAtLogin`

**`AboutSection`** (`Settings/AboutSection.swift`, takes `@ObservedObject viewModel` for `availableUpdate`): last Settings sub-section.
- Row 1 — "About" label column, `sparkle` symbol (hidden from VoiceOver), **"AI Battery"** (`Typography.caption` semibold), `vX.Y.Z` (`Typography.monoCaption`, secondary, selectable; `VersionChecker.currentAppVersion`). Combined accessibility label "AI Battery version X.Y.Z".
- Row 2 — `LinkActionButton`s: one button, mapped by `AboutSection.updateAction(for:checking:)` from `viewModel.availableUpdate` + `checking` — **"Check for Updates"** (`arrow.triangle.2.circlepath`, default `ThemeColors.action` tint) idle; **"Checking…"** (same icon, disabled) while `VersionChecker.shared.forceCheckForUpdate()` runs (result written to `viewModel.availableUpdate` under `withAnimation(MotionConstants.standard)`); **"Install vX.Y.Z"** (`arrow.up.circle`, highlighted — tint `ThemeColors.updateAvailable` (yellow) → `AboutSection.installUpdate`) once an update is known. Then **"Release notes"** (`arrow.up.right` → `AboutSection.releasesURL`, always default tint), on its own line below (side by side "Check for Updates" wrapped to two lines), sharing that line with **"License"** (`arrow.up.right` → `AboutSection.licenseURL`, the NOTICE file), `Spacing.authGap` apart.
- **No legal-notice text.** The "License" link is the notice: GPL v3 section 0 accepts a prominent item that shows the Appropriate Legal Notices, and it opens `NOTICE` (copyright, no warranty, the licence, the 7(b) attribution). Until 3.6.1 a three-line "© 2026 KyleNesium. Free software under the GNU GPL v3, with no warranty." sat under the links and repeated what the link opens.
- "Up to date" confirmation (`checkmark.circle.fill`, `ThemeColors.success`, `Typography.tinyLabel`) below for `MotionConstants.updateCheckMessageNs`, then fades.
- `ENABLE_SPARKLE` **"Update failed"** strip (`exclamationmark.triangle.fill` in `ThemeColors.danger`, "Download" → `AboutSection.latestReleaseURL`, ✕ → `SparkleUpdateService.shared.clearError()`, `.help(sparkleError)`) — operational state lives next to the update controls, not in the header.
  - Syncs with `SMAppService.mainApp.status` on appear

**`sliderMarks()`**: internal file-level helper in `RefreshSettingsSection.swift` for generating slider tick marks (shared by sections).

**Animations**:
- Settings toggle: `withAnimation(MotionConstants.standard)` — `.easeOut(duration: 0.15)`
- Metric mode changes: `.animation(MotionConstants.snappy, value: metricModeRaw)` — `.easeOut(duration: 0.1)`, scoped to ForEach block only, not entire VStack
- Account switch: `withAnimation(MotionConstants.standard)` — `.easeOut(duration: 0.15)`

### Panel Visibility Safety (PG-01)

Popover animations require user interaction (`withAnimation` blocks) or view-lifecycle events, so a hidden panel triggers none of them. **However, `orderOut` does NOT remove the hosting view from the hierarchy** — `.onDisappear` never fires, and the hidden SwiftUI tree keeps re-evaluating (body + layout passes) on every `@Published` change; a 12s `sample` profile (2026-07-01) caught `StackLayout`/`sizeThatFits`/`NSHostingView.layout` churn with the panel closed. Mitigation: the heavy sections (Projects/Insights incl. Swift Charts) are gated on `DeferredRenderState.hasAppeared`, which is **disarmed on `.panelDidDismiss`** (via `resetTransientPopoverState`) and re-armed one run-loop after `.panelDidShow` (every real open posts it; `onAppear` deliberately does NOT arm — it fires at setup when the hosting view attaches, and would race the launch pre-warm's `orderOut`, potentially leaving the heavy sections armed on a never-opened panel) — so the hidden tree collapses to the cheap core sections. `MarqueeText` explicitly calls `cancelAndStop()` in `.onDisappear` **and on `.panelDidDismiss`** (restarting on `.panelDidShow`) — `onDisappear` never fires for a hidden panel, so without the notification its scroll→pause→scroll chain cycled on the main queue for the whole length of an incident. Periodic footer/overview clocks go through `PanelPeriodicView`, a `TimelineView(.periodic)` that ticks only while the panel is on screen and renders its content once, with the current date, while it is hidden. The only AppKit-layer timers (`StatusBarManager` countdown ticker and the one-shot 30s sparkle end-timer) are not popover animations.

Values propagate to header + menu bar immediately via `@AppStorage` (settings) and `@Published` (account names).

Padding: H 16, V 8

### Collapsible Sections

Context, Projects, and Insights sections use `CollapsibleSectionHeader(title:collapsed:tooltip:)` — a shared view with rotating chevron (`chevron.right`, `Typography.chevronIcon` = 9pt bold), bold title, and VoiceOver labels. Collapsed state persists via `@AppStorage` per section (`contextCollapsed`, `projectsCollapsed`, `activityCollapsed` — there is no standalone Tokens section; it was merged into Insights and `tokensCollapsed` removed in v1.9.0). When collapsed, the header row shows with summary value on the right: Projects shows total tokens + cost, Insights shows vs-yesterday trend. No contextual hints (model names, project counts) in collapsed state. Collapse/expand animates with `MotionConstants.standard` (`.easeOut(duration: 0.15)`).

### Gate Views (`ProjectUsageGate`, `InsightsGate`)

Gate views check data availability and render the section + divider. Sections own their own collapsed `@AppStorage`.

- **`ProjectUsageGate`**: renders `ProjectUsageSection` + `Divider` when `snapshot.projectTokens` is non-empty.
- **`InsightsGate`**: renders `InsightsView` + `Divider` when activity data or token data is available.

### Metric Toggle (`MetricToggleView`)

Single HStack (no container fill, no divider): auto mode button (left) + custom tab buttons (equal-width, ForEach over `MetricMode.allCases`).

**Custom tab bar**: 3 tab buttons using `MetricMode.shortLabel` — `"5 Hour"`, `"7 Day"`, `"Context"`. Single stable `pickerBinding` routes auto/manual mode internally (avoids SwiftUI AttributeGraph crash from swapping Binding instances). Auto mode syncs picker selection to the auto-resolved mode via this binding.
- **Selected tab**: `.primary` text, `Typography.caption` font, `ThemeColors.surfaceLevel2` background pill (cornerRadius `Layout.tabCornerRadius`) with a `ThemeColors.shadowColor` shadow (no border).
- **Unselected tab**: `ThemeColors.secondaryLabel` text, `Typography.caption` font, no background.
- **Hover** (unselected): `ThemeColors.hoverFill` background (cornerRadius `Layout.tabCornerRadius`).

**Auto mode button** ("A"): 20pt circle, `.system(size: 10, weight: .heavy, design: .rounded)`.
- **Active**: `ThemeColors.action` text, `ThemeColors.action.opacity(0.15)` fill, 1.5pt `ThemeColors.action` stroke at 0.6 opacity, action shadow (radius 4pt, 0.5 opacity). Static styling — no pulse animation. Controlled by the `autoMetricMode` boolean.
- **Hover** (inactive): `.secondary` text, `ThemeColors.hoverFill` background, `.secondary.opacity(0.4)` stroke.
- **Inactive**: `.secondary.opacity(0.5)` text, no fill, `.secondary.opacity(0.2)` stroke, no shadow.
- Tab buttons stay **enabled and undimmed** while auto mode is active: clicking one turns auto mode off and selects that tab (the `autoMetricMode` write happens before the `metricMode` write, since the pickerBinding setter guards on a flag that may not have propagated yet). Nothing is disabled.
- **Keyboard**: keys `1` / `2` / `3` select 5-Hour / 7-Day / Context (`UsagePopoverView`). On the collapsed Codex kinds (Credits, API Limits — `CodexDisplayKind != .windows`) there is no second window tab, so `2` selects the single budget tab (`.fiveHour`) instead of a hidden mode; the tab bar's help text reads "Select primary metric (keys: 1, 2, 3)" ("Auto mode is choosing — select a tab to pick manually (keys: 1, 2, 3)" under auto mode).
- **Auto highlight**: when auto mode is active, the tab selection syncs to the auto-resolved mode via the single pickerBinding and that tab carries the full selected styling (pill, shadow, `.primary` text) — it is the tab the sections below lead with, and the lit "A" already says who chose it. The selected tab exposes the `.isSelected` accessibility trait in both modes.
- **Section order follows the highlight**: `UsagePopoverView.orderedModes` is derived per render from the same resolved mode (`MetricMode.orderedModes(current:)`), so an auto-mode escalation reorders the sections together with the tab; it is never cached on the stored preference alone (v3.1.1 fix).
- **Behavior**: auto mode uses a **four-tier deterministic escalation ladder** via `snapshot.autoResolvedMode` (no urgency score, no interpolation): **Tier 1** throttled → the throttled rate-limit window (5h/7d by `representativeClaim`); **Tier 2** `max(5h, 7d) >= 80%` (`rateLimitEscalationThreshold`) → the higher-consumed rate-limit window; **Tier 3** active session AND context health `>= 60%` (`contextEscalationThreshold`) → context health; **Tier 4** default → binding (highest-consumed) rate-limit window. A 10pp hysteresis de-escalation band (`UsageViewModel`) holds the prior mode until the metric drops that far below its threshold; upward escalation and throttle bypass hysteresis. Applied in both popover and menu bar label.

Padding: outer H 16, V 6 (`Spacing.gap`)
Spacing: auto mode button has 8pt trailing padding (`Spacing.section`); tab buttons spaced 4pt (`Spacing.small`)

### MarqueeText (`Views/MarqueeText.swift`)

News-ticker style scrolling text view. Supports single or multiple texts.

- **Single text**: if text fits container, displays statically. If wider, scrolls left then right (bouncing) at 30pt/s with a 0.5s pause (`MotionConstants.marqueePauseSeconds`) at each end.
- **Multiple texts**: scrolls current text left (if needed), then cross-fades (0.3s out → swap → 0.3s in) to the next text. Non-scrolling texts hold for 3s before advancing. Cycles endlessly.
- Container: `GeometryReader` + `.clipped()`, 14pt height.
- Text measured via background `GeometryReader`, re-measured on index change via `.id(currentIndex)` and on geometry width change via `.onChange(of:)`.

### ❷ Rate Limit Bars (`Views/UsageBarsSection.swift`)

`FiveHourBarSection` + `SevenDayBarSection`, each wrapping a shared `UsageBar` view.

Each bar:
- **Label row**: label (.subheadline.bold()) + `"binding"` badge if active constraint (`Typography.badgeLabel` = .system 10pt medium, .tertiary, rounded background) + throttle warning icon + token total (monoCaption, `ThemeColors.tertiaryLabel`, tokenColumn-width trailing) + percentage (.headline, monospaced, semibold)
  - Token total shows tokens consumed in the active rate limit window, aligned to the window boundary via `resetsAt`. Uses `fiveHourWindowTokens(resetsAt:)` / `sevenDayWindowTokens(resetsAt:)` — sums only the buckets that lie **entirely** inside the window (`UsageSnapshot.firstInWindowBucket`, which rounds the remaining time up), so the count resets when the window resets and the bucket the window started inside contributes nothing. The 5-hour window uses the 15-minute buckets; the 7-day window uses `sevenDayTokenBuckets` (hourly), falling back to the day-keyed `dailyTokenTotals` only when a snapshot carries no buckets.
- **Progress bar** (`GaugeBar`): 6pt height (8pt until 3.6.1 — with capsule ends the taller bar read as a slab beside the text), track and fill both **capsules**. The fill carries a white top highlight (`ThemeColors.barHighlightOpacity` 0.22, fading to clear at the bottom) so it reads as a lit surface rather than a flat block; the bar colour, and what it says about the percentage, is unchanged. Background: `ThemeColors.trackFill` (black **0.30** light / white 0.1 dark — at the previous 0.14 every fill measured under 3:1 against its own track in light mode, so the used/remaining boundary failed WCAG non-text contrast; darkening the track fixes all four without touching the palette). Fill: color by percent.
- **Detail row**: left status + reset countdown on right
  - Normal: `"X% remaining"` (.caption2, secondaryLabel) + `"Resets in Xh Ym"` (.caption2, .tertiary)
  - Predictive: `"~Xh Ym to limit"` (.caption2, .caution) when `estimatedTimeToLimit` available (utilization > 20%, estimate before reset)
  - Throttled: `"Throttled"` (.caption2, .danger) — shown when per-window status is `"throttled"` OR overall `isThrottled` and window is at 100%
  - **Reset expired, API still shows usage** (percent ≥ 1): `"Resetting…"` (.caption2, .caution) — waiting for API confirmation
  - **Reset confirmed** (expired + percent < 1): sparkles icon + `"Reset"` (.caption2, .green) — celebration state

Reset time format: `>24h` → "in Xd Yh", `1-24h` → "in Xh Ym", `1-59m` → "in Xm", `<60s` → "in Xs" (seconds countdown). Expired with usage still showing → `"Resetting…"`; expired and confirmed (percent < 1) → green `"Reset"`.

Padding: H 16, V 8

### ❸ Context Health (`Views/TokenHealthSection.swift`)

Takes `sessions: [TokenHealthStatus]` array (top 5 by highest context usage). Backward-compat `init(health:onRefresh:)` for single session.

- **Header row**: `"Context"` (.subheadline.bold) + session toggle + health badge. No refresh of its own: the footer's ↻ refreshes everything, and a second one here read as a context-only refresh.
- **Session info** (two lines below header, .caption2, .tertiary):
  - Line 1: `projectName · gitBranch · sessionId[:8]` — project, branch, and 8-char session ID prefix (`.copyable()`) for cross-referencing
  - Line 2: `duration · lastActivity · velocity` — e.g. "2h 15m · Today 14:32 · 1.2K/min"
  - Falls back to `"Latest session"` if no metadata on line 1
- **Session toggle** (if multiple sessions): `< 1/3 >` `ChevronButton` components
  - `@State selectedIndex` tracks current session (position 1 = highest context usage)
  - `ChevronButton`: 22pt square hit target, `chevron.left`/`chevron.right` icons at 9pt bold, 4pt corner radius background with press highlight (`ThemeColors.hoverFill`), `.plain` button style. Disabled state uses 0.25 opacity (`disabledDeepOpacity`); enabled uses 0.6 opacity (`enabledControlOpacity`).
  - Left/right chevrons with `MotionConstants.snappy` animation (`.easeOut(duration: 0.1)`)
  - Counter: monospaced caption2, e.g. `"1/3"`
- **Swipe gesture**: `DragGesture(minimumDistance: 20)` on main VStack — horizontal drag >50pt or fast flick (velocity >300pt/s) navigates prev/next session (same animation as chevron buttons)
- **Session-swap transition**: `.transition(.opacity)` on the session info container — plain cross-fade only. `.move(edge:)` is banned for the same panel-resize reason called out for the expand transition: the row's height varies by model-name length and band hint, so a horizontal slide collides with the NSPanel re-anchor and reads as panel jitter.
- **VoiceOver**: `.accessibilityAdjustableAction` on section — increment/decrement maps to next/previous session
- **Stale session badge** (if lastActivity > 30 min and band != .green): amber dot (6pt) + `"Idle Xm"` (.caption2, .orange)
- **Expanded tooltip**: `.help()` on session info label with full details — session ID, model, context window, all timestamps, all token counts, warnings
- **Copy details**: right-click context menu (`.contextMenu`) with a `"Copy Session Details"` button — copies full session details (exact token counts, model, project, branch, warnings) via `SessionInfoFormatter.copyableDetails(for:)`. (No inline `doc.on.clipboard` button.)
- **Health badge**: 8pt colored circle + percentage in `Typography.monoValue` (monospaced headline semibold)
- **Gauge bar**: same style as usage bars (`GaugeBar`, 6pt capsule), width proportional to usagePercentage
- **Detail row**: `"~{remaining} of {usableWindow} usable"` (.caption, ThemeColors.secondaryLabel) + `"{turnCount} turns · {modelName}[ · {effort}][ · {NN}% thinking|reasoning]"` (.caption2, ThemeColors.tertiaryLabel) via `TokenHealthSection.detailTrailingText(turnCount:model:effort:reasoningShare:reasoningTokens:)` — effort (`health.effortLabel`) and the share segment are each appended only when present/non-zero, so a session with neither reproduces the legacy `"{turnCount} turns · {modelName}"` text exactly. The vocabulary word is `ReasoningVocabulary.label(forModel:)` — `"thinking"` for Claude models, `"reasoning"` otherwise (Codex). `.help()` on the trailing text is built by `TokenHealthSection.detailHelpText(model:effort:reasoningTokens:)`, which explains effort and the reasoning/thinking share independently rather than gating on reasoning tokens alone: base sentence `"Conversation turns and model for this session"`; if `effort` is present, append `" · Fast mode"` (Claude models, `claude-` prefix) or `" · Reasoning effort configured for this session"` (Codex); if `reasoningTokens > 0`, append `" · Share of this session's output tokens spent on \(ReasoningVocabulary.label(forModel:))"`. Each clause appears independently of the other, so a Codex "xhigh" session with no reasoning tokens still explains the effort, and a session with reasoning tokens but no effort still explains the share. The combined accessibility label on the row embeds the trailing text (`detailTrailingText`) instead of re-deriving turns/model separately. The trailing `Text` has `.lineLimit(1)` + `.truncationMode(.tail)` — the row is an `HStack` at the fixed 275 pt popover width, and the effort/share segments can otherwise push it to wrap onto a second line.
  - Percentage and remaining are relative to the usable window, which currently equals the full context window (`usableContextRatio = 1.0`)
  - 100% = Claude Code is about to auto-compact
- **Warnings**: triangle icon + message. Strong = filled triangle, red. Mild = outline triangle, orange.
- **Suggested action**: (.caption2, red or orange based on band). Its tooltip carries the safe minimum, `"Keep above ~{20% of usable} tokens for best quality"`. That used to be a line of its own, `"(keep above ~32K for best quality)"`, which restated the action in brackets one line above it.
- **Session info lines**: line 2 (duration · last active · velocity) and the session-id prefix on line 1 copy with `bleed: .leading` — line 2 starts on the section edge, and the id sits one " · " after the project and branch rather than a double gap.

Padding: H 16, V 8

### ❷a Codex Credits Bar (`Views/CreditBudgetSection.swift`)

Codex-native replacement for **both** rate-limit bars when `snapshot.rateLimits?.creditBudget != nil` (Business / Enterprise spend-control plans). Rendered in the `.fiveHour` slot; the `.sevenDay` slot renders nothing.

- **Label row**: `"Credits"` (.sectionHeader; tooltip: % used, `used of limit credits`, plan, reset time, source) + optional `unlimited` badge + danger triangle when throttled; trailing `"{used} / {limit}"` (`CodexCreditBudget.formatCredits`, .monoCaption, tertiaryLabel, copyable) then `"{percent}%"` (.monoValue, copyable, `bleed: .trailing`) — the amount in the slot and type the window bars use for their token total, so every bar's header ends on its bold percent. (It used to follow the percent at the same size, which put two large numbers side by side and the percent off the edge every other bar keeps.) The tooltip's "Plan: …" line is `CreditBudgetSection.planLine(limitName:planType:)`: the reported `limit_name` when present (e.g. a workspace's named spend cap, "Plan: Engineering monthly cap"), else the bare `planType` ("Plan: business"), else the line is omitted.
- **Gauge bar**: shared `GaugeRow`, colored via `ThemeColors.barColor`. Its footer ticks through `PanelPeriodicView` (only while the panel is on screen), and it takes an `accessibilityHint` so the tooltip-only detail — reset time, plan, provenance — reaches VoiceOver, which `.help()` never does
- **Footer**: `"{remaining} remaining"` (or "Budget reached" / "No credits left" in danger) + `"Resets in …"` countdown. When confirmed and not throttled/uncapped/at-limit, `"{remaining} remaining"` gives way to `"~{duration} to limit"` (.tinyLabel, `ThemeColors.caution`, copyable, help "Estimated time until the credit cap at the pace observed this period") once `CodexCreditBudget.estimatedTimeToExhaustion(now:)` has a value — same `confirmed` gate as the windowed bars' predictive estimate, never shown on unconfirmed/spiky data.
- **Uncapped plan** (`budget.isUncapped` — no windows, no individual spend cap): the badge reads `no cap`, the trailing value is a single `"—"` (help "No individual spend cap on this plan") instead of `0% · 0 / 0`, the footer says "No spend cap on this plan", the accessibility value is "No spend cap", and the header tooltip opens with "Codex credits: this plan has no individual spend cap, so there is nothing to meter". A depleted `credits` flag still wins ("No credits left" — one verb per state: a limit is *reached*, and credits either remain or do not).
- Alarm gating identical to `UsageBar.AlarmState` (confirmed data only)
- The metric toggle shows **Credits | Context** (`MetricMode.pickerModes`); a stored `.sevenDay` selection highlights the Credits tab. Menu bar shows the credit % in either rate-limit mode; a throttled countdown is prefixed `CR`.

### ❷a′ Codex API-key accounts (`Views/StandardLimitsSection.swift`, `provider: .codex`)

`CodexDisplayKind.apiLimits`: the `.fiveHour` slot renders `StandardLimitsSection` with the banner "OpenAI API limits (per minute, pay-per-token)" — Requests and Tokens bars from `x-ratelimit-*`; the `.sevenDay` slot renders nothing; until the first probe returns headers (`standardLimits == nil`) the slot shows `AwaitingAPILimitsSection` — a small spinner and "Waiting for the first API-limit probe…" in `Typography.caption` / `ThemeColors.secondaryLabel` (the tab is selected from the account type alone, so without it the user saw a highlighted tab over blank space); the toggle reads **API Limits | Context**; the menu bar % is the **tighter** of the per-minute request / token utilisations (`StandardRateLimits.peakPercent`). API-key accounts are **included in the multi-account menu bar** since v3.1.0 (`AccountStore.multiAccountDisplayIDs`): the fan-out carries their per-minute limits as `AccountReading.apiLimits` and their slot shows `peakPercent`. Cost rows in Projects and Insights drop the "~" (`snapshot.costIsBilled`) because they are a real bill at API rates. Footer Usage link → `platform.openai.com/usage`.

### ❷a″ Subscription credits balance (`CreditBalanceRow` in `Views/UsageBarsSection.swift`)

Windowed Codex plans that report `credits.balance` show a one-line row under the Weekly bar: `creditcard` icon + "Credits balance: 3.9K" (or "Credits: unlimited") + "used once limits are reached" (tertiary).

### ❷b Local Estimate Fallback (`Views/LocalEstimateSection.swift`)

Shown when Anthropic's 5h/7d rate limit data is unavailable (e.g., API header removal — see issue #141). **Claude only** — `isUsingLocalEstimate` is false for Codex snapshots, so a Codex account never shows plan-tier estimates. Renders one window (5h or 7d) based on the active metric mode, so the mode selector and auto-mode work identically to the API data path.

- **Label row**: `"{Window} Usage"` (.sectionHeader) — window label via `windowLabel(_:provider:)`: "5-Hour" for both providers; "7-Day" (Claude) / "Weekly" (Codex) from `snapshot.provider` + percentage (.monoValue, copyable) + token count with limit (`"X / Y"`, .monoValue, ThemeColors.secondaryLabel, copyable)
- **Gauge bar**: same style as rate limit bars (GaugeBar, 6pt capsule), colored by percent via `ThemeColors.barColor`
- **Remaining row**: `"~X remaining"` (.tinyLabel, ThemeColors.secondaryLabel) — `~` prefix when limit is estimated from plan tier
- **Limit sources**: calibrated from prior API headers (exact) or inferred from `PlanTier` (estimated). `limitSource` property distinguishes the two.
- Renders via `ForEach(orderedModes)` — same slot as `FiveHourBarSection`/`SevenDayBarSection`
- Condition: `snapshot.rateLimits == nil && snapshot.isUsingLocalEstimate`

Padding: H 16, V 8

### ❷c Standard Limits Fallback (`Views/StandardLimitsSection.swift`)

Last-resort fallback when both unified 5h/7d headers and local estimate are unavailable. Shows per-minute request and token limits from standard Anthropic API headers (`anthropic-ratelimit-*`).

- **Info banner**: info.circle icon (.tinyLabel, ThemeColors.tertiaryLabel) + `"Showing API rate limits (5h/7d usage unavailable)"` (.tinyLabel, ThemeColors.secondaryLabel)
- **Per-limit bar** (requests and/or tokens, via `StandardLimitBar`):
  - Label row: label (.sectionHeader) + warning triangle if exhausted + `"remaining/limit"` (.monoValue, copyable)
  - Gauge bar: same shared GaugeBar component
  - Detail row (TimelineView, 10s tick): remaining count (.tinyLabel, ThemeColors.secondaryLabel) or `"Limit reached"` (.tinyLabel, ThemeColors.danger) + reset countdown (.tinyLabel, ThemeColors.tertiaryLabel)
- Condition: `snapshot.rateLimits == nil && !snapshot.isUsingLocalEstimate && snapshot.standardLimits != nil`

Padding: H 16, V 8

### ❹ Projects (`Views/ProjectUsageSection.swift`)

The header carries a `BetaBadge` (`Typography.betaBadge` = 9pt mono regular, `tertiaryLabel` at `betaBadgeOpacity`) immediately after the title. **The badge is permanent, not a to-do** (decided 2026-10-31): the grouping itself is finished — `ProjectIdentityResolver` resolves symlinks and folds a git worktree into its parent repo — but two structural limits keep the totals indicative, and both are stated in the tooltip. (1) Local logs are machine-wide per provider, so a project's usage cannot be split per account; with more than one account the row covers all of them. (2) The CLIs prune their own session logs, so only sessions still on disk are counted. Deliberately the quietest label in the popover — smaller than a value badge and dimmed below the section title, so it qualifies the heading without competing with it; the caveat itself lives in the tooltip.

Per-project token breakdown from JSONL `cwd` field. Same visual pattern as Token Usage section but without per-token-type breakdown rows.

- Header: `"Projects"` (.subheadline.bold) + total (.subheadline, monospaced, semibold)
- **Sort toggle**: right-aligned button (directional arrow icon + label), cycles through 4 modes: tokens descending, cost descending, cost ascending, name alphabetical. Only shown when 2+ projects.
- Per-project row: numbered rank + project name (.caption) + cost (optional) + total tokens (.caption monospaced, ThemeColors.secondaryLabel) — no leading icon
- Project index: numbered rank (`1`, `2`, `3`, ...) in .caption2 monospaced, ThemeColors.tertiaryLabel, 14pt frame
- **Cost**: always visible. Uses `formatCompactCost` (drops cents for >= $1, e.g. "$18"), prefixed with `"~"`. Cost column: 46pt width (`Layout.costColumn`). Cost text uses ThemeColors.tertiaryLabel for visual separation from token values.
- **5-project limit**: shows top 5 by default. "Show more" expands to 10. "Show less" collapses. Controls row: "Show more"/"Show less" left (accent color) + sort button right — same line. State resets when section is collapsed.
- **Search filter**: appears when expanded. Filters projects by name. Magnifying glass icon + plain text field in subtle rounded background.
- Collapsed state: `@AppStorage("aibattery_projectsCollapsed")`
- Accessibility: combined label per row with project name and token total; the full project path is the row’s `.help()` tooltip **and** its accessibility hint (two checkouts can share a folder name, and `.help` never reaches VoiceOver)
- Column widths: cost 46pt (`Layout.costColumn`), tokens 42pt (`Layout.tokenColumn`)
- Data source: JSONL entries only (stats-cache lacks per-entry cwd). Entries with nil/empty cwd grouped as "Other".

Padding: H 16, V 8

### Click-to-Copy Behavior (`Views/CopyableText.swift`)

`CopyableModifier` ViewModifier applied via `.copyable(_ value:)` extension:
- Copies formatted display value to `NSPasteboard.general` on tap
- Hover feedback: pointer cursor (`NSCursor.pointingHand`) + subtle background highlight (`ThemeColors.copyableHoverFill`, black/white 0.10), inset `Spacing.xsmall` (3pt) around the text. On a row's **outer edge** the call site passes `bleed:` (`.copyable(_:bleed:)`): layout drops the inset on that edge and the highlight extends outward instead, so "96% remaining" / "Resets in 3h" and each bar's headline value sit exactly on the bar's edges, where the non-copyable "Throttled" / "Limit reached" already sat. Used on the usage, credit-budget, local-estimate and per-minute bar rows; adjacent pairs (tokens + percent) keep the inset on their facing edges Every section of the detail view shares one left and one right edge (`Spacing.sectionHorizontal`): the Context, Projects and Insights rows and values bleed like the bar sections do, and `CollapsibleSectionHeader` bleeds its hover wash leading so its chevron sits on that edge.
- Headline percentages (overview card worst % and per-bar %, usage bars, credit budget, Context) use `View.rollingDigits(_:)` (`Views/Components/RollingDigits.swift`): `.contentTransition(.numericText())` animated with `MotionConstants.smooth`, the same curve as the bar fill, so the number and its bar move together
- Brief clipboard icon overlay (`doc.on.clipboard.fill`, 9pt, ThemeColors.secondaryLabel, 1.5s duration via `MotionConstants.clipboardFeedbackNs`, `.scale.combined(with: .opacity)` transition, offset right of content)
- `.help` tooltip shows the value
- Applied to: usage percentages, token counts, health stats, insight summaries, cost values, session ID prefix

### ❺ Insights (`Views/ActivityChartView.swift` → `InsightsView`)

Unified section combining activity chart, API-equivalent cost breakdown, and cumulative stats. Positioned below Projects section.

- Header row: `"Insights"` (.subheadline.bold()) + `MiniTabs` (`Views/Components/MiniTabs.swift`, width 120): 5H | 7D | 12M in the metric tabs' style at `Typography.tinyLabel`, selected segment `surfaceLevel2` with the metric tabs' soft shadow. Not a stock segmented `Picker`: scaled to 80% it kept its full-size frame and overhung the section's right edge
- Toggle modes: `"5H"` (5-hour), `"7D"` (7-day), `"12M"` (12-month)
- **Mode persistence**: `@AppStorage("aibattery_chartMode")` — persists across popover close/reopen
- **Collapsed summary**: vs-yesterday change indicator (arrow + delta, colored) — inline right of header
- Empty state: centered VStack with `chart.line.flattrend.xyaxis` icon (14pt, .tertiary) + `"No activity in {mode} window"` (.caption2, .tertiary), 50pt height

Chart styling (all modes):
  - LineMark: `.orange`, 1.5pt stroke, catmullRom interpolation
  - AreaMark: orange gradient (0.3 → 0.1 opacity, top → bottom)
  - PointMark: `.orange`, symbolSize 12 (daily + monthly only; hourly skips for cleaner look)
  - `.chartPlotStyle { $0.background(.clear) }` (fixes white background)
  - Y-axis: `AxisMarks(position: .trailing, values: .automatic(desiredCount: 3))` with compact labels (`compactCount`: "2K", "3.2M") and `AxisTick` (0.5pt, tertiaryLabel)
  - Height: 50pt

X-axis per mode:
  - **5H**: 20 × 15-minute token buckets. X-axis shows clock times at offsets [0, 5, 10, 15, 19]. Domain 0...19. Font: `Typography.decorativeIcon` (9pt).
  - **7D**: Rolling 7-day window. Day abbreviation (`Typography.monoTiny` = 10pt monospaced) for all days including today
  - **12M**: Rolling 12-month window. 3-letter month (`"MMM"` → Jan, Feb, etc.), `Typography.monoTiny` (10pt monospaced)

Data per mode (cached per-mode with fingerprint — toggling back to a mode skips recomputation if underlying data unchanged):
  - **5H**: `fiveHourTokenBuckets` — 20 × 15-minute token buckets (all 4 token types)
  - **7D**: `dailyTokenTotals` last 7 days (rolling window) → daily token totals (all 4 types)
  - **12M**: `dailyTokenTotals` grouped by year-month (tokens, not messages — all three chart modes plot token counts), windowed to the rolling twelve months by `ActivityChartData.rollingTwelveMonthKeys`, which the trend row's total and peak share so the summary always agrees with the chart above it, summed, rolling 12-month window. Current month projected to full-month pace (`total * daysInMonth / dayOfMonth`) for fair comparison.

**Since caption** — rendered right after the chart (`switch mode { … }` block), in **every** mode, when `InsightsView.sinceCaption(provider:since:unattributed:mode:now:)` returns non-nil: `Text` in `Typography.monoTiny` / `ThemeColors.tertiaryLabel`, `.lineLimit(2)`, `.help("Codex has no lifetime cache: the charts are rebuilt from the Codex session logs on disk, and turns from Codex CLI versions that did not stamp the account are hidden while two or more ChatGPT accounts are signed in")`. Codex only (Claude → nil). Two independent clauses, joined with `" · "` when both apply:
  - **since** — **12-month chart only** (`mode == .monthly`) — while `snapshot.ledgerSince` is within the last 365 days (older than that, or nil `since` → nothing) — states `"since {mediumDate}"` (e.g. `"since Oct 12, 2026"`). Reconciles the 12M chart (rebuilt from rollouts still on disk, so it can show less than All Time) with the All-Time ledger figure (which also keeps what was scanned before rotation) so the two numbers stop looking like they disagree. Not shown under 5H/7D — those windows are too short for the reconciliation to be meaningful.
  - **unattributed** — in **every** mode, when `snapshot.unattributedTurnCount > 0`, passed from the call site — states `"N turn(s) from older Codex CLI versions not shown"` (singular "1 turn", plural otherwise). Says how many turns per-account attribution hid because the rollout carried no `creator_account_id` (only relevant with ≥2 ChatGPT-backed Codex accounts).

**Trend summary** (below chart, mode-aware, two rows of two stats each):

- **5H** — Row 1: vs-yesterday token change (↑/↓/→ + unsigned %, colored — `↓ 50% vs yesterday`, not `↓ -50%`: the arrow already says which way, so a sign beside it only restated it; above the cap the up label reads `>999%`) + tokens in 5h (compactCount). Row 2: throttle count today + peak hour.
- **7D** — Row 1: vs-last-week token change (%) + tokens in 7d (compactCount). Row 2: throttle count this week + peak day: the tallest of the seven plotted days, short name (`Peak: Sat`, `ActivityTrendComputation.sevenDayPeak`, ties to the earlier day, omitted when the week is empty).
- **12M** — Row 1: vs-last-month token change (projected, ±10% threshold) + 12-month total (compactCount). Row 2: throttle count this month + busiest month.

Throttle label: `"Throttled: N×"` (ThemeColors.caution, warning triangle) only when N > 0, with the peak trailing. With no throttles the label is not drawn and the peak takes the leading slot; with neither, row 2 is omitted. The copied text still carries `Throttled: 0`. Reads `UsageViewModel.throttleCount(days:)`.

All trend stats use `.caption` monospaced font with `ThemeColors.secondaryLabel`. Change indicators use accent colors. Entire trend block is `.copyable()` — builds a plain-text summary via `trendCopyText()` with bullet separators.

`.padding(.top, 4)`

**Cost breakdown** (below trend, separated by subtle divider):

Mode-aware per-model breakdown showing what the usage would cost on the pay-per-token API. Renders **per-model rows only** — there is no `"API Equivalent"` header text and no aggregated total-cost line.
- Per-model rows: display name (.caption) + `"▶"` if active (.green) + cost (.caption2 monospaced, `tertiaryLabel`, 46pt width = `Layout.costColumn`) + tokens (.caption monospaced, `secondaryLabel`, 42pt width) — the **same type as a Projects row**, so the two lists read as one style. On macOS `.caption2` is a medium weight; with the name at `.caption2` and no colour the model list rendered heavier and brighter than the Projects list above it. The three visible columns are unchanged — the 275pt popover width does not grow.
- Data source: `todayModelTokens` (5H), `weekModelTokens` (7D), `monthModelTokens` (12M) — JSONL entries filtered by time window
- Cost uses `formatCompactCost` (no cents) everywhere
- Copy text and accessibility label gain a trailing `" · NN% thinking|reasoning"` suffix when `model.reasoningShare` is non-nil and `model.reasoningTokens > 0` (`ReasoningVocabulary.label(forModel: model.id)` picks the word); omitted entirely otherwise. Not shown in the visible row — tooltip/copy/VoiceOver only.

**Insight rows** (below cost, separated by subtle divider):

Insight rows display cumulative stats using `insightRow(label:value:tooltip:)` helper:
- Label left (55pt fixed width, .caption, ThemeColors.secondaryLabel) + value right (.caption monospaced, .primary)
- Values have `.contentTransition(.numericText())` and `.copyable()` modifiers

| Row | Label | Value | Condition |
|-----|-------|-------|-----------|
| Period | `"Period"` | `"Nov 6 – Mar 16, 2026"` (date range) | `firstSessionDate` exists |
| Longest | `"Longest"` | `"{duration} · {messages} turns"` | `longestSessionDuration` exists & messages > 0 |
| All Time | `"All Time"` | `"{totalTokens} tokens · {totalSessions} sessions"` | Always (at bottom). Tooltip via `allTimeTooltip(for: snapshot.provider, since: snapshot.ledgerSince, unattributed: snapshot.unattributedTurnCount)` — Claude: "Cumulative tokens across all sessions" (ignores `since`/`unattributed`); Codex: states the figure is rebuilt from retained session logs kept as a ledger high-water mark (survives rotation, nothing before the first scan), appends `" — since {mediumDate}"` when `ledgerSince` is known (e.g. "— since Oct 12, 2026"), and appends `" · N turns from older Codex CLI versions not shown"` when `unattributedTurnCount > 0` |

Codex accounts have no stats-cache: `Period` starts at the earliest retained rollout, `Longest` hides (nil), tool-call counts are 0, and the cost breakdown uses `OpenAIModelPricing` with `GPT-…` display names.

Date range uses `DateFormatters.formatDateRange(from:to:)` — same year omits start year, cross-year includes both.

Padding: H 16, V 8

### ❻ Footer (`PopoverFooterView`)

**One row** (`HStack`, spacing `Spacing.gap` 6 — 10 until the ↻ joined it, which then clipped Quit at "Cached 59m"), `PopoverFooterView(provider:)` — the active account's provider (`.claude` default) drives both link targets:
1. **Usage**: chart.bar icon (`Typography.monoTiny`, 10pt) + "Usage" → opens `usageDashboardURL(for: provider)`: `claude.ai/settings/usage` (Claude) / `chatgpt.com/codex/settings/usage` (Codex)
2. **Status**: colored circle (6pt) + "Status" → opens `statusPageURL(systemStatus:provider:)` — the live status's own page URL, else the provider's default (`status.claude.com` / `status.openai.com`). Tooltip `statusTooltip(for:provider:otherAffectedServices:)`: the indicator in words ("All systems operational", "Degraded performance", …). Codex prefixes it with "Codex: " because its feed reads only the five Codex components, so an incident elsewhere on status.openai.com (a ChatGPT connector) leaves the dot green, and an unprefixed tooltip would contradict OpenAI's page. When other OpenAI services are degraded or down (`ClaudeSystemStatus.otherAffectedServices`) the Codex tooltip names up to three and counts the rest: "Codex: All systems operational. Also affected at OpenAI: Sora, Images, Realtime and 2 more." The dot colour still follows Codex only
3. _(Spacer)_
4. **Freshness**: `RefreshButton` (↻, refreshes the active account; help "Refresh (R)") then, at `Spacing.gap`, a spinner while `isLoading`, else just the elapsed time — the **same cluster as the overview footer**, so both faces refresh the same way. (Until 3.6.1 the detail footer had no refresh and the only visible one was a ↻ inside the expanded Context section, which refreshed everything, not just context; that one is gone.) The elapsed text is `"4m ago"` (`Typography.monoTiny`, `ThemeColors.tertiaryLabel`, one line, `fixedSize`), no "Updated" prefix: the tooltip ("Updated 4m ago (14:32:10)") and the accessibility label carry the word. `PanelPeriodicView(every: 10)` keeps it live while the panel is open. When `isShowingCachedData` it reads **"Cached 4m"** (no "ago": beside the ↻ the full phrase clipped Quit; tooltip and VoiceOver say "Cached 4m ago") in `ThemeColors.caution` — the word stays because that state must not rest on colour alone — and the tooltip explains why in the active source's terms — `PopoverFooterView.staleTooltip(source:lastFresh:)`: `.codexSessionLog` → "Showing the last reading from your Codex CLI session log — OpenAI's usage endpoint is unreachable. Last fresh: …"; `.codexUsageEndpoint` → "Showing cached values — OpenAI's usage endpoint is unreachable or backing off after an error. Last fresh: …"; any Claude source → "Rate limits may be stale — API is rate-limiting probes. Last fresh: …".
5. **Quit**: xmark.circle icon + "Quit" → terminates app (also via Cmd+Q)

**No Logout.** Until 3.6.1 it sat between Status and Quit (two-tap confirm), which made the row five items wide, pushed the timestamp onto a second line, and put a destructive action one slip from Quit. Removing an account lives in Settings, beside the account it removes — for the last account too.

The three links are `FooterLink`s: secondary at rest, primary and underlined on hover or keyboard focus (`@FocusState`), inner `HStack` `.fixedSize()`. **No trailing `arrow.up.right`** on Usage and Status (removed in 3.6.1): the underline says link, the tooltip says it opens the browser, and two arrows were a third of the row's ink.

**Second line — only when there is something to say** (mutually exclusive, incident first):
- **Active incidents** (if `incidentNames` non-empty): triangle icon + `MarqueeText(texts:, color: statusColor)` cycling through all active incidents with cross-fade transitions (color matches incident severity).
- **Fetch error** (`footerMessage`): caution triangle + the message (`tinyLabel`, secondary, copyable).

All text: .caption2, ThemeColors.secondaryLabel. Padding: H 16, V 8 (section).

Status colors: operational=green, degraded=yellow, partial=orange, major=red, maintenance=blue, unknown=gray. Non-operational dots overlay a small white SF Symbol inside the circle so severity is distinguishable without color (`exclamationmark` for degraded, `xmark` for partial/major outage, `wrench.adjustable` for maintenance). Operational and unknown stay plain dots. Symbol size scales off `Layout.dotSizeSmall * 0.72`.

### Sign-in (`Views/AuthView.swift`)

Parameterised by `provider: AIProvider` (title subtitle, copy, flow). On the **signed-out root** (`onToggleProvider != nil`, hidden while a browser sign-in is pending) a provider choice — **"Claude | Codex"** (`AIProvider.displayName`, no glyphs) drawn as `MiniTabs(prominent: true)` at `Layout.authProviderTabsWidth` 160pt, the metric tabs' own size and selected tile; accessibility label "Provider to sign in with". Until 3.6.1 it was a stock segmented `Picker`, the last native bezel in the popover — sits below the header divider and gives both providers equal billing; there is no footer "Sign in with X instead" link any more. The offered provider is persisted in `@AppStorage(UserDefaultsKeys.signedOutProvider)` (`PopoverContentView`) and follows the last account the user signed out of (or was signed out of), so a Codex-only user is never dropped onto the Claude sign-in. Toggling the picker resets the view's transient state (error message, pasted code, API-key field and input, any in-flight key-validation probe is cancelled) — the view keeps its identity across the toggle, so without this a Codex error ("rejected this API key", "port 1455 busy") would stay on screen describing the Claude sign-in. The add-account overlay already knows its provider and shows no picker. It closes when `OAuthManager.signInCompleted` fires, then calls `syncToActiveAccount()`; not when the account count grows, since a sign-in back into a kept account, or one replacing a signed-out account at the cap, adds no record.
- **Sign-out reason** (root only, not the add-account overlay): when `oauthManager.lastSignOutReason` is set — the app ended a sign-in because its refresh token was rejected (the account itself stays, as a sign-in card in the overview) — a caution line (`info.circle` + text, `Typography.tinyLabel`, `ThemeColors.caution`) explains it: "Your Claude session expired or was revoked — sign in again to continue." / "Your Codex (ChatGPT) session expired or was revoked — sign in again to continue." Cleared once any account authenticates.
- **Claude**: Sign In → browser → paste authorization code → Connect (unchanged).
- **No intro paragraph** under the Claude | Codex picker for either provider: the header subtitle ("Sign in with your Claude account" / "Sign in with your Codex (ChatGPT) account", add-account variants) already says it, and the paragraph repeated it in two more lines. The footer is a `FooterLink` on the right — "Quit" (`xmark.circle`, ⌘Q) or, when adding an account, "Cancel" (`chevron.backward`) — matching the popover footer.
- **Codex**: "Sign In with ChatGPT" → browser round-trip to a local callback (127.0.0.1:1455) → the account lands in `AccountStore` and the overlay auto-dismisses; no code to paste. While waiting: spinner + "Complete the sign-in in your browser…" + Cancel (releases the port, clears any error). Port busy → inline error "Couldn't start sign-in (port 1455 busy — is a Codex CLI login running?)". Errors speak for OpenAI (see `AuthError` in DATA_LAYER.md): a user-cancelled browser flow shows **nothing**; timeout / declined / malformed-redirect / token-endpoint failures each get their own copy, none of it mentioning Anthropic or an "authorization code".
- **Import Codex CLI login** (`LinkActionButton`, `square.and.arrow.down`): shown only when `~/.codex/auth.json` holds a login — ChatGPT mode or API-key mode. The availability check runs once in `.task` (off the render path), never inside `body`.
- **Use an OpenAI API key instead** (`LinkActionButton`, `key`): reveals a `SecureField("sk-…")` + "Connect" (+ a one-line pay-per-token explainer) and a **"Use ChatGPT sign-in instead"** back link (`arrow.uturn.backward`; hides the field, clears input and error). Connect runs the local shape check (`OAuthManager.looksLikeOpenAIAPIKey`) **before any network** — a malformed key fails instantly and offline with "That doesn't look like an OpenAI API key (expected sk-…)." — then the free `/v1/models` validation: `.invalid` (401) → "OpenAI rejected this API key. Check it at platform.openai.com/api-keys."; `.unknown` (offline, 403, 5xx) → the key is **added anyway** with the note "Couldn't verify the key right now (offline?). Added anyway — it's checked on the first refresh."; `.valid` → registered via `OAuthManager.registerCodexAPIKey` and the overlay auto-dismisses.

### Loading / Error / Empty States

- **Loading**: "Fetching usage data…" (caption, secondary) + a spinner at 0.5 scale in a `Layout.spinnerSize` frame, `Layout.stateHeightLoading` (40pt) tall
- **Error**: orange triangle + message + blue "Retry" button, 100pt height
- **Empty**: "No {Claude Code|Codex} data found" + "Usage appears here once you start a {tool} session." (wraps, never truncates), 80pt height — tool name follows the active provider
- **Error copy** (footer message): "Unable to reach Anthropic API…" / "Unable to reach OpenAI…" and "Start a Claude Code session…" / "Start a Codex session…" per provider. A Codex account whose endpoint call failed with nothing cached (`APIFetchResult.endpointUnavailable`) gets "Unable to reach OpenAI. Check your internet connection and try again." — never the first-run "Start a Codex session" prompt.

### Tutorial copy
Step 1 follows the active account's quota shape (`TutorialOverlay(hasData:kind:)`, `rateLimitStep(kind:)`): `.windows` → **Rate Limits** "The 5-hour and 7-day (Weekly for Codex) bars show your current usage against your provider's sliding window limits. The "binding" badge marks whichever window is constraining you." (`chart.bar.fill`); `.credits` → **Credits** "The Credits bar shows how much of this period's spend budget your workspace has used, with the remaining credits and when the budget resets." (`creditcard.fill`); `.apiLimits` → **API Limits** "The Requests and Tokens bars show OpenAI's per-minute limits for your API key. Costs below are your real bill at API rates." (`key.fill`). Steps 2–3 are provider-neutral: "Monitors your active Claude Code or Codex sessions…"; the Settings step.

## Menu Bar

### StatusBarManager (`Views/StatusBarManager.swift`)

Native AppKit `NSStatusItem` with a single combined `button.image` — percentage/countdown text and the star icon are baked into one `NSImage` via `MenuBarIcon.combinedStatusBarImage(...)`. This bypasses the per-side bezel padding AppKit applies around a separate `title + image` layout, so the menu bar pill hugs the content like Battery / WiFi / Control Center.

**Button rendering** (native AppKit, no NSHostingView):
- `button.image` = `MenuBarIcon.combinedStatusBarImage(text:percent:color:...:menuBarAppearance:)` — text + star rendered into one tightly-packed image. The text goes through `MenuBarIcon.menuBarAttributedText(_:font:color:)` first: every provider glyph (`✦` / `⬡`) in the multi-account string is replaced by an inline **brand mark** (`NSTextAttachment` holding `AIProvider.markImage` tinted to the text color via `NSImage.tinted(_:size:)`, sized to the font's cap height and centred on it); the string model keeps the glyphs so `MenuBarMultiAccountText` stays string-based and testable, and a provider whose mark fails to load keeps its glyph. `button.accessibilityValue` is `MenuBarIcon.spokenMenuBarText` — provider names in place of glyphs. (Text in `.white`/`.black` based on `menuBarAppearance` — the status bar button's `effectiveAppearance`, which reflects the actual menu bar backdrop including wallpaper tint and translucency, rather than `NSApp.effectiveAppearance` which only tracks the system-wide Light/Dark setting; then 2pt gap, then the colored star with its 4pt canvas padding trimmed from both sides)
- `button.title = ""` — leaving it set would add AppKit's bezel padding back around the text
- `statusItem.length = image.size.width` — sizing the button exactly to the image makes `NSButtonCell.imageRect(forBounds:)` return `origin.x = 0`, so the image is flush against both button edges with no centering gap
- `button.font` = `.monospacedDigitSystemFont(ofSize: 11, weight: .medium)` — used for text measurement inside `combinedStatusBarImage`, matches macOS menu bar status items

**Identity and the launch check.** The item has no `autosaveName`, so AppKit keeps its place under the implicit `"Item-0"` (`NSStatusItem Preferred Position Item-0`); naming it would move every user's icon once, to the default place, which on a full menu bar is behind the notch or macOS 27's overflow arrow. `StatusItemCheck.delay` (10 s) after setup, `StatusItemCheck.log` writes one line to the `general` log: at error level ("Menu bar item looks hidden: …") when `isVisible` is false, the button has no window, no size or no screen, else at notice level ("Menu bar item is on screen."); both levels are kept on disk, so `log show` finds either, where an info line would be discarded. Both carry the readings and the macOS version. The check starts at setup, and setup waits for the launch Keychain read (`OAuthManager.init` reads synchronously), so while a password prompt after an update is unanswered there is neither an icon nor a line. Occlusion is logged but decides nothing: since macOS 26 Control Center draws the item, and the app's own window reads "not visible" either way. No reading available in-process reveals an item hidden behind the notch or the overflow arrow; `docs/FAQ.md` has the user-side checklist and the command that collects this line, and `scripts/smoke-launch.sh` prints it from every CI launch (a "looks hidden" line is a CI warning).

**macOS window chrome constraint (unavoidable):** `NSStatusBarWindow` wraps every third-party status item in a window that is exactly **`length + 16`pt wide** (8pt on each side), independent of content. This was verified empirically by probing `button.window?.frame` against `statusItem.length` at multiple sizes — the 16pt delta is invariant. System items (Battery, WiFi, Clock) live inside `ControlCenter`'s private content view and bypass this chrome, which is why they can appear tighter. For third-party `NSStatusItem` users, this 16pt is a floor we can't reduce via public API; the minimum pill width is therefore `content_width + 16`.

**Countdown display**: the baked text in the combined image shows countdown to reset instead of percentage when any of these conditions are met:
- `rateLimits.isThrottled == true` → shows binding reset countdown
- `fiveHourPercent >= 100` → shows 5-hour window reset countdown
- `sevenDayPercent >= 100` → shows 7-day window reset countdown
- Both windows exhausted → shows earliest **future** reset (past dates are filtered out per-window, so once the earlier window has reset the still-valid later window's countdown takes over instead of the display dropping back to `"100%"`)

This ensures the user sees actionable "2h 15m" instead of a stuck "100%" when capacity is exhausted. Overrides the selected metric mode entirely. Refreshes every **1 s when <60 s remain, every 10 s otherwise** via an adaptive `Timer.scheduledTimer` in `StatusBarManager.startCountdownTimer` — the menu bar is kept in sync with the popover's `TimelineView` rather than the longer rate-limit polling cycle.

**Normal mode**: shows `"{percent}%"` driven by selected metric mode (reads `UserDefaults` directly since `@AppStorage` requires SwiftUI View context).

**Staleness**: the icon always renders the last known state — no grey-out. Other menu bar apps (Battery, WiFi) also don't dim on stale data.

**Stale alarm suppression** (unconfirmed data): a stale *number* is fine, but a stale *alarm* is a false alarm. The alarm gate is **not** `!isShowingCachedData` — that flag only reports whether the network *fetch* hit cache, and a fetch can succeed (not cached) while carrying **no** unified rate-limit headers (~90% of polls), in which case the held stale rate limits are reused for up to 24h (`rateLimitStaleTTL`). The gate is instead `UsageViewModel.alarmConfirmed(rateLimitsFresh:displayedIsThrottled:)` = **`rateLimitsFresh || displayed-data-is-throttled`**: `rateLimitsFresh` (a `@Published` set in `refresh()`) is true only when this cycle returned unified headers AND wasn't cache-served; a genuine throttle is admitted even when held, because it is authoritative and self-expires via `withClearedExpiredWindows`. `StatusBarManager` passes this `confirmed` into `MenuBarMultiAccountText.resolveDisplay`, which on `false` suppresses the throttle alarm: **no broken star and no "limit reached" countdown**. The throttle-transition tracking that drives the recovery sparkle keys off this same gate. Asymmetry rationale: a *bare* ≥100% requires fresh data (a stale held 100% can't arm it); a genuine throttle persists across the header-less polls without flickering. Without this, waking the machine showed a false "Limit reached" until a fresh-headers poll landed (which could be many minutes on a 5-min interval).

**Displayed percentage is always the real API value** (never a local estimate): the freshness gate suppresses the *alarm*, not the *number*. `UsageSnapshot.percent(for:)` shows `rateLimits.fiveHourPercent`/`sevenDayPercent` — fresh, or the last-known held value on a header-less-but-successful poll (which is *not* a connection error, so we still show real data). A token-derived `LocalUsageEstimate` is **not** substituted for a held API reading; it is used only when there is no API rate-limit data at all (standard-API-key users, via `LocalEstimateSection`). A fresh-but-wrong near-full reading never reaches the bar as a high number because it is corrected upstream (see **Confirm-before-alarming** below), so a stale number never needs a local-estimate "correction".

The **popover's 5-Hour/7-Day bars** read from a single source of truth — the (already-corrected) snapshot rate limits: `UsagePopoverView` passes `confirmed: snapshot.rateLimitPercentConfirmed(for:)` (the **per-window** alarm gate — a throttle on one window can't confirm the other's stale reading) into `FiveHourBarSection`/`SevenDayBarSection` → `UsageBar`, which shows `limits.fiveHourPercent`/`sevenDayPercent` and derives a pure `UsageBar.AlarmState(percent:isThrottled:confirmed:)`. On unconfirmed data the alarm is suppressed — **no "Throttled" text, no warning triangle, no "Limit reached", and no burn-rate "~X to limit" estimate** (a prediction off the API utilization, gated on `confirmed` too). `throttled` and `limitReached` are mutually exclusive flags (Throttled wins, matching the footer's if/else-if order). Reset countdown and the `binding` badge read from the held `rateLimits`. Confirmed data behaves exactly as before. Without this gate the popover showed "5-Hour 100% Limit reached" on a stale reading whose window was actually at ~7% (the wake bug); the v2.5.0/2.5.1 fix gated only the menu bar and the network-cache flag, missing the header-less-but-fresh fetch path.

**Confirm-before-alarming** (fresh-but-wrong spike): the gates above defend against *stale/held* data, but the endpoint can also return a **transport-fresh yet wrong** ~100% for a window right after wake (server-side eventual consistency), on a window that is actually low. That reading is genuinely fresh (`rateLimitsFresh == true`), so all the gates above trust it — and for a poll or two the bar flips to a red "5-Hour 100% Limit reached" before the next fetch corrects it to the real value (e.g. 2%). `refresh()` now runs a fresh reading through `spikeConfirmedRateLimits` (see DATA_LAYER.md): a bare near-full spike (≥95%, non-throttled) that wasn't near-full on the previous fresh poll is **held at the previous displayed value** until a second consecutive fresh poll confirms it — so the bar shows the last-known-good percentage, not the false maxed reading ("rather show stale than a false used value"). A genuine throttle is authoritative and shown immediately; a genuinely sustained limit is confirmed one poll later. Because the *value* itself is corrected before it reaches the snapshot, every downstream surface agrees — the popover bars, the menu-bar star/percent, notifications, and the multi-account seed all see the held value, so none of them flash a false limit. The near-full memory resets on wake / unlock / idle-resume / account switch so a pre-absence near-full reading can't auto-confirm a post-absence glitch.

### ❶ Overview mode (`Views/OverviewContentView.swift`, `AccountCardView.swift`)

With **two or more accounts** the popover's **first open after launch** lands on the overview instead of the single-account detail view (`PopoverMode.initial`). From then on the face is **remembered across opens** (`PopoverMode.onShow(remembered:eligibleAccountCount:)` on every `.panelDidShow`): drill into an account, click away, reopen — you are still in that account, and the back chevron is the only way to the overview. `next` keeps a remembered face valid as accounts come and go (dropping to one account leaves the overview). Not persisted across relaunch. One account is unchanged.

Face changes are **directional**: going in, the overview fades out sliding `Layout.faceShift` (12pt) to the left while the detail fades in from the right; coming back, the reverse (`MotionConstants.overviewFaceTransition` / `detailFaceTransition`). A few points of horizontal travel under the fade says "deeper" / "back"; a full-width `.move(edge:)` stays banned because it fights the panel's vertical re-anchor. The back chevron itself arrives with a short slide in from the left on landing in a detail view.

```
┌───────────────────────────────────────────┐
│ ✦ Claude · Max 20×                 84%    │  mark · identity · plan · headline % (status dot only when down)
│   5-Hour  ▓▓░░░░░░░   22M   35%        ›  │  label · gauge · tokens · % (chevron = drill down)
│   7-Day   ▓▓▓▓▓▓▓░░  337M   84%           │
│   kyle@example.com                        │  identity line (only when the alias covers one and the toggle is on)
│   ~16h 17m to limit · resets in 3d 10h    │  state line
│───────────────────────────────────────────│
│ ⬡ Codex API Rates · Business       19%    │
│   Credits ▓▓░░░░░░░         19%        ›  │
│   36M today · resets in 17d 11h           │  credits/API shapes show today's tokens here
│───────────────────────────────────────────│
│ [↑] ⚙ Settings    ↻ 8s          ⊗ Quit    │  overview footer ([update arrow ·] settings · refresh + elapsed · quit)
└───────────────────────────────────────────┘
```

- **No header.** A title row would spend ~44pt restating what the cards already are, so the list starts at the panel's top edge and the gear moved to the footer. The first card has no divider above it.
- **Status dot**: an **exception marker, not a readout**. `AccountCard.alertingStatus` keeps only `degradedPerformance` and worse, so a healthy overview shows no dots at all and a provider outage is the one coloured thing on the card. Maintenance, operational and unknown produce nothing; the accessibility label mentions the provider's status only when it is down ("Claude is reporting major outage").
- **Card** (`AccountCardView`): the whole row is one `Button(.plain)` that opens that account. Three affordances say so — an **inset rounded** highlight on hover (`Spacing.medium` from the panel edge, `bannerCornerRadius`) — tinted with that account's `providerBadge` colour at `rowHoverTintOpacity` **0.05** over a hairline `strokeBorder` at `rowHoverStrokeOpacity` 0.18, eased in with `MotionConstants.standard`. Provider-tinted rather than grey because the brand mark is already on the row: the highlight belongs to that account instead of reading as a generic selection block, and the hairline (not the fill) is what gives it a shape. **The two layers are not interchangeable.** The fill is the *body* of the wash and covers the whole card including its bars, so it stays the fainter of the two — past about 0.1 the tint reads as a coloured panel laid over the content rather than a highlight under it. History: 0.04 / 0.18 barely registered on a bright desktop, 0.07 / 0.24 read as a glow once the popover went quieter in 3.6.1; the gap between them is what keeps the row shaped by its hairline rather than filled in. Tests pin fill &lt; stroke and the stroke's value. The gear keeps the neutral `hoverFill` (the matching `hoverStroke` edge is defined but not currently applied), a trailing `chevron.forward` (`Typography.navChevron` — 11pt **bold**: at `tertiaryLabel` grey the glyph is too little ink for one weight step to register, and semibold was indistinguishable from the original medium; `Layout.chevronHitSize` 20pt square hit area) that on hover **takes the account's colour and glows in it** — `.shadow` in the provider tint at `ThemeColors.chevronGlowOpacity` 0.3, `Layout.glowRadius` — while sliding `Layout.chevronHoverShift` toward its destination, the identity brightening to `.primary`, and the **brand mark lifting and doing its provider's gesture** — Claude's sunburst radiates, the Codex knot turns (`ProviderBadge(isHovered:)` — the card drives it, so the logo waking up is part of the card lighting up rather than a separate 12pt hotspot; see the chip's entry above for the motion). No box behind the chevron: a rounded `hoverFill` tile was tried and read as a button costume on a glyph; a lit chevron says "this goes somewhere", a boxed one only said "button". The card re-adds `.accessibilityAddTraits(.isButton)` **and** a default `.accessibilityAction { onSelect() }`: `accessibilityElement(children: .ignore)` replaces the Button's own representation and drops both its trait and its press action, which left the cards exposing no actionable element at all. With only the trait back, VoiceOver's activate (AXPress) did nothing on a card that announced itself as a button. The identity is `Typography.accountTitle`, the same weight as the detail header's chip, so each card reads as its own titled row; dividers are inset to the content gutter so the cards read as one list rather than stacked panels. No decoration restates the headline number: a vertical usage rail was tried and removed as redundant with the percent beside it. The plan suffix (`· <plan>`, `AccountStore.planLabel(for:)`) shows for both providers: Codex from `plan_type`, Claude from the OAuth profile (`ClaudePlanFetcher`, e.g. "· Max 20×"). The plan suffix shows **whole or not at all** (`ViewThatFits`: name + plan, else name alone): a clipped "· Busine…" looked broken, and a long name is never middle-truncated to make room for it. The card tooltip carries the plan either way ("Codex API Rates · Business — worst window 88%. Click to open this account."). After the plan suffix (beside the name when there is none), a **live dot** (`LiveDot`, `Layout.dotSizeSmall`, provider colour) breathes — a **Core Animation** opacity animation on the dot's own layer (`CABasicAnimation`, 1 → `liveDotDimOpacity`, `MotionConstants.breatheDuration` 1.6 s, ease-in-out, autoreversing), static under Reduce Motion. Not a SwiftUI `repeatForever`: SwiftUI re-ran layout for the whole popover every frame of it, a full core in a test window and 61% in the running app with the popover open, and it kept rendering after `orderOut` hid the panel (~5% in 3.6.0). A layer animation runs in the window server, so the app does no per-frame work open or closed; `LiveDotTests` measures both while `AccountCard.isLive(lastActivity:now:)` — the provider's newest session activity (`lastActivity`, max over `topSessionHealths` + `tokenHealth`) is within `liveActivityWindow` (5 min). It answers the one thing a list of accounts can't otherwise say: which one your CLI is using right now — and it exists only while that is true. A burn sparkline was tried in its place and removed: it added a chart to every card without changing what you would do. **No `active` badge.** The cards used to mark the active account, but on this face that meant nothing a user could act on: clicking any card makes it active, so the badge only recorded the last card you drilled into, and it changed no number on any card or in the menu bar (with two or more accounts the bar shows every account, or the worst one — never the active one). Its only residual meaning was which provider's machine-wide Insights and Projects the detail view would show, which the brand mark already carries. The live dot answers the question a list of accounts actually raises — which CLI is working right now — and it is kept. The account chip in the detail header still names the account you are looking at, which is where that belongs. Bar rows are fixed columns (`cardBarLabelWidth` 52 · gauge · `cardTokensWidth` 40 · `cardPercentWidth` 34); the reset moved to the state line so the token column fits at 275pt. A card with **one** bar whose percent equals the headline leaves the row's percent column empty (`AccountCard.rowShowsPercent`): "88%" twice, 20pt apart, said nothing the second time. The column keeps its width so the gauge still ends at the same x as every other card's. The label column is **leading**-aligned and **indented** `cardBarLabelIndent` 8pt: right-aligned, "7-Day" started a few points in from "5-Hour" and the two read as misaligned; flush left, the window labels joined the name, the identity line and the state line on one x and the card read as a block of text. The indent widens the label column rather than offsetting the row, so the gauge, token and percent columns sit at the same x on every card either way. Between the gauges and the state line sits the **identity line** — `AccountCard.hiddenIdentity`, the sign-in identity an alias is covering, present only when "Show account email" is on and the card's name is not already the identity. Same `tinyLabel` size and left edge as the state line but `tertiaryLabel`, since the state line is the one that can be urgent. It is a line of its own rather than a suffix on the name: appended there it truncated mid-domain at 275pt ("API Rates (kyl…@example.com)"), which answers "which account is this?" worse than the alias alone. Signed-out cards keep it — that is the card you are about to sign back in. A signed-out account renders as a **sign-in card** (no bars, "Signed out · click to sign in") and clicking it opens that provider's sign-in.
- **Footer** (`OverviewFooterView`): the detail footer's links are all about one account (that provider's dashboard, that provider's status page, signing that account out), so the overview gets its own with what applies to every account. Left: the update arrow (`UpdateArrowButton`, when `availableUpdate` is non-nil) ahead of the shared `SettingsGearButton` **with its "Settings" label** (there is no header to give a bare icon context). Middle: the refresh control and how fresh the cards are — the elapsed time only, since "Updated 8s ago" wrapped to a second line at 275pt; the full phrase stays in the tooltip and the accessibility label. Right: Quit. Settings opens in place of the cards; the same gear closes it. **No add-account row** — Settings holds the per-provider add links and the cap.
- **Detail mode** gains a back chevron left of the account chip (`PopoverHeaderView.showsBack(eligibleAccountCount:)`, ≥ 2 accounts), tight against the title. It mirrors the card's drill-in chevron — same glyph family, same `Typography.navChevron` size and **bold** weight — at 11pt a medium chevron was a hairline against the bars and read as decoration — sliding the same `Layout.chevronHoverShift` the other way — so going in and coming back read as one gesture reversed; on hover it lights up the same way — the colour and glow of the account you are backing out of (`providerBadge` of the active account, `chevronGlowOpacity`, `glowRadius`) — since at rest it is a quiet chevron beside the title. Escape routes through `PopoverEscapeRouting`: from a detail view with somewhere to return to it steps back to the overview, everywhere else it closes the panel. Keys `1`–`6` select a card in the overview; `r` refreshes every account.

**Panel behavior** (floating `NSPanel`, not `NSPopover`):
- Standalone `PopoverPanel` subclass (borderless, `canBecomeKey = true`, handles Cmd+Q) with `NSHostingView` content (10pt corner radius via layer)
- **Dynamic height**: panel resizes to fit SwiftUI content through one debounced refit (`StatusBarManager.scheduleRefit`, 16 ms) fed by two triggers: (1) `TransparentHostingView.onIntrinsicSizeInvalidated` — SwiftUI's `invalidateIntrinsicContentSize()` on the hosting view, i.e. the hosted tree's ideal size changed (the cause, always fires); (2) `NSView.frameDidChangeNotification` on the hosting view — AppKit's window auto-layout resized it as a side effect (kept for re-anchoring). Relying on (2) alone was the v3.0.0 Settings bug: toggling Settings intermittently produced no frame change, so nothing re-read the fitting size and the panel stayed at its old height with the settings content centred and clipped. Max height is screen-relative (`screen.visibleFrame.height - 40pt`) so all sections fit on most displays, grows downward from fixed top anchor (`panelTopY` set by `positionPanel`)
- `hidesOnDeactivate = false`, `level = .statusBar`
- Closes on: (1) clicking the status item again, (2) pressing Escape, or (3) clicking outside the panel / switching apps
- Lifecycle notifications: `.panelDidDismiss` posted from the consolidated `onDismiss` (every orderOut path) — SwiftUI resets transient state AND collapses the deferred heavy sections; `.panelDidShow` posted after `orderFrontRegardless` — re-arms them (needed because the view never leaves the hierarchy, so `onAppear` fires only once per launch). Also posted when `isAuthenticated` flips back to true while the panel is showing — signing out swaps `UsagePopoverView` for `AuthView` (structural removal fires `onDisappear` → disarm), and signing back in re-inserts it without a panel close/reopen, so no click would otherwise re-arm. That post runs **after** `viewModel.refresh()` completes, not before: the sink fires before SwiftUI commits the structural swap, and a notification posted while the re-inserted view's `.onReceive` subscription doesn't exist yet would be silently dropped — the refresh's awaits give SwiftUI the run-loop cycles to attach the subscriber first.
- Positioned below the status item, left-aligned to the status item's left edge, clamped to screen edges (multi-monitor safe)
- Panel uses `.statusBar` level + `orderFrontRegardless` — no `NSApp.activate()` needed (LSUIElement app, avoids stealing focus from the active app)
- **The panel fades in** on a click-to-show: `alphaValue` 0 → 1 over `MotionConstants.panelFadeIn` (0.12 s, ease-out) through the window's `animator()`, so it arrives rather than pops. Window alpha only — no content is redrawn or laid out for it. Skipped under Reduce Motion (`NSWorkspace.accessibilityDisplayShouldReduceMotion`), where the panel appears at full alpha. Hiding stays instant: a fade-out would need `orderOut` deferred behind an animation, and every dismiss path relies on it being synchronous.
- `NSEvent.addLocalMonitorForEvents(matching: .keyDown)` for Escape key dismissal
- `NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown])` for click-outside dismissal

**Reactivity**: Combine subscriptions to `viewModel.$snapshot`, `viewModel.$lastFreshFetch`, and `viewModel.$perAccountReadings` drive button updates. Auth *changes* via `oauthManager.$isAuthenticated` (`removeDuplicates` + `dropFirst`: the value replayed on subscription is skipped, since the view model's own `initialPollDelay` refresh already covers launch) trigger refresh. A `UserDefaults.didChangeNotification` observer redraws within ~100 ms when the user flips the "Show all accounts in menu bar" toggle **or the colorblind palette** (the render key holds the star colour, so without this the old palette stayed up until the next poll). The menu-bar text colour is baked from the status button's `effectiveAppearance`, so the redraw is driven by KVO on **the button's** `effectiveAppearance` (menu-bar backdrop: wallpaper tint, display), not on `NSApp`'s, which only tracks the system-wide setting.

**Multi-account display** (when `aibattery_showAllAccountsInMenuBar == true` and ≥2 authenticated accounts exist):
- Text format: `"<a>%\u{00A0}|\u{00A0}<b>%[\u{00A0}|\u{00A0}<c>%]"` — non-breaking spaces around `|` so a single slot doesn't break across the separator. Pure formatting via `MenuBarMultiAccountText.build(order:providers:limits:apiLimits:)` — no metric mode: a slot always leads with that account's worst window (`headlinePercent`), which is the number that tells you to stop.
- **Mixed providers**: when the *displayed* accounts span both providers, slots are grouped by provider with a glyph prefix — `✦ 42% | 23%  ⬡ 57%` (two spaces between groups, non-breaking within a group). Single-provider sets keep the legacy unprefixed format. A throttled account's countdown slot prefixes its binding window's short code (`7D` / `WK`).
- Order: `AccountStore.multiAccountDisplayIDs` — `displayOrdered` (Claude block first, mirrors the popover account chip menu), non-pending, authenticated — **including Codex API-key accounts** (v3.1.0): their slot shows `StandardRateLimits.peakPercent` (the busier of requests / tokens per minute) regardless of the metric mode, and counts as exhausted when either per-minute limit is spent.
- Star color: driven by the **worst** account's percent (max across the displayed windowed readings and API-key `peakPercent`s).
- **What a slot shows** (v3.1.0): `MenuBarMultiAccountText.headlinePercent(id:limits:apiLimits:)` — the same number that account's overview card leads with (fuller window / credit budget / busier per-minute limit), **not** the selected metric tab. The tabs choose what the *detail* view is about; with several accounts there is no single metric being looked at, and following the tab let the bar read "6%" beside a card that said 94% (quiet 5-hour window, nearly-spent weekly one). An uncapped credit budget contributes no number ("—").
- Countdown: only windowed accounts can drive the menu-bar countdown (`countdownResetDate` reads `RateLimitUsage`). An exhausted API-key account still shows 100% and the broken star but no timer — per-minute resets are seconds away and a flickering countdown would be noise.
- **Several accounts with the list toggle off**: the bar still shows one number — the worst account's headline — so it agrees with the overview the popover opens on. Only a genuinely single-account bar follows the metric tabs (`resolveDisplay`'s three cases: multi list / worst-only / single).
- Broken star: triggered if any account has `isThrottled == true` OR any account has 100%+ utilization.
- **Countdown per slot** (3.5.0): an account that is actually exhausted (throttled, or 100%+ on a window) shows its own reset countdown **in its own slot**, and every other account keeps its percentage: `42% | 5H 2h 15m`. `resolveDisplay` calls `countdownResetDate(for:now:)` per displayed account; a throttled account's slot is prefixed with its window code, a bare 100% is not (the single-account rule). The soonest of those resets is `Display.countdownReset`, which drives the 1 s / 10 s ticker. Until 3.5.0 the soonest countdown replaced the **whole** list, so one spent account hid every other account's number and the bar said "wait 2h" while another account still had room. Healthy accounts with normal future resets never show a countdown. Unconfirmed data shows no countdown at all (stale alarm suppression). VoiceOver reads the list as a list: "usage by account, 42%, 5H 2h 15m, limit reached".
- Empty/missing slot: `"—"` (e.g. account fetched but data not yet present).
- Single-account fallback: when only 1 account is authenticated even with toggle ON, falls back to the single-account renderer (no separator).

### MenuBarIcon (`Views/MenuBarIcon.swift`)

- 22×22 NSImage canvas (extra room for glow/sparkles), CGContext-based drawing
- 4-pointed star: 8 vertices alternating outer (6.5pt) / inner (2.0pt) radius
- Centered at (11, 11), rotation offset -π/2 (starts from top)
- Fill: solid color from caller (matches active metric mode — rate limit or context health thresholds), no stroke
- `isTemplate = false`
- `alignmentRect` inset `(left: 1, right: 5)` — still set on the per-icon `NSImage` for anywhere the star is used outside the menu bar button (SwiftUI previews, tests). The menu bar pill no longer relies on it — `combinedStatusBarImage` positions the star directly by trimming the 4pt canvas padding (`iconCanvasPadding`) on each side

**Three render modes** based on state:

1. **Normal mode**: star appearance depends on usage band (all static — no animation timers)
   - **Below 80%**: plain star, no glow
   - **Orange band (80–95%)**: static star-shaped glow (1.25× star size, 18% alpha) directly around the star
   - **Red band (≥95%, not throttled)**: star with a static 12-pointed star glow (spiky, aggressive) at 1.15× outer radius, 0.12 alpha

2. **Broken mode (throttled)**: a static "spiky" star — **no animation, no fragments** (`renderThrottledIcon`)
   - A 12-pointed star glow behind (outer radius 1.3×, inner radius 0.65×, color at 0.35 alpha) — spiky and aggressive, signalling the throttle
   - The normal 4-pointed star drawn solid on top at 1.14× scale
   - Two overlaid star paths — the star is *not* split into offset fragments, and there is no separate "starburst ray" geometry
   - No timer needed — single cached image, zero CPU wake-ups

3. **Recovery sparkle (throttle → green transition)**: 30s celebration effect after throttle clears
   - Star drawn at normal size, flanked by two static cross sparkles (left + right, 8.2pt from center)
   - Each sparkle is a + cross shape (1.6pt arm, 0.7pt stroke width, 0.7 alpha)
   - Triggered by `StatusBarManager` detecting `isThrottled` going from true → false
   - A one-shot 30s timer (`sparkleTimer`) ends the effect, returning to the normal star

**Animation**: none — every icon variant is a static cached image; there is no frame-animation timer. The only icon-related timer is the one-shot 30s `sparkleTimer` that ends the recovery sparkle. (A pulse-step frame system existed historically but its driver was removed; the dead frame machinery was deleted in v2.5.0.)

**Star color selection** (by `StatusBarManager`):
- Rate limit modes: `ThemeColors.barNSColor(percent:isDarkMenuBar:)` (green < 50%, yellow/gold 50–80%, orange 80–95%, red ≥ 95%). On light menu bars (`isDarkMenuBar == false`) the 50–80% band uses `menuBarGold` (#B88F00) instead of `systemYellow`, which washes out against a light backdrop
- Context health mode: `ThemeColors.contextHealthNSColor` (green < 60%, orange 60–80%, red ≥ 80%)
- Throttled: always red/critical band

**Quantized caching**: cache key = `quantizedPercent` (every 5%, 21 buckets) for normal, `10_100` for broken, `10_200` for sparkle (all `+ colorHash &* 100_000`). Max entries: 21 + 1 + 1 = 23 per color variant. Cache invalidates on colorblind or appearance change.

- **`statusBarImage(for:color:isBroken:isSparkle:menuBarAppearance:)`**: public static method for StatusBarManager's native AppKit button. `menuBarAppearance` defaults to `nil` (falls back to `NSApp.effectiveAppearance`); StatusBarManager passes `button.effectiveAppearance` for accurate wallpaper-tinted rendering.

## Accessibility

- **InsightsView insight rows**: `.accessibilityElement(children: .combine)` on each row with full labels ("All time: N messages, N sessions").
- **InsightsView cost section**: model rows have combined accessibility labels with display name, tokens, and cost
- **UsageBarsSection**: `"Binding constraint"` label on binding badge
- **TokenHealthSection**: combined label on detail row with remaining tokens, turn count, model name

## Help Tooltips

`.help()` modifiers provide hover descriptions across all sections:
- **UsageBarsSection**: binding badge ("This window is the active rate limit constraint"), throttle icon ("You are currently rate limited")
- **TokenUsageSection**: header ("Total tokens used across all models"), active indicator ("Active model in current session"), token type tags (input/output/cache read/cache write)
- **TokenHealthSection**: context gauge ("Percentage of usable context window consumed"), turns label, safe minimum hint, expanded session details tooltip
- **ActivityChartView**: mode picker ("Switch activity chart time range")
- **ActivityChartView**: insight rows (All Time/Longest/Period)
- **MetricToggleView**: metric mode custom tab bar, auto mode button

### Tutorial Overlay (`Views/TutorialOverlay.swift`)

Self-managing 3-step walkthrough. Owns its own `@AppStorage(hasSeenTutorial)` — parent passes `hasData: Bool` and the active snapshot's `kind: CodexDisplayKind` (default `.windows`). Renders when `!hasSeenTutorial && hasData`.

1. **Rate Limits** / **Credits** / **API Limits** — explains the bar the user is actually looking at (windows + binding constraint, the Credits budget, or per-minute API limits; copy under "Tutorial copy" above)
2. **Context Health** — explains session monitoring and bands
3. **Settings** — points to gear icon for customization

- Semi-transparent backdrop (`Color.black.opacity(0.4)`)
- Centered card with `.regularMaterial` background, 12pt corner radius, max 280pt width
- Step indicators: 3 dots (active = blue, inactive = secondary 0.45 via `inactiveIndicatorOpacity`)
- Action button: "Next" / "Get Started" (`.borderedProminent`), "Skip" (.plain, ThemeColors.secondaryLabel) on non-final steps
- Sets `hasSeenTutorial = true` on dismiss

## Color Rules

See `spec/CONSTANTS.md` for all color threshold tables.

**Popover background**: `ThemeColors.panelBackground` — a custom `adaptive(light:dark:)` colour rather than `controlBackgroundColor`, **opaque** and adapting to light/dark automatically. Translucency was tried here and reverted: the panel is `isOpaque = false` with a `.clear` `backgroundColor` (`StatusBarManager`) and has **no `NSVisualEffectView` behind it**, so a lower alpha is the raw desktop showing through rather than frosted glass, and it costs text contrast over a busy wallpaper for no gain. If a glassy panel is ever wanted, the blur view is the change to make, not the alpha. Very dark in dark mode (matches native macOS menus like Battery and Clipy), white in light mode. Panel tracks system appearance changes via KVO on `NSApp.effectiveAppearance` (the menu-bar image is redrawn from KVO on the status button's own `effectiveAppearance`, see StatusBarManager).

**Light/dark mode**: dark mode uses the system palette (`.systemGreen`, `.systemYellow`, `.systemOrange`, `.systemRed`; colorblind `.systemBlue`, `.systemTeal`/`.systemCyan`, amber, `.systemPurple`). **Light mode has its own deeper palette** (`ThemeColors.light*`, opaque sRGB constants), because the system colours are tuned for dark backgrounds: on the light panel systemGreen and systemOrange are about as bright as a grey track and measured ~2:1 as text. Every light value clears **3:1 against the light track** (`trackFillLightAlpha` over the panel) and **4.5:1 against the panel** as text — `ThemeColorsTests` computes both from the constants:

| Role | Light | Dark |
|---|---|---|
| Green (< 50% bars, green band, success, trend ↓, operational) | `lightGreen` #1A7F37 | `.systemGreen` |
| Gold (50–80% bars, degraded) | `lightGold` #926800 | `.systemYellow` |
| Orange (80–95% bars, orange band, caution, trend ↑, chart accent) | `lightOrange` #BE4E00 | `.systemOrange` |
| Red (≥ 95% bars, red band, danger, major outage) | `lightRed` #D00018 | `.systemRed` |
| Colorblind blue / teal / amber / purple | `lightBlue` #0064D2 / `lightTeal` #007684 / `lightAmber` #9C6400 / `lightPurple` #9628B4 | `.systemBlue` / `.systemTeal` (cyan roles `.systemCyan`) / amber (1, 0.75, 0) / `.systemPurple` |
| Update available (arrow + glow) | gold | `.systemYellow` (amber when colorblind) |

- **Track fill** (bar gauge backgrounds): `black 10%` in light mode (`trackFillLightAlpha` 0.10); `white 10%` in dark mode. History: 0.14 measured under 3:1 against systemGreen/systemOrange fills, and raising it to 0.30 made it worse — a 30% grey is as bright as systemGreen (~1.05:1), so the bar read by hue alone and looked like a heavy slab. Contrast comes from the deeper light fills instead, over a light track.
- **Secondary label**: `black 70%` in light mode; `white 55%` in dark mode
- **Tertiary label**: `black 55%` in light mode; `white 50%` in dark mode — raised from 35%, which composited to ~3.2:1 against the dark panel, under the 4.5:1 AA minimum for the 10pt `tinyLabel` it is always paired with (replaces system `.tertiary`/`.quaternary`)
- **Badge fill** (binding label, etc.): `black 9%` in light mode; `white 6%` in dark mode
- **Chart area gradient**: top `chartAccent 30%` → bottom `chartAccent 10%` (both modes)
- The menu bar keeps its own `barNSColor` table (`menuBarGold` on a light menu bar): it draws over the wallpaper-tinted bar, not the panel.

**Colorblind mode** (`aibattery_colorblindMode`): switches all status colors from green/yellow/orange/red to blue/cyan/amber/purple for deuteranopia/protanopia users. All color decisions centralized in `ThemeColors`.
