import AppKit
import SwiftUI

/// A small dot that breathes while an account's provider is being used right now —
/// the one thing a list of accounts can't otherwise tell you: which of them your CLI
/// is hitting at this moment. It exists only while that is true; the rest of the time
/// there is nothing to see, which is the rule the whole overview follows.
///
/// The breath is a Core Animation opacity animation on the dot's own layer, not a
/// SwiftUI `repeatForever`. SwiftUI re-ran layout for the whole popover on every frame
/// of its animation: one dot cost a full CPU core while the popover was open (61% in
/// the running app) and kept rendering behind it once closed. A layer animation runs in
/// the window server, so the app does no work per frame, open or closed.
/// `LiveDotTests` measures both.
///
/// Respects Reduce Motion: the dot stays, the breathing stops.
struct LiveDot: View {
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        BreathingDotLayer(color: NSColor(color), breathes: !reduceMotion)
            .frame(width: Layout.dotSizeSmall, height: Layout.dotSizeSmall)
            .accessibilityElement()
            .accessibilityLabel("Active now")
            .help("This provider is being used right now (activity in the last few minutes)")
    }
}

private struct BreathingDotLayer: NSViewRepresentable {
    let color: NSColor
    let breathes: Bool

    func makeNSView(context: Context) -> DotView { DotView() }

    func updateNSView(_ view: DotView, context: Context) {
        view.color = color
        view.breathes = breathes
    }

    final class DotView: NSView {
        private static let animationKey = "breathe"

        var color: NSColor = .clear { didSet { applyColor() } }
        var breathes = false {
            didSet { if breathes != oldValue { applyAnimation() } }
        }

        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func layout() {
            super.layout()
            layer?.cornerRadius = min(bounds.width, bounds.height) / 2
        }

        // Clicks and hover belong to the card around the dot.
        override func hitTest(_: NSPoint) -> NSView? { nil }

        // The tint can be a dynamic colour (Codex is `Color.primary`): resolve it for
        // this view's appearance, again whenever light/dark changes.
        override func viewDidChangeEffectiveAppearance() {
            super.viewDidChangeEffectiveAppearance()
            applyColor()
        }

        private func applyColor() {
            effectiveAppearance.performAsCurrentDrawingAppearance {
                layer?.backgroundColor = color.cgColor
            }
        }

        private func applyAnimation() {
            guard let layer else { return }
            layer.removeAnimation(forKey: Self.animationKey)
            guard breathes else { return }
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.fromValue = 1
            animation.toValue = ThemeColors.liveDotDimOpacity
            animation.duration = MotionConstants.breatheDuration
            animation.autoreverses = true
            animation.repeatCount = .infinity
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            // Kept across the panel's orderOut / orderFront instead of being dropped.
            animation.isRemovedOnCompletion = false
            layer.add(animation, forKey: Self.animationKey)
        }
    }
}
