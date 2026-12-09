# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history: slopctl never overwrites it during init or merge.

<!-- {changelog} -->

### 2026-12-09 (open question OQ-10, cpu temperature lag)

- recorded `OQ-10` in the specification, section 12.2, and as a phase 13 item: the cpu temperature reads only its 4 hottest keys between 30 s rescans, so while load builds up or after the p-cores wake it lags up to 30 s and then jumps (+8.5 °C measured on m3 max)
- options noted: shorter cpu rescans, keys from every cluster, or a rescan when the cpu load rises
- rationale: found while fixing the gpu temperature; the owner wants it tracked and decided later

### 2026-12-09 (WattKit v0.9.1, steady temperatures)

- fixed: the gpu temperature stepped by 1.5–2.1 °C at every 30 s rescan; on m3 max the hottest `Tg` keys were copies of another key plus 4.9–7.5 °C, and which copy ranked first changed with the load, so the value also sat 5–7.5 °C above every real sensor
- new `SensorCopyFilter`: a key whose offset to its predecessor stays within 0.0001 °C while the predecessor moves 1 °C is a copy and no longer read; measured copies match to float rounding, real neighbours drift apart by more than 0.2 °C (`TMP-3`)
- the gpu reads all its remaining sensors every second (16 on m3 max) instead of the 4 hottest; the cpu keeps the 4 hottest and the 30 s rescan, since it has about 80 real sensors (`TMP-2`)
- found on the way: a parked p-cluster's `Tp` keys read exactly 40 °C, or nothing for a moment, so the cpu showed 40 °C or a gap until the next rescan; a cpu fall of 8 °C or more within a second, or a vanished value, now rescans at once
- review fixes: a gpu sensor without a reading at a rescan is read again every second; a key compared with a copy found earlier is compared with that copy's source
- the gpu gaps: the gpu powers down at idle and all its `Tg` keys read 0 meanwhile, for seconds to minutes; the die keys around it (`Tf14`, `Tf18`, `Tf19`, `Tf1A`, `Tf24`, `Tf28`, `Tf29`, `Tf2A` on m3 max) keep measuring, read within about 1 °C of the `Tg` sensors at idle, and now stand in while the gpu is off (`TMP-4`)
- rationale for the fallback: the owner chose a measured value over a held one or a gap; the key names are chip-specific, so another chip shows a gap while its gpu is off
- copy detection ignores a reading with an offset of exactly 0 on one side only, since parked keys share the 40 °C placeholder
- idle cost of the release build 3.7 % of one core (4.1 % for the previous build, within noise); the extra smc reads take 4–7 ms per second
- rationale: the owner saw the gpu temperature jump and leave gaps; owner chose to read every gpu sensor and to drop copies on the cpu too
- version bump: WattKit 0.9.0 to 0.9.1 (PATCH - fix, no api change); app unchanged

### 2026-12-09 (v0.13.0 app, click to open, optional animation)

- a click in the notch opens the panel at once, without the hover delay, also right after it closed while the pointer rests in the notch
- new setting animate opening and closing, under panel in the general tab, on by default; off, the panel appears at full size and goes at once, also when rows come or go
- `PanelMotion` replaces the reduce-motion branches in `NotchPanelView`: grow, fade (reduce motion) or none
- rationale: the owner wants a direct way to open the panel and a choice about the animation
- version bump: app 0.12.0 to 0.13.0 (MINOR - features)

### 2026-12-09 (v0.12.0 app, WattKit v0.9.0, every row can be switched off)

- settings has one toggle per row: cpu, gpu, neural engine and memory under rows, each interface under network, each disk under disks, while connected; all on by default
- a section footer that follows a toggle is laid out beside that toggle, outside the box, in a macos grouped form; the note is the section's last row instead
- hidden interfaces are remembered by bsd name, hidden disks by volume name, since a disk's bsd name changes when it is plugged in again
- a hidden processor is not sampled, as the ane before; with no processor left, the engine waits one report interval and reports memory, network and disks only
- the panel's height follows the shown rows; with every row off, one row points to settings; calibration keeps at least three rows
- the settings window has a toolbar with three tabs: general (launch at login, quit, versions, and the hotkey under panel) first, then rows and peak power; one long form had grown too tall with the row toggles
- the 0.11 ane switch (`showsANE`) carries over into the new `hiddenRows` setting
- rationale: the owner wants to choose every row, not only the ane
- version bump: WattKit 0.8.0 to 0.9.0 (MINOR - sampling without processors); app 0.11.1 to 0.12.0 (MINOR - feature)

