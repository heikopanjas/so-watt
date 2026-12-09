import CoreGraphics
import Observation

/// What the panel view shows: the size of the notch it grows from and whether it is open.
@MainActor
@Observable
final class PanelPresentation {
    var isExpanded = false
    var notchSize = CGSize.zero

    /// Shows calibration progress and results instead of the graphs until the panel closes, after it opened itself for
    /// first-launch calibration (`UI-16`).
    var showsCalibration = false
}
