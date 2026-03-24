# Swift 5.x → Swift 6+ Migration Playbook (macOS/iOS)

This playbook assumes you’re upgrading a production repo where correctness and rollout safety matter more than “getting it to compile.”

---

## 0) Ground rules and what “Swift 6+ migration” actually means

### Compiler version vs. language mode (don’t conflate these)

Swift 6 introduced an opt-in **Swift 6 language mode**; you can run the **Swift 6 compiler** while keeping targets in **Swift 5 language mode**. Swift’s own migration guide is explicit that the Swift 6 language mode is **opt-in**, and that compiler version and language mode are distinct concepts. ([GitHub][1])

### Your main source of churn is **data-race safety / strict concurrency**

Swift 6’s strict concurrency checking extends Swift’s safety model into “thread safety” as a first-class dimension, and it’s intentionally enforced by the type system + compiler diagnostics. ([GitHub][2])

### Recommendation: target Swift **6.2.x** as the “stable” landing zone today

As of March 2026, swift.org lists Swift **6.2** toolchains (and 6.3 snapshots) as available downloads. ([Swift.org][3])
Practically, you should treat “Swift 6+ migration” as: **land Swift 6 language mode + complete concurrency checking**, then opportunistically adopt 6.1/6.2 ergonomics.

---

## 1) Swift 6+ changes that matter during migration

### 1.1 Concurrency model changes that break builds (or make them noisy)

#### A) “Complete checking” surfaces latent problems even without explicit async/await

Complete checking can surface issues in Swift 5 code that “doesn’t use concurrency features directly.” ([GitHub][4])
You should assume you have real races until proven otherwise.

#### B) Global and static mutable state becomes a first-class compile-time failure

A canonical Swift 6 failure mode is:

> “global variable … is not concurrency-safe because it is non-isolated global shared mutable state”

…with fix-it guidance like “make it `let`”, “restrict to main actor”, or “mark unsafe + externally synchronized.” ([GitHub][4])

#### C) Actor isolation inference got stricter / more explicit

A major “surprise” reducer in Swift 6: **property wrappers no longer implicitly make the entire containing type globally-actor-isolated** (e.g., `@StateObject` no longer silently causes sibling methods to become `@MainActor`). That inference rule is removed in Swift 6 language mode. ([GitHub][5])

#### D) Default values / initializers can start failing under isolation rules

Swift 6 introduces checks around **isolated default value expressions** as part of the strict concurrency feature set. ([GitHub][6])
This commonly manifests as “can’t call `@MainActor` initializer from nonisolated default property initializer.”

#### E) Region-based isolation + `sending` show up in diagnostics and in “better fixes”

Swift 6 uses region-based isolation analysis (RBI) to allow some non-`Sendable` values to cross boundaries when the compiler can prove exclusivity, and introduces `sending` to make those guarantees explicit in APIs. ([GitHub][7])

#### F) Runtime assertions may appear at boundaries with unmigrated modules

Dynamic actor isolation enforcement injects runtime assertions at boundaries between strict and non-strict concurrency contexts; this can produce crashes if older libraries violate isolation assumptions. ([GitHub][6])

---

### 1.2 Non-concurrency source/behavior changes worth pre-scanning

Swift’s migration guide lists multiple source-compatibility switches that can become errors in Swift 6 language mode, including:

* Missing `@unknown default` in some enum exhaustivity contexts is an **error** (not a warning). ([GitHub][6])
* `#file` content changed to a human-readable string with filename + module. ([GitHub][6])
* Trailing closure parsing changes (can affect overload resolution). ([GitHub][6])
* Bare-slash regex literal parsing changes. ([GitHub][6])
* `@UIApplicationMain` / `@NSApplicationMain` deprecation: code not migrated to `@main` becomes an error. ([GitHub][6])
* Objective-C forward declarations may become visible and conflict with your sources. ([GitHub][6])

