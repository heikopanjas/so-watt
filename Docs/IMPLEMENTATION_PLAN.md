# So, watt? — Implementation Plan

Version 1 of So, watt?, as specified in `Docs/SPECIFICATION.md`, built in phases. Requirement IDs (`UI-3`, `WK-16`, …) refer to the specification.

**How to use this plan**

- Work through the phases in order. Check an item (`[x]`) when it is done and verified, in the same change that completes it.
- Phase 0 is checked off before any code is written: it confirms the decisions this plan proposes.
- Each phase ends with a **Done when** list and a commit proposal. Nothing is committed without the owner's confirmation (`AGENTS.md`).
- If an item turns out wrong or incomplete, change the plan in the same change and log why in `UPDATES.md`.

**Status:** Phases 0–8 done; Phase 9 partly (hands-on checks open); Phases 10–12.7 done; Phase 13 next · Last updated 2026-12-09

---

## Phase 0 — Confirm decisions

Writing this plan surfaced decisions the specification did not cover. The owner answered them on 2026-12-09; the specification, `AGENTS.md` and `UPDATES.md` carry the answers.

### 0.1 Gaps in the specification

- [x] **D-1 Quitting.** A **Quit So, watt?** button in the settings window (`UI-15b`). Phase 7.
- [x] **D-2 Launch at login.** A **Launch at login** toggle in settings, using `SMAppService.mainApp` (no helper), off by default (`UI-15c`). Phase 7.
- [x] **D-3 Hotkey display.** The hotkey opens the panel on the display under the pointer; hover opens on the display being hovered (`UI-3a`). Phase 5.
- [x] **D-4 Panel during first-launch calibration.** It stays open until calibration finishes; pointer-leave and click-outside don't close it, Esc and the hotkey do. Calibration keeps running when the panel is closed (`UI-16a`). Phase 8.
- [x] **D-5 Virtual notch size.** 200 pt wide, as tall as the menu bar on that display (`UI-6a`). Phase 4.

### 0.2 Technical choices

- [x] **T-1 Repository layout.** `WattKit` as its own Swift package in `WattKit/`, the app in `SoWatt/`, `project.yml` at the root:

  ```
  so-watt/
  ├── project.yml              XcodeGen spec (SoWatt app, SoWattTests, local WattKit package)
  ├── SoWatt/                  app sources (SwiftUI) and Info.plist
  ├── SoWattTests/             unit tests for app logic (T-6)
  ├── WattKit/
  │   ├── Package.swift
  │   ├── Sources/CIOReport/   C module for IOReport (from sysq)
  │   ├── Sources/WattKit/
  │   └── Tests/WattKitTests/  Core/, Support/, Fixtures/
  ├── Scripts/coverage.sh      coverage gate for WattKit
  └── Docs/
  ```

  `swift test` runs inside `WattKit/`.
- [x] **T-2 Hotkey.** [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) (MIT) registers the global hotkey, stores it in `UserDefaults` and provides the SwiftUI recorder. It is a dependency of the app target only, pinned to an exact version; `WattKit` stays dependency-free. It needs no Accessibility permission.
- [x] **T-3 Pointer and clicks.** `NSEvent` global and local monitors for `mouseMoved` (hover dwell, `UI-4`) and mouse-down (click outside, `UI-11`). Mouse monitors need no Accessibility permission.
- [x] **T-4 Sampling engine API.** `WattKit` exposes one long-running engine that owns the IOReport subscription in a single task and publishes one `Report` per second through an `AsyncStream`. The app consumes it in a `@MainActor @Observable` model.
- [x] **T-5 60-second history in WattKit.** A fixed-size `History` (ring buffer of 60 reports) lives in `WattKit` and is covered by the gate.
- [x] **T-6 App logic tests.** Pure decision logic in the app (hover dwell, close rules, chart gap segmentation) gets a `SoWattTests` unit test target, run with `xcodebuild test`. It is not part of the 100 % gate, which covers `WattKit` only (`QA-2`).
- [x] **T-7 Hardware test switch.** `WATTKIT_HARDWARE_TESTS=1` enables the `.hardware` tests.
- [x] **T-8 Version.** Two version numbers, each bumped per `AGENTS.md` when its part changes: the app's `MARKETING_VERSION` in `project.yml`, and `wattKitVersion` in `WattKit/Sources/WattKit/Version.swift`. Both start at 0.1.0.
- [x] **T-9 Signing.** Local builds only (`DI-1`): "Sign to Run Locally", no App Sandbox (IOReport), hardened runtime off for now. Revisit when binary releases come.

**Done when:** every item is checked, the specification and `AGENTS.md` carry the confirmed answers, and `UPDATES.md` logs them. ✔

---

## Phase 1 — Repository scaffolding