### 2026-12-09 (v0.11.1 app, WattKit v0.8.0, network counters beyond 4 GiB)

- fixed: a large copy over 10 Gb/s Thunderbolt Ethernet left gaps in the network graph; the `NET_RT_IFLIST2` counters apps get wrap at 4 GiB (and come in 1 KiB steps), which 10 Gb/s passes every few seconds, and each wrap read as a counter reset
- counters now come from `sysctl` `IFMIB_IFDATA` per shown interface: the exact 64-bit values `netstat` shows, without root; the interface name in the answer keeps the reused-index check
- `InterfaceCounterParser` removed; the hardware test now compares exactly with `netstat` (it passed before only because the counters were still below 4 GiB)
- version bump: WattKit 0.7.0 to 0.8.0 (MINOR - the system API changed, no public API change); app 0.11.0 to 0.11.1 (PATCH - fix)

### 2026-12-09 (v0.11.0 app, disk space graph and thinner lines)

- the disk's space is a 0–100 % graph over 60 s like every other cell, instead of a bar; the caption still shows the used share and the free space
- graph lines are 1.25 pt instead of 2 pt, dots for lone values 3.5 pt instead of 5 pt (owner request)
- version bump: app 0.10.0 to 0.11.0 (MINOR - new graph); WattKit unchanged

### 2026-12-09 (v0.10.0 app, WattKit v0.7.0, temperatures, three columns, optional ANE)

- rows have three graph columns and the panel is 900 pt wide; CPU and GPU show the hottest sensor's temperature, disks show read and write as separate graphs, other rows leave the third column empty so columns stay aligned
- temperatures come from the SMC (`Tp`/`Te` keys for the CPU, `Tg` for the GPU), checked under `sysq load` on M3 Max; HID sensors were rejected because they do not say which are CPU and which GPU
- an SMC read takes about 0.2 ms and M3 Max has 138 CPU and GPU sensors, so all are read every 30 s and only the 4 hottest per processor in between: about 0.2 % of one core plus 0.5 s at launch to list the keys
- Settings gains "Show the Neural Engine (ANE)", on by default; off stops sampling the ANE: idle 5.3 % to 4.0 % of one core on M3 Max (the 2.8 % attributed to the ANE in phase 4.3 was too high)
- `SamplingEngine` takes the processors to sample; changing the setting restarts sampling; Settings keeps showing every processor's calibration
- version bump: WattKit 0.6.0 to 0.7.0 (MINOR - temperatures, processors to sample; the `Report` and `SamplingEngine` initialisers gain parameters); app 0.9.0 to 0.10.0 (MINOR - new graphs and setting)

### 2026-12-09 (v0.9.0 app, throughput captions show the peak)

- network and disk captions show the highest rate of the visible 60 s ("4 kB/s peak 14 kB/s") instead of the graph's scale ("of 20 kB/s")
- rationale: the scale is that peak rounded up to 1, 2 or 5 × 10ⁿ; after "of" it read like the link's capacity, and the rounded number matched nothing seen on screen
- the graphs keep the rounded scale, so the line does not jump with every small change; without any value the peak reads "–"
- version: part of the unreleased app 0.9.0, no separate bump

### 2026-12-09 (v0.9.0 app, WattKit v0.6.0, memory pressure in percent)

- the memory row shows pressure as a 0–100 % graph over 60 s, like used memory; the caption keeps the level as a coloured symbol with its label
- the percentage is 100 minus `kern.memorystatus_level`, the "System-wide memory free percentage" of `memory_pressure` (91 % free on both when checked); clamped to 0–100, unavailable when unreadable
- rationale: the level alone stays "Normal" almost all the time; the percentage shows how close the system is to the next level
- `MetricCell` takes any view as its detail, with a plain-text convenience initialiser for the other cells
- version bump: WattKit 0.5.0 to 0.6.0 (MINOR - new public `MemoryReport.pressurePercent`, its initialiser gains the parameter); app 0.8.0 to 0.9.0 (MINOR - new graph)

