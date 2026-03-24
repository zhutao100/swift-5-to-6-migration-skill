# PR checklist — Swift 6 migration step

## Scope control
- [ ] This PR is limited to one module / one diagnostic category (no “drive-by refactors”)
- [ ] Public API changes are explicitly called out (if applicable)

## Build configuration
- [ ] Toolchain pinned in CI (Xcode/Swift version documented)
- [ ] Strict concurrency checking state recorded (Minimal / Targeted / Complete)
- [ ] Swift language mode recorded (5 vs 6)

## Verification
- [ ] `swift test` / unit tests pass (or Xcode test suite)
- [ ] If UI app: key flows manually smoke-tested
- [ ] No new warnings introduced (or warnings budget updated with issue links)

## Concurrency safety
- [ ] New `@unchecked Sendable` or `nonisolated(unsafe)` usages are justified and tracked
- [ ] Shared mutable state moved behind actor/lock boundaries when possible
- [ ] MainActor annotations applied intentionally (not as a blanket suppression)

## Rollout
- [ ] Migration tracking issue updated
- [ ] Follow-up cleanup tickets filed (if any)