- [x] Create the layout from T-1 with placeholder sources so everything builds
- [x] `WattKit/Package.swift`: swift-tools-version 6.0, macOS 15, Swift 6 language mode, targets `CIOReport` (system library), `WattKit`, `WattKitTests`; no third-party dependencies (`NF-4`). `CIOReport` header and module map copied from sysq unchanged
- [x] `project.yml`: app target `SoWatt`, bundle ID `com.panjas.SoWatt` (`NM`), deployment target macOS 15, arm64 only (`NF-2`), local package `WattKit`, `LSUIElement = YES` (no Dock icon, `UI-1`), display name `So, watt?`, `MARKETING_VERSION` 0.1.0 (T-8), "Sign to Run Locally", no sandbox (T-9)
- [x] `project.yml`: KeyboardShortcuts package pinned to an exact release (3.1.0), linked to `SoWatt` only (T-2)
- [x] `project.yml`: unit test target `SoWattTests` with Swift Testing (T-6)
- [x] `WattKit/Sources/WattKit/Version.swift`: `public let wattKitVersion = "0.1.0"` (T-8)
- [x] `xcodegen generate` produces `SoWatt.xcodeproj`; confirm it stays ignored (`.gitignore`, `DI-2`)
- [x] `Scripts/coverage.sh`: port sysq's gate, pointed at `WattKit/`, ignoring `Tests/` and `.build/`, unsetting `WATTKIT_HARDWARE_TESTS`
- [x] `LICENSE`: MIT (`NF-5`)
- [x] `README.md`: title `So, watt?`, subtitle "So, watt? — CPU, GPU & ANE power in your notch" (`NM-1`), requirements, build steps (`brew install xcodegen`, `xcodegen generate`, build in Xcode)
- [x] Set the GitHub repository description to the same subtitle (`NM-1`) on https://github.com/heikopanjas/so-watt

**Done when** (verified 2026-12-09): `swift build` and `swift test` pass in `WattKit/`; `xcodegen generate` then `xcodebuild -scheme SoWatt build` and `xcodebuild -scheme SoWatt test` succeed; the built app launches with no Dock icon and no window.
**Commit:** `chore: scaffold SoWatt app and WattKit package`

---

## Phase 2 — Port sysq's sampling code into WattKit

Source: `../sysq/Sources/SysqCore`, `../sysq/Sources/CIOReport`, `../sysq/Tests/SysqTests`. Copy, then adapt; sysq is never a dependency (`AR-2`).

### 2.1 Files

| sysq file | Action |
| --- | --- |
| `CIOReport/CIOReport.h`, `module.modulemap` | Copy unchanged |
| `IOReportAPI`, `LiveIOReport`, `IOReportSubscription`, `IOReportError`, `ChannelSample`, `ChannelValue`, `ChannelMath`, `ChannelPoller`, `StateResidency` | Copy (IOReport access, `DM-1`, `WK-7`, `WK-8`) |
| `Processor`, `ProcessorSampler`, `CPUSampler`, `GPUSampler`, `ANESampler`, `ANEUtilizationStrategy` | Copy (`WK-1`, `WK-2`, `WK-5`, `WK-10`, `DS-1`) |
| `ProcessorReading`, `MetricValue`, `ProcessorReport` | Copy (`WK-6`, `WK-9`) |
| `Report` | Adapt: keep `timestamp` and the three processor reports; drop `schemaVersion`, `Codable` and the JSON encoder/decoder (no CLI output). `ProcessorReport` and `MetricValue` lose `Codable` for the same reason |
| `Report+Text` | Drop (CLI text output) |
| `Calibration`, `ProcessorCalibration`, `CalibrationStore`, `CalibrationError`, `PowerCalibrator` | Copy (`WK-11`–`WK-15`) |
| `LoadGenerator`, `CPULoadGenerator`, `GPULoadGenerator`, `GPULoadError`, `ANELoadGenerator`, `ANELoadError`, `ImageClassifier`, `VisionImageClassifier` | Copy (`WK-3`) |
| `SystemInfo`, `Unwrap` | Copy |
| `Version` | Replaced by `wattKitVersion` from Phase 1 (T-8) |

- [x] Copy the files from the table; rename "sysq" in doc comments and error messages to WattKit or So, watt? where they describe this product (the GPU kernel is now `wattKitLoad`; fixture comments keep `sysq dump`, which recorded them)
- [ ] ~~Make the API `public` only where the app needs it~~ Moved to Phase 3.4: the app-facing API (engine, history, calibration coordinator) only exists after Phase 3, so the API is narrowed once, there
- [x] Keep sysq's rule: no default argument values in `WattKit/Sources` (coverage gate)

### 2.2 Tests

- [x] Copy `Tests/SysqTests/Core/*` except tests for dropped files; copy `Support/` (`FakeIOReport`, `FakeImageClassifier`, `FakeLoadGenerator`, `Fixture`, `MLComputeDevice+NeuralEngine`, `Tag+Hardware`) and `Fixtures/` (`m3max-macos15-idle.json`, `m3max-macos15-load.json`)
- [x] Drop `Commands/` tests and `OutputRecorder`, `CommandEnvironment+Fake` (CLI only); its `URL` and `ProcessorCalibration` test helpers moved to `Support/URL+CalibrationFile.swift` and `Support/ProcessorCalibration+Peaks.swift`
- [x] Switch the hardware suite to `WATTKIT_HARDWARE_TESTS` (T-7)
- [x] Adapt `ReportTests` to the reduced `Report`
- [x] Bump `wattKitVersion` to 0.2.0 (MINOR: new public API)

