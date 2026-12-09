# Project Instructions for AI Coding Agents

**Last updated:** 2026-12-09

<!-- {preamble} -->

# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.

<!-- {mission} -->

## Mission Statement

So, watt? is a native macOS app that replaces iStat Menus. It shows load and power draw for the CPU, GPU and Apple Neural Engine (ANE) in a panel that grows out of the MacBook notch. The app stays invisible until the user summons it with a global hotkey, by clicking the notch, or by resting the pointer in the notch for more than 1 second. The full specification is in `Docs/SPECIFICATION.md`; implement from it and keep it current. Work follows `Docs/IMPLEMENTATION_PLAN.md`: do the phases in order and check off each item in the same change that completes it.

Key features:

- No window, Dock icon or menu bar item while idle; nothing is drawn until the panel opens
- The panel grows downward out of the notch and keeps its black shape and rounded lower corners
- One row per compute unit (CPU, GPU, ANE): load in % and power draw in W, plus temperature for CPU and GPU; every row (processors, memory, each interface and disk) can be switched off in Settings
- All counters come from IOReport, so the app needs no root and no privileged helper
- Sampling code is taken from the sysq CLI (https://github.com/heikopanjas/sysq, local checkout in `../sysq`) into the `WattKit` framework

Version 1 does not include a command-line tool (sysq remains the CLI) or Mac App Store distribution (IOReport is a private framework).

## Technology Stack

- **Language:** Swift, Swift 6 language mode (strict concurrency), as in sysq
- **Framework:** system frameworks only where possible; IOReport (private, `libIOReport.dylib`) and IOKit for counters. SwiftUI for the UI, graphs drawn as SwiftUI paths (`MetricGraph`; do not use Swift Charts: each line graph took about 50 MB of graphics memory); AppKit only where SwiftUI has no API (the borderless notch panel window, global pointer and click monitoring, global hotkey registration)
- **Platform:** macOS 15 or later, Apple silicon only
- **Version Control:** Git, hosted at https://github.com/heikopanjas/so-watt; default branch `develop`
- **Package Manager:** Swift Package Manager for `WattKit`; the `SoWatt` Xcode project is generated with XcodeGen from `project.yml` (the generated `SoWatt.xcodeproj` is gitignored; run `xcodegen generate` after cloning)
- **Distribution:** no binary releases for now; build from source. Local builds use "Sign to Run Locally", no App Sandbox, no hardened runtime
- **Dependencies:** [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) for the global hotkey, app target only, pinned to an exact version. `WattKit` has no third-party dependencies
- **License:** MIT, as sysq

## Names and Identifiers

| Name | Used for |
| --- | --- |
| `So, watt?` | Display name only: Finder, About box, README title. The comma and question mark appear only here |
| `SoWatt` | Xcode target, product name, bundle ID `com.panjas.SoWatt`, and every other technical identifier of the app |
| `so-watt` | Git repository name |
| `WattKit` | Framework with sampling and data model |

Repository description and README subtitle: **"So, watt? — CPU, GPU & ANE power in your notch"**. Both places must carry this text, because "so what" is hard to find in search.

## Session Protocol

When starting a new session, read this entire file and confirm you have
understood the project instructions before proceeding. Summarize the project
purpose and key conventions briefly. Do not make changes until you have
confirmed your understanding.

<!-- {principles} -->

## Primary Instructions

- Avoid making assumptions. If you need additional context to accurately answer the user, ask the user for the missing information. Be specific about which context you need.
- Always provide the name of the file in your response so the user knows where the code goes.
- Always break code up into modules and components so that it can be easily reused across the project.
- All code you write MUST be fully optimized. ‘Fully optimized’ includes maximizing algorithmic big-O efficiency for memory and runtime, following proper style conventions for the code, language (e.g. maximizing code reuse (DRY)), and no extra code beyond what is absolutely necessary to solve the problem the user provides (i.e. no technical debt). If the code is not fully optimized, you will be fined $100.

### Working Together

This file (`AGENTS.md`) is the primary instructions file for AI coding assistants working on this project. Agent-specific instruction files (such as `CLAUDE.md`, `.github/copilot-instructions.md`, `.cursorrules`) reference this document, maintaining a single source of truth.

When initializing a session or analyzing the workspace, refer to instruction files in this order:

1. `AGENTS.md` (this file - primary instructions and single source of truth)
2. Agent-specific reference file (if present - points back to AGENTS.md)

### Update Protocol (CRITICAL)

**PROACTIVELY update this file (`AGENTS.md`) as we work together.** Whenever you make a decision, choose a technology, establish a convention, or define a standard, you MUST update AGENTS.md immediately in the same response.

**Update ONLY this file (`AGENTS.md`)** when coding standards, conventions, or project decisions evolve. Do not modify agent-specific reference files unless the reference mechanism itself needs changes.

**When to update** (do this automatically, without being asked):

- Technology choices (build tools, languages, frameworks)
- Directory structure decisions
- Coding conventions and style guidelines
- Architecture decisions
- Naming conventions
- Build/test/deployment procedures

**How to update AGENTS.md:**

- Maintain the "Last updated" timestamp at the top
- Add content to the relevant section (Project Overview, Coding Standards, etc.)
- Log every change in the "Recent Updates & Decisions" log in `UPDATES.md` with:
  - Date (with time if multiple updates per day)
  - Brief description
  - Reasoning for the change
- New log entries go directly below the changelog marker in `UPDATES.md`, newest first; load the `recent-updates` skill for the full rules
- Preserve the AGENTS.md structure: title header → timestamp → main instructions

## Best Practices

### When Updating This Repository

1. **Maintain Consistency**: Keep code style consistent across the codebase
2. **Test First**: Write tests before implementing features when applicable
3. **Document Changes**: Update documentation when changing functionality
4. **Code Review**: Run `/code-review` (or the Swift Code Reviewer agent) on the diff before proposing a commit. The user reviews and approves every commit.
5. **Date Changes**: Update the "Last updated" timestamp in this file when making changes
6. **Log Updates**: Add entries to the "Recent Updates & Decisions" log in `UPDATES.md`

### Development Guidelines

- **Two parts.** `SoWatt` is the notch UI app. `WattKit` is the framework with all sampling and the data model. The UI never touches IOReport directly.
- **Layout:** `project.yml` at the root; app sources in `SoWatt/`, app logic tests in `SoWattTests/`; `WattKit/` is its own Swift package (`Package.swift`, `Sources/CIOReport`, `Sources/WattKit`, `Tests/WattKitTests`); `Scripts/coverage.sh` is the gate.
- **sysq stays separate.** Copy or adapt sysq's sampling code (`../sysq/Sources/SysqCore`, `../sysq/Sources/CIOReport`) into `WattKit`. Do not add sysq as a dependency of the app.
- **WattKit features taken from sysq:**
  - Utilization (%) and power (W) per processor, each the peak of four 250 ms samples, once per second
  - CPU efficiency (E) and performance (P) clusters reported separately
  - Power as a percentage of the chip's calibrated peak, which gives the power graphs a fixed 0–100 % scale
  - Calibration under full load (SIMD math on CPU, Metal kernel on GPU, Vision classification on ANE), stored per chip
  - ANE channels combined by a strategy (`max`, `af-bw` or `average`); the default is sysq's default
- **WattKit structure:**
  - `WattKitEnvironment` holds everything outside the process (IOReport, load generators, chip name, calibration file, durations). The app uses `.live`; tests build fakes (`Support/WattKitEnvironment+Fake.swift`)
  - `SamplingEngine` is an `AsyncSequence` of one `Report` per second. Its iterator owns the non-Sendable IOReport subscription, so sampling runs exactly while the app iterates; no producer task, no buffer
  - `CalibrationBook` (actor) is the single owner of this chip's calibration: the engine raises peaks through it, the `CalibrationCoordinator` (actor) stores new measurements through it
  - `History` is the 60-report ring buffer the app keeps
  - Mounts come from `getfsstat(MNT_NOWAIT)` and only local disk volumes are asked for their space: anything that asks a volume can block on an unreachable network share and stall all sampling
  - System sensors (memory, network, disks): `SystemSampler`, owned by the engine's iterator, reads them once per report through `SystemAPI` (`LiveSystem` returns raw results, `FakeSystem` in tests). Interface counters come from the interface MIB (`IFMIB_IFDATA`): the routing-message and `getifaddrs` counters wrap at 4 GiB for apps. Decisions live in `MemoryUsage`, `TemperatureSampler`, `SensorCopyFilter`, `InterfaceSelection`, `DiskLocator`, `DiskSelection` and `ThroughputMeter`. Every I/O Registry handle obtained must be released; `FakeSystem.retained` checks it. Avoid `internal` as a property or parameter name: it is a keyword
  - Sampling cost: each sampler declares the channels it uses with `reads(group:subgroup:name:)`, and only those are subscribed. A new channel in `reading` must also be accepted by `reads`. No `Regex` in code that runs per sample: it cannot be a stored static under Swift 6 and gets compiled again on every use. Check the idle cost of a Release build after sampling changes (about 5.3 % of one core on M3 Max, 4.0 % with the ANE row off). SMC reads cost about 0.25 ms each: never read all CPU temperature keys every second; the GPU's are all read, because its hottest sensor moves with the load (`TMP-2`). Keys that copy another key plus an offset are not sensors (`SensorCopyFilter`, `TMP-3`); a parked P-cluster's keys read 40 °C; a powered-down GPU's `Tg` keys read 0, and the die keys around it stand in (`TemperatureSampler.fallbackKeys`, `TMP-4`)
  - Public API: only what the app uses (data model, engine, history, book, coordinator, `WattKitEnvironment.live`, `wattKitVersion`). Everything else stays internal; tests use `@testable import WattKit`
- **Unavailable is not zero.** A missing counter produces an unavailable value. The UI must handle it without crashing and without drawing a false zero.
- **IOReport only.** Read every value from IOReport. Never use `powermetrics`.
- **Panel layout:** rows with a 110 pt label column and three equal graph columns (`PanelLayout`): 900 pt wide, rows of 62 pt; a row without a third graph puts an `EmptyCell` there. The height follows the shown processors (`AppModel.shownProcessors`) and the interface and disk rows (`AppModel.rows`, set only from successful reports). New rows reuse `MetricCell`, `MetricGraph`, `ThroughputCell`, `RowLabel` and `ChartData.points(of:in:value:)`
- **Notch panel triggers.** The panel opens on a global hotkey (default ⌃⌥⌘W, changeable), or when the pointer rests inside the notch area for more than 1 second. The delay stops the panel from opening when the pointer only passes through the notch on its way to the menu bar. Displays without a notch get a virtual notch at the top centre.
- **Requirement IDs.** Refer to requirements by their ID from `Docs/SPECIFICATION.md` (for example `UI-10`, `WK-16`) in code comments, tests and commit messages where it helps.
- **Dependencies.** Keep third-party dependencies to a minimum; prefer system frameworks.
- **No default argument values** in `WattKit` sources: llvm-cov counts each as a separate function, which breaks the coverage gate when the default is unused (as in sysq).
- **Formatting:** run `swift-format` with the repository's `.swift-format` before proposing a commit.
- **Build and test commands:**
  - **All build output goes to `.build/` at the repository root** (gitignored). Never build into `WattKit/.build` or the default DerivedData folder
  - `Scripts/coverage.sh`: WattKit tests plus the coverage gate; SwiftPM output in `.build/WattKit`
  - `cd WattKit && WATTKIT_HARDWARE_TESTS=1 swift test --scratch-path ../.build/WattKit`: also the live-counter tests. Always pass `--scratch-path ../.build/WattKit` to `swift build` and `swift test`
  - `xcodegen generate`: regenerate `SoWatt.xcodeproj` after changing `project.yml` or adding or removing app source files
  - `xcodebuild -project SoWatt.xcodeproj -scheme SoWatt -derivedDataPath .build/DerivedData build` / `test`: app build and `SoWattTests`. The app lands in `.build/Products/Debug/SoWatt.app` (Xcode's build location is set to `.build/Products` and `.build/Intermediates`, relative to the workspace)
  - Window lists (`CGWindowListCopyWindowInfo`) and `lsappinfo` name the running app "So, watt?" (its display name), not "SoWatt"; filter by that when checking which windows are open
  - Do not set `SYMROOT` or `OBJROOT` in `project.yml`: Xcode treats them as legacy build locations, which do not support Swift packages
  - `swift-format lint --configuration .swift-format -r WattKit/Package.swift WattKit/Sources WattKit/Tests SoWatt SoWattTests`
- **Manual load testing.** Use `sysq load` to generate CPU, GPU and ANE load while checking the app's graphs.

#### Open Decisions

Open questions live in `Docs/SPECIFICATION.md`, section 12.2; `OQ-10` (CPU temperature lag between rescans) is open. If a new one comes up, ask before implementing the affected part, leave a clear extension point, and never pick an answer silently. Decided questions (OQ-1 to OQ-9) are recorded in section 12.1. Record each new answer in the specification and in `UPDATES.md`.

### Security & Safety

- Never include API keys, tokens, or credentials in code
- Always require explicit human confirmation before commits
- Maintain conventional commit message standards
- Keep change history transparent through commit messages
- So, watt? runs without root; do not add `sudo` code paths or a privileged helper

### Testing

`WattKit` is tested with `swift test`, following sysq: logic runs against recorded IOReport data and fakes, live hardware is only needed to record that data and to check the final numbers.

- Unit tests: one file per source type, named `<Type>Tests.swift`, in the `WattKit` test target. Reuse sysq's fixtures and fakes (`FakeIOReport`, `FakeImageClassifier`) where the code is taken over
- Hardware tests: tests that need real counters carry the `.hardware` tag and run only with `WATTKIT_HARDWARE_TESTS=1`. They are not part of the coverage gate
- Test coverage requirements (quality gate): **100 %** for `WattKit`, measured by `Scripts/coverage.sh` without the hardware tests, as in sysq. Nothing is committed until the gate passes
- App logic tests: UI-free decision logic in the app (hover dwell, close rules, chart gap segmentation) is tested in the `SoWattTests` target with `xcodebuild -scheme SoWatt test`. Not part of the coverage gate
- Testing framework: Swift Testing (`import Testing`), as in sysq; load the `swift-testing-pro` skill before writing tests

### Documentation

- Code comments: `///` doc comments on every public `WattKit` declaration. Inline comments explain why, for example a chip-specific channel quirk
- API documentation: DocC-compatible `///` comments in the source; no generated documentation site for now
- README updates: create `README.md` with the first runnable version, titled `So, watt?` with the subtitle above; update it when behaviour or requirements change
- Changelog: maintained in `UPDATES.md` (see the `recent-updates` skill)

<!-- {languages} -->

## Swift Coding Standards

Load the `swift-coding-conventions` skill before writing, reviewing, or refactoring Swift code.
Load the `swift-build-commands` skill when building or running the project.
Load the `swiftui-pro` skill before writing or reviewing SwiftUI code, and the `swift-concurrency-pro` skill for async sampling code.

<!-- {integration} -->

## Commit Protocol

- **NEVER commit automatically** — always wait for explicit user confirmation
- Stage changes, write a conventional commits message (max 50-char subject, 72-char body lines), then commit
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing
- Never add co-authorship trailers or any attribution naming an AI coding agent to commit messages

## Recent Updates & Decisions

Project decisions and notable changes are logged in `UPDATES.md`, below its changelog marker. The log is append-only: add new entries at the top, never edit or delete existing ones, and keep the "Last updated" timestamp in `AGENTS.md` in sync. Load the `recent-updates` skill for the entry format and full rules.

## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. There are two version numbers: the app's `MARKETING_VERSION` in `project.yml` and `wattKitVersion` in `WattKit/Sources/WattKit/Version.swift`. Bump the one whose part changed (both when a change touches both). Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.