> Note: The existential `any` requirement was **deferred** beyond Swift 6 language mode due to migration concerns; don’t assume it becomes mandatory just because you flipped Swift 6. ([Swift Forums][8])

---

### 1.3 Library evolution / ABI / resilience considerations (if you ship frameworks)

If you ship binary frameworks or maintain API stability:

* Adding `Sendable` conformance to a **concrete type** is typically source compatible and ABI compatible, but adding `Sendable` requirements to **generic APIs** is source incompatible. ([GitHub][9])
* Adding `@Sendable` to closure parameters is source and ABI incompatible; `@preconcurrency` can be used to stage changes by downgrading failures to warnings while preserving ABI. ([GitHub][9])
* Adding `@MainActor` to protocols/types is source + ABI incompatible and has wide inference effects; mitigation often requires explicit `nonisolated` or careful `@preconcurrency` staging. ([GitHub][9])
* C/C++/ObjC imports are treated as `@preconcurrency`, and you can apply concurrency attributes to them via `__attribute__((__swift_attr__("<...>")))`. ([GitHub][9])

---

## 2) Concrete migration strategy (phased path that works in real repos)

### Phase 1 — Toolchain upgrade without flipping language mode

**Goal:** get the repo building under a Swift 6 compiler while targets remain in Swift 5.x language mode.

1. **Upgrade Xcode/toolchain** (CI first) and lock it:

   * Pin Xcode in CI; ensure local dev can match.
2. **Keep Swift language mode at 5.x** (per target).
3. Turn on “visibility tooling”:

   * Count warnings, but don’t try to fix everything at once.
   * Capture baseline perf + crash metrics for later comparison.

Why: Swift explicitly supports multiple language modes under the Swift 6 compiler, and the Swift 6 language mode is opt-in. ([GitHub][1])

---

### Phase 2 — Per-module migration using “warnings first”

This is the approach Apple recommends in the WWDC migration talk: per target/module, **enable complete concurrency checking (warnings)**, fix warnings, then enable Swift 6 mode, repeat. ([Apple Developer][10])

#### Step 2.1 Select your first module(s)

Start “from the outside” (top-level app target), because it isn’t a dependency of other modules, so changes are contained. ([GitHub][11])

#### Step 2.2 Enable stricter checks while still in Swift 5 mode

Do this in two layers:

**Layer A: Enable one upcoming concurrency feature at a time** (reduces blast radius)
Swift’s guide explicitly recommends enabling single upcoming feature flags first (e.g. property wrapper isolation inference removal, strict globals, inferred sendability) and iterating. ([GitHub][11])

**Layer B: Enable complete concurrency checking as warnings**

* Xcode target build setting: set **Strict Concurrency Checking = Complete** (still in Swift 5 mode). ([GitHub][12])
* xcconfig: `SWIFT_STRICT_CONCURRENCY = complete;` ([GitHub][12])
* SwiftPM/CLI: `-Xswiftc -strict-concurrency=complete` ([GitHub][12])

For Swift packages:

* With Swift 5.9/5.10 tools: `.enableExperimentalFeature("StrictConcurrency")`
* With Swift 6 tools: `.enableUpcomingFeature("StrictConcurrency")` on pre-Swift-6 targets ([GitHub][12])

#### Step 2.3 Fix warnings with “minimal truthful change”

Migration guide guidance: **express what is true now**; don’t mix large refactors with enabling checks. Get to warning-free (or a managed warning budget) first, then refactor. ([GitHub][11])

---

### Phase 3 — Flip Swift 6 language mode per module

Once a module is “clean enough” under complete checking:

* Xcode: set **Swift Language Version = 6** for that target. ([GitHub][12])
* xcconfig: `SWIFT_VERSION = 6;` ([GitHub][12])
* SwiftPM: `// swift-tools-version: 6.0` defaults to Swift 6 language mode; use per-target `.swiftLanguageMode(.v5)` for stragglers. ([GitHub][12])

