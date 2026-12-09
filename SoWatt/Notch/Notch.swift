import CoreGraphics

/// The notch of one display, in global screen coordinates (origin at the bottom left of the main display). Displays
/// without a notch get a virtual one at the top centre (`UI-6a`).
struct Notch: Equatable {
    let displayID: CGDirectDisplayID
    let rect: CGRect
    let isVirtual: Bool
}
