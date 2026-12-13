import CoreGraphics
import SwiftUI

/// Spacing scale for the AI Battery menu bar app.
///
/// Use these named tokens instead of hardcoded numeric padding values.
/// Six tokens cover all dominant padding patterns found in the codebase audit
/// (52 `.padding()` calls across ~16 view files).
///
/// Pattern matches ThemeColors: caseless enum used as a pure namespace.
enum Spacing {
    /// 1pt — hairline vertical padding for badges and copyable highlights.
    static let micro: CGFloat = 1

    /// 3pt — compact horizontal padding for badges and hover backgrounds.
    static let xsmall: CGFloat = 3

    /// 2pt — divider micro-gap, dot gap between elements.
    static let tight: CGFloat = 2

    /// 4pt — padding inside elements (badge internal padding, minor inset offset).
    static let small: CGFloat = 4

    /// 4pt — spacing between sibling elements in a row/stack (header HStack, badge elements).
    static let inner: CGFloat = 4

    /// 6pt — VStack section spacing, header/footer vertical padding.
    static let gap: CGFloat = 6

    /// 8pt — standard section vertical outer padding.
    static let section: CGFloat = 8

    /// 16pt — standard section horizontal outer padding (12 uses in codebase).
    static let sectionHorizontal: CGFloat = 16

    /// 10pt — footer link row spacing.
    static let medium: CGFloat = 10

    /// 12pt — auth flow card outer spacing.
    static let authGap: CGFloat = 12

    /// 24pt — overlay and tutorial content padding.
    static let overlay: CGFloat = 24
}

/// Fixed frame dimensions for the AI Battery menu bar app.
///
/// Only contains values that define the outer UI skeleton and appear 2+ times
/// or are semantically significant. One-off column widths and computed frame
/// dimensions remain local to their views.
enum Layout {
    /// Popover panel width used in AuthView and StatusBarManager.
    static let popoverWidth: CGFloat = 275

    /// Activity/token health chart height (ActivityChartView — 4 uses).
    static let chartHeight: CGFloat = 50

    /// Gauge height (`GaugeBar`). 6pt, down from 8 in 3.6.1: with capsule ends the 8pt
    /// bar read as a slab beside 10–12pt text; at 6 it is a line you read along.
    static let barHeight: CGFloat = 6

    /// Corner radius of the small "binding" badge. The gauges themselves are capsules.
    static let barCornerRadius: CGFloat = 3

    /// Chevron button tap target frame (CollapsibleSectionHeader).
    static let chevronFrame: CGFloat = 22

    /// Health/model status dot diameter.
    static let dotSize: CGFloat = 8

    /// Token type/status component dot diameter (smaller variant).
    static let dotSizeSmall: CGFloat = 6

    /// Auto mode "A" button circle diameter.
    static let autoModeSize: CGFloat = 20

    /// Metric tab pill corner radius.
    static let tabCornerRadius: CGFloat = 4

    /// Small element corner radius (search field, tooltip, chevron highlight).
    static let smallCornerRadius: CGFloat = 4

    /// Banner corner radius (update banner, search field).
    static let bannerCornerRadius: CGFloat = 6

    /// Auth app icon clip radius.
    static let iconClipRadius: CGFloat = 10

    /// Card/overlay corner radius (tutorial card, dialogs).
    static let cardCornerRadius: CGFloat = 12

    /// Column width for compact cost values (e.g. "~$4.0K").
    static let costColumn: CGFloat = 46

    /// Column width for token values (e.g. "1.2M").
    static let tokenColumn: CGFloat = 42

    /// Settings label column width (e.g. "Refresh", "Alerts", "Display").
    static let settingsLabel: CGFloat = 50

    /// Settings slider value label width (e.g. "60s", "30m", "80%").
    static let sliderValueLabel: CGFloat = 28

    /// Insight row label column width (e.g. "Period", "Longest", "All Time").
    static let insightLabel: CGFloat = 55

    /// Marquee text line height.
    static let marqueeHeight: CGFloat = 14

    /// Inline spinner size (footer, loading indicators).
    static let spinnerSize: CGFloat = 10