### 2026-12-10 (v0.8.0 app, WattKit v0.5.0, panel rows review fixes)

- the interface and disk rows come from the last successful report (`PanelRows` holds their ids and names), so a sampling outage shows gaps and "–" instead of removing the rows and leaving a black band
- when the panel shrinks while open, the window follows after the shape's 0.35 s animation, so the rounded lower corners are never cut off
- rows are 62 pt tall: the CPU label with its three-line legend measured 61 pt
- a disk without space values shows no bar, so it never reads as 0 % used
- VoiceOver reads which rate is read and which write, the free space and the memory amounts; plain joins no longer create meaningless localization entries
- live: the panel is 700 × 532 pt on this Mac; 60 app tests pass

### 2026-12-10 (v0.8.0 app, WattKit v0.5.0, phase 12 panel rows and review fixes)

- the panel shows memory (used graph, pressure with symbol and label), one row per active interface (download, upload) and one per disk (space bar, read/write graph) below CPU, GPU and ANE
- the panel is 700 pt wide and as tall as its rows; it resizes while open when an interface or disk comes or goes (`PanelLayout`, `AppModel.rows`)
- throughput scales round the visible maximum up to 1, 2 or 5 × 10ⁿ; rates below 1 kB/s read "0 kB/s" (the formatter wrote "Zero kB/s")
- a test caught processor graphs drawing the total for disk read/write lines; they now give no value there
- WattKit review fixes: `getfsstat(MNT_NOWAIT)` instead of asking every volume, so a hung network share cannot stall sampling; startup disk first and stable disk order; host port obtained once; failed interface reads cost one value only; interface names checked against reused indexes
- live check: the real panel is 700 × 476 pt with Wi-Fi, Thunderbolt Ethernet and the built-in disk; values follow GPU load and a 4 GB write
- 157 WattKit tests (100 % coverage), hardware and live tests, 59 app tests pass
- version bump: app 0.7.0 to 0.8.0 (MINOR - new rows); WattKit stays 0.5.0 (review fixes land in the same release)

### 2026-12-10 (v0.7.0 app, WattKit v0.5.0, phase 11 system sensors in WattKit)

- WattKit now reports memory (used and pressure), network throughput per active interface and space plus read/write per physical disk with every report (`MemoryReport`, `InterfaceReport`, `DiskReport`)
- system calls go through one `SystemAPI` protocol (plan said four; one environment closure creates it); `LiveSystem` returns raw results without branches, all decisions are in tested code
- `InterfaceCounterParser` reads only each message's length and type before the type is known; a probe that read full headers crashed past the end of the buffer
- the I/O Registry walk finds the physical disk even from the sealed system snapshot (`disk3s3s1` → `disk0`, Apple Fabric, internal)
- found: apps get the interface byte counters in 1 KiB steps, `netstat` sees exact values; fine for rates in kB/s
- cost: one system sample takes 0.084 ms per second, refreshing the interface and volume lists 8.8 ms every 5 s, about 0.2 % of a core together
- 150 WattKit tests at 100 % coverage; hardware tests compare memory with physical memory and counters with `netstat -ibn`
- version bump: WattKit 0.4.0 to 0.5.0 (MINOR - new public report types)

### 2026-12-10 (v0.7.0 app, WattKit v0.4.0, system sensors added to 1.0)

- the owner added memory, network and disk sensors to version 1.0; the release waits for them
- memory: used % graph (app + wired + compressed) and the pressure level; network: download and upload per active interface; disks: space used and read/write per physical disk, at most 4
- layout: one column, 700 pt wide, the panel as tall as its rows and resizing while open
- spec: new `MEM-1`–`MEM-2`, `NET-1`–`NET-2`, `DSK-1`–`DSK-2`, `WK-17`, `DS-2`, `UI-7b`; plan: Phases 10–13, the release moved to Phase 13
- verified without root on M3 Max: `kern.memorystatus_vm_pressure_level`, `hw.memsize`, `IOBlockStorageDriver` statistics, per-interface counters; many hidden and disk-image volumes and many tunnel interfaces must be filtered out
- rationale: the app replaces iStat Menus, which shows these sensors too

