import SwiftUI

/// The black panel that grows downward out of the notch, keeping its shape and rounded lower corners (`UI-6`). With
/// Reduce Motion it fades in at full size instead of growing.
struct NotchPanelView: View {
    /// How long opening and closing take; the controller hides the window after closing.
    static let animationDuration = 0.35

    private static let collapsedCornerRadius: CGFloat = 10
    private static let expandedCornerRadius: CGFloat = 24

    let presentation: PanelPresentation

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        return UnevenRoundedRectangle(bottomLeadingRadius: self.cornerRadius, bottomTrailingRadius: self.cornerRadius, style: .continuous)
            .fill(.black)
            .frame(width: self.size.width, height: self.size.height)
            .opacity(self.opacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .animation(self.animation, value: self.presentation.isExpanded)
    }

    private var showsExpanded: Bool {
        if self.reduceMotion == true {
            return true
        }

        return self.presentation.isExpanded
    }

    private var size: CGSize {
        if self.showsExpanded == true {
            return PanelGeometry.expandedSize
        }

        return self.presentation.notchSize
    }

    private var cornerRadius: CGFloat {
        if self.showsExpanded == true {
            return Self.expandedCornerRadius
        }

        return Self.collapsedCornerRadius
    }

    private var opacity: Double {
        if self.reduceMotion == false {
            return 1
        }

        if self.presentation.isExpanded == true {
            return 1
        }

        return 0
    }

    private var animation: Animation {
        if self.reduceMotion == true {
            return .easeInOut(duration: Self.animationDuration)
        }

        return .spring(duration: Self.animationDuration, bounce: 0.15)
    }
}
