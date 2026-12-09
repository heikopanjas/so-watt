# So, watt? — Software Specification

**So, watt? — CPU, GPU & ANE power in your notch**

| | |
| --- | --- |
| Status | Version 1. All open questions answered on 2026-12-09 (section 12) |
| Last updated | 2026-12-09 |
| Source | Replaces the original implementation brief (`Docs/so-watt-handoff.md`); this document is now the single source of truth |

## 1. Introduction

### 1.1 Purpose

This document specifies version 1 of So, watt?. It says what to build, which decisions are fixed and which questions are still open. Agents and developers implement from this document. Project conventions (coding style, commits, versioning) are in `AGENTS.md`.

### 1.2 Product summary

So, watt? is a native macOS app that replaces iStat Menus. It shows load and power draw for the CPU, GPU and Apple Neural Engine (ANE), CPU and GPU temperature, plus memory load, network throughput per interface and space and throughput per disk, in a panel that grows out of the MacBook notch. The app is invisible until the user summons it with a global hotkey or by resting the mouse pointer in the notch for more than 1 second.

Version 1 reuses the sampling code of the existing Swift CLI **sysq** (https://github.com/heikopanjas/sysq), which reads all counters through IOReport and needs no root.

### 1.3 Terms

| Term | Meaning |
| --- | --- |
| ANE | Apple Neural Engine |
| IOReport | Private macOS framework (`libIOReport.dylib`) that exposes hardware counters without root |
| E cluster, P cluster | The CPU's efficiency and performance core clusters |
| Load | Share of an interval a processor was busy, 0–100 % |
| Power draw | Power in watts, from IOReport energy counters |
| Calibrated peak | The highest power measured for a processor on this chip under full synthetic load |
| Unavailable | A value whose counter does not exist on this Mac. It is distinct from a measured 0 |
| Panel | The black area that grows out of the notch and holds the graphs |
| Memory used | App memory + wired + compressed memory, as Activity Monitor counts it, as % of physical memory |
| Memory pressure | macOS's own assessment: a percentage (100 minus the free percentage `memory_pressure` reports) and a level, normal, warning or critical |
| Temperature | The hottest of a processor's SMC temperature sensors, in °C (`TMP-1`) |
| SMC | System Management Controller; its keys hold the chip's temperature sensors (`TMP-1`) |
| Active interface | A network interface that is up, running and has an address that is not link-local (`NET-2`) |
| Disk | A physical storage device (built-in, USB, Thunderbolt, SD card), shown under the name of its main volume |

### 1.4 Requirement keywords

**must** marks a fixed requirement. **should** marks a strong preference. Requirements have IDs (`UI-1`, `WK-1`, `NF-1`, …) so code, tests and commits can refer to them.

## 2. Names and identifiers

| Name | Used for | Notes |
| --- | --- | --- |
| `So, watt?` | Display name only: Finder, About box, README title | The comma and question mark appear only here |
| `SoWatt` | Xcode target, product name, bundle ID `com.panjas.SoWatt` | Use for every technical identifier of the app |
| `so-watt` | Git repository name | |
| `WattKit` | Framework with sampling and data model | Sampling code taken from sysq |

- **NM-1** The repository description and the README subtitle must both read **"So, watt? — CPU, GPU & ANE power in your notch"**. "So what" is a common phrase and hard to find in search, so the descriptor must appear in both places.

## 3. Scope of version 1

In scope:

- The notch UI app `SoWatt`
- The `WattKit` framework, built from sysq's sampling code, plus memory, network and disk sensors
- Tests for `WattKit`

Out of scope:

- A command-line tool. sysq remains the CLI; do not build one.
- Mac App Store distribution. IOReport is a private framework, which the App Store does not allow.

## 4. Architecture

```
┌────────────────────────────┐
│  SoWatt  (notch UI app)    │
└─────────────┬──────────────┘
              │ uses
┌─────────────▼──────────────┐        ┌──────────────────────┐
│  WattKit  (framework)      │◄ ─ ─ ─ │  sysq  (separate CLI)│
│  sampling + data model     │  code  └──────────────────────┘
└─────────────┬──────────────┘  taken from
              │ reads
┌─────────────▼──────────────┐
│  macOS: IOReport           │
└────────────────────────────┘
```

| Component | Responsibility |
| --- | --- |
| `SoWatt` | The notch panel, its triggers, the graphs, the settings window. Built with SwiftUI; the graphs are SwiftUI paths (`NF-7`). Consumes readings from `WattKit`. The Xcode project is generated with XcodeGen from `project.yml` |
| `WattKit` | IOReport access, sampling, calibration, data model. Built and tested as a Swift package with `swift test`; `project.yml` references it as a local package |
| sysq | Separate project. Source of the sampling code, and the load generator for manual tests |

- **AR-1** All sampling lives in `WattKit`. The UI code must never touch IOReport directly.
- **AR-2** sysq stays a separate project. Copy or adapt its sampling code into `WattKit`; sysq must not be a runtime dependency of the app.
- **AR-3** Code paths that depend on an open question (section 12) must sit behind a clear extension point, so the answer plugs in without restructuring.

## 5. Notch UI (`SoWatt`)

### 5.1 Visibility

- **UI-1** Hidden by default: no window, no Dock icon, no menu bar item.
- **UI-2** Nothing is drawn while idle.

### 5.2 Opening the panel

- **UI-3** A global hotkey opens the panel. The default is ⌃⌥⌘W (Control-Option-Command-W). The user can change it in the settings window (`UI-15`).
- **UI-3a** With several displays, the hotkey opens the panel on the display under the pointer.
- **UI-4** Resting the mouse pointer inside the notch area for more than 1 second opens the panel.
- **UI-4a** A click in the notch area opens the panel at once, without the 1 second delay; also right after the panel closed while the pointer is still in the notch. The panel then counts as entered, so leaving it closes it (`UI-11`).
- **UI-5** A pointer that passes through the notch in under 1 second, for example on its way to the menu bar, must not open the panel.

### 5.3 Appearance

- **UI-6** The panel grows downward out of the notch. It keeps the notch's black shape and rounded lower corners, so it reads as the notch expanding, not as a window appearing. With Reduce Motion it fades in at full size; with animation switched off (`UI-15e`) it appears and disappears at once.
- **UI-6a** Displays without a notch (older Macs, external displays) get a virtual notch: an area at the top centre of the screen, 200 pt wide and as tall as that display's menu bar. Hovering there (`UI-4`) and the hotkey both work, and the panel grows from that area the same way.

### 5.4 Content

- **UI-7** The panel shows one row per compute unit, each only while its row is on (`UI-15d`):

| Unit | Column 1 | Column 2 | Column 3 |
| --- | --- | --- | --- |
| CPU | Load (%) | Power draw (W) | Temperature (°C, `TMP-1`) |
| GPU | Load (%) | Power draw (W) | Temperature (°C, `TMP-1`) |
| ANE | Load (%) | Power draw (W) | — |

  Below them, the system sensors (added 2026-12-10, `MEM-*`, `NET-*`, `DSK-*`):

| Row | Column 1 | Column 2 | Column 3 |
| --- | --- | --- | --- |
| Memory | Used (%) | Pressure (%, with the level) | — |
| One per active interface | Download (B/s) | Upload (B/s) | — |
| One per disk | Space used (%) | Read (B/s) | Write (B/s) |

  A row without a third graph leaves that column empty, so the columns stay aligned. Every row can be switched off in Settings (`UI-15d`); with all of them off, one row says so and points to Settings.

- **UI-7b** Every row has a label column and three equal graph columns. The panel is 900 pt wide and as tall as its rows; it grows and shrinks while open when an interface or disk comes or goes, or a row is switched in Settings. While it shows calibration (`UI-16`) it is at least three rows tall.
- **UI-7a** Each graph shows the last 60 seconds: 60 values, one per second. Because sampling runs continuously (`WK-16`), the graphs are full as soon as the panel opens.
- **UI-8** Power graphs use a fixed 0–100 % scale relative to the chip's calibrated peak (`WK-4`), labelled in watts. Until a processor is calibrated, its power graph shows watts on a scale that grows with the highest value seen.
- **UI-8a** Graph lines are 1.25 pt wide; a lone value between gaps is a 3.5 pt dot.
- **UI-9** A missing value must not crash the app and must not be drawn as 0. The graph shows the gap as unavailable.
- **UI-10** The CPU has one graph pair, like GPU and ANE. Both CPU graphs draw three lines: the CPU total, the E cluster and the P cluster (`WK-2`). In the CPU power graph all three lines share the scale of the CPU total's calibrated peak, so E and P read as parts of the total.

### 5.4.1 System sensors

- **MEM-1** Memory used as a graph over 60 s, 0–100 %, captioned with the current share and the used and total amount, for example "72 % · 27.6 of 36 GB".
- **MEM-2** Memory pressure as a graph over 60 s on 0–100 %, the caption showing the current percentage and the level (normal, warning, critical) as an SF Symbol plus a text label. The percentage is 100 minus `kern.memorystatus_level`, the "System-wide memory free percentage" of the `memory_pressure` tool. Status colours appear only on the symbol, together with the label, never alone.
- **NET-1** One row per active interface, named as in System Settings ("Wi-Fi", "Thunderbolt Ethernet"): a download and an upload graph over 60 s, each captioned with the current rate and the peak, the highest rate in the visible 60 s ("4 kB/s peak 14 kB/s"). The graph's scale is that peak rounded up to 1, 2 or 5 × 10ⁿ, at least 1 kB/s, so the line does not jump with every small change; the scale itself is not shown.
- **NET-2** An interface is active when it is up and running, has an address that is not link-local, and is a hardware port in SystemConfiguration. Loopback, bridges, tunnels (`utun`), AWDL (`awdl`, `llw`) and access-point interfaces (`ap`) are never shown. At most 4 interfaces, built-in Wi-Fi and Ethernet first.
- **DSK-1** One row per disk, at most 4, built-in first: a graph of the space used by its main volume on 0–100 %, captioned with the used share and the free space, and a read graph and a write graph, each captioned and scaled like `NET-1`; all over 60 s. The space is read every 5 s (`WK-17`), so its line steps at most every 5 s.
- **TMP-1** The CPU and GPU rows show the temperature of the hottest sensor of that processor as a graph over 60 s on 0–110 °C (Apple silicon throttles at about 105 °C), captioned with the current value in the unit the user's region prefers. The sensors are the System Management Controller's floating-point keys whose names start with `Tp` or `Te` (CPU cores) and `Tg` (GPU), as Apple silicon names them; a reading outside 1–150 °C is not a temperature. Checked on M3 Max under `sysq load`: `Tp`/`Te` rose most under CPU load, `Tg` most under GPU load. The ANE has no sensors of its own.
- **TMP-2** An SMC read takes about 0.25 ms and the CPU has about 100 sensors (106 on M3 Max), so they are not all read every second: every 30 s all are read and the 4 hottest kept; in between only those are read. The GPU's sensors are all read every second (16 on M3 Max once copies are dropped, `TMP-3`), also those without a reading at the last rescan: which one is hottest changes with the load within seconds, and four chosen at a rescan made the value step by about 2 °C at the next one. A parked P-cluster's keys stop measuring and read 40 °C (and briefly a value outside 1–150 °C); when the CPU's value falls by 8 °C or more within one second or disappears, all keys are read again at once, since real cooling is slower (at most about 6 °C/s measured). Listing the keys once at launch takes about 0.6 s. Together this costs 4–7 ms per second, about 0.5 % of one core. Without the SMC or its sensors there is no temperature, and the cell shows "–".
- **TMP-3** Some keys only copy the key listed right before them, plus a fixed offset: on M3 Max 7 GPU, 18 `Tp` and 2 `Te` keys add 4.9–7.8 °C, and more add 0 (8 GPU keys). They are not sensors and count for nothing, since the hottest key would otherwise be a copy several degrees above every sensor. A key is a copy when its offset to its predecessor stays within 0.0001 °C (copies match to float rounding, real neighbours drift apart by more than 0.2 °C) while the predecessor moves by at least 1 °C. Each key is decided once; until then it counts. A key compared with a copy found earlier is compared with that copy's source from then on. A reading where the offset is exactly 0 on one side only (both parked at 40 °C) does not decide but starts the comparison again.
- **TMP-4** The GPU powers down when idle, for seconds to minutes; all its `Tg` keys then read 0 or less, so it has no reading of its own. Meanwhile the hottest of the die keys around it stands in: on M3 Max `Tf14`, `Tf18`, `Tf19`, `Tf1A`, `Tf24`, `Tf28`, `Tf29`, `Tf2A`, which keep measuring and read within about 1 °C of the `Tg` sensors at idle (they rise about 16 °C under GPU load, 8 °C under CPU load). They are read only while the GPU's own sensors have no reading. On a chip without these keys the cell shows "–" while the GPU is off.
- **DSK-2** Only physical disks count: network volumes, disk images (Physical Interconnect "Virtual Interface") and hidden or non-browsable volumes are never shown. The built-in disk's main volume is `/` ("Macintosh HD"); for another disk it is its largest browsable volume. Rows appear and disappear as disks are mounted and unmounted.

### 5.5 Closing the panel

- **UI-11** Any of these closes the panel:
  - the pointer leaves the panel (a short grace period should prevent flicker at the edge)
  - Esc
  - a click outside the panel
  - the global hotkey again (the hotkey toggles the panel)
- **UI-12** To receive Esc, the panel takes keyboard focus while it is open and gives it back to the previous app when it closes.

### 5.6 Settings

- **UI-13** A small settings (gear) button inside the panel opens a settings window. This is the only way to reach settings; the app still has no Dock icon and no menu bar item (`UI-1`).
- **UI-14** The settings window is the only window besides the panel. It is shown only while the user has it open.
- **UI-15** Settings in version 1, in a toolbar with three tabs: **General** (launch at login, quitting, the versions, and the hotkey and animation under **Panel**), **Rows** (`UI-15d`) and **Peak Power** (`UI-15a`):
  - the global hotkey (`UI-3`)
  - a **Calibrate again** button (`UI-15a`)
  - a **Quit So, watt?** button (`UI-15b`)
  - a **Launch at login** toggle (`UI-15c`)
  - one toggle per panel row, in the sections **Rows**, **Network** and **Disks** (`UI-15d`)
- **UI-15a** **Calibrate again** runs the full calibration (`WK-3`) for CPU, GPU and ANE, about 30 s in total. The settings window shows its progress, and the button is disabled while calibration runs. Each processor's entry is replaced when its calibration succeeds and left unchanged when it fails, as with `sysq calibrate`. This is also how the user retries after a failed calibration (`WK-14`).
- **UI-15b** **Quit So, watt?** quits the app. It is the only way to quit, since the app has no Dock icon and no menu bar item. ⌘Q also works while the settings window has focus.
- **UI-15e** **Animate opening and closing**, under Panel in the General tab, switches the panel's growing and shrinking (`UI-6`) on or off, also when rows come or go while it is open. On by default.
- **UI-15c** **Launch at login** registers the app as a login item with `SMAppService` (no helper). Off by default. The toggle shows the real status, including when the user removes the login item in System Settings.

- **UI-15d** Settings has one toggle per panel row: CPU, GPU, Neural Engine (ANE) and Memory under **Rows**, each interface under **Network** and each disk under **Disks**, while it is connected. All on by default; a newly seen interface or disk is shown. Interfaces are remembered by BSD name, disks by volume name, since a disk's BSD name changes when it is plugged in again. A switched-off CPU, GPU or ANE is not sampled at all, which lowers the app's own CPU use (on M3 Max from about 5.3 % to 4.0 % of one core for the ANE); with all three off, the system sensors still report every second. Memory, interfaces and disks are still read while hidden, so Settings can list them. Calibration still covers every processor, and the settings window still shows each calibrated peak. The ANE toggle of 0.11 carries over.

### 5.7 First launch

- **UI-16** On first launch, calibration (`WK-3`) starts automatically. The panel opens on its own and shows calibration progress for each processor. Calibration loads CPU, GPU and ANE for about 30 s in total (10 s each); fans may spin up.
- **UI-16a** While first-launch calibration runs, the panel stays open: the pointer leaving it and clicks outside don't close it. Esc and the hotkey still close it; calibration then continues in the background, and the panel shows the current progress when it is opened again.
- **UI-17** Until calibration finishes, power graphs show watts without a percentage scale (`UI-8`).

## 6. Sampling (`WattKit`)

### 6.1 Features taken from sysq

| ID | Requirement | Notes |
| --- | --- | --- |
| **WK-1** | Utilization (%) and power (W) per processor, each the peak of four 250 ms samples, reported once per second | Feeds all three graph pairs. sysq also computes the average of the four samples |
| **WK-2** | CPU efficiency (E) and performance (P) clusters reported separately, in addition to the CPU total | The UI draws all three (`UI-10`) |
| **WK-3** | Calibration under full load: SIMD math on all CPU cores, a Metal kernel on the GPU, Vision classification on the ANE. Stored per chip in So, watt?'s own file | See 6.4 |
| **WK-4** | Power as a percentage of the chip's calibrated peak | Gives power graphs a fixed 0–100 % scale |
| **WK-5** | ANE channels combined by a strategy: `max`, `af-bw` or `average`. Default: `max`, as in sysq | See 6.3 |
| **WK-6** | Missing counters reported as unavailable (`nil`), never as 0 | sysq prints `n/a` / `null` |

- **WK-16** Sampling runs continuously at the full 250 ms rate from launch, whether the panel is open or not, and keeps the last 60 seconds of reports (`UI-7a`). Sampling never draws anything while the panel is closed (`UI-2`).

- **WK-17** The system sensors (memory, network, disks, temperatures) are read once per 1 s report, not four times. Throughput is the counter delta over the measured interval, an average in bytes per second. A counter that went backwards (reset, interface re-added) makes that interval unavailable, never negative. A sensor that cannot be read is unavailable and does not affect the others or CPU, GPU and ANE sampling. The list of volumes and interface names is refreshed every 5 s, not every second.

### 6.2 Sampling cycle

- **WK-7** `WattKit` samples IOReport on a fixed 250 ms time grid. It sleeps until fixed deadlines, not for fixed durations, so the grid does not drift (sysq's `ChannelPoller`).
- **WK-8** Each sample turns the channel deltas since the previous sample, with the measured time between them, into one reading per processor.
- **WK-9** Once per second, the four readings of the interval are combined into one report per processor: the peak (shown) and the average. If any of the four samples is unavailable, the interval's value is unavailable.

### 6.3 ANE strategy

| Strategy | Value | Behaviour |
| --- | --- | --- |
| `max` (default) | The busiest ANE channel | Follows the channel that moves under load without double counting |
| `af-bw` | The busiest channel whose name ends in `-AF-BW` | `ANE-FAST-AF-BW` on M3 Max, `ANE-AF-BW` on M1–M4 |
| `average` | The mean of all ANE channels | Channels that never move pull the value down |

- **WK-10** ANE channels are matched by name prefix (`ANE`), never by fixed index or full name, because channel names differ per chip.

### 6.4 Calibration

`WattKit` takes over sysq's calibration rules, with its own storage and its own first-launch run.

- **WK-10a** So, watt? calibrates on its own on first launch (`UI-16`), independent of sysq. It stores the result in its own file, `~/Library/Application Support/SoWatt/calibration.json`, and never reads or writes sysq's file.
- **WK-11** Each processor is calibrated by running its load generator for 10 s while sampling its power. The result is the highest power seen, in total and per cluster.
- **WK-12** Calibration data is keyed by chip name (from `machdep.cpu.brand_string`, for example `Apple M3 Max`), then by processor. Each entry holds the peak power in W (or `null`), the per-cluster peaks and the time of the last update. The file carries a `schemaVersion`; a file with a different version is ignored.
- **WK-13** Stored peaks are raised whenever a higher value is measured during normal sampling. A peak is never created from live readings alone, because an idle reading is not a peak.
- **WK-14** If calibration cannot measure power, the entry is stored with a `null` peak. That stops automatic calibration of that processor on that chip. The power graph for that processor then has no percentage scale. The user retries with **Calibrate again** in the settings window (`UI-15a`).
- **WK-15** No hardcoded power maxima.

## 7. Data sources

- **DS-1** `WattKit` reads every value from IOReport, as sysq does. The app needs no root and must not use `powermetrics`.

| Unit | Load | Power draw | IOReport groups used by sysq |
| --- | --- | --- | --- |
| CPU | Utilization, E and P clusters separately | W and % of calibrated peak | `CPU Stats` / `CPU Core Performance States` (idle states `DOWN`, `IDLE`, `OFF`); `Energy Model` / `CPU Energy` |
| GPU | Utilization | W and % of calibrated peak | `GPU Stats` / `GPU Performance States` / `GPUPH`; `Energy Model` / `GPU Energy` |
| ANE | Utilization, channels combined by strategy | W and % of calibrated peak | `PMP`, `PMP0`, `PMP1` (residency); `Energy Model` |

- **DS-2** The system sensors use public system interfaces, also without root: memory from `host_statistics64` (`HOST_VM_INFO64`), `hw.memsize`, `kern.memorystatus_vm_pressure_level` and `kern.memorystatus_level`; network byte counters from `sysctl` `IFMIB_IFDATA` (`IFDATA_GENERAL`), one call per shown interface, which gives apps the exact 64-bit counters (the `NET_RT_IFLIST2` and `getifaddrs` counters wrap at 4 GiB for apps, every few seconds at 10 Gb/s), interface state and addresses from `getifaddrs`, names from SystemConfiguration; disks from `FileManager` volume resource values, `statfs` and the I/O Registry (`IOBlockStorageDriver` "Statistics"); temperatures from the System Management Controller (`AppleSMC` user client, `SMCKeyData` with selector 2; not a public interface, but it needs no root either, `TMP-1`).

Groups that are missing on a Mac are skipped when subscribing; the affected values are unavailable (`WK-6`). Background on the counters is in sysq's `Docs/` (`CPU Load Counters.md`, `GPU Load Counters.md`, `What High ANE Load Looks Like.md`).

## 8. Data model

The starting point is sysq's `SysqCore` model. Names may change when the code moves into `WattKit`.

| Type | Content |
| --- | --- |
| `Processor` | `cpu`, `gpu`, `ane`. Maps to its sampler and its calibration load generator |
| `ProcessorReading` | One 250 ms sample: `utilizationPercent: Double?`, `powerWatts: Double?`, `clusters: [String: ProcessorReading]` (`E`, `P` for the CPU). `nil` means unavailable |
| `MetricValue` | One 1 s interval: `peak` and `average`. Absent (`nil`) when any sample is unavailable |
| `ProcessorSampler` | Protocol: the IOReport groups a processor needs, and a function from channel deltas to a `ProcessorReading` |
| `ANEUtilizationStrategy` | `max`, `af-bw`, `average` |
| `Calibration` | `schemaVersion` and per-chip, per-processor `ProcessorCalibration` entries |
| `ProcessorCalibration` | `peakPowerWatts: Double?`, `clusterPeakPowerWatts: [String: Double]`, `updatedAt: Date` |
| `MemoryReport` | Used and total bytes, used %, `MemoryPressure` (`normal`, `warning`, `critical`; `nil` when unavailable), pressure % (`nil` when unavailable) |
| `InterfaceReport` | BSD name, display name, download and upload in B/s (`nil` when unavailable) |
| `DiskReport` | Whole-disk BSD name, main volume name, used and total bytes, read and write in B/s (`nil` when unavailable) |
| `Report` | One second: timestamp, the sampled processors' reports, memory, interfaces, disks, and `temperatures: [Processor: Double]` (the hottest sensor in °C; a processor without one is missing) |

- **DM-1** IOReport calls go through a protocol (sysq: `IOReportAPI`) and Vision calls through another (`ImageClassifier`); the system sensors' calls likewise (memory, network, volumes, I/O Registry, SMC). The live implementations only forward calls and contain no branches, so fakes can drive every decision in tests.

## 9. Non-functional requirements

| ID | Requirement |
| --- | --- |
| **NF-1** | Language: Swift |
| **NF-2** | Platform: macOS 15 or later, Apple silicon only |
| **NF-3** | No root and no privileged helper |
| **NF-4** | Keep third-party dependencies to a minimum; prefer system frameworks. The only one in version 1 is [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) (MIT) for the global hotkey and its recorder, used by the app only. `WattKit` has no third-party dependencies |
| **NF-5** | Licence: MIT, as sysq |
| **NF-6** | No `powermetrics` (see `DS-1`) |
| **NF-7** | UI built with SwiftUI; the graphs are drawn as SwiftUI paths. Swift Charts was the first choice and was replaced: each Swift Charts line graph took about 50 MB of graphics memory, so the open panel used 300–450 MB; the path graphs use a few MB. AppKit only where SwiftUI has no API: the borderless panel window at the notch (hosting SwiftUI views), and global pointer and click monitoring. The global hotkey goes through KeyboardShortcuts (`NF-4`) |

## 10. Testing and quality

- **QA-1** `WattKit` is tested with `swift test`.
- **QA-2** Coverage gate: 100 % for `WattKit`, following sysq. Nothing is committed until the gate passes.
- **QA-3** Hardware-dependent tests run only in an optional hardware test mode, as in sysq (tests tagged `.hardware`, enabled by an environment variable). They are not part of the coverage gate.
- **QA-4** Logic is tested against recorded IOReport data and fakes. Live hardware is needed only to record that data and to check the final numbers.
- **QA-5** Manual graph testing: run `sysq load` to generate CPU, GPU and ANE load while the panel is open.

## 11. Distribution

- **DI-1** No binary releases for now, and no Mac App Store (IOReport is a private framework). Users build So, watt? from source.
- **DI-2** The Xcode project is generated with XcodeGen: `project.yml` is committed, `SoWatt.xcodeproj` is in `.gitignore`. After cloning, run `xcodegen generate` and build in Xcode.
- **DI-3** Local builds are signed with "Sign to Run Locally", without App Sandbox (IOReport) and without hardened runtime. Revisit when binary releases come.
- **DI-4** Two version numbers: the app's `MARKETING_VERSION` in `project.yml` and `wattKitVersion` in `WattKit`. Each is bumped when its part changes.

## 12. Decisions and open questions

### 12.1 Decided (2026-12-09)

The owner answered the brief's open questions as follows. The requirements above already include the answers.

| ID | Question | Answer | Requirements |
| --- | --- | --- | --- |
| OQ-1 | How does the panel close? | Pointer leaves the panel, Esc, click outside, or the hotkey again | UI-11, UI-12 |
| OQ-2 | Default hotkey; can the user change it? | ⌃⌥⌘W, changeable in a settings window reached through a gear in the panel | UI-3, UI-13–15 |
| OQ-3 | How much history per graph? | 60 seconds | UI-7a |
| OQ-4 | Macs or displays without a notch? | Virtual notch at the top centre of the screen; hover and hotkey both work | UI-6a |
| OQ-5 | Distribution? | No binary release for now; build from source with XcodeGen | DI-1, DI-2 |
| OQ-6 | Sample only while open, or continuously? | Continuously, at the full 250 ms rate | WK-16 |
| OQ-7 | One CPU pair, or separate E and P pairs? | One pair; each graph draws total, E and P | UI-10 |
| OQ-8 | Own calibration or sysq's file? | Own file; calibrate automatically on first launch, shown in the panel | WK-10a, UI-16, UI-17 |
| OQ-9 | How can the user recalibrate by hand? | **Calibrate again** button in the settings window | UI-15a, WK-14 |
| — | UI framework? | SwiftUI and Swift Charts; AppKit only where SwiftUI has no API. Graphs changed to SwiftUI paths on 2026-12-10 for memory (owner decision) | NF-7 |
| D-1 | How does the user quit? | Quit button in the settings window | UI-15b |
| D-2 | Launch at login? | Toggle in settings, off by default | UI-15c |
| D-3 | Hotkey display with several displays? | The display under the pointer | UI-3a |
| D-4 | Panel during first-launch calibration? | Stays open; only Esc and the hotkey close it | UI-16a |
| D-5 | Virtual notch size? | 200 pt × menu bar height | UI-6a |
| T-2 | Hotkey implementation? | KeyboardShortcuts package (app only) | NF-4, NF-7 |
| T-8, T-9 | Version and signing? | Two versions (app, WattKit); sign to run locally, no sandbox | DI-3, DI-4 |

| — | More sensors in 1.0? (2026-12-10) | Yes, before the release: memory used % and pressure; per active interface download/upload; per physical disk (max 4) space used and read/write; one column, 700 pt wide, height from the rows | UI-7, UI-7b, MEM-1–2, NET-1–2, DSK-1–2, WK-17, DS-2 |
| — | Memory pressure as a level only? (2026-12-09) | No: as a percentage graph like used memory, with the level as symbol and label in the caption | MEM-2, DS-2 |
| — | Throughput caption: the scale or the peak? (2026-12-09) | The peak: the rounded scale ("of 20 kB/s") read like a capacity of the link | NET-1, DSK-1 |
| — | Third column, optional ANE? (2026-12-09) | Yes: CPU and GPU temperature (hottest sensor), disk read and write as separate graphs, other rows leave the third column empty; 900 pt wide; an ANE toggle, on by default, that also stops sampling the ANE | UI-7, UI-7b, UI-15d, TMP-1–2, DSK-1 |
| — | Disk space as a bar or a graph? Line width? (2026-12-09) | A graph over 60 s like the others; lines 1.25 pt instead of 2 pt | DSK-1, UI-8a |
| — | Network counters wrapped at 4 GiB (2026-12-09) | Read them from the interface MIB (`IFMIB_IFDATA`), exact and 64-bit; found when a 10 Gb/s Thunderbolt Ethernet copy left gaps | DS-2, WK-17 |
| — | Which rows can be switched off? (2026-12-09) | Every row, like the ANE: processors, memory, each interface and each disk; hidden processors are not sampled | UI-7, UI-7b, UI-15d |
| — | Settings in one long form or in tabs? (2026-12-09) | Tabs in a toolbar: General (with the hotkey) first, then Rows and Peak Power | UI-15 |
| — | Open by clicking the notch? Optional animation? (2026-12-09) | Yes: a click in the notch opens at once; a toggle switches the panel animation off, on by default | UI-4a, UI-6, UI-15e |

Questions D-1 to D-5 and T-1 to T-9 came up while writing `Docs/IMPLEMENTATION_PLAN.md`; the plan's Phase 0 has the full list.

### 12.2 Open

If a question comes up, ask the owner before implementing the parts it affects, leave a clear extension point, and never pick an answer silently. Add it here as a table with the columns ID, Question, Affects.

| ID | Question | Affects |
| --- | --- | --- |
| OQ-10 | The CPU temperature reads only its 4 hottest keys between 30 s rescans (`TMP-2`). While CPU load builds up, or after a parked P-cluster wakes, the hottest sensors are not among them, so the value lags for up to 30 s and then jumps (+8.5 °C measured on M3 Max). Fix it, and how: shorter CPU rescans (more SMC reads), keeping keys from every cluster, or rescanning when the CPU load rises? | TMP-2, WK-16 |

When the owner answers a question, update the affected requirements, move the question to 12.1 and log the decision in `UPDATES.md`.
