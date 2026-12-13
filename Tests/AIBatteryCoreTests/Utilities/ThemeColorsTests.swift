import Testing
import SwiftUI
@testable import AIBatteryCore

@Suite("ThemeColors", .serialized)
struct ThemeColorsTests {
    private func setColorblind(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: UserDefaultsKeys.colorblindMode)
        ThemeColors.refreshColorblindFlag()
    }

    // MARK: - Provider badges

    /// Each provider gets its own badge tint in the header chip (names sit next to
    /// the badge, so the colors are a recognition aid, never the only signal).
    @Test func providerBadge_tintsDifferPerProvider() {
        #expect(ThemeColors.providerBadge(.claude) != ThemeColors.providerBadge(.codex))
    }

    // MARK: - Bar colors return distinct values per range

    @Test func barColor_allRanges_returnDistinctColors() {
        setColorblind(false)

        let low = ThemeColors.barColor(percent: 25)
        let mid = ThemeColors.barColor(percent: 65)
        let high = ThemeColors.barColor(percent: 85)
        let critical = ThemeColors.barColor(percent: 96)

        #expect(low != mid)
        #expect(mid != high)
        #expect(high != critical)
    }

    @Test func barColor_colorblind_returnDistinctColors() {
        setColorblind(true)
        defer { setColorblind(false) }

        let low = ThemeColors.barColor(percent: 25)
        let mid = ThemeColors.barColor(percent: 65)
        let high = ThemeColors.barColor(percent: 85)
        let critical = ThemeColors.barColor(percent: 96)

        #expect(low != mid)
        #expect(mid != high)
        #expect(high != critical)
    }

    // MARK: - Band colors

    @Test func bandColor_allBands_returnDistinctColors() {
        setColorblind(false)

        let green = ThemeColors.bandColor(.green)
        let orange = ThemeColors.bandColor(.orange)
        let red = ThemeColors.bandColor(.red)
        let unknown = ThemeColors.bandColor(.unknown)

        #expect(green != orange)
        #expect(orange != red)
        #expect(red != unknown)
    }

    @Test func bandColor_colorblind_allBands_distinct() {
        setColorblind(true)
        defer { setColorblind(false) }

        let green = ThemeColors.bandColor(.green)
        let orange = ThemeColors.bandColor(.orange)
        let red = ThemeColors.bandColor(.red)

        #expect(green != orange)
        #expect(orange != red)
    }

    // MARK: - Status colors

    @Test func statusColor_operational_notGray() {
        setColorblind(false)
        let color = ThemeColors.statusColor(.operational)
        #expect(color != .gray)
    }

    @Test func statusColor_majorOutage_notGreen() {
        setColorblind(false)
        let color = ThemeColors.statusColor(.majorOutage)
        #expect(color != .green)
    }

    @Test func statusColor_colorblind_operational() {
        setColorblind(true)
        defer { setColorblind(false) }
        let color = ThemeColors.statusColor(.operational)
        #expect(color != .gray)
    }

    // MARK: - NSColor variant

    @Test func barNSColor_allRanges_returnDistinctColors() {
        setColorblind(false)

        let low = ThemeColors.barNSColor(percent: 25)
        let mid = ThemeColors.barNSColor(percent: 65)
        let high = ThemeColors.barNSColor(percent: 85)
        let critical = ThemeColors.barNSColor(percent: 96)

        #expect(low != mid)
        #expect(mid != high)
        #expect(high != critical)
    }

    @Test func barNSColor_colorblind_returnDistinctColors() {
        setColorblind(true)
        defer { setColorblind(false) }

        let low = ThemeColors.barNSColor(percent: 25)
        let mid = ThemeColors.barNSColor(percent: 65)
        let high = ThemeColors.barNSColor(percent: 85)
        let critical = ThemeColors.barNSColor(percent: 96)

        #expect(low != mid)
        #expect(mid != high)
        #expect(high != critical)
    }

    // MARK: - isDarkMenuBar gold override

    @Test func barNSColor_lightMenuBar_usesGoldInMidBand() {
        setColorblind(false)
        let color = ThemeColors.barNSColor(percent: 65, isDarkMenuBar: false)
        #expect(color == ThemeColors.menuBarGold)
    }

    @Test func barNSColor_darkMenuBar_usesSystemYellowInMidBand() {
        setColorblind(false)
        let color = ThemeColors.barNSColor(percent: 65, isDarkMenuBar: true)
        #expect(color == .systemYellow)
    }

    @Test func barNSColor_nilMenuBar_usesSystemYellowInMidBand() {
        setColorblind(false)
        let color = ThemeColors.barNSColor(percent: 65)
        #expect(color == .systemYellow)
    }

    @Test func barNSColor_colorblind_lightMenuBar_usesGoldInMidBand() {
        setColorblind(true)
        defer { setColorblind(false) }
        let color = ThemeColors.barNSColor(percent: 65, isDarkMenuBar: false)
        #expect(color == ThemeColors.menuBarGold)
    }

    @Test func barNSColor_colorblind_darkMenuBar_usesSystemTealInMidBand() {
        setColorblind(true)
        defer { setColorblind(false) }
        let color = ThemeColors.barNSColor(percent: 65, isDarkMenuBar: true)
        #expect(color == .systemTeal)
    }

    @Test func barNSColor_lightMenuBar_outsideMidBand_ignoresFlag() {
        setColorblind(false)
        // Low band still green, critical band still red — isDarkMenuBar only affects 50-80
        let low = ThemeColors.barNSColor(percent: 25, isDarkMenuBar: false)
        let critical = ThemeColors.barNSColor(percent: 96, isDarkMenuBar: false)
        #expect(low == .systemGreen)
        #expect(critical == .systemRed)
    }

    // MARK: - Semantic colors

    @Test func chartAccent_standard_notBlue() {
        setColorblind(false)
        #expect(ThemeColors.chartAccent != .blue)
    }

    @Test func chartAccent_colorblind_isBlue() {
        setColorblind(true)
        defer { setColorblind(false) }
        #expect(ThemeColors.chartAccent == ThemeColors.blue)
    }

    @Test func caution_standard_notRed() {
        setColorblind(false)
        #expect(ThemeColors.caution != .red)
    }

    @Test func trendColor_allDirections_distinct() {
        setColorblind(false)
        let up = ThemeColors.trendColor(.up)
        let down = ThemeColors.trendColor(.down)
        let flat = ThemeColors.trendColor(.flat)
        #expect(up != down)
        #expect(up != flat)
    }

    // MARK: - Danger color

    @Test func danger_standard_isRed() {
        setColorblind(false)
        #expect(ThemeColors.danger == ThemeColors.red)
    }

    @Test func danger_colorblind_isPurple() {
        setColorblind(true)
        defer { setColorblind(false) }
        #expect(ThemeColors.danger == ThemeColors.purple)
    }

    @Test func danger_differentFromCaution() {
        setColorblind(false)
        #expect(ThemeColors.danger != ThemeColors.caution)
    }

    @Test func danger_colorblind_differentFromCaution() {
        setColorblind(true)
        defer { setColorblind(false) }
        #expect(ThemeColors.danger != ThemeColors.caution)
    }

    // MARK: - Boundary values

    @Test func barColor_exactBoundaries() {
        setColorblind(false)
        // Test exact boundary values
        let at0 = ThemeColors.barColor(percent: 0)
        let at50 = ThemeColors.barColor(percent: 50)
        let at80 = ThemeColors.barColor(percent: 80)
        let at95 = ThemeColors.barColor(percent: 95)
        // 0 is in green range, 50 starts yellow, 80 starts orange, 95 starts red
        #expect(at0 != at50)
        #expect(at50 != at80)
        #expect(at80 != at95)
    }

    // MARK: - Context health color (moved from MenuBarIconTests to avoid races)

    @Test func contextHealthNSColor_matchesHealthBandThresholds() {
        setColorblind(false)
        let green = ThemeColors.contextHealthNSColor(percent: 50)
        let orange = ThemeColors.contextHealthNSColor(percent: 70)
        let red = ThemeColors.contextHealthNSColor(percent: 85)
        #expect(green != orange)
        #expect(orange != red)
        #expect(green == .systemGreen)
        #expect(red == .systemRed)
    }

    // MARK: - v2.3.1 semantic-stroke tokens

    @Test func inactiveStroke_isSecondary() {
        // Pin: ThemeColors.inactiveStroke must resolve to .secondary so that
        // MetricToggleView's unselected ring and TutorialOverlay's inactive
        // step dots stay tied to system secondary tinting.
        #expect(ThemeColors.inactiveStroke == .secondary)
    }

    @Test func shadowColor_isBlack() {
        // Pin: ThemeColors.shadowColor must stay .black — MetricToggleView's
        // selected-tab shadow and TutorialOverlay's backdrop both opacity-mix
        // off this token, and the visual result is calibrated against pure black.
        #expect(ThemeColors.shadowColor == .black)
    }

    // MARK: - Overview row hover wash

    /// The hovered card's provider-tinted wash is two layers, and they are not
    /// interchangeable: the fill is the *body* of the glow and the stroke is its edge.
    /// The fill must stay the fainter of the two — it covers the whole card, including
    /// the bars, so at the stroke's weight it reads as a coloured panel laid over the
    /// content rather than a highlight under it.
    @Test func rowHoverFill_staysFainterThanItsEdge() {
        #expect(ThemeColors.rowHoverTintOpacity < ThemeColors.rowHoverStrokeOpacity)
        #expect(ThemeColors.rowHoverTintOpacity > 0)
    }

    /// The edge is what gives the row its shape — the fill alone is a blob. Pinned so a
    /// change to it is deliberate: 0.24 → 0.18 in 3.6.1 on Kyle's review.
    @Test func rowHoverStroke_keepsItsWeight() {
        #expect(ThemeColors.rowHoverStrokeOpacity == 0.18)
    }

    /// The fill is pinned too, not just the relation: with only `fill < stroke` asserted
    /// a value could drift unnoticed, and the CHANGELOG once shipped describing a
    /// reverted one. History: 0.04 → 0.07 (too faint on a bright desktop) → 0.05 in
    /// 3.6.1, once the quieter popover made 0.07 read as a glow.
    @Test func rowHoverFill_keepsItsWeight() {
        #expect(ThemeColors.rowHoverTintOpacity == 0.05)
    }

    // MARK: - Adaptive wash alphas

    /// These are the values that actually drifted. They sat inline inside
    /// `adaptive(light:dark:)` where nothing could read them back — resolving a dynamic
    /// NSColor off the main thread deadlocks the headless runner — so six spec entries
    /// went stale without a single test noticing. Named `Double`s are just numbers.
    @Test func washAlphas_keepTheirValues() {
        #expect(ThemeColors.hoverFillAlpha == 0.04)
        #expect(ThemeColors.hoverStrokeAlpha == 0.08)
        #expect(ThemeColors.copyableHoverFillAlpha == 0.10)
        #expect(ThemeColors.trackFillLightAlpha == 0.10)
        #expect(ThemeColors.trackFillDarkAlpha == 0.1)
        #expect(ThemeColors.badgeFillLightAlpha == 0.09)
        #expect(ThemeColors.badgeFillDarkAlpha == 0.06)
    }

    /// The ordering between them is the design rule, and it outlives any one value: a
    /// hover hint stays under the stronger click-to-copy affordance.
    @Test func washAlphas_keepTheirOrdering() {
        #expect(ThemeColors.hoverFillAlpha < ThemeColors.copyableHoverFillAlpha)
        #expect(ThemeColors.hoverFillAlpha < ThemeColors.hoverStrokeAlpha)
    }

    // MARK: - Light-mode contrast

    /// WCAG relative luminance of one sRGB channel value in 0…1.
    private func linear(_ v: Double) -> Double {
        v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
    }

    private func luminance(_ color: NSColor) throws -> Double {
        let c = try #require(color.usingColorSpace(.sRGB))
        return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
    }

    private func contrast(_ color: NSColor, againstGrey grey: Double) throws -> Double {
        let a = try luminance(color), b = linear(grey)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Every light-mode status colour is used both as a bar fill and as text. As a fill
    /// it must clear 3:1 against the track it ends on (WCAG non-text contrast), and as
    /// text 4.5:1 against the panel. The system colours fail both on a light panel:
    /// systemGreen measured ~1.05:1 against the old 30% track and ~2:1 as text.
    @Test func lightPalette_clearsTrackAndTextContrast() throws {
        let panel = Double(ThemeColors.panelLightWhite)
        let track = panel * (1 - ThemeColors.trackFillLightAlpha)
        for color in ThemeColors.lightPalette {
            #expect(try contrast(color, againstGrey: track) >= 3.0, "\(color) on the track")
            #expect(try contrast(color, againstGrey: panel) >= 4.5, "\(color) as text")
        }
    }

    // MARK: - Provider tint strength

    /// Claude's terracotta is the only saturated colour in an otherwise monochrome
    /// popover, so it is carried softened rather than at full strength — at 1.0 it
    /// pulled the eye before the numbers did. Every provider-tinted element
    /// (mark, glow, live dot, card wash, chevron) draws from `providerBadge`, so the one
    /// opacity keeps them in step instead of drifting apart per call site.
    @Test func providerTints_areSoftenedButStillPresent() {
        #expect(ThemeColors.providerTintOpacity < 1.0)
        // Not a fade: the tint has to survive on thin strokes and small marks.
        #expect(ThemeColors.providerTintOpacity > 0.6)
    }

    /// The softened tints must still be told apart, and must still differ from the
    /// full-strength pair they are derived from.
    @Test func providerTints_stayDistinctAfterSoftening() {
        #expect(ThemeColors.providerBadge(.claude) != ThemeColors.providerBadge(.codex))
        #expect(ThemeColors.providerBadgeOpaque(.claude) != ThemeColors.providerBadgeOpaque(.codex))
        #expect(ThemeColors.providerBadge(.claude) != ThemeColors.providerBadgeOpaque(.claude))
    }

    /// OpenAI's mark is monochrome, so Codex is tinted in the label colour — white in
    /// dark mode — and glows white. It was a green OpenAI does not use until 3.6.1. Not
    /// softened: there is no saturation to soften, and a dimmed white reads as disabled.
    @Test func codexTint_isMonochromeAndUnsoftened() {
        #expect(ThemeColors.providerBadge(.codex) == Color.primary)
    }
}
