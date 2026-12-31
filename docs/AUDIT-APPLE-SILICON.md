# Audit of Apple Silicon compatibility pull requests

This document records a read-only review of four open pull requests against [gao-sun/eul](https://github.com/gao-sun/eul). It compares overlapping changes and proposes the smallest compatibility sequence for Kelv. [gao-sun/eul#276](https://github.com/gao-sun/eul/pull/276) is the initial candidate.

This issue is the audit only. No patches from these pull requests are applied here.

Related Kelv issue: [#9](https://github.com/krxshp/kelv/issues/9).

## Scope and method

Reviewed on 31 December 2026 with `gh pr view` and `gh pr diff --repo gao-sun/eul`. No comments, reviews, issues or pull requests were posted upstream.

Kelv baseline used for comparison:

| Item | Value |
| --- | --- |
| Kelv `master` | `9eb4935b2f9aa982613ef4ba1d55a0e17a1441c8` (`Merge pull request #39`) |
| Upstream pin | `b5c3bd0a5be2679ca7e22da676be5ac73e300f4a` |
| Already applied from #276 | `MACOSX_DEPLOYMENT_TARGET = 12.0` on every target, in [#34](https://github.com/krxshp/kelv/issues/34) / [PR #39](https://github.com/krxshp/kelv/pull/39). Credit: kevintsli. |
| Still inherited | SwiftFormat `SDKROOT=macosx`, `SMCKeyInfoData.dataSize` as `IOByteCount`, SP78-only temperature reads, IOBluetooth / CoreBluetooth / bluetooth plist path, `kIOMasterPortDefault` |

Author claims in pull request descriptions and third-party comments are recorded as claims. This audit did not launch the app, read sensors, or run widgets. A layout or compile finding is not a runtime sensor result.

Each adopted change must later be tested separately and must credit its original author.

## License

Upstream eul is MIT, Copyright (c) 2020 gao-sun. See [LICENSE](../LICENSE) and [NOTICE](../NOTICE).

`eul/Utilities/SMC.swift` is vendored from [beltex/SMCKit](https://github.com/beltex/SMCKit), MIT, copyright beltex. Keep that notice if SMC layout or temperature decoding later changes.

These four pull requests were opened against the MIT-licensed upstream repository. Reuse still requires a source link and author credit. Do not copy files that are not part of the compatibility change.

## Pull requests reviewed

| PR | Author | Head | Title | Files | Size |
| --- | --- | --- | --- | --- | --- |
| [#273](https://github.com/gao-sun/eul/pull/273) | [lydd2024](https://github.com/lydd2024) | `95e08cc9d655346deb076a6d5fdc6bb358998c1a` | Adapt arm | 11 | +521 / -40 |
| [#275](https://github.com/gao-sun/eul/pull/275) | [nastarynaz](https://github.com/nastarynaz) | `c80528bd4936c1fd0ebcc3d3ca40a3e651b6d6be` | feat: Apple Silicon support + graph bar color picker | 40 | +349 / -89 |
| [#276](https://github.com/gao-sun/eul/pull/276) | [kevintsli](https://github.com/kevintsli) | `77d357e3ae0dbf38c70bb1cb997c47d4e218f960` | fix: Xcode 26 / macOS compatibility updates (2026) | 12 | +214 / -286 |
| [#281](https://github.com/gao-sun/eul/pull/281) | [sclarkca](https://github.com/sclarkca) | `9f5bc330a7d2ff573b9250af1d99296d8e4865c0` | Fix multiple macOS compatibility bugs | 17 | +176 / -31 |

All four were still open and unmerged on the review date.

## #276 as the initial candidate

#276 is the strongest first compatibility candidate because it keeps the upstream development team `M8G2RFZVFV` and the current app-group entitlements, targets macOS 12.0, and separates a launch-crash layout fix from later sensor-name mapping.

Do not take #276 as one patch. Split it into the four groups below. Extra files that are not in those groups stay later and separate.

Public comments on #276 include a third-party report from BEgilson that the `UInt32` SMC change stopped a launch assertion on an M3 Pro, and that the `xcrun` SDK path was needed to build. That is another person's report, not a Kelv runtime result. The same review asked the author to restore the deployment target, team and app group. The current head `77d357e` is the version reviewed here.

### 276-A. Build and script fixes

| File | What the diff does |
| --- | --- |
| `eul.xcodeproj/project.pbxproj` | Raises every `MACOSX_DEPLOYMENT_TARGET` to 12.0. Replaces `SDKROOT=macosx` with `SDKROOT=$(xcrun --sdk macosx --show-sdk-path)`. Sets `ENABLE_USER_SCRIPT_SANDBOXING = NO`. Adds Xcode recommended settings such as `DEAD_CODE_STRIPPING`, `REGISTER_APP_GROUPS` and `LastUpgradeCheck = 2640`. Renames the widget embed phase. Removes `ALWAYS_EMBED_SWIFT_STANDARD_LIBRARIES`. Keeps `DEVELOPMENT_TEAM = M8G2RFZVFV`. |
| `eul.xcodeproj/xcshareddata/xcschemes/eul.xcscheme` | Sets `LastUpgradeVersion` to 2640. |
| `eul/Utilities/IOHelper.swift` | Replaces `kIOMasterPortDefault` with an availability-guarded `kIOMainPortDefault`. |
| `eul/Utilities/SMC.swift` | Also replaces `kIOMasterPortDefault` with `kIOMainPortDefault` in `SMCKit.open()`. Count this IOKit rename with the compile fixes, not with the struct layout. |
| `eul/Utilities/AutoUpdate.swift` | Switches the SelfUpdate launch to `NSWorkspace.openApplication`. |

Disposition:

1. Deployment target 12.0 is already in Kelv via #34. Do not redo it. Keep the kevintsli credit already recorded there.
2. Next adopt only the SwiftFormat SDK path, matching [#35](https://github.com/krxshp/kelv/issues/35). Credit kevintsli.
3. Keep user-script sandboxing as its own later check if the SwiftFormat phase still fails after the SDK path is fixed. Issue #35 already asks for that review.
4. Leave Xcode recommended-setting churn, scheme upgrade stamps and the embed-phase rename out of the first compile fix unless a current Xcode build requires a specific setting.
5. Treat `kIOMainPortDefault` as a remaining compile candidate for [#10](https://github.com/krxshp/kelv/issues/10) if the compiler rejects `kIOMasterPortDefault`. After the 12.0 target, the availability fallback in `IOHelper.swift` is unnecessary. Prefer a direct `kIOMainPortDefault` if that rename is needed.
6. Do not mix AutoUpdate API cleanup into the SDKROOT fix. The inherited updater feed is a later Kelv issue.

### 276-B. SMC layout

| File | What the diff does |
| --- | --- |
| `eul/Utilities/SMC.swift` | Changes `SMCKeyInfoData.dataSize` from `IOByteCount` to `UInt32`. Updates the matching size conversions in `getKeyInfo`, `read`, and `write`. |

This is the 80-byte layout restore tracked as [#36](https://github.com/krxshp/kelv/issues/36). Do not mix in `flt` decoding, Apple Silicon key names, or UI.

#275 makes the same `UInt32` field change. Prefer #276 for this slice because it is the isolated compatibility candidate and already matches the Kelv issue split. If any conversion detail is taken from #275, credit both kevintsli and nastarynaz.

Kelv's earlier plan recorded a layout probe: stride 88 with `IOByteCount`, stride 80 with `UInt32`. That is a struct-size finding, not a temperature reading.

### 276-C. Bluetooth rewrite

| File | What the diff does |
| --- | --- |
| `eul/Schema/BluetoothDevice.swift` | Drops IOBluetooth, CoreBluetooth and the bluetooth plist model. Stores name, address and battery strings from `system_profiler`. |
| `eul/Store/BluetoothStore.swift` | Replaces pairing, plist and GATT battery reads with `system_profiler SPBluetoothDataType -json` on a utility queue, then publishes on the main queue. Parses device dictionaries as `[String: Any]`. |
| `eul/Views/Menu/BluetoothMenuBlockView.swift` | Reads the new battery fields and drops the CoreBluetooth import. |

The author documents a behavior change: BLE devices that reported battery only over GATT (`0x180F` / `0x2A19`) no longer show a percentage. Devices whose level appears in `system_profiler` still show it.

Disposition: review and test this rewrite on its own under [#20](https://github.com/krxshp/kelv/issues/20). Do not bundle it with build or SMC work. Credit kevintsli. Do not treat the author's menu-bar check as Kelv verification.

### 276-D. nettop threading

| File | What the diff does |
| --- | --- |
| `eul/Store/NetworkTopStore.swift` | Runs `nettop` on a utility queue, skips a tick while a sample is in flight, parses and publishes on the main queue, and adds a main-thread precondition. The same diff also changes ranking from current speed to total bytes, drops the 100 byte/s floor, skips zero-total rows, and uses the `nettop` command name instead of `Info.getProcessCommand`. |
| `eul/Views/Menu/NetworkMenuBlockMenuView.swift` | Shows total bytes instead of in/out speed. |

Disposition: the threading and skip-if-busy change is a candidate for [#19](https://github.com/krxshp/kelv/issues/19), after measurement. Adopt the off-main-thread sample first. Keep the ranking and display change as a separate later review. Credit kevintsli.

### 276 leftovers, not in the four groups

| File | What the diff does | Disposition |
| --- | --- | --- |
| `eul/Store/TopStore.swift` | Redirects `top` stderr, requires three RAM columns, and uses the `top` command name instead of a `ps` lookup. | Later, with process-list work. Does not parse `K`/`M`/`G` suffixes. #281 does that separately. |
| `eul/Utilities/Shell.swift` | Reuses one pipe queue and stops combining `readabilityHandler` with `waitForDataInBackgroundAndNotify`. | Later stability candidate. Measure before claiming a CPU-spin fix. |

## #273 ARM adaptation

Author: lydd2024. Head: `95e08cc9d655346deb076a6d5fdc6bb358998c1a`.

### File list

| File | Role in the patch |
| --- | --- |
| `eul/Utilities/AppleSiliconSensors.swift` | New file. Loads private IOHID symbols with `dlopen` and reads temperature events. |
| `eul/Utilities/SmcControl.swift` | On `arm64`, skips `SMCKit.open()`, refresh and close, and returns IOHID temperatures. Fan refresh is also skipped on `arm64`. |
| `eul/Store/CpuStore.swift` | Per-core usage from `host_processor_info`, P-core / E-core labels, per-core PMU `tdie` temperatures. |
| `eul/Views/Menu/CpuMenuBlockView.swift` | Per-core usage bars and temperatures. |
| `eul/Schema/SystemProfiler.swift` | Adds `sppci_cores` and a synthetic `apple-silicon-...` device id when `spdisplays_device-id` is missing. |
| `eul/Utilities/GPU.swift` | Accepts GPUs without `device-id`, defaults missing usage to 0, uses `"apple-silicon-gpu"` as a PCI match fallback. |
| `eul/Store/GpuStore.swift` | On `arm64`, uses the first GPU statistic and IOHID GPU temperature. |
| `eul/Views/Menu/GpuMenuBlockView.swift` | Shows GPU core count. |
| `eul.xcodeproj/project.pbxproj` | Adds the new source file, replaces the SwiftFormat script with `exit 0`, and changes `DEVELOPMENT_TEAM` to `6BPGJ4H7NN`. |
| `Resource/en.lproj/Localizable.strings` | Adds `cpu.cores`. |
| `Resource/zh-Hans.lproj/Localizable.strings` | Adds `cpu.cores`. |

### Overlap and disposition

#273 overlaps #275 and #276 on Apple Silicon CPU/GPU display and on the SwiftFormat phase. It does not restore the 80-byte SMC layout. It avoids the current SMC assertion by not calling SMC on `arm64`.

Do not take the whole patch.

Reject for the compatibility sequence:

- Disabling SwiftFormat instead of fixing `SDKROOT`
- Changing `DEVELOPMENT_TEAM`
- Skipping SMC on Apple Silicon, which also drops fan refresh
- Defaulting missing GPU usage to 0

Later, file by file, only after #36 and a measured SMC sensor path:

- GPU detection without `spdisplays_device-id` may inform [#15](https://github.com/krxshp/kelv/issues/15). Prefer an explicit unavailable state over a zero default.
- `AppleSiliconSensors.swift` is a private-API fallback candidate for [#12](https://github.com/krxshp/kelv/issues/12) only if SMC keys remain unusable after the layout and `flt` work. It needs a separate entitlement, sandbox and hardware review.
- Per-core UI is interface work, not the first compatibility sequence.

Credit lydd2024 if any file from #273 is reused. Later lydd2024 pull request [#278](https://github.com/gao-sun/eul/pull/278) overlaps #273 and is outside this audit except as a warning not to mix leak claims with these sensor files.

## #275 temperature, GPU and graphs

Author: nastarynaz. Head: `c80528bd4936c1fd0ebcc3d3ca40a3e651b6d6be`.

Early commits on this branch are authored as niezhihai. The pull request author is nastarynaz. Credit nastarynaz as the pull request author. If a later change reuses a specific early commit, also record the commit author shown on that commit.

The pull request description mixes compatibility with a graph color picker. Split those.

### Compatibility files

| File | What the diff does |
| --- | --- |
| `eul/Utilities/SMC.swift` | `dataSize` becomes `UInt32`. Adds `Double(fromFLT:)`. Tries SP78, then FLT on any error. Adds M-series keys `Tp09`, `Tp0T`, `Tp05`, `Tg05`. Includes FLT keys in unknown-sensor discovery. |
| `eul/Utilities/SmcControl.swift` | Falls back from Intel names to `CPU_PCORE`, `CPU_PACKAGE`, `CPU_ECORE` and `GPU_APPLE_SILICON`. Moves refresh onto a serial queue. Treats `temp > 0` as a valid reading. Suppresses SMCResult 135 log noise. |
| `eul/Utilities/GPU.swift` | Uses the model name when `device-id` is missing. Tries extra usage keys. Falls back to `pciMatch = "apple"`. Defaults missing usage to 0. |
| `eul/Store/GpuStore.swift` | Matches Apple Silicon GPUs when `pciMatch == "apple"`. The detector looks for `"apple"` or `" m"` in the device id. A model fallback such as `Apple M4 Pro` matches because it contains `"apple"`. An identifier with neither token would fall through to Intel PCI matching and miss `pciMatch == "apple"`. |
| `eul/AppDelegate.swift` | Replaces repeating `asyncAfter` refresh with cancellable `DispatchWorkItem`s. |
| `eul/Utilities/Shell.swift` | Reuses one serial pipe queue. Does not change the dual read mechanism that #276 changes. |
| `eul.xcodeproj/project.pbxproj` | Raises target deployment to 11.0, project-level deployment to 26.0, bumps marketing version to 1.6.3, changes `DEVELOPMENT_TEAM` to `MH46WY74D9`, and replaces the SwiftFormat script with `exit 0`. |
| `.github/workflows/main.yml` | Updates checkout and cache to v4, drops the Xcode 12.4 select step and `-sdk macosx`, and uploads a debug app artifact. |

### Description claims not present in the current diff

- Fan speed FLT fallback: current SMCKit already falls back from FPE2 to FLT on SMCResult 135. This diff does not change fan decoding.
- CPU usage clamp for 100% spikes: current `CpuStore.swift` in this pull request only adds an uptime-days string.

Do not adopt those description claims from this head.

### Graph color picker, keep separate

| File | Role |
| --- | --- |
| `eul/Schema/EulComponentConfig.swift` | Adds `GraphColorOption` and persisted `graphColor`. |
| `SharedLibrary/Extension/Color.swift` | Adds graph color constants. |
| `SharedLibrary/Components/ProgressBarView.swift` | Adds a color parameter. |
| `eul/Views/Chart/LineChart.swift` | Adds a `color` parameter. |
| `eul/Views/Preference/PreferenceComponentConfigView.swift` | Adds color swatches. |
| `eul/Views/StatusBar/CpuView.swift` | Passes the configured color. |
| `eul/Views/StatusBar/GpuView.swift` | Passes the configured color. |
| `eul/Views/StatusBar/MemoryView.swift` | Passes the configured color. |

Leave the color picker for later UI work ([#28](https://github.com/krxshp/kelv/issues/28)). Do not attach it to a sensor or build change.

### Other non-compatibility files

Uptime-days strings in 22 `Localizable.strings` files, `CpuStore.upTimeDaysString`, and the extra uptime row in `CpuMenuBlockView.swift` are display extras. The 1.6.3 version bump is not a Kelv release step.

### Disposition

Take compatibility pieces only after review, and only the pieces that #276 does not already cover.

1. SMC `UInt32` layout: prefer #276. See 276-B.
2. `flt` temperatures: consider after the layout is 80 bytes. #276 falls back only on SMCResult 135. #275 falls back on any error and adds `Double(fromFLT:)`. Prefer the narrower #276 catch first, then decide whether `Double(fromFLT:)` is needed. Credit kevintsli and, if the `Double` helper or FLT sensor discovery is taken, nastarynaz.
3. Apple Silicon SMC key names: candidate for #12 after layout and `flt` are tested. The four keys in this patch are author-selected. This audit did not confirm that those keys exist or return useful values on Kelv hardware.
4. GPU detection: candidate for #15 after a GPU sample is compared with an independent source. Do not take the zero default.
5. Reject: disabled SwiftFormat, development-team change, mixed 11.0 / 26.0 targets, version bump, CI rewrite as part of a sensor patch. CI belongs in [#11](https://github.com/krxshp/kelv/issues/11).
6. `AppDelegate` work-item cancellation may inform [#23](https://github.com/krxshp/kelv/issues/23). Test it separately from sensors.

Follow-on pull request [#282](https://github.com/gao-sun/eul/pull/282) continues #275 and is outside this audit.

## #281 macOS compatibility

Author: sclarkca. Head: `9f5bc330a7d2ff573b9250af1d99296d8e4865c0`.

#281 is a bundle of smaller compatibility fixes. It overlaps [#280](https://github.com/gao-sun/eul/pull/280) by the same author on disk default and the whitespace splitter. Review one patch at a time.

### File list

| File | What the diff does |
| --- | --- |
| `CLAUDE.md` | Adds a Claude Code guidance file. |
| `eul.xcodeproj/project.pbxproj` | Removes the `SDKROOT=macosx` line from the SwiftFormat script and leaves a blank line. Does not set the SDK path with `xcrun`. |
| `SharedLibrary/Extension/String.swift` | Replaces the JavaScript-style `"/ +/g"` pattern with `split(separator:)`. Same change as #280. |
| `eul/Store/DiskStore.swift` | When no disk is selected, reads `/` instead of summing `/Volumes`. Same area as #280. |
| `eul/Store/NetworkStore.swift` | On counter wrap, uses a zero delta instead of skipping the update. Adds a 10 second timeout that sets `networkUsageHasBeenSet`. |
| `eul/Utilities/Info.swift` | Keeps active interfaces whose names start with `en` or `ap`. Declares `excludedInterfaces` and does not use that array. |
| `eul/Store/TopStore.swift` | Parses `top` `rsize` suffixes `K`/`M`/`G`. |
| `eul/AppDelegate.swift` | Sets `NSApp.appearance` with `window.appearance`. |
| `eul/StatusBar/StatusBarManager.swift` | Avoids hiding and showing the status item on every render. |
| `eul/StatusBar/StatusBarItem.swift` | Sets `item.length = 0` at creation. |
| `SharedLibrary/Schema/PreferenceEntry.swift` | Adds `appearanceMode` for widgets. |
| `eul/Store/PreferenceStore.swift` | Writes appearance into the widget container. |
| `BatteryWidget/BatteryWidget.swift`, `CpuWidget/CpuWidget.swift`, `MemoryWidget/MemoryWidget.swift`, `NetworkWidget/NetworkWidget.swift` | Apply the stored color scheme. |
| `SharedLibrary/Schema/StandardProvider.swift` | Renames `OSXApplicationExtension` to `macOSApplicationExtension`. |

### Disposition

Do not copy `CLAUDE.md`. It is agent guidance, not a compatibility fix.

Do not take the #281 SwiftFormat edit in place of #276. Removing `SDKROOT=macosx` is weaker than resolving the SDK path, and #35 already names the #276 `xcrun` approach.

Later, one issue at a time, after a compile:

| Slice | Issue | Credit |
| --- | --- | --- |
| Whitespace splitter and disk default `/` | [#18](https://github.com/krxshp/kelv/issues/18), also #280 | sclarkca |
| Network wrap, timeout, interface filter | [#19](https://github.com/krxshp/kelv/issues/19) | sclarkca |
| `top` `rsize` suffixes | process list, after #18/#19 if needed | sclarkca |
| Status bar visibility | after the app builds | sclarkca |
| Appearance and widget color scheme | [#30](https://github.com/krxshp/kelv/issues/30) / UI, signed-build limits apply | sclarkca |
| `macOSApplicationExtension` | only if a current compiler requires it | sclarkca |

This audit did not validate APFS capacity, network wrap, widget appearance or status-bar visibility at runtime.

## Overlap

| Area | #273 | #275 | #276 | #281 | Smallest take |
| --- | --- | --- | --- | --- | --- |
| Deployment target | Unchanged | Mixed 11.0 and 26.0 | All targets 12.0 | Unchanged | Already adopted from #276 in #34 |
| SwiftFormat `SDKROOT` | Script replaced with `exit 0` | Script replaced with `exit 0` | `xcrun --sdk macosx --show-sdk-path` | Line removed, no SDK path | #276, issue #35 |
| User-script sandbox | Unchanged | Unchanged | `ENABLE_USER_SCRIPT_SANDBOXING = NO` | Unchanged | Only if #35 still fails |
| Development team | Changes team | Changes team | Keeps `M8G2RFZVFV` | Unchanged | Keep upstream team |
| SMC 80-byte layout | Skips SMC on `arm64` | `UInt32` | `UInt32` | Unchanged | #276 layout slice, issue #36 |
| Temperature format | IOHID, no SMC | SP78 then FLT on any error | SP78 then FLT on result 135 | Unchanged | #276 first, then review #275 helpers and keys |
| Apple Silicon sensor source | Private IOHID | SMC keys `Tp09`/`Tp0T`/`Tp05`/`Tg05` | Existing SMC names plus `flt` | Unchanged | SMC path first. IOHID only if SMC remains unusable |
| GPU without `device-id` | Synthetic id, usage default 0 | Model name, usage default 0 | Unchanged | Unchanged | Later #15. No zero default |
| `kIOMainPortDefault` | Unchanged | Unchanged | Yes | Unchanged | Only if compile requires it |
| Bluetooth | Unchanged | Unchanged | `system_profiler` rewrite | Unchanged | #276 rewrite alone, issue #20 |
| Network top | Unchanged | Unchanged | Off-main `nettop` plus ranking change | Unchanged | Threading first, ranking later |
| Network sample / regex / disk | Unchanged | Unchanged | Unchanged | Yes | #281 or #280, one slice each |
| Graph color picker | Unchanged | Yes | Unchanged | Unchanged | Later UI only |
| `CLAUDE.md` | No | No | No | Added | Do not copy |

`Shell.swift` appears in both #275 and #276 with different queue and pipe changes. Do not merge both. Measure first.

`TopStore.swift` appears in both #276 and #281. #281 parses memory suffixes. #276 changes command-name lookup. Keep those separate.

## Smallest compatibility sequence

Start from current Kelv `master`, where the #276 deployment target is already present.

1. Build script: adopt only the #276 SwiftFormat SDK path for #35. Credit kevintsli. If the phase then fails on sandboxing, review `ENABLE_USER_SCRIPT_SANDBOXING` as its own change.
2. Remaining compile: #10. Candidates from #276 are `kIOMainPortDefault` and any AutoUpdate API error. Do not bring Bluetooth, sensors or UI into that issue.
3. SMC layout: #36, #276 `UInt32` slice. Keep the 80-byte assertion. Do not add `flt` or new keys here.
4. Sensor access: #12. First try #276 `flt` fallback on SMCResult 135. Then review #275 key names against an independent source. Use #273 IOHID only if that SMC path cannot produce usable readings. Record unavailable sensors instead of storing `0` ([#13](https://github.com/krxshp/kelv/issues/13)).
5. GPU: #15, choosing between #273 and #275 detection after a measured sample. Do not default missing usage to 0.
6. Bluetooth: #20, #276 rewrite alone, with the GATT battery regression recorded.
7. Network: #19. First #276 `nettop` threading if measurement shows a main-thread stall. Then #281 wrap, timeout and interface filter as separate patches. Then consider the #276 totals-versus-speed display change.
8. Disk and splitter: #18, #280 / #281 disk and regex slices, after APFS checks.
9. Later and separate: #275 color picker, #273 per-core UI, #275 uptime days, #281 appearance and widgets, #275 AppDelegate work items, Shell pipe cleanup.

Do not cherry-pick any of the four pull requests wholesale.

## Later verification

These checks belong to the adoption issues. They were not run for this audit.

- Headless unsigned build: `xcodebuild -project eul.xcodeproj -scheme eul -configuration Debug -jobs 4 CODE_SIGNING_ALLOWED=NO build`
- After the layout change: `MemoryLayout<SMCParamStruct>.stride == 80` on arm64
- After any sensor patch: compare a reading with an independent source. Do not treat a successful compile as sensor success.
- After Bluetooth rewrite: connected-device list, batteries that `system_profiler` reports, and the documented GATT regression
- After network patches: idle and active sampling, wrap, and whether `nettop` still blocks the menu
- Widgets only on a signed build
- GUI and sensor runtime checks only where Kelv rules allow them

## Credit

| Work | Author | Source | License |
| --- | --- | --- | --- |
| Original eul | gao-sun | https://github.com/gao-sun/eul | MIT |
| Vendored SMCKit | beltex | https://github.com/beltex/SMCKit | MIT |
| Xcode, SMC layout, `flt`, Bluetooth rewrite, `nettop` threading | kevintsli | https://github.com/gao-sun/eul/pull/276 | MIT via upstream |
| Deployment target already in Kelv | kevintsli | #276, adopted in Kelv #34 / PR #39 | MIT via upstream |
| SMC `flt` helpers, M-series keys, GPU fallbacks | nastarynaz | https://github.com/gao-sun/eul/pull/275 | MIT via upstream |
| IOHID sensors and ARM GPU display | lydd2024 | https://github.com/gao-sun/eul/pull/273 | MIT via upstream |
| Disk, regex, network wrap, widgets, status bar | sclarkca | https://github.com/gao-sun/eul/pull/281 and https://github.com/gao-sun/eul/pull/280 | MIT via upstream |

If a later Kelv change reuses any of these patches, keep the matching row in the pull request credit line.

## Out of scope

- Applying or cherry-picking these diffs
- Editing [PLAN.md](PLAN.md)
- Runtime sensor, widget or menu-bar claims
- Upstream comments or pull requests
- Copying `CLAUDE.md`