**Done when** (verified 2026-12-09): `Scripts/coverage.sh` passes at 100 % lines, functions and regions (74 tests; 754 lines, 169 functions, 309 regions); `WATTKIT_HARDWARE_TESTS=1 swift test` passes on this Mac (M3 Max, macOS 15.8).
**Commit:** `feat(wattkit): port sampling code from sysq`

---

## Phase 3 — WattKit engine, history and calibration

sysq's sampling loop and first-run calibration live in the CLI (`../sysq/Sources/sysq/Monitor.swift`). Lift them into library types that the app can drive.

### 3.1 Sampling engine (`WK-1`, `WK-7`–`WK-9`, `WK-13`, `WK-16`, T-4)

- [x] `SamplingEngine`: subscribes to the union of the three samplers' groups, polls every 250 ms, aggregates four readings into one `Report` per second. **Changed from T-4:** the engine is an `AsyncSequence` of `Report` instead of a producer task feeding an `AsyncStream`. Its iterator owns the non-Sendable subscription, sampling runs exactly while the app iterates, cancelling the app's task stops it, and there is no unstructured task, buffer or endless loop (the loop left an unreachable path that broke the coverage gate). Tested to iterate from the main actor
- [x] `ChannelPoller` restarts its grid when it falls behind (for example after system sleep); before, it replayed every missed 250 ms grid point back to back
- [x] ANE strategy fixed to `max` (`WK-5`)
- [x] Each report raises stored peaks when a higher value is measured and saves them (`WK-13`); never creates a peak from live readings
- [x] Reports carry power relative to the current calibration (`WK-4`); an uncalibrated processor has `powerPercentOfPeak == nil`
- [x] The engine picks up a new calibration (after first launch or Calibrate again) without restarting: engine and coordinator share one `CalibrationBook` actor
- [x] Injectable dependencies (IOReport API, load generators, chip name, calibration file, durations) in one `WattKitEnvironment` value, as sysq's `CommandEnvironment`; the app uses `WattKitEnvironment.live`
- [x] Missing IOReport groups produce unavailable values, never a crash (`WK-6`); no group at all makes iteration throw

### 3.2 History (`UI-7a`, `WK-16`, T-5)

- [x] `History`: ring buffer of the last 60 `Report`s, O(1) append, ordered read-out for the charts
- [x] Unavailable values stay `nil` in the history (`UI-9`)

### 3.3 Calibration coordinator (`WK-3`, `WK-10a`–`WK-14`, `UI-15a`, `UI-16`)

- [x] Store path `~/Library/Application Support/SoWatt/calibration.json` (`WK-10a`); never reads sysq's file. A failed save is logged (`os.Logger`, category `calibration`) and the entry is still used until the app quits
- [x] `CalibrationCoordinator.calibrateMissing()`: calibrates each processor without an entry for this chip, in order CPU, GPU, ANE; a failure stores a `null` entry (`WK-14`)
- [x] `CalibrationCoordinator.calibrateAll()`: Calibrate again; replaces an entry on success, keeps it on failure (`UI-15a`)
- [x] Progress events (`AsyncStream<CalibrationProgress>`): `measuring`, `measured` (with the new entry), `failed`, `finished`. A run that has nothing to do sends no events. The UI shows these in the panel and the settings window
- [x] Only one calibration runs at a time; a second request while one runs is ignored
- [x] Cancelling a run stores nothing for the processors not yet measured (they are calibrated automatically next time) and ends with `finished`; releasing the coordinator ends the progress stream (review findings)
- Known limitation, ported from sysq: the load generators block a thread for the whole load (10 s) and ignore cancellation, so a cancelled run ends only after the current load
- [x] Sampling continues during calibration

### 3.4 Public API

- [x] Narrow `WattKit`'s `public` declarations (132 after the port, about 50 now) to what the app uses: `Report`, `ProcessorReport`, `MetricValue`, `Processor`, `ProcessorCalibration`, `SamplingEngine`, `History`, `CalibrationBook`, `CalibrationCoordinator` with `CalibrationProgress`, `WattKitEnvironment.live` and `wattKitVersion`. Tests use `@testable import WattKit` (moved from Phase 2)
- [x] Bump `wattKitVersion` to 0.3.0 (MINOR: new engine and calibration API; the narrowed API counts as MINOR while below 1.0)

**Done when** (verified 2026-12-09): coverage gate at 100 % including the new types (100 tests, stable over repeated runs); a hardware test runs the live engine and receives a report with available CPU, GPU and ANE values.
**Commit:** `feat(wattkit): add sampling engine, history, calibration`

---

## Phase 4 — App shell and notch geometry

### 4.1 App lifecycle (`UI-1`, `UI-2`)