    /// Loading state placeholder height.
    static let stateHeightLoading: CGFloat = 40

    /// Empty state placeholder height.
    static let stateHeightEmpty: CGFloat = 80

    /// Error state placeholder height.
    static let stateHeightError: CGFloat = 100

    /// Menu bar icon canvas size.
    static let iconSize: CGFloat = 22

    /// Chart data point symbol size.
    static let chartSymbolSize: CGFloat = 12

    /// Subtle raised-element shadow (selected tab pill).
    static let shadowSmall: CGFloat = 1

    /// Glow radius for active indicator (auto mode button).
    static let glowRadius: CGFloat = 4

    /// Standard stroke width for borders and focus rings.
    static let borderWidth: CGFloat = 1.5

    /// Subtle stroke width for banner borders and chart ticks.
    static let subtleBorderWidth: CGFloat = 1

    /// App icon size in auth view.
    static let appIconSize: CGFloat = 48

    /// Activity mode segmented picker width.
    static let activityModePickerWidth: CGFloat = 120
    /// The sign-in screen's Claude | Codex tabs (`MiniTabs`, prominent).
    static let authProviderTabsWidth: CGFloat = 160

    /// Project list index column width.
    static let indexColumn: CGFloat = 14

    /// Tutorial card max width.
    static let tutorialCardMaxWidth: CGFloat = 280

    /// Header account chip height — also the gear button's hit target so the two align.
    static let accountChipHeight: CGFloat = 28

    /// Detail header's back control: a square big enough to hit comfortably and to
    /// carry a hover fill, still narrow enough to hug the title cluster.
    static let backChevronWidth: CGFloat = 20

    /// How far a navigation chevron slides toward its destination on hover.
    static let chevronHoverShift: CGFloat = 3

    /// Square hit area behind a card's drill-in chevron — matches the back control.
    static let chevronHitSize: CGFloat = 20

    /// Overview card bar row: fixed columns so every card's gauges line up.
    static let cardBarLabelWidth: CGFloat = 52
    /// How far the gauge rows step in from the card's other lines. The name, the
    /// identity and the state line all sit on the card's left edge; with the window
    /// labels flush against them too, four lines started at one x and the card read as
    /// a block of text. The step makes the gauges a group you can find without reading.
    static let cardBarLabelIndent: CGFloat = 8
    static let cardPercentWidth: CGFloat = 34
    static let cardTokensWidth: CGFloat = 40
    static let cardResetWidth: CGFloat = 46

    /// Gap between the brand mark and the identity in the header chip. 6pt, paired with
    /// the 3pt name→chevron gap: 8/3 read lopsided, 6/3 holds as one word-like cluster.
    static let accountChipSpacing: CGFloat = 6

    /// Distance from a 12pt semibold capital's optical centre down to its baseline
    /// (cap height ≈ 8.6pt → half = 4.3). Used to centre the header mark and chevron
    /// on the identity's capitals via `firstTextBaseline` alignment.
    static let capHeightBaselineOffset: CGFloat = 4.3

    /// Square slot the provider mark is centred in (header chip + Settings rows) — keeps
    /// the text column aligned whatever the mark's own proportions are.
    static let providerBadgeSize: CGFloat = 18

    /// Bare brand mark, drawn in the provider's colour with no backing shape.
    static let providerMarkSize: CGFloat = 12

    /// How big the SF Symbol fallback runs relative to the brand mark it replaces when a
    /// bundled SVG fails to load. Under 1 because a symbol carries internal padding the
    /// SVGs do not — 10pt against the 12pt default mark is the pair this was calibrated
    /// on, and expressing it as a ratio keeps the fallback in step with `markSize`.
    static let fallbackSymbolRatio: CGFloat = 10.0 / 12.0

    /// The mark on an overview card. Larger than the header chip's: a card is a wider,
    /// quieter surface than a title row, and at 12pt the logo read as an afterthought
    /// beside the headline percentage. The resting lift still fits the 18pt slot; the
    /// bloom's spring overshoot deliberately leaves it for a moment (see `markBloomScale`).
    static let cardProviderMarkSize: CGFloat = 14

