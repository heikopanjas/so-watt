import SwiftUI

/// How the panel opens and closes (`UI-6`, `UI-15e`): it grows out of the notch, fades in at full size with Reduce
/// Motion, or appears and disappears at once when animation is switched off in Settings.
enum PanelMotion: Equatable {
    case grow
    case fade
    case none

    /// How long opening and closing take; the controller hides the window after closing.
    static let duration = 0.35

    init(animates: Bool, reduceMotion: Bool) {
        if animates == false {
            self = .none
            return
        }

        if reduceMotion == true {
            self = .fade
            return
        }

        self = .grow
    }

    var animation: Animation? {
        switch self {
            case .grow:
                return .spring(duration: Self.duration, bounce: 0.15)
            case .fade:
                return .easeInOut(duration: Self.duration)
            case .none:
                return nil
        }
    }

    /// How long the window must stay after closing starts, so the animation can finish.
    var closingTime: Duration {
        switch self {
            case .grow:
                return .seconds(Self.duration)
            case .fade:
                return .seconds(Self.duration)
            case .none:
                return .zero
        }
    }
}
