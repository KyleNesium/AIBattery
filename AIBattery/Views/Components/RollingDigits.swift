import SwiftUI

extension View {
    /// Rolls a headline number's digits to their new value instead of swapping them — a
    /// reading that changes while the popover is open then visibly moves with its bar.
    /// Reduce Motion turns it into a cross-fade; that is the system's doing.
    func rollingDigits(_ value: some Equatable) -> some View {
        contentTransition(.numericText())
            .animation(MotionConstants.smooth, value: value)
    }
}