If you must keep Swift 5.x toolchain compatibility temporarily, SwiftPM supports version-specific manifests like `Package@swift-5.x.swift`. ([GitHub][12])

---

### Phase 4 — Consolidate, then refactor away opt-outs

Once the repo is in Swift 6 mode:

* Remove `nonisolated(unsafe)` and `@unchecked Sendable` where possible.
* Convert “band-aid `@MainActor`” into intentional architecture:

  * UI state on `@MainActor`, compute / IO on dedicated actors.
* Revisit any `@preconcurrency` uses (dependencies may have updated).

---

### Branching and rollout strategy (opinionated default)

**Avoid one giant PR** unless the repo is small.

Recommended:

* Long-lived `swift6-migration` integration branch (rebased/merged from main frequently).
* Small PRs per module/feature area (each with deterministic CI).
* Gate merges with:

  * Build + unit tests
  * Concurrency sanitizer runs (periodic)
  * UI tests (where stable)
* Establish a **warning budget**:

  * Enforce “no new warnings,” allow existing known warnings with explicit tracking.

---

## 3) Migration checklist (actionable)

### A) Build system + toolchain (Xcode, SwiftPM, CI)

* [ ] Pin Xcode/toolchain versions in CI and document them.
* [ ] Ensure all schemes/targets share consistent:

  * Swift version build settings
  * Strict concurrency checking settings
* [ ] SwiftPM:

  * [ ] Decide whether to move to `swift-tools-version: 6.0` now or later.
  * [ ] Add per-target `swiftLanguageMode` for stragglers. ([GitHub][12])
* [ ] Add CI jobs:

  * [ ] “Swift 5 mode + complete checking” job (migration job)
  * [ ] “Swift 6 mode” job (post-flip modules)

### B) Language-level updates (syntax/semantics/compiler settings)

* [ ] Scan for Swift 6 source-compat traps:

  * [ ] Missing `@unknown default` → fix now ([GitHub][6])
  * [ ] `@UIApplicationMain` / `@NSApplicationMain` → migrate to `@main` ([GitHub][6])
  * [ ] Regex literal parsing / trailing closure ambiguities ([GitHub][6])
* [ ] If you rely on property-wrapper-driven actor inference, make isolation explicit on types/functions. ([GitHub][5])

### C) Concurrency + thread-safety hardening

* [ ] Eliminate or isolate global mutable state (top offenders first). ([GitHub][4])
* [ ] Make boundary-crossing value types explicitly `Sendable` when public. ([GitHub][4])
* [ ] Fix protocol conformance isolation mismatches (prefer per-requirement isolation, or staged `@preconcurrency`). ([GitHub][4])
* [ ] Audit GCD/OperationQueue callbacks for correct `@Sendable` closure usage.
* [ ] Decide on default actor isolation policy for executables:

  * Consider `-default-isolation MainActor` (Swift 6.2) for UI-heavy targets to reduce false positives, then opt into concurrency explicitly. ([GitHub][13])

### D) Dependency audit (SPM, CocoaPods, binaries, plugins)

* [ ] Identify dependencies that are not Swift 6-ready:

  * [ ] Use `@preconcurrency import` or `@preconcurrency` annotations to stage where appropriate. ([GitHub][4])
* [ ] If you ship binary frameworks:

  * [ ] Plan concurrency annotation changes as API/ABI changes. ([GitHub][9])
* [ ] Macros / build plugins:

  * [ ] Validate toolchain compatibility (swift-syntax drift can break builds).

### E) Testing and verification

* [ ] Unit tests: run on every migration PR.
* [ ] UI tests: keep, but treat as “signal,” not sole gate.
* [ ] Runtime checks:

  * [ ] Expect new runtime assertions at strict/non-strict boundaries; prioritize fixing root causes over suppressing. ([GitHub][14])