    /// How far a *turning* brand mark lifts on hover. Small on purpose: the mark sits
    /// inside a fixed `providerBadgeSize` slot, so anything larger would crowd the name
    /// beside it, and the turn is already carrying the movement.
    static let markHoverScale: CGFloat = 1.18

    /// Where a *blooming* mark comes to rest while hovered. The under-damped spring in
    /// `MotionConstants.markLift` overshoots this by roughly 37% of the travel and wobbles
    /// back onto it, so this is the settling point, not the peak — the mark passes through
    /// about 1.48 on its way here.
    ///
    /// Larger than `markHoverScale` for a reason beyond size: a spring can only be as
    /// rubbery as the distance it has to cover, and at a 1.18 target there was too little
    /// travel for the overshoot to register at all.
    static let markBloomScale: CGFloat = 1.35

    /// Blur radius of the hovered mark's coloured glow, at rest.
    static let markGlowRadius: CGFloat = 5

    /// Clipboard icon trailing offset (negative for overlay positioning).
    static let clipboardIconOffset: CGFloat = 13

    /// Panel initial height (overwritten by resize observer on first layout).
    static let panelInitialHeight: CGFloat = 700

    /// Panel minimum height (prevents collapsed state from disappearing).
    static let panelMinHeight: CGFloat = 100

    /// Menu bar inset subtracted from screen height for panel max height.
    static let menuBarInset: CGFloat = 40

    /// Fallback screen height when panel.screen is nil.
    static let fallbackScreenHeight: CGFloat = 900

    /// Chart axis tick stroke width.
    static let chartTickWidth: CGFloat = 0.5
}

/// Animation duration constants for the AI Battery popover.
///
/// Centralizes the two dominant animation durations found across the codebase.
/// Pattern matches ThemeColors/Typography/Spacing: caseless enum as namespace.
enum MotionConstants {
    /// One half of the live dot's breath (seconds), ease-in-out, autoreversing forever.
    /// Slow enough to be peripheral. Run as a Core Animation layer animation (see
    /// `LiveDot`) — never as a SwiftUI `repeatForever`, which re-lays out the popover
    /// every frame.
    static let breatheDuration: CFTimeInterval = 1.6

    /// Standard section expand/collapse and metric value animation: 0.15s easeOut.
    static let standard: Animation = .easeOut(duration: 0.15)

    /// Snappy gesture-driven animation (session swipe, nav): 0.1s easeOut.
    static let snappy: Animation = .easeOut(duration: 0.1)

    /// Smooth data-driven animation (gauge fill, chart transition): 0.4s easeInOut.
    static let smooth: Animation = .easeInOut(duration: 0.4)

    /// Cross-fade text out (marquee): 0.3s easeOut.
    static let fadeOut: Animation = .easeOut(duration: 0.3)

    /// Cross-fade text in (marquee): 0.3s easeIn.
    static let fadeIn: Animation = .easeIn(duration: 0.3)

    /// Dialog/overlay enter/exit: 0.2s easeInOut.
    static let dialog: Animation = .easeInOut(duration: 0.2)

    /// Full-rotation spin (refresh button): 0.5s easeInOut.
    static let spin: Animation = .easeInOut(duration: 0.5)

    /// The hovered brand mark's single turn (Codex's knot — Claude's sunburst blooms
    /// instead, so this constant is the OpenAI mark's alone). Deliberately slow — over
    /// three times `spin` — and eased at both ends: this is an ornament, not feedback,
    /// so it should unfold while you look at the card rather than snap the moment the
    /// cursor lands. A faster turn read as a control reacting to a click. It carries a
    /// sixth of a revolution (`ProviderBadge.hoverRotationDegrees`), about 40° a second.
    static let markSpin: Animation = .easeInOut(duration: 1.6)

