# Validation notes and deltas (as of 2026-03-24)

This skill is based on `references/original_research_playbook.md` (user-provided). This file summarizes what was validated against primary sources and what was updated.

## Validated core claims

1. **Compiler version vs language mode are distinct; Swift 6 language mode is opt-in.**
   - Apple’s guidance and the Swift migration guide describe incremental adoption: run the Swift 6 compiler while keeping targets in Swift 5 language mode.

2. **Strict concurrency (“complete”) is the main migration churn.**
   - In Swift 6 language mode, strict concurrency checking is effectively always “complete” and diagnostics are errors rather than warnings.

3. **Property-wrapper-driven outward actor inference is removed in Swift 6 language mode (SE-0401).**
   - If your code relied on property wrappers implicitly making an entire type `@MainActor`, you must make isolation explicit.

4. **Swift 6.2 is the current stable major line; patch releases exist (6.2.1+).**
   - Swift 6.2 was released in September 2025, with subsequent 6.2.x patch releases.

5. **SwiftPM gained `defaultIsolation` in PackageDescription 6.2 to support default actor isolation per-target.**
   - This enables `.defaultIsolation(MainActor.self)` in `swiftSettings` for packages, aligning with Xcode’s “Default Actor Isolation” capability.

## Updates relative to the research playbook

- **Toolchain / “latest stable” wording**
  - The research playbook references Swift 6.2 as the stable landing zone; this remains accurate.
  - However, in practice you will typically use the latest **6.2.x patch** available in your Xcode/toolchain (e.g., Swift 6.2.4 in some Xcode 26.x releases).

- **Xcode versions**
  - The research playbook is toolchain-agnostic; that’s good. Still, the settings it references map to Xcode 16+ (Swift 6) and Xcode 26+ (Swift 6.2 era).

## Known “not fully source-backed” items (treat as “verify locally”)

- **Exact Xcode build setting keys** for “Default Actor Isolation” and some upcoming features vary across tooling.
  - This skill treats the _UI labels_ (“Default Actor Isolation”, “Strict Concurrency Checking”, “Approachable Concurrency”) as authoritative.
  - For automation, rely on `xcodebuild -showBuildSettings` output in your repo rather than hardcoding keys.

See also:
- `references/build_system_recipes.md`
- `scripts/xcode_show_build_settings.sh`