### 2026-12-10 (v0.7.0 app, WattKit v0.4.0, phase 9 review fixes and graphs without Swift Charts)

- the graphs are now SwiftUI paths (`MetricGraph`, `GraphLine`, `GraphDots`, `GraphGeometry`) instead of Swift Charts (owner decision, NF-7)
- rationale: measured with a probe, each Swift Charts line graph took about 50 MB of graphics memory whatever the mark type (`LineMark`, vectorized `LinePlot`), modifiers or axis type; the open panel used 310–450 MB and kept about 60 MB after closing. The path graphs use 21–24 MB open and closed, with 0 leaks after 30 open/close cycles
- fixed a busy loop on the main thread: a pinned panel the pointer had left kept a passed deadline and ticked without pause until calibration ended
- lines break at gaps of more than 1.5 s (sleep, outages); a sampling outage adds an empty report, so it shows as a gap and "–"; a lasting failure is logged once, with its recovery
- display changes close the panel; Esc is handled only from the panel; clicks in the app's other windows count as outside the panel; a close right after an open no longer leaves the content alive
- VoiceOver reads each graph's current value; the model notifies views only when values change; versions shown in Settings
- unused public WattKit API made internal (`powerPercentOfPeak`, `MetricValue.average`, `summary`, `calibrationDuration`, `History.capacity`)
- README rewritten with a screenshot of the panel window only; `Docs/so-watt-handoff.md` deleted
- 106 WattKit tests (100 % coverage), hardware tests and 53 app tests pass; `xcodebuild test` does not stop a running Release instance
- version bump: app 0.6.0 to 0.7.0 (MINOR - fixes and new graph drawing); WattKit 0.3.1 to 0.4.0 (MINOR - narrowed public API, below 1.0)

### 2026-12-10 (v0.6.0 app, WattKit v0.3.1, phase 8 first launch)

- at launch, if a processor has no calibration entry, the app opens the panel on the main display, pinned, and calibrates the missing processors in a task owned by the app delegate; not when hosting `SoWattTests`
- the panel shows calibration instead of the graphs while a run goes on, and after a first-launch run the results until it closes; a failure points to Calibrate Again
- "Waiting" for processors not yet measured in a run; the power graph's "of … W" scale appears only once a processor is calibrated
- verified on M3 Max after deleting the calibration file: panel opened within 3 s, calibration stored CPU 49.3 W, GPU 22.2 W, ANE 2.6 W, the next launch stayed closed and idle, and a test run without the file did not calibrate
- 44 app tests pass
- version bump: app 0.5.0 to 0.6.0 (MINOR - first-launch calibration)

### 2026-12-10 (v0.5.0 app, WattKit v0.3.1, phase 7 settings window)

- added the settings window as the SwiftUI `Settings` scene, opened from a gear beside the notch with `openSettings` after activating the app; it deactivates on close so focus returns to the previous app
- settings: hotkey recorder with reset to ⌃⌥⌘W, peak power per processor with live calibration progress, Calibrate Again (disabled while running), Launch at login (`SMAppService`, status refreshed on appear and on activation), Quit
- the model now exposes the stored calibrations, refreshed with every report
- verified with a temporary launch hook that `openSettings` works from the panel's `NSHostingView`
- found: window lists name the app "So, watt?", not "SoWatt"; the earlier "no window while idle" checks used the wrong name and proved nothing; redone: 0 windows while idle
- 40 app tests pass; the owner checked every setting by hand, including Calibrate Again updating the power scales
- version bump: app 0.4.0 to 0.5.0 (MINOR - settings window)

### 2026-12-10 (v0.4.0 app, WattKit v0.3.1, ane under combined sysq load)

- the owner's live check of the graphs passed, except that the ANE graph stays at 0 under `sysq load --cpu --gpu --ane`
- cause is in sysq: its combined load never reaches the ANE (sysq itself reads 0 % then); with `sysq load --ane` alone, sysq and the WattKit engine both read about 73 % and 2.2 W
- the loads are blocking calls in Swift's shared task pool, and the CPU load occupies every core, so the ANE load gets no time to submit its Vision requests
- So, watt? is not affected: calibration loads one processor at a time
- check the ANE with `--ane` alone; a fix belongs in sysq

