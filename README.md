# So, watt?

**So, watt? — CPU, GPU & ANE power in your notch**

So, watt? is a macOS app that shows load and power draw for the CPU, GPU and Apple Neural Engine (ANE) in a panel that grows out of the MacBook notch. It stays invisible until you press a global hotkey (⌃⌥⌘W by default) or rest the pointer in the notch for a second. Displays without a notch get a virtual one at the top centre.

All counters come from IOReport, so the app needs no root and no helper. The sampling code comes from [sysq](https://github.com/heikopanjas/sysq), a command-line tool for the same counters.

> **Status:** in development. See `Docs/SPECIFICATION.md` for what version 1 does and `Docs/IMPLEMENTATION_PLAN.md` for progress.

## Requirements

- Apple silicon Mac with macOS 15 or later
- Xcode 26 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Build

There are no binary releases. Build from source:

```sh
git clone <repository URL> so-watt
cd so-watt
xcodegen generate
open SoWatt.xcodeproj
```

Then build and run the `SoWatt` scheme. The app is signed to run locally and is not sandboxed, because IOReport is a private framework.

From the command line (all build output goes to `.build/`):

```sh
xcodebuild -project SoWatt.xcodeproj -scheme SoWatt -derivedDataPath .build/DerivedData build
xcodebuild -project SoWatt.xcodeproj -scheme SoWatt -derivedDataPath .build/DerivedData test
```

## Tests

`WattKit`, the framework that does all sampling, is a Swift package with a 100 % coverage gate:

```sh
Scripts/coverage.sh    # unit tests plus coverage gate

# also run the tests that read live counters
cd WattKit && WATTKIT_HARDWARE_TESTS=1 swift test --scratch-path ../.build/WattKit
```

## License

MIT. See `LICENSE`.
