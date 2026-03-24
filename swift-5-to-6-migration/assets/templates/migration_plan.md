# Swift 5.x → Swift 6+ migration plan (template)

## Overview
- Repo:
- Targets (macOS/iOS):
- Build system: (Xcode / SwiftPM / Mixed)
- CI system:
- Dependencies (SPM/CocoaPods/binaries):

## Toolchain decision
- Xcode version pinned:
- Swift toolchain version pinned:

## Rollout approach
- [ ] Long-lived migration branch
- [ ] Module-by-module PRs
- [ ] Warning budget / gating policy

## Module order
1. App / top-level executable
2. UI modules
3. Internal frameworks
4. Shared libraries / packages

## Per-module steps
For each module:
- [ ] Keep Swift 5 language mode
- [ ] Enable strict concurrency complete (warnings)
- [ ] Fix or track warnings
- [ ] Flip Swift language mode to 6
- [ ] Run full tests
- [ ] Remove temporary opt-outs over time

## Risk register
- Runtime actor isolation assertions (dependencies)
- Performance regressions (over-@MainActor)
- Plugin/macro compatibility (swift-syntax drift)
