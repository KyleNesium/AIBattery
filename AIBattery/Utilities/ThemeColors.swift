import SwiftUI
import AppKit

/// Centralized color theming with colorblind-safe palette support.
///
/// Standard mode: green → gold → orange → red
/// Colorblind mode: blue → cyan → amber → purple (distinguishable for deuteranopia/protanopia)
///
/// All colors are tested against both light and dark backgrounds.
/// Custom colors use `adaptive(light:dark:)` to provide distinct variants per appearance.
enum ThemeColors {
    /// Cached colorblind flag — updated via KVO observer when the preference changes.
    /// `nonisolated(unsafe)` is acceptable here: writes happen exclusively from the
    /// main-queue observer closure below, and reads are a Bool (atomic on aligned memory)
    /// used only as a UI palette hint.
    nonisolated(unsafe) private(set) static var isColorblind: Bool = Self.resolveColorblind()

    /// The manual toggle OR the system's own "Differentiate without colour" setting.
    /// Someone who has already turned that on system-wide should not have to find a
    /// checkbox in this app's Settings to get the colourblind-safe palette.
    static func resolveColorblind(defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: UserDefaultsKeys.colorblindMode)
            || NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor
    }

    /// One-time KVO registration to keep isColorblind in sync with UserDefaults.
    /// `nonisolated(unsafe)` is fine — the value is set once at init and treated as
    /// an opaque token from then on.
    nonisolated(unsafe) private static let observer: NSObjectProtocol = NotificationCenter.default.addObserver(
        forName: UserDefaults.didChangeNotification,
        object: nil,
        queue: .main
    ) { _ in
        isColorblind = Self.resolveColorblind()
    }

    /// Call once at app launch to ensure the observer is registered.
    static func registerObserver() {
        _ = observer
    }

    /// Re-read the colorblind flag. Used by tests after changing the preference.
    static func refreshColorblindFlag() {
        isColorblind = resolveColorblind()
    }

    // MARK: - Light-mode palette

    // The system colours are tuned for dark backgrounds. On the light panel systemGreen
    // and systemOrange are about as bright as a grey bar track (~1.05:1 against the old
    // 30% track, so a bar read by hue alone) and ~2:1 as text. Light mode gets its own
    // deeper set instead; each clears 3:1 against the light track and 4.5:1 against the
    // panel as text, and `ThemeColorsTests` computes both from these constants. Opaque
    // sRGB, not dynamic, so tests can read them off the main thread.
    static let lightGreen = NSColor(srgbRed: 0x1A / 255, green: 0x7F / 255, blue: 0x37 / 255, alpha: 1)
    static let lightGold = NSColor(srgbRed: 0x92 / 255, green: 0x68 / 255, blue: 0x00 / 255, alpha: 1)
    static let lightOrange = NSColor(srgbRed: 0xBE / 255, green: 0x4E / 255, blue: 0x00 / 255, alpha: 1)
    static let lightRed = NSColor(srgbRed: 0xD0 / 255, green: 0x00 / 255, blue: 0x18 / 255, alpha: 1)
    static let lightBlue = NSColor(srgbRed: 0x00 / 255, green: 0x64 / 255, blue: 0xD2 / 255, alpha: 1)
    static let lightTeal = NSColor(srgbRed: 0x00 / 255, green: 0x76 / 255, blue: 0x84 / 255, alpha: 1)
    static let lightAmber = NSColor(srgbRed: 0x9C / 255, green: 0x64 / 255, blue: 0x00 / 255, alpha: 1)
    static let lightPurple = NSColor(srgbRed: 0x96 / 255, green: 0x28 / 255, blue: 0xB4 / 255, alpha: 1)
    static let lightPalette = [lightGreen, lightGold, lightOrange, lightRed, lightBlue, lightTeal, lightAmber, lightPurple]

    /// Amber for both colorblind palettes; deepened in light mode like the rest.
    static let amber = adaptive(light: lightAmber, dark: NSColor(srgbRed: 1.0, green: 0.75, blue: 0.0, alpha: 1))

    /// Gold for the 50–80% bar range. `systemYellow` on the light panel is lighter than
    /// the track itself, so light mode takes `lightGold`.
    private static let gold = adaptive(light: lightGold, dark: .systemYellow)

    /// Creates a SwiftUI Color that adapts between light and dark appearance.
    static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }

    /// The status palette: the system colour in dark mode, the deeper light-mode one in
    /// light mode. Every status, bar, band and trend colour in the popover is one of these.
    static let green = adaptive(light: lightGreen, dark: .systemGreen)
    static let orange = adaptive(light: lightOrange, dark: .systemOrange)
    static let red = adaptive(light: lightRed, dark: .systemRed)
    static let blue = adaptive(light: lightBlue, dark: .systemBlue)
    /// Colorblind mid band (bars).
    private static let teal = adaptive(light: lightTeal, dark: .systemTeal)
    /// Colorblind "degraded" / trend ↓ — the cyan roles.
    private static let cyan = adaptive(light: lightTeal, dark: .systemCyan)
    static let purple = adaptive(light: lightPurple, dark: .systemPurple)

    /// Color for a usage percentage (0–100).
    static func barColor(percent: Double) -> Color {
        if isColorblind {
            switch percent {
            case 0..<50: return blue
            case 50..<80: return teal
            case 80..<95: return amber
            default: return purple
            }
        }
        switch percent {
        case 0..<50: return green
        case 50..<80: return gold
        case 80..<95: return orange
        default: return red
        }
    }

    /// Color for a health band.
    static func bandColor(_ band: HealthBand) -> Color {
        if isColorblind {
            switch band {
            case .green: return blue
            case .orange: return amber
            case .red: return purple
            case .unknown: return .gray
            }
        }
        switch band {
        case .green: return green
        case .orange: return orange
        case .red: return red
        case .unknown: return .gray
        }
    }

    /// Color for a status indicator (system status page).
    static func statusColor(_ indicator: StatusIndicator) -> Color {
        if isColorblind {
            switch indicator {
            case .operational: return blue
            case .degradedPerformance: return cyan
            case .maintenance: return blue
            case .partialOutage: return amber
            case .majorOutage: return purple
            case .unknown: return .gray
            }
        }
        switch indicator {
        case .operational: return green
        case .degradedPerformance: return gold
        case .maintenance: return blue
        case .partialOutage: return orange
        case .majorOutage: return red
        case .unknown: return .gray
        }
    }

    /// Accent color for charts and data visualizations.
    static var chartAccent: Color {
        isColorblind ? blue : orange
    }

    /// Color for the "caution" semantic (idle badges, staleness, warnings).
    static var caution: Color {
        isColorblind ? amber : orange
    }

    /// Color for trend direction arrows.
    static func trendColor(_ direction: TrendDirection) -> Color {
        switch direction {
        case .up: isColorblind ? amber : orange
        case .down: isColorblind ? cyan : green
        case .flat: .primary.opacity(0.5)
        }
    }

    /// Color for danger/error states (throttled, auth errors, critical warnings).
    static var danger: Color {
        isColorblind ? purple : red
    }

    /// Color for interactive links and action buttons.
    static var action: Color { .accentColor }

    /// Color for the update-available arrow.
    static var updateAvailable: Color {
        isColorblind ? amber : gold
    }

    /// Color for success confirmations (e.g. "Up to date", "Reset").
    static var success: Color {
        isColorblind ? blue : green
    }

    // MARK: - Text label colors

    /// Secondary-level text — darker than system `.secondary` in light mode for readability.
    static let secondaryLabel: Color = adaptive(
        light: NSColor(white: 0.0, alpha: 0.7),
        dark: NSColor(white: 1.0, alpha: 0.55)
    )

    /// Tertiary-level text — much darker than system `.tertiary` in light mode.
    /// Replaces `.tertiary` / `.quaternary` foregroundStyle for readability on light backgrounds.
    static let tertiaryLabel: Color = adaptive(
        light: NSColor(white: 0.0, alpha: 0.55),
        // 0.35 composites to ~3.2:1 against the dark panel — under the 4.5:1 AA needs for
        // the 10pt `tinyLabel` this is always paired with (resets, countdowns, captions).
        dark: NSColor(white: 1.0, alpha: 0.50)
    )

    /// Inactive stroke — the project's canonical "subtle secondary outline" used
    /// for unselected segmented-control borders, inactive auto-mode ring, etc.
    /// Centralizes the prior `Color.secondary.opacity(…)` pattern.
    static let inactiveStroke: Color = .secondary

    /// Shadow color for elevated controls (selected tab fill, hovered cards).
    /// Wraps the raw black-with-opacity pattern that was scattered across views.
    static let shadowColor: Color = .black

    // MARK: - Interactive state colors

    /// Tint of the provider's mark and everything lit in its colour — Anthropic's
    /// terracotta for Claude; for Codex `Color.primary`, because OpenAI's mark is
    /// monochrome (white on dark, black on light) and the green used until 3.6.1 is not
    /// a colour OpenAI uses. A literal and a SwiftUI semantic colour (not dynamic
    /// NSColors) so they are safe to compare off-main in tests.
    ///
    /// The terracotta is carried at `providerTintOpacity` rather than full strength: it
    /// is the only saturated colour in an otherwise monochrome popover, and at 1.0 it
    /// pulled the eye before the numbers did. The Codex tint has no saturation to soften,
    /// and a dimmed white reads as a disabled mark. Everything provider-tinted draws
    /// from here — mark, glow, live dot, card wash, chevron — so they stay in step
    /// instead of drifting apart one call site at a time.
    static func providerBadge(_ provider: AIProvider) -> Color {
        switch provider {
        case .claude: providerBadgeOpaque(provider).opacity(providerTintOpacity)
        case .codex: providerBadgeOpaque(provider)
        }
    }

    /// How present Claude's terracotta is. Lower than it looks: the tint still has to
    /// survive on the thin strokes and small marks that use it, so this is a softening,
    /// not a fade.
    static let providerTintOpacity: Double = 0.78

    /// The tints at full strength. Use only where the colour is composited onto a known
    /// background and needs no softening of its own — `providerBadge` is the default.
    static func providerBadgeOpaque(_ provider: AIProvider) -> Color {
        switch provider {
        case .claude: Color(red: 0.85, green: 0.47, blue: 0.34)
        case .codex: .primary
        }
    }

    // MARK: - Adaptive wash alphas

    //
    // Named rather than written inline in the `adaptive(light:dark:)` calls below,
    // because an inline literal cannot be asserted: it only exists inside a dynamic
    // NSColor, and resolving one of those off the main thread deadlocks the headless
    // test runner. These are plain `Double`s, so `ThemeColorsTests` can pin them — and
    // CONSTANTS.md can name the constant instead of a number that goes stale. Six of
    // these drifted out of the spec before they had names.

    /// Neutral hover wash. Faint on purpose: a hover hints that something is clickable and
    /// should not paint a block over the panel.
    static let hoverFillAlpha: Double = 0.04

    /// Hairline edge of the neutral hover wash. Every highlight is a fill plus this edge;
    /// a fill on its own reads as a smudge rather than a shape.
    static let hoverStrokeAlpha: Double = 0.08

    /// Hover wash for a click-to-copy element — one step above `hoverFillAlpha`, so the
    /// stronger affordance reads as stronger.
    static let copyableHoverFillAlpha: Double = 0.10

    /// Bar-gauge track. Light 0.10: contrast against the fill comes from the deeper
    /// light-mode palette, not a dark track. 0.14 measured under 3:1 against the system
    /// fills, and 0.30 was worse still — a 30% grey is as bright as systemGreen, so the
    /// bar read by hue alone and sat on the panel as a heavy slab.
    static let trackFillLightAlpha: Double = 0.10
    static let trackFillDarkAlpha: Double = 0.1

    /// Subtle badge background (e.g. the "beta" label).
    static let badgeFillLightAlpha: Double = 0.09
    static let badgeFillDarkAlpha: Double = 0.06

    /// Hover highlight for interactive elements (buttons, chevrons, headers).
    /// Deliberately faint (4%): a hover hints that something is clickable and should not
    /// paint a block over the panel. Far under the selected tab's `surfaceLevel2`.
    static let hoverFill: Color = adaptive(
        light: NSColor(white: 0.0, alpha: hoverFillAlpha),
        dark: NSColor(white: 1.0, alpha: hoverFillAlpha)
    )

    /// Hairline edge for a neutral hover highlight. Every highlight in the popover is a
    /// fill plus this edge; a fill on its own reads as a smudge rather than a shape.
    static let hoverStroke: Color = adaptive(
        light: NSColor(white: 0.0, alpha: hoverStrokeAlpha),
        dark: NSColor(white: 1.0, alpha: hoverStrokeAlpha)
    )

    /// Stronger hover highlight for copyable elements (signals "click to copy"). Kept a
    /// step above `hoverFill`.
    static let copyableHoverFill: Color = adaptive(
        light: NSColor(white: 0.0, alpha: copyableHoverFillAlpha),
        dark: NSColor(white: 1.0, alpha: copyableHoverFillAlpha)
    )

    /// Divider opacity (StyledDivider).
    static let dividerOpacity: Double = 0.3

    /// Overlay backdrop opacity (tutorial, modal dimming).
    static let overlayBackdropOpacity: Double = 0.4

    /// Inactive dot/indicator opacity (step indicators, deselected controls).
    static let inactiveIndicatorOpacity: Double = 0.45

    /// Subtle border opacity for unhovered/inactive outlines.
    static let subtleBorderOpacity: Double = 0.2

    /// Medium border opacity for hovered outlines.
    static let hoverBorderOpacity: Double = 0.3

    /// Active-state label opacity for secondary text.
    static let activeLabelOpacity: Double = 0.5

    /// Focus ring opacity (keyboard focus indicators).
    static let focusRingOpacity: Double = 0.6

    /// Shadow opacity for raised elements (selected tab pill).
    static let shadowOpacity: Double = 0.25

    /// Disabled control opacity multiplier (picker, chevrons).
    static let disabledOpacity: Double = 0.55

    /// Deeply disabled control opacity (chevron arrows when at boundary).
    static let disabledDeepOpacity: Double = 0.25

    /// Subtle element fill opacity (banner backgrounds, auto mode fills).
    /// Overview row highlight. Tinted with the account's provider colour rather than a
    /// flat grey: the brand mark is already on the row, so the highlight belongs to that
    /// account instead of looking like a generic selection block. Kept to a whisper —
    /// the hairline stroke, not the fill, is what gives the row its shape.
    ///
    /// The fill is the *body* of that wash and stays fainter than the edge: past about
    /// 0.1 the tint reads as a coloured panel laid over the card and compete
    /// with the bars inside it. Both were lifted a step (0.04 → 0.07, 0.18 → 0.24) after
    /// the quieter pair barely registered on a bright desktop; the gap between them is
    /// what keeps the row shaped by its hairline rather than filled in. Lowered a notch
    /// again in 3.6.1 (0.07 → 0.05, 0.24 → 0.18) on Kyle's review that the hover still
    /// glowed too much once the rest of the popover went quieter; the gap is kept.
    static let rowHoverTintOpacity: Double = 0.05
    static let rowHoverStrokeOpacity: Double = 0.18
    /// How far the "beta" label sits behind the tertiary label it is drawn in.
    static let betaBadgeOpacity: Double = 0.75

    /// Glow behind a navigation chevron on hover, in the account's own colour — the
    /// chevron lights up rather than sitting in a box. 0.95 until 3.6.1, then lowered in
    /// two passes on Kyle's review: at near-full strength the bloom read as a neon halo
    /// next to the quieter popover, and 0.5 was still too loud.
    static let chevronGlowOpacity: Double = 0.3

    /// Low point of the live dot's breath. High enough that it never looks switched off.
    static let liveDotDimOpacity: Double = 0.55

    /// Bloom behind a hovered brand mark, in the provider's own colour. Lower than the
    /// chevron's glow: the mark is a dense shape rather than a thin glyph, so the same
    /// strength would spill past it into a halo. 0.55 until 3.6.1, lowered with the
    /// chevron's so the hover stays a hint rather than a highlight.
    static let markGlowOpacity: Double = 0.2

    static let subtleElementOpacity: Double = 0.12

    /// White highlight along the top of a gauge fill, fading to nothing at the bottom.
    /// Faint: it should register as a surface catching light, never as a second colour.
    static let barHighlightOpacity: Double = 0.22

    /// Subtle border/stroke opacity (banner outlines).
    static let subtleStrokeOpacity: Double = 0.35

    /// Chart gradient start opacity.
    static let chartGradientStartOpacity: Double = 0.3

    /// Chart gradient end opacity.
    static let chartGradientEndOpacity: Double = 0.1

    /// Active element accent opacity (auto mode stroke, active glow).
    static let activeAccentOpacity: Double = 0.6

    /// Active element fill opacity (auto mode selected background).
    static let activeElementFillOpacity: Double = 0.15

    /// Enabled control opacity (chevron buttons, active controls).
    static let enabledControlOpacity: Double = 0.6

    // MARK: - Panel background

    /// The light panel's white level, named so the contrast tests can composite against it.
    static let panelLightWhite: CGFloat = 0.965

    /// Panel background that matches native macOS dark mode panels (Battery, Wi-Fi).
    /// Dark mode: rgb(28,28,30) — the standard system dark panel color.
    /// Light mode: rgb(246,246,246) — standard system light panel color.
    ///
    /// Deliberately **opaque**. Translucency was tried here and reverted: the panel has
    /// no `NSVisualEffectView` behind it, so a lower alpha is the raw desktop showing
    /// through rather than frosted glass, and it costs text contrast over a busy
    /// wallpaper for no gain.
    static let panelBackground: Color = adaptive(
        light: NSColor(white: panelLightWhite, alpha: 1.0),
        dark: NSColor(red: 0.11, green: 0.11, blue: 0.118, alpha: 1.0)
    )

    // MARK: - Surface elevation (dark mode depth hierarchy)

    /// Level 1 surface — card/section background. Slightly raised from panel.
    static let surfaceLevel1: Color = adaptive(
        light: NSColor(white: 0.0, alpha: 0.03),
        dark: NSColor(white: 1.0, alpha: 0.03)
    )

    /// Level 2 surface — raised interactive elements (selected tabs, active controls).
    static let surfaceLevel2: Color = adaptive(
        light: NSColor(white: 1.0, alpha: 0.9),
        dark: NSColor(white: 1.0, alpha: 0.18)
    )

    // MARK: - Track & background colors

    /// Background for bar gauge tracks. See `trackFillLightAlpha` for the light value.
    static let trackFill: Color = adaptive(
        light: NSColor(white: 0.0, alpha: trackFillLightAlpha),
        dark: NSColor(white: 1.0, alpha: trackFillDarkAlpha)
    )

    /// Subtle badge background (e.g., "binding" label).
    static let badgeFill: Color = adaptive(
        light: NSColor(white: 0.0, alpha: badgeFillLightAlpha),
        dark: NSColor(white: 1.0, alpha: badgeFillDarkAlpha)
    )

    /// Deep gold for the menu bar star on light backgrounds where systemYellow washes out.
    static let menuBarGold = NSColor(red: 0.72, green: 0.56, blue: 0.0, alpha: 1.0)

    /// NSColor variant for menu bar icon — rate limit thresholds (50/80/95).
    /// When `isDarkMenuBar` is provided, the 50-79% band uses a darker gold on light
    /// backgrounds for contrast (systemYellow is nearly invisible on a light menu bar).
    static func barNSColor(percent: Double, isDarkMenuBar: Bool? = nil) -> NSColor {
        if isColorblind {
            switch percent {
            case 0..<50: return .systemBlue
            case 50..<80: return isDarkMenuBar == false ? menuBarGold : .systemTeal
            case 80..<95: return NSColor(red: 1.0, green: 0.75, blue: 0.0, alpha: 1.0)
            default: return .systemPurple
            }
        }
        switch percent {
        case 0..<50: return .systemGreen
        case 50..<80: return isDarkMenuBar == false ? menuBarGold : .systemYellow
        case 80..<95: return .systemOrange
        default: return .systemRed
        }
    }

    /// NSColor for context health — matches HealthBand thresholds (60/80).
    /// Green < 60%, orange 60–80%, red >= 80%.
    static func contextHealthNSColor(percent: Double) -> NSColor {
        if isColorblind {
            switch percent {
            case 0..<60: return .systemBlue
            case 60..<80: return NSColor(red: 1.0, green: 0.75, blue: 0.0, alpha: 1.0)
            default: return .systemPurple
            }
        }
        switch percent {
        case 0..<60: return .systemGreen
        case 60..<80: return .systemOrange
        default: return .systemRed
        }
    }
}