* [ ] Performance:

  * [ ] Capture baseline (launch time, scrolling FPS, key flows).
  * [ ] Watch for accidental serialization from over-using `@MainActor`.

---

## 4) Common failure modes and “if you see X, do Y” mitigations

### 4.1 “global variable is not concurrency-safe…”

**Do (in order):**

1. Make it immutable (`let`) if truly constant. ([GitHub][4])
2. If it’s UI-only: isolate it to `@MainActor` (or put it behind a main-actor type).
3. If it’s shared mutable state:

   * Prefer an `actor` or a dedicated isolation domain.
   * If you *must* keep external synchronization: `nonisolated(unsafe)` **only with a proven lock/queue discipline**. ([GitHub][4])

### 4.2 “sending … risks causing data races” when calling `@MainActor` APIs

This usually means you’re passing a non-`Sendable` public type across an isolation boundary.
**Fix options:**

* Make the type explicitly `Sendable` (preferred when correct). ([GitHub][4])
* Use `sending` parameters when you want to transfer ownership/uniqueness without making the type globally `Sendable`. ([GitHub][4])
* Refactor API to pass a `@Sendable` value-provider closure instead of the non-`Sendable` value. ([GitHub][4])

### 4.3 Protocol conformance isolation mismatches

Symptoms: “method must be nonisolated to satisfy requirement” or similar.
**Mitigations:**

* Prefer per-requirement isolation on the protocol requirement when semantically correct.
* If you need to stage changes for clients: use `@preconcurrency` to preserve source compatibility. ([GitHub][4])

### 4.4 Runtime crash after enabling complete checking (especially with dependencies)

A known footgun: callbacks that *actually* cross isolation boundaries but are missing `@Sendable` in an unmigrated module can compile and then crash due to incorrect actor inference. The migration guide calls this out explicitly. ([GitHub][15])
**Mitigation:** annotate the closure at the call site as `@Sendable` (or fix the dependency).

### 4.5 Performance traps from “quick fixes”

* Over-annotating everything `@MainActor` can serialize work and create UI latency.
* Prefer:

  * UI state `@MainActor`
  * background IO/compute in actors or explicit concurrency regions
  * carefully chosen `nonisolated` for pure/immutable helpers (Swift 6.1 improves ergonomics here). ([Swift.org][16])

---

## 5) Practical examples / patterns (typical fixes)

### 5.1 Making a type `Sendable` safely vs `@unchecked Sendable`

**Safe (preferred):**

```swift
public struct Token: Sendable {
  public let value: String
  public let issuedAt: Date
}
```

**When you truly can’t prove it to the compiler (use sparingly):**

```swift
public final class Cache {
  private let lock = NSLock()
  private var storage: [String: Data] = [:]

  func get(_ key: String) -> Data? {
    lock.lock(); defer { lock.unlock() }
    return storage[key]
  }

  func set(_ key: String, _ value: Data) {
    lock.lock(); defer { lock.unlock() }
    storage[key] = value
  }
}

extension Cache: @unchecked Sendable {}
```

Treat this as technical debt; you are asserting correctness.

Swift’s migration guide explicitly warns that `@unchecked Sendable` should be used with extreme caution, particularly for public API. ([GitHub][4])

---

### 5.2 Refactoring shared mutable state into an actor

```swift
actor SessionStore {
  private var sessions: [UUID: Session] = [:]

  func session(for id: UUID) -> Session? { sessions[id] }
  func upsert(_ session: Session) { sessions[session.id] = session }
}
```

Callers cross the boundary with `await`, which makes isolation explicit and compiler-checked.

---

### 5.3 Bridging GCD callbacks into structured concurrency (continuations)

Swift’s migration guide demonstrates wrapping callback-based APIs via continuations and emphasizes resuming exactly once. ([GitHub][17])

