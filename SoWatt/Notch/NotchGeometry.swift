import AppKit

/// Where a display's notch is (`UI-4`, `UI-6`, `UI-6a`).
enum NotchGeometry {
    /// Width of the virtual notch on displays without one (`UI-6a`).
    static let virtualNotchWidth: CGFloat = 200

    /// The notch of `screen`, or `nil` when the screen has no display ID.
    @MainActor
    static func notch(for screen: NSScreen) -> Notch? {
        guard let displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else {
            return nil
        }

        return Self.notch(
            displayID: displayID,
            frame: screen.frame,
            visibleFrame: screen.visibleFrame,
            safeAreaTop: screen.safeAreaInsets.top,
            leftAreaWidth: screen.auxiliaryTopLeftArea?.width,
            rightAreaWidth: screen.auxiliaryTopRightArea?.width,
            menuBarThickness: NSStatusBar.system.thickness
        )
    }

    /// A real notch lies between the unobscured areas left and right of it and is as tall as the top safe area. Otherwise
    /// a virtual notch sits at the top centre, as tall as the display's menu bar, or `menuBarThickness` while the menu bar
    /// is hidden.
    static func notch(
        displayID: CGDirectDisplayID,
        frame: CGRect,
        visibleFrame: CGRect,
        safeAreaTop: CGFloat,
        leftAreaWidth: CGFloat?,
        rightAreaWidth: CGFloat?,
        menuBarThickness: CGFloat
    ) -> Notch {
        if safeAreaTop > 0 {
            if let leftAreaWidth {
                if let rightAreaWidth {
                    let rect = CGRect(x: frame.minX + leftAreaWidth, y: frame.maxY - safeAreaTop, width: frame.width - leftAreaWidth - rightAreaWidth, height: safeAreaTop)
                    return Notch(displayID: displayID, screenFrame: frame, rect: rect, isVirtual: false)
                }
            }
        }

        var height = frame.maxY - visibleFrame.maxY
        if height <= 0 {
            height = menuBarThickness
        }

        let rect = CGRect(x: frame.midX - Self.virtualNotchWidth / 2, y: frame.maxY - height, width: Self.virtualNotchWidth, height: height)
        return Notch(displayID: displayID, screenFrame: frame, rect: rect, isVirtual: true)
    }
}
