import AppKit
import SwiftUI
import Testing
@testable import AIBatteryCore

/// A breathing live dot must cost the app nothing per frame, with the popover open or
/// closed.
///
/// It was a SwiftUI `repeatForever`, and SwiftUI re-ran layout for the whole hosting
/// view on every frame: about a full core in this window while visible (61% in the
/// running app with the popover open), and 3.6.0 kept paying ~5% after `orderOut`
/// hid the panel. Now a Core Animation layer animation, it measures ~0 in both. CPU
/// time is the thing the user pays, so that is what is measured.
@MainActor
@Suite("LiveDot", .serialized)
struct LiveDotTests {
    private func cpuSeconds() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        return Double(usage.ru_utime.tv_sec) + Double(usage.ru_utime.tv_usec) / 1e6
            + Double(usage.ru_stime.tv_sec) + Double(usage.ru_stime.tv_usec) / 1e6
    }

    private func cpuOver2s() -> Double {
        let before = cpuSeconds()
        RunLoop.main.run(until: Date().addingTimeInterval(2))
        return cpuSeconds() - before
    }

    /// Every layer under `view` carrying the dot's breathing animation.
    private func breathingLayers(in view: NSView) -> [CALayer] {
        let own = view.layer.map { $0.animation(forKey: "breathe") != nil ? [$0] : [] } ?? []
        return own + view.subviews.flatMap(breathingLayers(in:))
    }

    @Test func breathing_costsNothingPerFrame_openOrClosed() {
        let host = NSHostingView(rootView: LiveDot(color: .orange).frame(width: 40, height: 40))
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 40, height: 40),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = host
        window.orderFrontRegardless()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        // A dot that does not breathe also costs nothing, so the CPU checks below prove
        // something only while the animation is actually running.
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            #expect(breathingLayers(in: host).count == 1)
        }
        #expect(cpuOver2s() < 0.3)

        window.orderOut(nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        #expect(cpuOver2s() < 0.3)
    }
}