### 2026-12-10 (v0.4.0 app, WattKit v0.3.1, phase 6 graphs)

- added the graphs: one row per processor with a load and a power graph (Swift Charts), 60 s of history, current value and power scale in the caption
- missing values split a line into segments (`ChartData`), so gaps stay gaps; a lone value is a dot; missing current values read "–"
- power scale: calibrated peak, or before calibration the highest power seen since launch, at least 1 W (`PowerScale`); the model refreshes it from the `CalibrationBook` with each report
- series colours: blue (total), orange (E), aqua (P), the dark steps of the dataviz reference palette, validated on black
- the graphs exist only while the panel is open
- gear button moved to phase 7; no hover tooltips on the graphs (glance view, current values shown)
- 36 app tests pass; layout checked in an offscreen render; live check with `sysq load` open
- version bump: app 0.3.0 to 0.4.0 (MINOR - the graphs)

### 2026-12-10 (v0.3.0 app, WattKit v0.3.1, phase 5 notch panel)

- added the notch panel: `NotchPanel` (borderless, non-activating, above the menu bar on every Space), `NotchPanelView` (black `UnevenRoundedRectangle` growing out of the notch; fades instead with Reduce Motion), `PanelController`
- all open and close rules live in `PanelTriggers`, a state machine without windows or clocks: hover 1 s, hotkey toggle on the display under the pointer, leave with 300 ms grace (only once the pointer has been inside), Esc, click outside, pinned mode for first-launch calibration, no reopening until the pointer has left the notch
- hotkey via KeyboardShortcuts `togglePanel` (⌃⌥⌘W, `initial:`; `default:` is deprecated in 3.x); pointer and clicks via NSEvent global and local monitors
- `Notch` now carries its display frame, for choosing the display under the pointer
- 27 app tests pass; the owner checked every open and close path by hand (this terminal has no Accessibility permission to send keys or mouse events); an external display is still to be checked in phase 9
- version bump: app 0.2.0 to 0.3.0 (MINOR - the panel)

### 2026-12-09 (v0.2.0 app, WattKit v0.3.1, sampling cost, 23:30)

- subscriptions now include only the channels the samplers read (34 instead of about 920 per sample); each sampler declares them with `reads(group:subgroup:name:)`
- the CPU sampler matches cluster names with string checks instead of regexes, which were compiled again on every sample
- idle cost of the Release app on M3 Max: about 25 % of one core before, about 4 % after (0.9 % user, 3.2 % system); values verified against sysq under GPU load
- the remaining system time is IOReport's kernel-side sampling, mostly the ANE's PMP channels (2.8 %); reducing it would need a lower sampling rate, which WK-16 rules out
- rationale: an always-on monitor that costs a quarter of a core defeats its purpose; sysq has the same cost and could take the same change
- version bump: WattKit 0.3.0 to 0.3.1 (PATCH - performance, same public API)

### 2026-12-09 (v0.2.0 app, WattKit v0.3.0, phase 4 app shell and notch geometry, 23:00)

- added `AppDelegate`, `AppModel` (history, calibration status, sampling restart after errors, model-owned calibration tasks) and `CalibrationStatus`
- added `Notch`, `NotchGeometry` (real notch from the top safe area and the areas beside it; virtual 200 pt notch at the top centre, menu bar height) and `NotchLocator` (follows display changes, logs each notch)
- app sources split into `SoWatt/App`, `SoWatt/Model`, `SoWatt/Notch`; 10 app logic tests in `SoWattTests`
- verified on the built-in 16" display: real notch 220 x 38 pt, centred; no window, no Dock icon
- found: sampling costs about 25 % of one core (Release, M3 Max), the same as sysq, because each sample reads about 920 IOReport channels of which a few dozen are used; recorded as plan item 4.3, owner decision pending
- note: read app logs with `/usr/bin/log`; in zsh, `log` is a builtin
- version bump: app 0.1.0 to 0.2.0 (MINOR - sampling, calibration state and notch detection); WattKit unchanged

### 2026-12-09 (v0.1.0 app, WattKit v0.3.0, phase 3 engine and calibration, 22:00)

