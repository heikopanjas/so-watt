# So, watt? — Implementation Brief

Handoff document for a coding agent. It describes what to build for version 1, which decisions are fixed, and which questions are still open and must go back to the owner before you implement the parts they affect.

## 1. Summary

So, watt? is a native macOS app that replaces iStat Menus. It shows load and power draw for the CPU, GPU and Apple Neural Engine (ANE) in a panel that grows out of the MacBook notch. The app is invisible until the user summons it with a global hotkey or by resting the mouse pointer in the notch for more than 1 second.

Version 1 reuses the sampling code of the existing Swift CLI **sysq** (https://github.com/heikopanjas/sysq), which reads all counters through IOReport and needs no root.

## 2. Names and identifiers

| Name | Used for | Notes |
| --- | --- | --- |
| `So, watt?` | Display name only: Finder, About box, README title | Comma and question mark appear only here |
| `SoWatt` | Xcode target, product name, bundle ID `com.panjas.SoWatt` | Use for every technical identifier of the app |
| `so-watt` | Git repository name | |
| `WattKit` | Framework with sampling and data model | Sampling code taken from sysq |

Repository description and README subtitle: **"So, watt? — CPU, GPU & ANE power in your notch"**. "So what" is a common phrase and hard to find in search, so this descriptor must appear in both places.

## 3. Scope of version 1

In scope:

- The notch UI app `SoWatt`
- The `WattKit` framework, built from sysq's sampling code
- Tests for `WattKit`

Out of scope:

- A command-line tool. sysq remains the CLI; do not build one.
- Mac App Store distribution (IOReport is a private framework).

## 4. Notch UI behaviour

1. **Hidden by default.** No window, no Dock icon, no menu bar item. Nothing is drawn while idle.
2. **Two triggers open the panel:**
    - a global hotkey
    - the mouse pointer resting inside the notch area for more than 1 second. The delay keeps the panel from opening when the pointer just passes through the notch on its way to the menu bar.
3. **The notch enlarges.** The panel grows downward out of the notch, keeping the notch's black shape and rounded lower corners, so it reads as the notch expanding rather than a window appearing.
4. **Three graph pairs appear**, one pair per compute unit:

| Unit | Graph 1 | Graph 2 |
| --- | --- | --- |
| CPU | Load (%) | Power draw (W) |
| GPU | Load (%) | Power draw (W) |
| ANE | Load (%) | Power draw (W) |

## 5. Architecture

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

- All sampling lives in `WattKit`. The UI code never touches IOReport directly.
- sysq stays a separate project. Copy or adapt its sampling code into `WattKit`; do not add sysq as a runtime dependency of the app.

## 6. WattKit: features taken from sysq

| sysq feature | In WattKit | Notes |
| --- | --- | --- |
| Utilization (%) and power (W) per processor, each the peak of four 250 ms samples, once per second | Yes | Feeds all three graph pairs |
| CPU efficiency (E) and performance (P) clusters reported separately | Yes | How the UI shows them is open (section 9) |
| Power as a percentage of the chip's calibrated peak | Yes | Gives power graphs a fixed 0–100 % scale |
| Calibration under full load (SIMD math on CPU, Metal kernel on GPU, Vision classification on ANE), stored per chip in `~/Library/Application Support/sysq/calibration.json` | Yes | Whether to share sysq's file is open (section 9) |
| ANE channels combined by a strategy: `max`, `af-bw` or `average` | Yes | Default strategy: same as sysq's default |
| Missing counters reported as unavailable (`n/a` / `null` in sysq) | Yes | UI must handle a missing value without crashing or drawing a false zero |

sysq's `load` subcommand generates CPU, GPU and ANE load; use it to test the app's graphs manually.

## 7. Data sources

`WattKit` reads every value from IOReport, as sysq does, so the app needs no root and must not use `powermetrics`.

| Unit | Load | Power draw |
| --- | --- | --- |
| CPU | IOReport utilization, E and P clusters separately | IOReport power in W and as % of calibrated peak |
| GPU | IOReport utilization | IOReport power in W and as % of calibrated peak |
| ANE | IOReport utilization, channels combined by strategy | IOReport power in W and as % of calibrated peak |

## 8. Requirements and constraints

- Language: Swift
- Platform: macOS 15 or later, Apple silicon only
- No root, no privileged helper
- Keep third-party dependencies to a minimum; prefer system frameworks
- Tests: `swift test` for `WattKit` with a coverage gate at 100 %, following sysq. Hardware-dependent tests go behind an optional hardware test mode, as in sysq.
- Licence: MIT, as sysq

## 9. Open questions — ask the owner before implementing the affected parts

1. How does the panel close: pointer leaves the panel, the hotkey again, or Esc?
2. Which default hotkey, and can the user change it?
3. How much history does each graph show?
4. What happens on Macs or external displays without a notch?
5. Distribution: direct download only (IOReport rules out the Mac App Store)?
6. Does WattKit sample only while the panel is open, or continuously to keep history?
7. Does the UI show one CPU graph pair, or separate pairs for the E and P clusters?
8. Does the app run calibration itself on first launch, or reuse the calibration file sysq stores?

Sections 1–8 can be built without these answers. Leave clear extension points where an answer will plug in, and do not pick an answer silently.
