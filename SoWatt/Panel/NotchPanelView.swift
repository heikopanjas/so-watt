import SwiftUI

/// The black panel that grows downward out of the notch, keeping its shape and rounded lower corners (`UI-6`). With
/// Reduce Motion it fades in at full size instead of growing. The graphs exist only while it is open, so nothing is
/// computed or drawn while it is closed (`UI-2`).
struct NotchPanelView: View {
    /// How long opening and closing take; the controller hides the window after closing.
    static let animationDuration = 0.35

    private static let collapsedCornerRadius: CGFloat = 10
    private static let expandedCornerRadius: CGFloat = 24

    let presentation: PanelPresentation
    let model: AppModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        return self.shape
            .fill(.black)
            .overlay(alignment: .top) {
                if self.presentation.isExpanded == true {
                    // Laid out at full size from the start, so the content does not reflow while the panel grows.
                    PanelContentView(model: self.model, topInset: self.presentation.notchSize.height, showsCalibration: self.presentation.showsCalibration)
                        .frame(width: self.presentation.expandedSize.width, height: self.presentation.expandedSize.height)
                        .transition(.opacity)
                }
            }
            .clipShape(self.shape)
            .frame(width: self.size.width, height: self.size.height)
            .opacity(self.opacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .animation(self.animation, value: self.presentation.isExpanded)
            .animation(self.animation, value: self.presentation.expandedSize)
    }

    private var shape: UnevenRoundedRectangle {
        return UnevenRoundedRectangle(bottomLeadingRadius: self.cornerRadius, bottomTrailingRadius: self.cornerRadius, style: .continuous)
    }

    private var showsExpanded: Bool {
        if self.reduceMotion == true {
            return true
        }

        return self.presentation.isExpanded
    }

    private var size: CGSize {
        if self.showsExpanded == true {
            return self.presentation.expandedSize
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