- [x] SwiftUI `App` with an `NSApplicationDelegateAdaptor`; no `WindowGroup`, so no window opens at launch (`SoWatt/App/`)
- [x] `AppModel` (`@MainActor @Observable`): owns the engine, the history and the calibration state (`CalibrationStatus`); starts sampling at launch (`WK-16`)
- [x] The model restarts sampling after an error other than cancellation (for example a transient `samplingFailed`), after a short delay, so one failed IOReport sample does not stop sampling for the session (`WK-16`; review finding)
- [x] The model is the only consumer of `CalibrationCoordinator.progress` (an `AsyncStream` allows one iterator) and exposes the calibration state to the panel and the settings window
- [x] Calibration runs in a task owned by the model, never in a view's `.task`, so closing the panel does not cancel it (`UI-16a`): `AppModel.calibrateMissing()` and `calibrateAll()`, called from Phases 7 and 8
- [x] Verify nothing is drawn while idle: no visible window, no Dock icon, no menu bar item (0 on-screen windows, runs as `UIElement`)

### 4.2 Notch geometry (`UI-4`, `UI-6`, `UI-6a`)

- [x] `NotchGeometry`: per `NSScreen`, the notch rectangle from `safeAreaInsets.top` and `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`; for displays without a notch, a virtual notch at the top centre, 200 pt wide and as tall as that display's menu bar (D-5)
- [x] React to display changes (`NSApplication.didChangeScreenParametersNotification`): displays added, removed, rearranged, resolution changed (`NotchLocator`; not yet exercised on real hardware, see Phase 9)

