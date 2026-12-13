import Testing
import SwiftUI
@testable import AIBatteryCore

@Suite("Typography")
struct TypographyTests {
    @Test func sectionHeader_isSubheadlineBold() {
        #expect(Typography.sectionHeader == Font.subheadline.bold())
    }

    @Test func chevronIcon_isSize9Bold() {
        #expect(Typography.chevronIcon == Font.system(size: 9, weight: .bold))
    }

    @Test func heroTitle_isSize14() {
        #expect(Typography.heroTitle == Font.system(size: 14))
    }

    @Test func heroValue_isSize12Bold() {
        #expect(Typography.heroValue == Font.system(size: 12, weight: .bold))
    }

    @Test func bodyLabel_isSize11Medium() {
        #expect(Typography.bodyLabel == Font.system(size: 11, weight: .medium))
    }

    @Test func caption_isCaption() {
        #expect(Typography.caption == Font.caption)
    }

    @Test func tinyLabel_isCaption2() {
        #expect(Typography.tinyLabel == Font.caption2)
    }

    /// "mono" tokens are the system face with tabular digits, not SF Mono: a second
    /// typeface on every number made the popover read as a developer tool.
    @Test func monoTokens_areTabularDigitsInTheSystemFace() {
        #expect(Typography.monoValue == Font.system(.headline, weight: .semibold).monospacedDigit())
        #expect(Typography.monoValueMedium == Font.system(.subheadline, weight: .semibold).monospacedDigit())
        #expect(Typography.monoCaption == Font.caption.monospacedDigit())
        #expect(Typography.monoCaptionSmall == Font.caption2.monospacedDigit())
        #expect(Typography.monoTiny == Font.system(size: 10).monospacedDigit())
        #expect(Typography.badgeLabel == Font.system(size: 10, weight: .medium))
    }

    /// The monospaced typeface survives only where text is read character by character.
    @Test func codeTokens_keepTheMonospacedFace() {
        #expect(Typography.codeCaption == Font.system(.caption, design: .monospaced))
        #expect(Typography.codeTiny == Font.system(size: 10, design: .monospaced))
    }

    @Test func buttonLabel_isSubheadlineMedium() {
        #expect(Typography.buttonLabel == Font.subheadline.weight(.medium))
    }

    @Test func decorativeIcon_meetsMinimumSize() {
        // UI-05: minimum 9pt floor — decorativeIcon aliases iconSmall
        #expect(Typography.decorativeIcon == Font.system(size: 9))
    }
}