```swift
func fetchProfile(id: UserID) async throws -> Profile {
  try await withCheckedThrowingContinuation { continuation in
    legacyFetchProfile(id: id) { result in
      continuation.resume(with: result)
    }
  }
}
```

---

### 5.4 Handling `@MainActor` UI boundaries correctly

```swift
@MainActor
final class ViewModel: ObservableObject {
  @Published private(set) var state: State = .idle
  private let loader = ImageLoader()

  func load() {
    Task { // inherits MainActor by default from this context
      state = .loading
      do {
        let image = try await loader.fetch()
        state = .loaded(image)
      } catch {
        state = .failed(error)
      }
    }
  }
}

actor ImageLoader {
  func fetch() async throws -> Image { /* network */ }
}
```

If you later adopt Swift 6.2’s default isolation controls for UI-heavy modules, you can reduce annotation boilerplate while still opting into concurrency explicitly. ([GitHub][13])

---

## Closing guidance (what to optimize for)

1. **Determinism over heroics:** use the “warnings-first, per-module” path. ([Apple Developer][10])
2. **Minimize change to get signal:** compile clean under complete checking, then refactor. ([GitHub][11])
3. **Treat concurrency annotations as API design:** especially for frameworks. ([GitHub][9])

[1]: https://github.com/apple/swift-migration-guide/blob/main/Guide.docc/MigrationGuide.md "https://github.com/apple/swift-migration-guide/blob/main/Guide.docc/MigrationGuide.md"
[2]: https://github.com/swiftlang/swift-evolution/blob/main/proposals/0458-strict-memory-safety.md "https://github.com/swiftlang/swift-evolution/blob/main/proposals/0458-strict-memory-safety.md"
[3]: https://swift.org/install/macos/ "https://swift.org/install/macos/"
[4]: https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/CommonProblems.md "https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/CommonProblems.md"
[5]: https://github.com/swiftlang/swift-evolution/blob/main/proposals/0401-remove-property-wrapper-isolation.md "https://github.com/swiftlang/swift-evolution/blob/main/proposals/0401-remove-property-wrapper-isolation.md"
[6]: https://github.com/apple/swift-migration-guide/blob/main/Guide.docc/SourceCompatibility.md "https://github.com/apple/swift-migration-guide/blob/main/Guide.docc/SourceCompatibility.md"
[7]: https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/DataRaceSafety.md "https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/DataRaceSafety.md"
[8]: https://forums.swift.org/t/existential-any-does-not-seem-to-be-required-in-swift-6-mode/74235 "https://forums.swift.org/t/existential-any-does-not-seem-to-be-required-in-swift-6-mode/74235"
[9]: https://github.com/swiftlang/swift-migration-guide/blob/main/Guide.docc/LibraryEvolution.md "https://github.com/swiftlang/swift-migration-guide/blob/main/Guide.docc/LibraryEvolution.md"
[10]: https://developer.apple.com/videos/play/wwdc2024/10169/ "https://developer.apple.com/videos/play/wwdc2024/10169/"
[11]: https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/MigrationStrategy.md "https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/MigrationStrategy.md"
[12]: https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/EnableDataRaceSafety.md "https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/EnableDataRaceSafety.md"
[13]: https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md "https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md"
[14]: https://github.com/swiftlang/swift-evolution/blob/main/visions/approachable-concurrency.md "https://github.com/swiftlang/swift-evolution/blob/main/visions/approachable-concurrency.md"
[15]: https://github.com/swiftlang/swift-migration-guide/blob/main/Guide.docc/IncrementalAdoption.md "https://github.com/swiftlang/swift-migration-guide/blob/main/Guide.docc/IncrementalAdoption.md"
[16]: https://swift.org/blog/swift-6.1-released/ "https://swift.org/blog/swift-6.1-released/"
[17]: https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/IncrementalAdoption.md "https://raw.githubusercontent.com/swiftlang/swift-migration-guide/main/Guide.docc/IncrementalAdoption.md"
