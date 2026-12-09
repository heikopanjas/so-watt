import Foundation
import Testing

/// The tests run hosted in the app, so `Bundle.main` is the built SoWatt.app.
struct AppBundleTests {
    @Test func bundleIdentifier() {
        #expect(Bundle.main.bundleIdentifier == "com.panjas.SoWatt")
    }

    @Test func noDockIcon() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
    }

    @Test func displayName() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String == "So, watt?")
    }
}