    /// The hovered brand mark's lift. The spring *is* the gesture, which matters more
    /// than it sounds: SwiftUI interpolates a modifier's value between the old and new
    /// state, it does not re-evaluate `body` per frame. A hand-shaped curve read from
    /// state therefore never plays — only its endpoints do. Anything rubbery here has to
    /// come from the animation's own physics.
    ///
    /// - `.turn` (Codex) gets a well-damped spring: the rotation carries the movement, so
    ///   the scale should settle quietly underneath it rather than compete.
    /// - `.bloom` (Claude) gets a **deliberately under-damped** one. At `dampingFraction`
    ///   0.3 the first overshoot is ~37% of the travel, so the mark sails past its target,
    ///   springs back under, and wobbles onto it — the rubbery settle a starburst wants,
    ///   and the only way to get it without a custom `Animatable`.
    ///
    /// Under Reduce Motion the mark does not move at all, so only the glow cross-fades.
    nonisolated static func markLift(reduceMotion: Bool, motion: MarkHoverMotion) -> Animation {
        guard !reduceMotion else { return .easeOut(duration: 0.45) }
        switch motion {
        case .bloom: return .spring(response: 0.45, dampingFraction: 0.3)
        case .turn: return .spring(response: 0.75, dampingFraction: 0.7)
        }
    }

    // MARK: - Marquee (footer incident ticker)

    /// Pause at each end of a marquee scroll, and the initial geometry-settle
    /// delay before the first scroll. Short so the leading text isn't mistaken
    /// for a static, truncated message on first reveal.
    static let marqueePauseSeconds: Double = 0.5

    /// Hold duration for a non-scrolling text before cycling to the next.
    static let marqueeHoldSeconds: Double = 3.0

    /// Restart delay after the `texts` array changes — lets new geometry settle.
    static let marqueeRestartSeconds: Double = 0.1

    /// Wait between fade-in completing and the next scroll cycle starting,
    /// so geometry has time to remeasure under the new text.
    static let marqueeFadeSettleSeconds: Double = 0.6

    /// Points per second a marquee scrolls horizontally.
    static let marqueeScrollSpeed: Double = 30.0

    /// Linear animation for a marquee scroll of `travel` points at `marqueeScrollSpeed`.
    static func marqueeScroll(travelPoints: Double) -> Animation {
        .linear(duration: max(0.0, travelPoints / marqueeScrollSpeed))
    }

    /// Section expand/collapse transition.
    ///
    /// Plain opacity — never .move(edge:) inside the popover. The panel is
    /// an NSPanel that re-anchors its top to the menu bar and grows/shrinks
    /// to fit SwiftUI's content height. A .move transition translates the
    /// inserting/removing view while the panel is simultaneously resizing,
    /// which reads as a "jump" rather than a smooth expand. Cross-fade
    /// hides the resize boundary cleanly.
    /// How far a face slides when the popover drills in or backs out. A few points of
    /// horizontal travel under the fade is enough to say "deeper" / "back"; a full-width
    /// slide (`.move(edge:)`) is banned because it fights the panel's vertical re-anchor.
    static let faceShift: CGFloat = 12

    /// Going in: the overview leaves to the left, the detail arrives from the right.
    static var overviewFaceTransition: AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .offset(x: -faceShift)),
            removal: .opacity.combined(with: .offset(x: -faceShift))
        )
    }

    /// Coming back: the detail leaves to the right, the overview returns from the left.
    static var detailFaceTransition: AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .offset(x: faceShift)),
            removal: .opacity.combined(with: .offset(x: faceShift))
        )
    }

    static var expandTransition: AnyTransition {
        .opacity
    }

    // MARK: - State timing (non-animation durations)

    /// The popover's fade-in on show: window alpha 0 → 1, ease-out. Short enough to
    /// read as "arrives" rather than "animates"; skipped under Reduce Motion.
    static let panelFadeIn: TimeInterval = 0.12

    /// How long an account's remove × stays armed after its first click (nanoseconds).
    static let removeConfirmNs: UInt64 = 3_000_000_000

    /// Clipboard "copied" feedback icon display duration (nanoseconds).
    static let clipboardFeedbackNs: UInt64 = 1_500_000_000

    /// Update check success message display duration (nanoseconds).
    static let updateCheckMessageNs: UInt64 = 2_500_000_000
}
