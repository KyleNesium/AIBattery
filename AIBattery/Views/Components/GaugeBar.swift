import SwiftUI

/// A reusable progress gauge bar that fills proportionally to `percent`.
///
/// Uses a single `GeometryReader` to measure available width, renders a
/// background track and a colored fill bar. Values outside 0–100 are clamped.
///
/// Both are capsules, and the fill carries a faint top highlight
/// (`ThemeColors.barHighlightOpacity`) so it reads as a lit surface rather than a flat
/// block of system colour. The highlight is white over the bar colour, so the colour
/// itself — and what it says about the percentage — is unchanged.
///
/// Usage:
/// ```swift
/// GaugeBar(percent: 75, barColor: .blue)
/// ```
struct GaugeBar: View {
    let percent: Double
    let barColor: Color

    @ScaledMetric(relativeTo: .caption) private var scaledBarHeight: CGFloat = Layout.barHeight

    /// Cap scaled height to avoid overflow in compact popover.
    private var barHeight: CGFloat { min(scaledBarHeight, Layout.barHeight * 1.5) }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ThemeColors.trackFill)
                    .frame(height: barHeight)

                Capsule()
                    .fill(barColor)
                    .overlay {
                        Capsule().fill(LinearGradient(
                            colors: [.white.opacity(ThemeColors.barHighlightOpacity), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        ))
                    }
                    .frame(
                        width: geometry.size.width * Self.clampedPercent(percent),
                        height: barHeight
                    )
                    .animation(MotionConstants.smooth, value: percent)
                    .animation(MotionConstants.smooth, value: barColor)
            }
        }
        .frame(height: barHeight)
    }

    /// Returns a normalized fill fraction in `0.0...1.0` for the given percentage.
    /// Values below 0 clamp to 0; values above 100 clamp to 1.
    static func clampedPercent(_ percent: Double) -> CGFloat {
        CGFloat(min(max(percent, 0), 100) / 100.0)
    }
}