- added `WattKitEnvironment`, `SamplingEngine`, `History`, `CalibrationBook`, `CalibrationCoordinator` and `CalibrationProgress`
- `SamplingEngine` is an `AsyncSequence` instead of a task feeding an `AsyncStream` (T-4 said `AsyncStream`)
- rationale: the iterator owns the non-Sendable subscription, sampling runs only while the app iterates, cancellation is structured, and the endless producer loop left unreachable code that broke the coverage gate
- fixed a sysq bug for a long-running app: after system sleep `ChannelPoller` replayed every missed 250 ms grid point back to back; it now restarts its grid
- review fixes: a cancelled calibration no longer stores the remaining processors as failed (which would have stopped auto-calibration for good); releasing the coordinator ends its progress stream; the "ignored second request" test no longer depends on timing
- added to phase 4: restart sampling after errors, single consumer of calibration progress, calibration in a model-owned task
- narrowed WattKit's public API from 132 to about 50 declarations; tests use `@testable import WattKit`
- coverage gate at 100 % (100 tests); hardware tests including a live engine report pass on M3 Max
- version bump: WattKit 0.2.0 to 0.3.0 (MINOR - new engine and calibration API; narrowing counts as MINOR below 1.0); app unchanged at 0.1.0

### 2026-12-09 (v0.1.0 app, WattKit v0.2.0, phase 2 sysq port, 21:00)

- ported sysq's `SysqCore` sampling, calibration and load generation into `WattKit`, with its tests, fakes and M3 Max fixtures
- removed sysq's JSON output support (`Codable`, `schemaVersion`, encoder/decoder) from `Report`, `ProcessorReport` and `MetricValue`; the calibration file keeps `Codable`
- dropped `Report+Text` (CLI text output) and the CLI command tests
- renamed product references from sysq to WattKit, including the Metal kernel (`wattKitLoad`)
- coverage gate at 100 % (74 tests); hardware tests pass on M3 Max with `WATTKIT_HARDWARE_TESTS=1`
- moved "narrow the public API" from phase 2 to phase 3.4
- rationale: the app-facing API only exists after phase 3, so the public surface is narrowed once
- version bump: WattKit 0.1.0 to 0.2.0 (MINOR - new public API); app unchanged at 0.1.0

### 2026-12-09 (v0.1.0, github remote, 20:00)

- remote repository https://github.com/heikopanjas/so-watt created by the owner; default branch `develop`
- set the repository description to the required subtitle, completing phase 1 (NM-1)
- rationale: phase 1 item that was blocked on the missing remote
- version bump: none (documentation only)

### 2026-12-09 (v0.1.0, phase 1 scaffolding, 19:00)

- added the `WattKit` package (tools 6.0, macOS 15, Swift 6 mode) with the `CIOReport` module copied from sysq and `wattKitVersion` 0.1.0
- added `project.yml`: `SoWatt` app (LSUIElement, display name, local signing, no sandbox, arm64) and the hosted `SoWattTests` target
- pinned KeyboardShortcuts to 3.1.0 (released 2026-09-11, needs Swift tools 6.2, which Xcode 26.3 provides)
- added `Scripts/coverage.sh`, MIT `LICENSE` and `README.md` with the required subtitle
- verified: coverage gate passes, app builds, app tests pass, app runs as UIElement with no window
- GitHub repository description not set yet: no remote exists
- all build output goes to `.build/` at the root: SwiftPM via `--scratch-path ../.build/WattKit`, xcodebuild via `-derivedDataPath .build/DerivedData`; `SYMROOT`/`OBJROOT` in project.yml rejected because Xcode does not allow packages with legacy build locations
- rationale: phase 1 of the implementation plan
- version bump: none (app and WattKit start at 0.1.0)

### 2026-12-09 (v0.1.0, phase 0 decisions, 18:00)

