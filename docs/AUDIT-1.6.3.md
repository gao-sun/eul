# Audit of unreleased eul 1.6.3

Read-only review of [gao-sun/eul#241](https://github.com/gao-sun/eul/pull/241) against Kelv `master` at `9eb4935b2f9aa982613ef4ba1d55a0e17a1441c8` (31 December 2026). This issue records findings only. The upstream patch was not applied.

## Source

| Item | Value |
| --- | --- |
| Pull request | [gao-sun/eul#241](https://github.com/gao-sun/eul/pull/241), title `v1.6.3` |
| Author | Gao Sun (`gao-sun`) |
| State | Open, unmerged. Created 23 January 2022. Last update 19 November 2024. |
| Base | `master` at `b5c3bd0a5be2679ca7e22da676be5ac73e300f4a` (the Kelv upstream pin) |
| Head | `v1.6.3` at `c86c0ac0d497e5830d1403edfe5428b98b381afb` |
| Claim | "use throw to assert `SMCParamStruct` size to make eul runnable in Apple Silicon Macs" |
| Size | 5 files, 13 insertions, 6 deletions, 3 commits |
| Upstream CI | None reported on `v1.6.3` |
| Reviews | Approvals from gentique, thejoaov and TheBrainOne, with empty bodies. One inline comment from X7Becka. |

Commits, all by Gao Sun:

1. `0f47ee4d5d373938b14f76c44feab4be53eecdc5` Upgrade SwiftFormat
2. `6ab03a61899a3c2dc4ee0f794365929d8a52ef14` Update project file
3. `c86c0ac0d497e5830d1403edfe5428b98b381afb` Use throw to assert `SMCParamStruct` size

The full diff was read with `gh pr diff 241 --repo gao-sun/eul`. The PR head copies of the five files were also checked. No other files changed.

## License

eul is MIT. Kelv keeps that license in `LICENSE` (`Copyright (c) 2020 gao-sun`) and records the pin in `NOTICE`.

`eul/Utilities/SMC.swift` is vendored SMCKit. Its header is MIT, copyright 2014-2017 beltex. Any later reuse of the size-check change must keep both notices.

SwiftFormat is MIT (`nicklockwood/SwiftFormat`). Pull request 241 only bumps the pinned tool version. It does not copy SwiftFormat sources.

## Changed files

Current Kelv `master` still matches the upstream pin for four of the five files. `eul.xcodeproj/project.pbxproj` differs only because #34 raised every `MACOSX_DEPLOYMENT_TARGET` to 12.0. Pull request 241 does not touch deployment targets. `git apply --check` of the 241 diff succeeded on `9eb4935`.

| File | 241 change | Kelv `master` now |
| --- | --- | --- |
| `BuildTools/Package.resolved` | SwiftFormat `0.48.4` (`872e7034f54aeee3f20acf790ecc13e1383f7360`) to `0.49.2` (`415c08ce2d63ff8bca95228939c92375882ea538`) | Still `0.48.4` |
| `BuildTools/Package.swift` | `from: "0.48.4"` to `from: "0.49.2"` | Still `0.48.4` |
| `eul.xcodeproj/project.pbxproj` | `LastUpgradeCheck` 1220 to 1320. Adds `CODE_SIGN_IDENTITY = "-"` to SelfUpdate Debug and Release. | `LastUpgradeCheck` still 1220. SelfUpdate still has no `CODE_SIGN_IDENTITY`. Deployment targets are 12.0. |
| `eul.xcodeproj/xcshareddata/xcschemes/eul.xcscheme` | `LastUpgradeVersion` 1220 to 1320 | Still 1220 |
| `eul/Utilities/SMC.swift` | Replaces `assert(MemoryLayout<SMCParamStruct>.stride == 80, ...)` with a throwing guard and adds `SMCError.paramStructSizeMismatched` | Still uses `assert`. `SMCKeyInfoData.dataSize` is still `IOByteCount`. |

### SMC change in full

On the 241 head, `callDriver` does this:

```swift
guard MemoryLayout<SMCParamStruct>.stride == 80 else {
    throw SMCError.paramStructSizeMismatched
}
```

The same head still has:

- `var dataSize: IOByteCount = 0`
- `inputStruct.keyInfo.dataSize = IOByteCount(UInt32(key.info.size))`
- `size: UInt32(outputStruct.keyInfo.dataSize)`

Pull request 241 does not change `dataSize` from `IOByteCount` to `UInt32`. It does not change padding, field order, `kIOMasterPortDefault`, sensor keys, or temperature decoding.

## Overlap

| Other work | Overlap with 241 | Note |
| --- | --- | --- |
| Kelv `master` | Same five files as the pin, except deployment targets in `project.pbxproj` | 241 still applies cleanly. Nothing from 241 is already present. |
| [#276](https://github.com/gao-sun/eul/pull/276) (kevintsli) | Same `SMC.swift`, `project.pbxproj` and `eul.xcscheme` | Changes `dataSize` to `UInt32`. Keeps the original `assert`. Sets `LastUpgradeCheck` and `LastUpgradeVersion` to 2640. Also changes the SwiftFormat script, deployment targets, Bluetooth, and `kIOMainPortDefault`. |
| [#275](https://github.com/gao-sun/eul/pull/275) (nastarynaz) | Same `SMC.swift` and `project.pbxproj` | Changes `dataSize` to `UInt32` and adds Apple Silicon keys and `flt` decoding. Leaves the `assert` in place. |
| [#282](https://github.com/gao-sun/eul/pull/282) (matthewcorven) | Same `SMC.swift` and `project.pbxproj` as #275 | Continues #275. Same SMC layout change. |
| [#273](https://github.com/gao-sun/eul/pull/273), [#278](https://github.com/gao-sun/eul/pull/278) (lydd2024) | `project.pbxproj` only | Adds Apple Silicon source files. Does not include the 241 size-check or SwiftFormat bump. |
| [#281](https://github.com/gao-sun/eul/pull/281) (sclarkca) | `project.pbxproj` only | Compatibility and UI fixes. No 241 hunks. |
| Kelv #34 / #39 | `project.pbxproj` | Deployment target only. Already merged. Independent of 241. |
| Kelv #35 | SwiftFormat build phase | 241 bumps the formatter version and leaves `SDKROOT=macosx` unchanged. |
| Kelv #36 | SMC layout | 241 keeps the size check, then needs the 80-byte struct. #36 is the layout fix. |

Do not cherry-pick 241 together with #275, #276 or #282. Those later pull requests already edit `SMC.swift` and the project file, and they take a different SMC path.

## Test results

Environment: macOS 27.0 (26A428), Xcode 27.3 (27C47), Apple M4 Pro, arm64. No GUI launch. No `xcodebuild` in this issue. The current default-branch build still stops in the SwiftFormat phase after #34, as recorded on #34 and #35.

Kelv has no unit test target.

### Patch applicability

```text
gh pr diff 241 --repo gao-sun/eul > /tmp/kelv-audit-163-pr241.diff
git apply --check /tmp/kelv-audit-163-pr241.diff
```

Result: success on `9eb4935`. The patch was not applied.

### Layout probe

A standalone Swift probe copied the current `SMCParamStruct` field list, including `SMCBytes` as a 32-tuple. It did not open `AppleSMC`.

| Measurement | Result |
| --- | --- |
| `MemoryLayout<IOByteCount>.size` | 8 |
| `SMCKeyInfoData` size / stride with `IOByteCount` | 13 / 16 |
| Current `SMCParamStruct` size / stride / alignment | 88 / 88 / 8 |
| Current stride equals 80 | false |
| Same struct with `dataSize: UInt32` size / stride / alignment | 80 / 80 / 4 |

This matches the earlier plan finding: `IOByteCount` is 8 bytes on this arm64 Mac, and the current struct is 88 bytes. The 80-byte layout appears only after `dataSize` is `UInt32`. Pull request 241 does not make that change.

### What the 241 size check would do on this Mac

`SmcControl` opens SMC in `init` and catches errors. Temperature refresh also catches errors and stores `0`.

- Current Debug `assert`: a failed 80-byte check can trap.
- Current Release `assert`: the check is omitted, so an 88-byte struct can still be passed to `IOConnectCallStructMethod`.
- 241 throwing guard: every `callDriver` would throw `paramStructSizeMismatched` while the stride is 88. The app could stay up, with empty or zero sensor values.

The pull request claim that this change makes eul runnable on Apple Silicon is not supported. A size check cannot repair an 88-byte struct. Sensor readings were not attempted.

### Checks not run

- Unsigned `xcodebuild` of current `master` or of a tree with 241 applied
- SwiftFormat 0.49.2 or 0.64.8
- Runtime SMC reads, fans, or widgets
- Signed SelfUpdate with `CODE_SIGN_IDENTITY = "-"`

## What is worth adopting

Do not adopt pull request 241 as a whole.

1. **Throwing 80-byte check.** Worth taking later, after #36 makes `MemoryLayout<SMCParamStruct>.stride` equal 80 on arm64. Keep `assert` or replace it with the throw at that time. Credit gao-sun and keep the beltex notice. Do not take the throw first: on current `master` it would fail every SMC call.
2. **SwiftFormat 0.49.2.** Do not take this bump. It is a January 2022 pin. The current SwiftFormat release on 31 December 2026 is 0.64.8. The present build failure is `SDKROOT=macosx` in the script phase, which 241 does not fix. Review formatter version separately under #35 if needed.
3. **`LastUpgradeCheck` / `LastUpgradeVersion` 1320.** Skip. This is Xcode project metadata from 2022. It does not fix current Xcode. #276 proposes 2640, which can be reviewed with later project-file work.
4. **SelfUpdate `CODE_SIGN_IDENTITY = "-"`.** Do not take it now. Other targets still use `Apple Development` or an empty identity. Unsigned Kelv builds already pass `CODE_SIGNING_ALLOWED=NO`. Revisit only if a signed SelfUpdate build needs an explicit ad-hoc identity.

The actual Apple Silicon SMC layout fix is the `UInt32` `dataSize` change tracked in #36, with credit to the later pull requests that made it. Sensor keys and `flt` decoding stay in #12.

## Credit

- Gao Sun, [gao-sun/eul#241](https://github.com/gao-sun/eul/pull/241), MIT, for the unreleased 1.6.3 size-check, formatter bump and project-file edits reviewed here.
- beltex, SMCKit, MIT, for the vendored `eul/Utilities/SMC.swift` source.
- No code from pull request 241 was copied into Kelv in this issue.
