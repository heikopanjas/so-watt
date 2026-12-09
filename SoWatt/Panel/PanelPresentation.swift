import CoreGraphics
import Observation

/// What the panel view shows: the size of the notch it grows from and whether it is open.
@MainActor
@Observable
final class PanelPresentation {
    var isExpanded = false
    var notchSize = CGSize.zero
}