- quit button in the settings window (D-1, UI-15b); launch-at-login toggle via SMAppService, off by default (D-2, UI-15c)
- hotkey opens the panel on the display under the pointer (D-3, UI-3a)
- during first-launch calibration the panel stays open; only Esc and the hotkey close it (D-4, UI-16a)
- virtual notch 200 pt wide, menu bar height (D-5, UI-6a)
- layout: `WattKit/` as its own package, app in `SoWatt/`, `SoWattTests/`, `project.yml` at the root (T-1)
- global hotkey via the KeyboardShortcuts package, app target only; pointer and clicks via NSEvent monitors (T-2, T-3)
- sampling engine with AsyncStream and 60 s history in WattKit (T-4, T-5); app logic tests in SoWattTests outside the gate (T-6)
- hardware tests enabled with `WATTKIT_HARDWARE_TESTS=1` (T-7)
- two versions: app `MARKETING_VERSION` and `wattKitVersion` (T-8); local signing, no sandbox, no hardened runtime (T-9)
- rationale: owner answers to the implementation plan's phase 0; phase 1 can start
- version bump: none (documentation only)

### 2026-12-09 (v0.1.0, implementation plan, 17:00)

- added `Docs/IMPLEMENTATION_PLAN.md`: phase 0 (decisions to confirm) plus nine build phases with checkable items, done-when criteria and commit proposals
- phase 0 lists five gaps found while planning (quit, launch at login, hotkey display, panel during calibration, virtual notch size) and nine technical proposals
- AGENTS.md: work follows the plan, items are checked off in the change that completes them
- rationale: an agreed, checkable plan before any code is written
- version bump: none (documentation only)

### 2026-12-09 (v0.1.0, swiftui and calibrate again, 16:00)

- settings window gets a "Calibrate again" button: full calibration of CPU, GPU and ANE, progress shown in the settings window, entries replaced on success and kept on failure (OQ-9, UI-15a)
- UI framework: SwiftUI, with Swift Charts for every graph; AppKit only where SwiftUI has no API (notch panel window, global pointer and click monitoring, hotkey registration) (NF-7)
- AGENTS.md: load `swiftui-pro` for SwiftUI code and `swift-concurrency-pro` for async sampling code
- rationale: owner decisions; the specification now has no open questions
- version bump: none (documentation only)

### 2026-12-09 (v0.1.0, open questions answered, 15:00)

- panel closes on pointer leaving, Esc, click outside, or the hotkey again (OQ-1)
- default hotkey ⌃⌥⌘W, changeable in a settings window opened from a gear in the panel (OQ-2)
- graphs show 60 seconds of history (OQ-3)
- displays without a notch get a virtual notch at the top centre; hover and hotkey both work (OQ-4)
- no binary releases for now; build from source, Xcode project generated by XcodeGen from `project.yml`, generated `.xcodeproj` gitignored (OQ-5)
- WattKit samples continuously at 250 ms, panel open or not (OQ-6)
- one CPU graph pair; each graph draws total, E and P, power on the total's calibrated scale (OQ-7)
- own calibration file `~/Library/Application Support/SoWatt/calibration.json`; calibration runs automatically on first launch and shows progress in the panel (OQ-8)
- new open question OQ-9: how to recalibrate by hand, since So, watt? has no `calibrate` command
- added `.gitignore` for the generated Xcode project and build output
- rationale: owner decisions, so the affected parts can be implemented
- version bump: none (documentation only)

### 2026-12-09 (v0.1.0, software specification, 14:00)

- added `Docs/SPECIFICATION.md`, built from the handoff brief, with numbered requirements (UI, WK, DS, NF, QA) and open questions OQ-1 to OQ-8
- added sysq details the brief only referred to: default ANE strategy `max`, IOReport groups, 250 ms fixed-grid sampling, calibration rules and file format, data model
- pointed AGENTS.md at the specification instead of the handoff brief
- rationale: one self-contained spec, so the handoff brief can be deleted
- version bump: none (documentation only)

### 2026-12-09 (v0.1.0, project instructions from handoff brief)

- filled the AGENTS.md placeholders (mission, stack, names, guidelines, testing, documentation) from `Docs/so-watt-handoff.md`
- adopted sysq's conventions where the brief says "as sysq": Swift 6 language mode, Swift Testing, 100 % coverage gate, `.hardware` test tag, `/code-review` before commits
- listed the eight open owner questions in AGENTS.md so they are not answered silently
- rationale: the handoff brief is the source of truth for version 1; AGENTS.md now carries it for every session
- version bump: none (documentation only)

### 2025-10-05 (v0.1.0, initial setup)

- initial AGENTS.md setup
- established core coding standards and conventions
- defined repository structure and governance principles
