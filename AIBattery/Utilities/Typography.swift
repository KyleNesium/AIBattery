import SwiftUI

/// Centralized typography constants for the AI Battery menu bar app.
///
/// **Type scale** (minor third ratio ~1.2×, anchored at 10pt base):
///   9pt (icons) → 10pt (base) → 11pt (body) → 12pt (emphasis) → 14pt (hero)
///   System text styles (caption, caption2, subheadline, headline) are used
///   where Dynamic Type scaling is desirable.
///
/// Use these named tokens instead of inline `.font()` calls to ensure consistency
/// and enable design-wide changes from a single location.
///
/// Pattern matches ThemeColors: caseless enum used as a pure namespace.
enum Typography {
    // MARK: - Scale anchors (fixed pt)

    /// Icon-only minimum — 9pt. Not for text; only SF Symbols.
    static let iconSmall: Font = .system(size: 9)

    /// Base size for compact labels and monospaced values — 10pt.
    static let base: Font = .system(size: 10)

    /// Body labels in settings and auth — 11pt medium.
    static let bodyLabel: Font = .system(size: 11, weight: .medium)

    /// Emphasized metric value — 12pt bold.
    static let heroValue: Font = .system(size: 12, weight: .bold)

    /// Hero display — 14pt. Largest fixed size in the popover.
    static let heroTitle: Font = .system(size: 14)

    // MARK: - Section headers (system text styles — scale with Dynamic Type)

    /// CollapsibleSectionHeader title text — subheadline bold.
    static let sectionHeader: Font = .subheadline.bold()

    /// Button and action label text (e.g. "Install Update").
    static let buttonLabel: Font = .subheadline.weight(.medium)

    /// Section sub-labels and footer text.
    static let caption: Font = .caption

    /// Small auxiliary text and timestamps.
    static let tinyLabel: Font = .caption2

    // MARK: - Tabular numerals (for numeric alignment)

    //
    // "mono" here means monospaced *digits*, not a monospaced typeface. Until 3.6.1
    // these were SF Mono, which set every number, timestamp and badge in a second
    // typeface beside the proportional labels and made the popover read as a developer
    // tool. Tabular digits keep the columns aligned in the one system face.

    /// Primary numeric display (rate limit %, large values).
    static let monoValue: Font = .system(.headline, weight: .semibold).monospacedDigit()

    /// Medium value (project totals, the card's headline percent).
    static let monoValueMedium: Font = .system(.subheadline, weight: .semibold).monospacedDigit()

    /// Standard numeric caption (small token counts, slider values).
    static let monoCaption: Font = .caption.monospacedDigit()

    /// Small numeric caption (secondary metrics).
    static let monoCaptionSmall: Font = .caption2.monospacedDigit()

    /// Compact numeric label (card columns, footer timestamps) — 10pt base.
    static let monoTiny: Font = .system(size: 10).monospacedDigit()

    // MARK: - Monospaced typeface (identifiers only)

    /// Text the user reads or types character by character: the pasted sign-in code
    /// and the API key field. The only places a monospaced face earns its keep.
    static let codeCaption: Font = .system(.caption, design: .monospaced)

    /// The session-id prefix beside a collapsed Context header — a hash, not a number.
    static let codeTiny: Font = .system(size: 10, design: .monospaced)

    // MARK: - Semantic aliases

    /// Chevron icon inside CollapsibleSectionHeader — compact bold glyph.
    static let chevronIcon: Font = .system(size: 9, weight: .bold)

    /// Provider symbol fallback in the header mark slot (only if the SVG mark fails to load).
    static let badgeSymbol: Font = .system(size: 10, weight: .bold)

    /// Account identity in the header chip — the popover's title line. 12pt semibold:
    /// 11pt subheadline read cramped, 13pt body made the whole header too big; the
    /// air comes from the gaps (`Layout.accountChipSpacing`), not from size.
    static let accountTitle: Font = .system(size: 12, weight: .semibold)

    /// The chip's switcher glyph (`chevron.down`, hugging the name) — small and quiet.
    static let switcherChevron: Font = .system(size: 8, weight: .semibold)

    /// Navigation chevrons: the card's drill-in arrow and the detail header's back
    /// arrow. Larger than `switcherChevron` — that one is a hint attached to a title,
    /// these are controls you aim at. The two share a size and weight so going in and
    /// coming back feel like one gesture reversed.
    ///
    /// Bold, not medium: at 11pt in `tertiaryLabel` grey a medium chevron is a hairline
    /// next to the card's bars and reads as decoration. Semibold was tried first and the
    /// step was invisible at this size and tone — the glyph is six thin strokes' worth of
    /// ink, so the weight has to move two steps to register at all.
    static let navChevron: Font = .system(size: 11, weight: .bold)

    /// Header Settings gear — 12pt regular. `bodyLabel` (11pt medium) rendered the
    /// stroked gear visibly heavier than the chip's 8pt chevron; both header controls
    /// now share one weight and one tone (secondary at rest, primary on hover).
    static let headerGear: Font = .system(size: 12, weight: .regular)

    /// Badge/tag label text (e.g. "binding" pill in session views).
    static let badgeLabel: Font = .system(size: 10, weight: .medium)

    /// "beta" beside a section title — a notch smaller than `badgeLabel` and unweighted,
    /// so it qualifies the heading rather than competing with it.
    static let betaBadge: Font = .system(size: 9, weight: .regular)

    /// Auth flow icon — 13pt for large SF Symbol in sign-in button.
    static let authIcon: Font = .system(size: 13)

    /// Medium icon for empty/error state views — 20pt SF Symbol.
    static let stateIcon: Font = .system(size: 20)

    /// Large tutorial/onboarding icon — 28pt SF Symbol.
    static let largeIcon: Font = .system(size: 28)

    /// Decorative SF Symbol — 9pt icon floor.
    static let decorativeIcon: Font = iconSmall

    /// Clipboard feedback icon in copyable modifier.
    static let clipboardIcon: Font = iconSmall

    /// Trend change symbol (↑/↓) — semibold for visual weight.
    static let trendSymbol: Font = .system(size: 11, weight: .semibold)

    /// The severity glyph inset in the footer's status dot. Sized against
    /// `Layout.dotSizeSmall` (6pt) so the two stay in proportion.
    static let statusDotSymbol: Font = .system(size: Layout.dotSizeSmall * 0.72, weight: .bold)

    /// Collapsed trend label — compact, tabular digits, 10pt.
    static let trendLabelSmall: Font = .system(size: 10, weight: .semibold).monospacedDigit()

    /// Auto mode "A" button label — heavy rounded for icon-like feel.
    static let autoModeLabel: Font = .system(size: 10, weight: .heavy, design: .rounded)
}