**Done when** (verified 2026-12-09 for the built-in display): the app runs invisibly and logs correct notch rectangles (built-in 16" display at 1800 × 1169 pt: real notch at x 790, 220 × 38 pt, centred). No external display was connected; the virtual notch is covered by `NotchGeometryTests` and gets checked on real hardware in Phase 9. Read the log with `/usr/bin/log show --last 1m --predicate 'subsystem == "com.panjas.SoWatt"'` (zsh has a `log` builtin).

### 4.3 Sampling cost (found in Phase 4)

The app used about 25 % of one core while idle (Release build, M3 Max), and so does sysq: CPU sampler 18 %, ANE 11 %, GPU 6 %. Each 250 ms sample read about 920 IOReport channels (CPU Stats 105, GPU Stats 184, Energy Model 285, PMP0 344), of which the samplers use 34. The owner chose to fix it before the UI phases.

- [x] Subscribe only to the channels the samplers use, and decode only those: each sampler declares them with `reads(group:subgroup:name:)`, built from the same checks as its `reading`; `IOReportSubscription` drops the others before subscribing. Verified against sysq under GPU load: same values
- [x] Replace the CPU sampler's two regexes with string checks: the regex literals were compiled again on every sample (a `Regex` cannot be a stored static under Swift 6), which was most of the remaining user time
- [x] Measure the idle cost (Release build, 30 s): about 4 % of one core, 0.9 % user and 3.2 % system. The system time is IOReport's own sampling in the kernel, mostly the ANE's PMP channels (2.8 % alone); only a lower sampling rate would reduce it, which `WK-16` rules out for now
- [x] Bump `wattKitVersion` to 0.3.1 (PATCH: faster, same public API)
**Commit:** `feat(app): add app shell and notch geometry`

---

## Phase 5 — Notch panel and triggers

### 5.1 Panel window (`UI-6`, `NF-7`)

- [x] `NotchPanel`: borderless `NSPanel` (non-activating, can become key, level above the menu bar, joins all Spaces including full-screen apps, transparent background, no shadow) hosting SwiftUI through `NSHostingView`
- [x] Notch shape: SwiftUI's `UnevenRoundedRectangle` with rounded lower corners, filled black, its frame animated from notch size to panel size (no custom `Shape` needed); `NotchPanelView`
- [x] Open animation from notch size to panel size (spring, 0.35 s); reverse on close; the window is ordered out after closing so nothing is drawn (`UI-2`). With Reduce Motion the panel fades instead of growing

### 5.2 Opening (`UI-3`–`UI-5`)

- [x] Hotkey: `KeyboardShortcuts.Name("togglePanel")` with default ⌃⌥⌘W; `onKeyUp` toggles the panel; the library re-registers when the user changes it (T-2)
- [x] Hover: pointer inside a notch rectangle for more than 1 s opens the panel on that display; leaving earlier cancels (`UI-5`)
- [x] Hotkey opens the panel on the display under the pointer (D-3, `UI-3a`)

### 5.3 Closing (`UI-11`, `UI-12`)

- [x] Pointer leaves the panel → close after a short grace period (300 ms; tune by hand). Applies once the pointer has been inside, so a panel opened with the hotkey stays open while the pointer is elsewhere
- [x] Esc → close (panel is key window while open)
- [x] Click outside the panel → close
- [x] Hotkey while open → close
- [x] Focus returns to the previously active app after closing: the panel is non-activating, so the other app stays active (confirmed by hand)
- [x] During first-launch calibration, pointer-leave and click-outside don't close the panel; Esc and the hotkey still do (D-4, `UI-16a`): `PanelTriggers.isPinned`, set in Phase 8
- [x] After closing, resting in the notch reopens the panel only once the pointer has left the notch

### 5.4 Tests (T-6)

- [x] Unit tests for the hover dwell and close-rule state machine with explicit instants (`PanelTriggersTests`, `PanelGeometryTests`)
- [x] App version 0.3.0 (MINOR: the panel)

**Done when:** every open and close path works by hand on the built-in display and an external display, including over a full-screen app. Verified by the owner by hand on 2026-12-10 (this terminal may neither send keystrokes nor post mouse events). An external display is still to be checked in Phase 9.
**Commit:** `feat(app): add notch panel with hotkey and hover`

---

## Phase 6 — Graphs

Load the `swiftui-pro` and `dataviz` skills first.

- [x] Panel layout: three graph pairs (CPU, GPU, ANE), load left and power right (`UI-7`), below a strip as tall as the notch. The gear button (`UI-13`) moves to Phase 7, where it has something to open
- [x] Load graph (Swift Charts, `MetricChart`): 0–100 % fixed scale, 60 s of history (`UI-7a`)
- [x] Power graph (same `MetricChart`): fixed 0 … calibrated peak (W) scale, labelled in W as "of 45 W" next to the current value (`UI-8`); before calibration, the highest value seen since launch, at least 1 W (`UI-17`, `PowerScale`)
- [x] CPU charts draw three lines: total, E, P; CPU power lines all use the CPU total's peak scale (`UI-10`). A legend next to the CPU label names them
- [x] Unavailable values: split each series at `nil` into separate segments so gaps are visible and never drawn as 0 (`UI-9`); a lone value between gaps is a dot; unit tested (`ChartDataTests`)
- [x] Current value shown next to each graph (last report's peak), `–` when unavailable, formatted for the user's locale
- [x] Colours readable on the black panel: blue, orange and aqua dark steps from the dataviz reference palette, validated on #000000 (colour-blind ΔE ≥ 12.8, contrast ≥ 3:1). A by-eye check with Increase Contrast and the colour filters is part of Phase 9
- [x] Charts update once per second without re-creating the views (stable identities); they exist only while the panel is open
- Not done on purpose: hover tooltips on the graphs. The current values are shown, and the panel is a glance view; revisit if wanted
- [x] App version 0.4.0 (MINOR: the graphs)

**Done when:** with `sysq load` running (`QA-5`), each graph follows the load; a processor without counters shows gaps, not zeros. Gaps, lone values and "–" checked in an offscreen render of synthetic data. The owner checked the live graphs with `sysq load` on 2026-12-10. Under `sysq load --cpu --gpu --ane` the ANE graph stays at 0 because sysq's combined load never reaches the ANE (sysq itself reads 0 % then); with `sysq load --ane` alone, sysq and the engine both read about 73 % and 2.2 W. Check the ANE with `--ane` alone, not together with `--cpu`.
**Commit:** `feat(app): add load and power charts`

---

## Phase 7 — Settings window

- [x] Gear button in the panel (beside the notch) opens the settings window (`UI-13`): the SwiftUI `Settings` scene, opened with `openSettings` from the panel's hosting view. Verified with a temporary launch hook: a "So, watt? Settings" window opens
- [x] The app activates (`NSApp.activate()`) before opening settings so the window can take focus, and deactivates when it closes so the previous app gets focus back; still no Dock icon (`UI-14`). macOS only lets an app activate on a user action; confirmed by hand
- [x] Hotkey recorder: `KeyboardShortcuts.Recorder` for `togglePanel`, plus a reset to ⌃⌥⌘W (`UI-15`, T-2)
- [x] **Calibrate again** button: runs `calibrateAll()`, shows per-processor progress and the result (new peak or failure), disabled while running (`UI-15a`); text per processor from `CalibrationDetail`, unit tested
- [x] Current calibration per processor (peak W, "Not calibrated" or "Could not be measured"), refreshed with every report
- [x] **Quit So, watt?** button (D-1, `UI-15b`)
- [x] **Launch at login** toggle with `SMAppService.mainApp`, off by default; reflects the real status, including when the user removes the login item in System Settings (D-2, `UI-15c`): refreshed when the window appears and whenever the app becomes active; shows a note while approval is pending
- [x] Found while checking: window lists name the app by its display name, "So, watt?", not "SoWatt". The earlier "no window while idle" checks (Phases 1 and 4) filtered by the wrong name; redone correctly: 0 windows while idle, on screen or off
- [x] App version 0.5.0 (MINOR: settings window)

**Done when:** a changed hotkey works immediately and after relaunch; Calibrate again updates the power scales without a restart. Verified by the owner by hand on 2026-12-10 (gear, hotkey recorder and reset, Calibrate Again with new power scales, launch at login, focus on close, Quit).
**Commit:** `feat(app): add settings window`

---

## Phase 8 — First launch

- [x] At launch, if any processor has no calibration entry for this chip, start `calibrateMissing()` (`UI-16`), in a task owned by the app delegate. Not when the app runs as the host of `SoWattTests` (`XCTestConfigurationFilePath` set); verified: a test run without a calibration file creates none
- [x] The panel opens on its own on the main display and shows progress per processor (about 10 s each) and that fans may spin up (`CalibrationProgressView`; "Waiting" for processors not yet measured)
- [x] The panel stays open until calibration finishes; Esc and the hotkey close it, calibration continues in the background, and the panel shows the current progress when reopened (D-4, `UI-16a`): `PanelTriggers.openPinned(on:)`, unpinned when the run ends. After the run the panel shows the results until it closes
- [x] Power graphs show W without a % scale until their processor is calibrated (`UI-17`): the "of … W" label appears only with a calibrated peak
- [x] A failed calibration shows a short message pointing to **Calibrate again** (`WK-14`), in the panel's calibration results
- [x] App version 0.6.0 (MINOR: first-launch calibration)

**Done when:** after deleting `~/Library/Application Support/SoWatt/calibration.json`, the next launch calibrates with visible progress, and the following launch does not calibrate. Verified 2026-12-10 on M3 Max: the panel opened by itself within 3 s, the file was rebuilt with CPU 49.3 W (E 2.4, P 47.0), GPU 22.2 W, ANE 2.6 W; the next launch opened no window and did not load. How the progress looks, and Esc or the hotkey during the run, are for the owner to check by hand.
**Commit:** `feat(app): calibrate on first launch`

---

## Phase 9 — Verification and release readiness

- [ ] Manual check of every `UI-*` requirement on the built-in display and an external display, with `sysq load --cpu`, `--gpu` and `--ane` (`QA-5`). Run `--ane` without `--cpu`: sysq's combined load does not reach the ANE (found in Phase 6)
- [ ] Idle cost: measure the app's CPU use with the panel closed over several minutes and record the number in `UPDATES.md` (continuous sampling, `WK-16`). Measured about 4 % of one core in Phase 4.3; the final hour-long measurement of the 1.0 build is running
- [ ] Memory stays flat over an hour (history is bounded, `UI-7a`). Found on the way: with Swift Charts the open panel used 310–450 MB of graphics memory (about 50 MB per line graph, independent of mark type, modifiers or axis type) and kept about 60 MB after closing. The owner chose SwiftUI paths instead (NF-7): 21–24 MB open and closed, 0 leaks after 30 open/close cycles (`leaks`). Final hour-long measurement running
- [ ] Sleep and wake, display connect and disconnect, and Space or full-screen changes don't break sampling, the hotkey or the panel position
- [x] `Scripts/coverage.sh` at 100 % (106 tests); `WATTKIT_HARDWARE_TESTS=1 swift test` passes; `xcodebuild -scheme SoWatt test` passes (53 tests)
- [x] `swift-format` over all sources; full code review (independent agent). Fixed: busy loop on the main thread while the panel was pinned after the pointer left (high); lines bridging sleep and outages, outages now show as gaps and "–"; display changes close the panel; VoiceOver values for each graph; Esc only from the panel, clicks in Settings count as outside; show/hide race; model writes only on change, scale before history; a lasting sampling failure logs once; unused public WattKit API made internal; versions shown in Settings
- [x] README: screenshot (panel window only, nothing else from the screen), use, calibration, build steps, how it works, sysq and KeyboardShortcuts credits
- [x] Delete `Docs/so-watt-handoff.md`; it was replaced by the specification
- The release (version 1.0.0) moved to Phase 13: the owner added memory, network and disk sensors to 1.0 on 2026-12-10

**Done when:** every item above is checked (the open ones are rechecked in Phase 13 with the new sensors).

---

## Phase 10 — Spec for the system sensors

- [x] `Docs/SPECIFICATION.md`: summary, terms and scope name the sensors; new `MEM-1`–`MEM-2`, `NET-1`–`NET-2`, `DSK-1`–`DSK-2`, `WK-17`, `DS-2`; `UI-7` and new `UI-7b` (one column, 700 pt wide, height from the rows); data model and decisions table
- [x] This plan: Phases 10–13

## Phase 11 — WattKit system sensors

Same patterns as the IOReport code: system calls behind internal protocols whose live adapters only forward calls (`DM-1`), every decision in pure tested code, 100 % coverage gate.

- [x] Data model: `MemoryReport` (with `MemoryPressure`), `InterfaceReport`, `DiskReport`; `Report` gains `memory`, `interfaces`, `disks`
- [x] System access behind one `SystemAPI` protocol (one environment closure creates it) with the live adapter `LiveSystem`, which returns raw results without branches: `MemoryAPI` (`host_statistics64`, `hw.memsize`, `kern.memorystatus_vm_pressure_level`), `NetworkAPI` (`NET_RT_IFLIST2` raw buffer, `getifaddrs` flags and addresses, SystemConfiguration display names), `VolumeAPI` (`FileManager` resource values, `statfs` BSD name), `IORegistryAPI` (service by BSD name, parent, class, property)
- [x] Pure logic: `MemoryUsage`, `InterfaceCounterParser` (reads only length and type before the type is known; a probe crashed reading full headers past the end), `InterfaceSelection` (`NET-2`), `DiskLocator` (I/O Registry walk to `IOBlockStorageDriver`, works from the sealed system snapshot), `DiskSelection` (`DSK-1`, `DSK-2`), `ThroughputMeter` (`WK-17`)
- [x] `SystemSampler` owned by the engine's iterator: counters every report, volume list and names every 5 s, failures as unavailable values; every I/O Registry handle released (checked by the fake)
- [x] `WattKitEnvironment.makeSystemAPI`; `SamplingEngine` adds the system part to each `Report`
- [x] Review fixes (independent agent): mounts listed with `getfsstat(MNT_NOWAIT)` and capacity asked only of local disk volumes, so a hung network share cannot stall sampling; startup disk first, disk ID breaks ties; host port obtained once; larger interface buffer, and the meter keeps its own time so a failed read costs one value; the interface name after each counter message must match, so a reused index is not misread
- [x] Tests: `FakeSystem` drives every branch (counter resets, vanished interfaces, unmounted disks, disk images, network volumes, synthetic `if_msghdr2` buffers); `LiveSystemTests` call the live adapter in the normal suite; a `.hardware` test against physical memory and `netstat -ibn`. Found: apps get the interface byte counters in 1 KiB steps (`netstat` sees exact values), fine for kB/s rates. 157 tests, 100 % coverage
- [x] Idle cost of a Release build stays near the 4 % of Phase 4.3: one system sample takes 0.084 ms per second, refreshing the lists 8.8 ms every 5 s, together about 0.2 % of a core; a 30 s measurement right after launch read about 5 %, rechecked over a longer run in Phase 13
- [x] WattKit 0.5.0

**Commit:** `feat(wattkit): add memory, network and disk sensors`

## Phase 12 — Panel rows and size

- [x] `ChartData` takes a value extractor per series, so gap segmentation, `MetricGraph`, `MetricCell` and `ValueFormat` are reused; `ChartSeries` gains `.read` and `.write` (blue, orange). Processor graphs give no values for read and write lines (a test caught them drawing the total)
- [x] `MemoryRow` (used graph, `PressureIndicator` with symbol, label and the dataviz status colours), `InterfaceRow` (download, upload), `DiskRow` (`SpaceBar`, read/write graph with legend); shared `RowLabel` column
- [x] `ThroughputScale`: visible maximum rounded up to 1/2/5 × 10ⁿ, at least 1 kB/s; byte formatting (`.memory`, `.file`, decimal rates; below 1 kB/s reads "0 kB/s", the formatter would write "Zero")
- [x] `PanelLayout.size(notchHeight:rows:)`; `PanelGeometry` takes the size; the panel is 700 pt wide and resizes while open when rows change (`AppModel.rows` changes only when an interface or disk comes or goes; the controller watches it only while open)
- [x] VoiceOver label and value on every new cell
- [x] Review fixes (independent agent): the row list comes from the last successful report (`PanelRows` with ids and names), so an outage leaves the rows with gaps instead of an empty band; when the panel shrinks while open, the window follows after the shape's animation, so the rounded corners are never cut off; rows are 62 pt (the CPU label with its legend is 61 pt); no space bar without a value; VoiceOver reads which rate is read and which write, the free space and the memory amounts
- [x] Offscreen render of the new rows checked before the live check; then the real panel with live data: 700 × 532 pt for Wi-Fi, Thunderbolt Ethernet and the built-in disk
- [x] App 0.8.0

**Commit:** `feat(app): show memory, network and disk rows`

## Phase 12.1 — Memory pressure in percent, throughput peaks

- [x] WattKit: `MemoryReport.pressurePercent`, 100 minus `kern.memorystatus_level` (the free percentage `memory_pressure` reports; checked live: 91 % free on both), kept within 0–100, `nil` when unreadable; tests and the hardware test; WattKit 0.6.0
- [x] App: the memory row's pressure cell is a 0–100 % graph like "Used"; its caption shows the percentage and the level as symbol and label (`MetricCell` takes any detail view); app 0.9.0
- [x] Network and disk captions show the peak of the visible 60 s ("4 kB/s peak 14 kB/s") instead of the rounded scale ("of 20 kB/s"), which read like the link's capacity; the graph keeps the rounded scale; the longest disk caption measures 245 of 261 pt

**Commit:** `feat: show memory pressure as percent`

## Phase 12.2 — Temperatures, three columns, optional ANE

- [x] Probe without root: HID sensors give only anonymous die readings (`PMU tdie1`–`10`); the SMC names CPU and GPU sensors. Under `sysq load` on M3 Max, `Tp`/`Te` (CPU) rose most under CPU load and `Tg` (GPU) under GPU load; every key tracks live (no peak-hold)
- [x] WattKit: `SMCMessage` (the 80-byte `SMCKeyData`, offsets checked against the C structure), `SMCAnswer`, `SMCKey`; `SystemAPI` gains `smcOpen`, `smcCall`, `smcClose`; `TemperatureSampler`: lists the keys once (0.5 s), every 30 s reads all and keeps the 4 hottest per processor, reads only those in between (1.4 ms per second, 26 ms per rescan); `Report.temperatures`; `FakeSystem` simulates the SMC; 100 % coverage; hardware test for plausible temperatures
- [x] WattKit: `SamplingEngine` takes the processors to sample; WattKit 0.7.0
- [x] App: rows have three columns at 900 pt; CPU and GPU temperature (0–110 °C, locale unit); disk read and write as separate graphs (`ThroughputCell`, shared with the network rows); `EmptyCell` keeps columns aligned; the read and write series are gone
- [x] App: **Show the Neural Engine (ANE)** in Settings (`UI-15d`), stored in user defaults; off stops sampling the ANE (idle 5.3 % → 4.0 % of a core on M3 Max); the open panel resizes; calibrations of all processors stay current for Settings; app 0.10.0

**Commit:** `feat: add temperatures and optional ANE row`

## Phase 12.3 — Disk space graph, thinner lines

- [x] The disk's space cell is a 0–100 % graph over 60 s like the others; `SpaceBar` is gone
- [x] Graph lines 1.25 pt instead of 2 pt, dots for lone values 3.5 pt instead of 5 pt; app 0.11.0

**Commit:** `feat(app): graph disk space, thinner lines`

## Phase 12.4 — Network counters beyond 4 GiB

- [x] Found by the owner: a 10 Gb/s Thunderbolt Ethernet copy left gaps in the network graph. The `NET_RT_IFLIST2` counters apps get wrap at 4 GiB (`netstat` showed 48 475 891 835 bytes received, the app the same value modulo 2³²) and come in 1 KiB steps; each wrap read as a reset, so the second was unavailable
- [x] Counters now come from `sysctl` `IFMIB_IFDATA` per shown interface: exact 64-bit values, the interface name for the reused-index check; `InterfaceCounterParser` and its synthetic buffers are gone; the hardware test compares exactly with `netstat`; WattKit 0.8.0, app 0.11.1

**Commit:** `fix: read network counters as 64-bit values`

## Phase 12.5 — Every row can be switched off

- [x] Settings has a toggle per row: CPU, GPU, Neural Engine (ANE) and Memory under Rows, each connected interface under Network, each disk under Disks (`UI-15d`); a footer after a toggle is laid out beside it in a grouped form, so the note is the section's last row; `RowVisibility` stores the hidden rows and carries over the 0.11 ANE switch
- [x] Hidden processors are not sampled; with none left, `SamplingEngine` waits one report interval and reports the system sensors only (WattKit 0.9.0)
- [x] The settings window has a toolbar with three tabs: General (general settings and the hotkey), Rows, Peak Power; one view per tab
- [x] The panel's height follows the shown rows; with none, one row points to Settings; calibration keeps at least three rows; app 0.12.0

**Commit:** `feat: switch off any panel row`

## Phase 12.6 — Click to open, optional animation

- [x] A click in a notch opens the panel at once (`UI-4a`); `PanelTriggers.clicked(on:)` replaces `clickedOutside()` and still closes the open panel on any other click
- [x] Animate opening and closing, under Panel in the General tab (`UI-15e`), on by default; `PanelMotion` chooses grow, fade (Reduce Motion) or none; with none the window appears full size and goes at once; app 0.13.0

**Commit:** `feat(app): open on click, optional animation`

## Phase 12.7 — Steady GPU temperature

- [x] Found by the owner: the GPU temperature stepped and sometimes showed gaps. Measured on M3 Max: every 30 s rescan moved the value by 1.5–2.1 °C, because the four kept `Tg` keys were offset copies (`Tg01` = `Tg00` + 7.5 °C, `Tg3K` = `Tg3J` + 4.9 °C) whose ranking changes with the load; the value was also 5–7.5 °C above every real sensor
- [x] `SensorCopyFilter` drops keys that copy their predecessor plus a constant (`TMP-3`); the GPU reads all its remaining sensors every second (`TMP-2`)
- [x] Found on the way: a parked P-cluster's `Tp` keys read 40 °C or nothing, so a CPU whose four kept keys were P-core keys showed 40 °C or a gap until the next rescan; a CPU fall of 8 °C or more within a second, or a vanished value, now rescans at once (`TMP-2`); review fixes: GPU sensors without a reading at a rescan are still read, a key compared with a copy is compared with that copy's source. Live run with GPU and CPU load: no steps on the GPU, no gaps
- [x] Found by the owner after the first fix: the GPU temperature was still a single dot in the graph. The GPU powers down at idle and all its `Tg` keys read 0, so it had no value for seconds to minutes (also the cause of the original gaps). The GPU-area die keys (`Tf14`–`Tf2A`) keep measuring and stand in meanwhile (`TMP-4`)
- [x] Idle cost of the Release build 3.7 % of one core (4.1 % for the previous build, within run-to-run noise); WattKit 0.9.1

**Commit:** `fix(wattkit): steady temperatures without copies`

## Phase 13 — Verification and release

- [ ] WattKit gate at 100 %, hardware tests, app tests, lint, full code review by an independent agent
- [ ] Live: `curl` a large file (download graph rises), `dd` a large file (write line rises), a USB or Thunderbolt disk appears and disappears with the panel open, a mounted disk image does not show up
- [ ] Cost: Release idle CPU, memory probe with `leaks`, hour-long run
- [ ] New README screenshot (panel window only)
- [ ] Owner's hands-on checks: the Phase 9 list plus the new rows
- [ ] App and WattKit version 1.0.0
- [ ] Decide and resolve `OQ-10`: the CPU temperature lags up to 30 s and then jumps while load builds up or after the P-cores wake (found in Phase 12.7)

**Done when:** every item in this plan is checked.
**Commit:** `chore: release 1.0.0`
