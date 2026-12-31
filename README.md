<div align="center">
  <img src="docs/assets/banner.png" alt="Kelv, a lightweight native macOS menu bar system monitor" width="100%">

  <br><br>

  <a href="https://github.com/krxshp/kelv"><img alt="Status: early development" src="https://img.shields.io/badge/status-early%20development-ff8c62?style=flat-square"></a>
  <a href="#install-and-build"><img alt="Platform: macOS" src="https://img.shields.io/badge/platform-macOS-24283b?style=flat-square&logo=apple&logoColor=white"></a>
  <img alt="Swift 5" src="https://img.shields.io/badge/Swift-5-F05138?style=flat-square&logo=swift&logoColor=white">
  <img alt="Built with SwiftUI" src="https://img.shields.io/badge/built%20with-SwiftUI-0A84FF?style=flat-square">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-2ea8a0?style=flat-square"></a>
  <a href="CONTRIBUTING.md"><img alt="Contributions welcome" src="https://img.shields.io/badge/PRs-welcome-8b7cf6?style=flat-square"></a>

  <p><strong>A lightweight, native macOS menu bar system monitor. A revival of eul.</strong></p>

  <a href="#features">Features</a> ·
  <a href="#install-and-build">Install and build</a> ·
  <a href="#roadmap">Roadmap</a> ·
  <a href="CONTRIBUTING.md">Contributing</a> ·
  <a href="#credits-and-license">Credits</a>
</div>

## About

Kelv (short for Kelvin) keeps your Mac's vital signs one click away in the menu bar. It continues [eul](https://github.com/gao-sun/eul), the SwiftUI system monitor created by [gao-sun](https://github.com/gao-sun) and its contributors, with the goal of making it reliable on current versions of macOS and Apple Silicon.

Kelv is in **early development**. The current code is the starting point inherited from eul, and compatibility with recent macOS versions has not yet been verified. The banner above is an illustration.

## Features

These capabilities come from the original eul codebase. Each one will be checked against current macOS as development continues.

| Area | What to monitor |
| --- | --- |
| **CPU** | Processor activity and recent history |
| **Memory** | Memory usage |
| **GPU and sensors** | Temperature and hardware sensor readings on supported Macs |
| **Battery** | Battery status and Bluetooth device battery levels |
| **Network and disk** | Network activity and storage usage |
| **Widgets** | CPU, memory, battery and network widgets |
| **Appearance** | Light and Dark Mode, with multiple interface languages |

The aim is a compact, unified panel that is easy to read and uses few resources itself. Any performance comparison will be published only after measuring it.

## Install and build

There is no Kelv release yet. You can build the current source with Xcode:

```bash
git clone https://github.com/krxshp/kelv.git
cd kelv
xcodebuild -list -project eul.xcodeproj
xcodebuild -project eul.xcodeproj -scheme eul \
  -configuration Debug -derivedDataPath /tmp/kelv-build \
  -jobs 4 CODE_SIGNING_ALLOWED=NO build
```

The Xcode project, target and executable still use the original `eul` name. An unsigned build compiles the app, but widgets and some sensor features may require signing. The original app listed macOS 10.15 as its minimum; Kelv's supported versions will be documented once builds and runtime behavior are verified. This older project may need fixes before it builds with a current Xcode.

Signed releases and a Homebrew cask are planned after the first stable version. If you just need the original app, use [eul's releases](https://github.com/gao-sun/eul/releases).

## Project layout

| Path | Contents |
| --- | --- |
| `eul/` | Main application and menu bar interface |
| `SharedLibrary/` | Shared telemetry and data |
| `CpuWidget/`, `MemoryWidget/`, `BatteryWidget/`, `NetworkWidget/` | WidgetKit extensions |
| `SelfUpdate/` | Inherited update component |
| `Resource/` | Assets and localizations |
| `eul.xcodeproj/` | Xcode project |

## Roadmap

Follow progress in [Issues](https://github.com/krxshp/kelv/issues) and [Milestones](https://github.com/krxshp/kelv/milestones).

- [ ] **Baseline:** record the upstream revision, audit licenses and capture a reproducible build.
- [ ] **Compatibility:** build with current Xcode and restore accurate readings on Apple Silicon.
- [ ] **Stability:** fix leaks, bound history buffers and handle sleep, wake and display changes.
- [ ] **Interface:** refine the unified panel, add configurable modules and refresh rates, and introduce Kelv branding.
- [ ] **First release:** measure resource usage, verify widgets and publish a signed build.
- [ ] **Later:** adaptive polling, local history summaries and optional diagnostic exports.

## Contributing

Bug reports, compatibility findings, translations and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow, and [open an issue](https://github.com/krxshp/kelv/issues/new/choose) to report a problem or suggest an improvement.

## Credits and license

Kelv is based on **[eul](https://github.com/gao-sun/eul)** by **[gao-sun](https://github.com/gao-sun)**. Thank you to the original author and all [eul contributors](https://github.com/gao-sun/eul/graphs/contributors), including everyone listed in the [original README](docs/UPSTREAM-README.md).

Kelv is an independent continuation and is not affiliated with or endorsed by the original author. It is available under the original **MIT License** (Copyright (c) 2020 gao-sun). See [LICENSE](LICENSE) and [NOTICE](NOTICE).
