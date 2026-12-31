# Kelv development plan

This is the working plan for Kelv, a revival of [gao-sun/eul](https://github.com/gao-sun/eul). It is based on the repository at Kelv commit `84152bb`, the upstream pin in [NOTICE](../NOTICE), a headless baseline build, and a read-only review of public upstream pull requests and forks on 31 December 2026.

Do not start with a rewrite. Keep the existing Xcode project, SwiftUI views, stores, status bar manager, shared library and WidgetKit targets. Reproduce bug and performance claims before stating them. Credit upstream pull request authors when reusing their work. Preserve `LICENSE`, `NOTICE` and git history.

## Product aim

Kelv is a compact native menu bar monitor for people who want a small, readable dashboard. [Stats](https://github.com/exelban/stats) is the actively maintained comprehensive alternative (MIT, about 44.4k stars on 31 December 2026). Kelv should not copy Stats feature for feature. Any performance comparison will be published only after measurement.

## Current baseline

| Item | Evidence |
| --- | --- |
| Upstream | [gao-sun/eul](https://github.com/gao-sun/eul), MIT, default branch `master` |
| Pin | `b5c3bd0a5be2679ca7e22da676be5ac73e300f4a` (`Create Localizable.strings (#238)`, 7 January 2022) |
| Last official release | v1.6.2, August 2021 |
| Upstream status | Not archived. Owner remains gao-sun. Last default-branch push observed 25 May 2024. 9,956 stars, 383 forks on 31 December 2026. |
| Homebrew cask `eul` | Version 1.6.2. Formulae API install events: 47 / 141 / 1,291 over 30 / 90 / 365 days. These are installs, not active users. |
| Kelv machine used for the baseline | macOS 27.0 (26A428), Xcode 27.3 (27C47), Apple Silicon arm64 |
| Unsigned baseline build | Failed. See below. |
| Tests | No unit test target exists. |
| GUI runtime | Not launched on the development Mac. Sensor, widget and menu-bar behavior are unverified until a later signed or off-device check. |

### Baseline build result

Command:

```bash
xcodebuild -project eul.xcodeproj -scheme eul \
  -configuration Debug -derivedDataPath /tmp/kelv-build \
  -jobs 4 CODE_SIGNING_ALLOWED=NO build
```

Result: `BUILD FAILED`, exit 65. Xcode 27.3 rejects the inherited deployment targets:

- `eul`, `SharedLibrary` and `SelfUpdate` are set to macOS 10.15
- the four widget extensions are set to macOS 11.0
- Xcode 27.3 requires 12.0 through 27.3.x

A probe build with `MACOSX_DEPLOYMENT_TARGET=12.0` on the command line, without changing the repository, passed the deployment-target check. Package targets and `SharedLibrary` / `SelfUpdate` compiled. The `eul` target then failed in the SwiftFormat build phase:

```text
SDKROOT=macosx
swift run -c release swiftformat "$SRCROOT"
error: invalid absolute path 'macosx'
```

That probe did not prove the app sources compile. Further compile errors may appear after the script phase is fixed.

Inherited CI (`.github/workflows/main.yml`) still selects Xcode 12.4 and uses `actions/checkout@v1` and `actions/cache@v2`. It cannot be treated as a current verification path.

## Architecture

Targets: `SharedLibrary`, `eul`, `CpuWidgetExtension`, `MemoryWidgetExtension`, `BatteryWidgetExtension`, `NetworkWidgetExtension`, `SelfUpdate`. Scheme `eul` builds the app and its dependencies. There is no test scheme.

Call flow:

```text
SMC / IOKit / SystemKit / shell helpers
        |
        v
   Info, SMCKit, GPU, SmcControl
        |
        v
   stores (Cpu, Memory, Gpu, Battery, Network, Disk, Fan, Bluetooth, Top)
        |
        +--> StatusBarManager and SwiftUI menu blocks
        +--> bounded chart history (10 points, LineChart.defaultMaxPointCount)
        +--> App Group UserDefaults com.gaosun.eul.shared --> WidgetKit
```

Refresh is driven by `AppDelegate` timers posting `.SMCShouldRefresh` and `.NetworkShouldRefresh`, then store observers. Sleep sets `isSleeping` and stops the repeating refresh. Wake restarts SMC, network and update checks.

Telemetry sources observed in code:

| Area | Current source | Notes from code inspection |
| --- | --- | --- |
| CPU | SystemKit `usageCPU()` | Display uses `N/A` when usage is missing. History is already suffix-bounded to 10 samples. |
| Memory | SystemKit `System.memoryUsage()` | Used = app + wired + compressed. Not yet compared with Activity Monitor. |
| GPU | `system_profiler SPDisplaysDataType -xml` plus IOKit accelerator statistics | Apple Silicon GPUs often lack `spdisplays_device-id`. Missing stats currently become empty or zero history, not an explicit unavailable state. |
| Sensors | Vendored SMCKit talking to `AppleSMC` | `SMCKeyInfoData.dataSize` is `IOByteCount`. On this arm64 Mac, `IOByteCount` is 8 bytes. A matching layout probe measured `SMCParamStruct` stride 88 with `IOByteCount`, and 80 with `UInt32`. SMCKit requires 80. This is a layout finding, not a runtime sensor reading. |
| Temperature display | `SmcControl` looks up `CPU_0_DIE`, `CPU_0_PROXIMITY`, `GPU_0_PROXIMITY` | Failed sensor reads currently store `0`. |
| Battery | IOKit power sources | No-battery Macs are untested. |
| Disk | Sum of `/Volumes` entries when no disk is selected | APFS shared-container behavior is unverified. |
| Network | `networksetup`, `netstat -bI`, `splittedByWhitespace` | The splitter uses the JavaScript-style pattern `/ +/g`. |
| Bluetooth | IOBluetooth, CoreBluetooth, `/Library/Preferences/com.apple.bluetooth.plist` | Public-API replacement is proposed upstream, with a documented GATT battery regression. |
| Network top / process top | Shell helpers, some on the calling thread | Needs measurement before claiming UI stalls. |
| Login item | LaunchAtLogin 4.0.0 helper | Modern `SMAppService` is a later change. |
| Updates | Checks `gao-sun/eul` releases and can download `eul.app.zip` | Must be disabled or pointed at Kelv before any distribution. |

Dependencies, all MIT at the versions pinned in `Package.resolved`:

| Package | Version | Revision |
| --- | --- | --- |
| SystemKit | 0.0.12 | `60fbc2e3ccb54850046703d4e32ab6ecccbaf046` |
| SwiftyJSON | 5.0.0 | `2b6054efa051565954e1d2b9da831680026cd768` |
| Localize-Swift | 3.1.0 | `f2d0c6d790b8af64ae54377ad93494e8d3e46b17` |
| LaunchAtLogin | 4.0.0 | `0f39982b9d6993eef253b81219d3c39ba1e680f3` |

`eul/Utilities/SMC.swift` is vendored from [beltex/SMCKit](https://github.com/beltex/SMCKit) (MIT, copyright beltex). Keep that notice.

Signing assumptions: automatic signing, development team `M8G2RFZVFV` from upstream, app group `com.gaosun.eul.shared`. Unsigned builds can compile the app. Widgets and some sensor paths may still need a signed build. Do not commit signing secrets.

Inherited identity still uses `com.gaosun.eul`, marketing version 1.6.2, and the original updater. Branding work is later and must use a separate bundle ID, preferences and update feed.

## Upstream pull request audit

These are author claims until each adopted patch is applied and tested in Kelv. Do not cherry-pick overlapping pull requests wholesale.

| PR | Author | Scope | Overlap | Proposed disposition |
| --- | --- | --- | --- | --- |
| [#241](https://github.com/gao-sun/eul/pull/241) | gao-sun | Unreleased 1.6.3. Throw if `SMCParamStruct` size is not 80. SwiftFormat 0.49.2. Ad-hoc signing on SelfUpdate. | Does not fix the 80-byte layout. | Adopt the size check only after the layout is actually 80 bytes. Review the formatter bump separately. |
| [#273](https://github.com/gao-sun/eul/pull/273) | lydd2024 | ARM CPU/GPU display, new `AppleSiliconSensors.swift`, project changes. | Overlaps #275, #276 and #278. | Review file by file. Do not take the whole patch. |
| [#275](https://github.com/gao-sun/eul/pull/275) | nastarynaz | Apple Silicon temperature/GPU, `flt` fallback, graph color picker, CI tweak, deployment target changes. | Overlaps #273, #276, #282. Mixes compatibility with optional color UI. | Take compatibility pieces only after review. Leave the color picker for later UI work. |
| [#276](https://github.com/gao-sun/eul/pull/276) | kevintsli | Xcode/macOS build fixes, SMC `UInt32` layout, `flt` temperatures, macOS 12 target, `kIOMainPortDefault`, Bluetooth rewrite, `nettop` off the main thread. | Strongest initial compatibility candidate. Bluetooth rewrite changes behavior. | Split: build/script fixes first, then SMC layout, then Bluetooth and `nettop` as separate tested changes. Credit kevintsli. |
| [#278](https://github.com/gao-sun/eul/pull/278) | lydd2024 | Claims a RAM growth fix plus extra features. 27 files. | Overlaps #273. | Reproduce memory growth before adopting any fix. Isolate the leak change from new features. |
| [#280](https://github.com/gao-sun/eul/pull/280) | sclarkca | Disk default to `/`, replace broken whitespace regex. | Also present inside #281. | Validate APFS capacity and the regex, then adopt the small patch if it holds. |
| [#281](https://github.com/gao-sun/eul/pull/281) | sclarkca | Several macOS compatibility fixes, including disk, network wrap, widget appearance, status bar visibility. Adds a `CLAUDE.md` file. | Overlaps #280. | Review one patch at a time. Do not copy `CLAUDE.md`. |
| [#282](https://github.com/gao-sun/eul/pull/282) | matthewcorven | Continues #275 and replaces LaunchAtLogin with `SMAppService.mainApp`. | Overlaps #275. | Consider only after the app builds. Validate login-item behavior on a supported macOS version. |

kevintsli's fork has published compatibility builds tagged `v1.6.3-xcode26` and `v1.6.4-xcode26`. Those are independent public work, not Kelv releases. Reuse only after reading the diff and keeping attribution.

## Existing forks and user needs

Read-only findings on 31 December 2026. No maintainer contact.

- Upstream issues still report missing Apple Silicon CPU temperature ([#260](https://github.com/gao-sun/eul/issues/260), [#213](https://github.com/gao-sun/eul/issues/213)), high CPU use ([#87](https://github.com/gao-sun/eul/issues/87), [#240](https://github.com/gao-sun/eul/issues/240)), network stats ([#263](https://github.com/gao-sun/eul/issues/263)), widgets ([#264](https://github.com/gao-sun/eul/issues/264)), disk usage ([#250](https://github.com/gao-sun/eul/issues/250)) and launch at login.
- [Issue #243](https://github.com/gao-sun/eul/issues/243) asked for maintainers in 2022. Later comments include a 2026 maintainer offer and a December 2026 acquisition pitch. No public transfer was found.
- [Issue #283](https://github.com/gao-sun/eul/issues/283) is BEgilson's November 2026 offer to help maintain, transfer or fork. `BEgilson/eul` itself still points at the 2022 default-branch tip.
- Active public forks with later commits include `kevintsli/eul`, `williamnie/eul`, `ronsingler/eul`, `20suiWXJB/eul`, `sclarkca/eul`, `nastarynaz/eul` and `chrsomle/eul`. Star counts on sampled forks were 0 to 5. No dominant community successor was found.
- `wendyeq/eul2` and `husterWL/eul2` have moved beyond a small compatibility fork. Treat them as separate products. Do not copy code without a license and scope review.

Kelv should collaborate rather than compete with a healthy revival if one becomes the clear community home.

## Risks

| Risk | Why it matters | Mitigation |
| --- | --- | --- |
| Current Xcode cannot build the inherited project | No later telemetry work can be verified | Raise the deployment target, then fix the SwiftFormat script, then recompile |
| SMC layout is wrong on arm64 | Sensors can crash or return nonsense | Restore the 80-byte struct before trusting temperatures |
| Missing metrics shown as zero | Users cannot tell unsupported from idle | Add an explicit unavailable state |
| Private or undocumented APIs | macOS updates can break sensors | Isolate adapters and record tested hardware |
| Unsigned widgets | WidgetKit checks may fail even after a successful compile | Document signed-build requirements; do not claim widget support from an unsigned build |
| Inherited updater | Kelv could download original eul | Disable or replace the feed before any shared build |
| Overlapping community PRs | Blind merges create regressions and lose credit | One patch, one issue, one PR, author credited |
| No proven advantage over Stats | Revival without a distinct benefit is wasted work | Measure first; keep scope small |
| GUI testing on this Mac is not allowed | Runtime claims would be unverified | Headless builds here; runtime checks only where permitted |
| CI is stale | Pull requests cannot currently prove a current build | Update the workflow after the local build works |
| Signing and notarization | Needed for distribution, not for local compile | Ask for approval before any release or tag |

## Milestones and issue map

Work stays one reviewable change per issue, branch and pull request. Issues #5 through #32 were seeded first. New issues below split the first build blockers so each change can be reviewed on its own.

### 1. Baseline and audit

- #5 Record upstream baseline, licenses and architecture
- #6 Capture the baseline build
- #7 Investigate forks and user needs
- #8 Audit unreleased 1.6.3 changes
- #9 Audit Apple Silicon compatibility pull requests
- #33 Publish this plan

### 2. Build and telemetry compatibility

Do these in order:

1. #34 Raise every target deployment target to macOS 12.0 so Xcode 27 will start the build
2. #35 Fix the SwiftFormat `SDKROOT=macosx` script, and review user-script sandboxing if it fails next
3. #10 Fix remaining current-Xcode compile errors
4. #11 Update CI
5. #36 Restore the 80-byte SMC parameter struct, then #12 sensor access
6. #13 Unavailable sensor states
7. #14 CPU, #15 GPU, #16 memory, #17 battery, #18 disk, #19 network, #20 Bluetooth

### 3. Stability and performance

- #21 Reproduce memory growth before any fix
- #22 Bound history and timers
- #23 Sleep, wake and display changes
- #24 Modern launch at login
- #25 Measure resource usage

### 4. Interface and branding

- #26 Unified dashboard
- #27 Configurable modules and rates
- #28 Charts, accessibility, appearance
- #37 Disable or replace the inherited eul updater feed
- #29 Distinct Kelv identity, bundle ID and preferences
- #30 Widget verification, recording signed-build limits

### 5. Release readiness and later

- #31 Readiness report only. No release or version tag without approval.
- #32 Adaptive polling only after baseline measurements

## Build and review rules

- Build headlessly with `xcodebuild`, `-jobs 4` or fewer, one Xcode build at a time.
- An unsigned compile is not proof that widgets or sensors work.
- Reproduce a bug before filing it as fact.
- Pull requests target `krxshp/kelv` and include `Closes #N`.
- Do not publish releases, push version tags or change the default branch without approval.
- Do not open issues or pull requests on gao-sun/eul without approval.

## Approvals still needed later

- Distribution signing, notarization and any paid Apple developer steps
- First GitHub release and Homebrew submission
- Public notes on upstream eul threads
- Any default-branch rename from `master`
