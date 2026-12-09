# So, watt?

**So, watt? — CPU, GPU & ANE power in your notch**

![The So, watt? panel: load and power graphs for CPU, GPU and ANE, grown out of the MacBook notch](Docs/screenshot.png)

So, watt? is a small macOS app that shows how busy your Mac's CPU, GPU and Apple Neural Engine (ANE) are and how much power each one draws. It has no Dock icon, no menu bar item and no window. When you want a look, a black panel grows out of the MacBook notch with a load and a power graph for each of them, the CPU and GPU temperature, memory, network and disk graphs, all covering the last 60 seconds.

## Using it

- **Open the panel:** rest the pointer in the notch for a second, or press **⌃⌥⌘W**. On displays without a notch, the top centre of the screen works the same way.
- **Close it:** move the pointer out of the panel, click anywhere else, press Esc, or press the hotkey again.
- **Read it:** the CPU graphs show the total and the efficiency (E) and performance (P) clusters. The power graphs run from 0 to the peak power measured for your chip. A gap in a line means the Mac did not report that value; it is never drawn as zero.
- **Settings:** click the gear in the panel to change the hotkey, hide the ANE row, calibrate again, start the app at login or quit it. With the ANE row hidden, the ANE is not measured at all.

## Calibration

The power graphs need to know how much power your chip can draw. On first launch, So, watt? measures it: the panel opens by itself and the CPU, GPU and ANE run at full load one after another, about 10 seconds each. The fans may spin up. The result is stored per chip in `~/Library/Application Support/SoWatt/calibration.json`, and the app raises it whenever it sees a higher value. **Calibrate Again** in Settings measures again, for example after a failed calibration.

## Requirements

- Apple silicon Mac with macOS 15 or later
- Xcode 26 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Build

There are no binary releases. Build from source:

```sh
git clone https://github.com/heikopanjas/so-watt.git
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

## How it works

Load and power come from IOReport, temperatures from the System Management Controller, so the app needs no root and no helper. It reads 34 IOReport channels four times a second and reports the peak of each second; the temperature graphs show the hottest CPU and GPU sensor. In the background that costs about 5 % of one core on an M3 Max, 4 % with the ANE row hidden, almost all of it IOReport's own sampling.

The sampling lives in `WattKit`, a Swift package in this repository with a 100 % test coverage gate:

```sh
Scripts/coverage.sh    # unit tests plus coverage gate

# also run the tests that read live counters
cd WattKit && WATTKIT_HARDWARE_TESTS=1 swift test --scratch-path ../.build/WattKit
```

## Credits

The sampling and calibration code comes from [sysq](https://github.com/heikopanjas/sysq), a command-line tool for the same counters. Its `sysq load` command is handy for watching the graphs move. The global hotkey uses [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) by Sindre Sorhus.

## License

MIT. See `LICENSE`.
