# Build system recipes (Xcode + SwiftPM) for Swift 5.x → Swift 6+ migration

This file focuses on concrete configuration knobs and their intended use during incremental migration.

---

## A) Xcode projects

### A1) Two-phase pattern per target/module

1. **Stay in Swift 5 language mode** but enable strict concurrency checking as warnings:
   - Swift Language Version: **5**
   - Strict Concurrency Checking: **Complete** (warnings)

2. After warnings are resolved (or controlled via a tracked budget), flip:
   - Swift Language Version: **6**
   - Strict Concurrency Checking: still “Complete” but now treated as errors

### A2) Default Actor Isolation (Swift 6.2 / Xcode 26 era)

For UI-heavy targets, consider setting **Default Actor Isolation = MainActor** to reduce annotation churn.
- Use primarily for the app target and UI modules; avoid for compute-heavy libraries unless you understand the implications.

> Automation note: to verify the effective setting, prefer `xcodebuild -showBuildSettings` and grep for related keys.

### A3) Approachable Concurrency (Swift 6.2 / Xcode 26 era)

Approachable Concurrency is a build setting that enables a group of Swift 6.2-related features. In practice, it is primarily about progressive disclosure:
- start single-threaded (often main actor)
- opt into parallelism intentionally

If you enable Approachable Concurrency, validate runtime behavior for:
- `nonisolated` async execution semantics
- protocol conformance isolation behavior

### A4) Upcoming feature flags (portable, xcconfig-friendly)

Swift supports “upcoming feature flags” that can be enabled via compiler flags, which works across build systems.

Example `xcconfig` snippet:

```xcconfig
OTHER_SWIFT_FLAGS = $(inherited) \
  -enable-upcoming-feature DisableOutwardActorInference \
  -enable-upcoming-feature GlobalActorIsolatedTypesUsability
```

---

## B) SwiftPM packages

### B1) Tools version vs language mode (critical gotcha)

- `// swift-tools-version: 6.0` **enables Swift 6 language mode by default** for the package.
- You can keep a target in Swift 5 language mode via per-target language mode.

### B2) Per-target language mode

Use `.swiftLanguageMode(.v5)` for targets you haven’t migrated:

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "MyPkg",
  targets: [
    .target(
      name: "LegacyTarget",
      swiftSettings: [],
      swiftLanguageModes: [.v5]
    )
  ]
)
```

> The exact API surface differs across PackageDescription versions; see Apple/SwiftPM docs for the toolchain you’re using.

### B3) Strict concurrency (warnings-first)

In SwiftPM you can enable strict concurrency checking via upcoming feature settings or compiler flags, depending on tools version.

### B4) Default Actor Isolation in SwiftPM (PackageDescription 6.2+)

For Swift 6.2 toolchains, you can set per-target default actor isolation:

```swift
// swift-tools-version: 6.2
import PackageDescription

.target(
  name: "AppUI",
  swiftSettings: [
    .defaultIsolation(MainActor.self),
  ]
)
```

---

## C) CI job design

Minimum recommended CI stages during migration:

1. **Toolchain pinned build** (Swift 6 compiler, Swift 5 language mode) + tests
2. **Migration build** (Swift 5 mode + strict concurrency complete) to surface warnings
3. **Swift 6 mode build** for migrated targets/modules

Add a “no new warnings” gate:
- treat existing warnings as tracked debt, not ignorable noise

---

## D) Quick verification commands

### Xcode

```bash
./{skill_name}/scripts/xcode_show_build_settings.sh -workspace App.xcworkspace -scheme App
```

### SwiftPM

```bash
./{skill_name}/scripts/spm_probe.py /path/to/package
swift build
swift test
```
