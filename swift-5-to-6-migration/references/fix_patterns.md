# Fix patterns for Swift 6 strict concurrency diagnostics

This guide is intentionally **pragmatic**: it focuses on “what to do next” for the most common diagnostics encountered when migrating from Swift 5.x to Swift 6+ language mode.

> Use this file when you already have concrete compiler output. If you are still planning, start with `references/build_system_recipes.md` and `SKILL.md`.

---

## 1) “global variable … is not concurrency-safe because it is non-isolated global shared mutable state”

### Preferred fixes (in order)

1. **Make it immutable** if it is logically constant.
   ```swift
   let apiBaseURL = URL(string: "https://example.com")!
   ```

2. **Move it behind an isolation boundary**
   - UI-only state: `@MainActor` singleton / store
   - Shared mutable state: `actor` or explicit lock wrapper

   ```swift
   actor MetricsStore {
     private var counts: [String: Int] = [:]
     func increment(_ key: String) { counts[key, default: 0] += 1 }
     func snapshot() -> [String: Int] { counts }
   }
   ```

3. **Last resort: `nonisolated(unsafe)`** with proven external synchronization (and document the contract).
   - Treat as technical debt; add a tracking issue.

---

## 2) “Sending … risks causing data races” / “non-Sendable type … may have shared mutable state”

### Decision table

| Situation | Fix |
|---|---|
| Value is a pure value type (no shared mutable state) | Add `Sendable` conformance |
| Value is a reference type but internally synchronized | `@unchecked Sendable` **only with a documented locking discipline** |
| You really want ownership transfer semantics | Use `sending` parameters where appropriate, or redesign API to avoid shared ownership |
| You cross into UI/main actor frequently | Consider Default Actor Isolation to reduce annotation churn (UI targets only) |

**Safe `Sendable` example:**
```swift
public struct Token: Sendable {
  public let value: String
  public let issuedAt: Date
}
```

**`@unchecked Sendable` example (use sparingly):**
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

---

## 3) Protocol conformance isolation mismatches

Diagnostics often look like:

- “method must be `nonisolated` to satisfy requirement”
- “actor-isolated method cannot satisfy nonisolated requirement”

### Fix approach

1. Decide the *semantic isolation* of the protocol requirement.
2. Apply isolation to the **requirement** (if you control the protocol), or adapt via:
   - a `nonisolated` wrapper that hops to the right actor, or
   - a dedicated actor-backed adapter type.

Example: nonisolated wrapper that hops to main actor:

```swift
protocol Renderable {
  func render() -> String
}

@MainActor
final class UIModel: Renderable {
  func render() -> String { "…" }

  nonisolated func render() -> String {
    // Provide a synchronous wrapper only if it is safe and non-suspending.
    MainActor.assumeIsolated { self.render() }
  }
}
```

> Prefer `async` requirements for cross-actor work when feasible.

---

## 4) Property wrappers no longer implicitly isolate the whole type (Swift 6 language mode)

If you used to rely on `@StateObject`, `@EnvironmentObject`, etc. causing the whole type to become `@MainActor`, you must make isolation explicit:

```swift
@MainActor
final class ViewModel: ObservableObject {
  @Published private(set) var state: State = .idle
  // …
}
```

---

## 5) “Cannot call @MainActor initializer from nonisolated default property initializer”

Move actor-isolated work to an init, a lazy property, or an async factory.

```swift
@MainActor
final class VM: ObservableObject {
  private let service: Service

  init(service: Service) {
    self.service = service
  }
}
```

---

## 6) Bridging callback APIs safely (continuations)

```swift
func fetchProfile(id: UserID) async throws -> Profile {
  try await withCheckedThrowingContinuation { continuation in
    legacyFetchProfile(id: id) { result in
      continuation.resume(with: result)
    }
  }
}
```

Rules:
- Resume exactly once.
- Ensure callback is invoked on all paths.
- Keep cancellation semantics explicit if needed.

---

## 7) Performance trap: “Fix everything by @MainActor”

Annotating entire subsystems `@MainActor` can serialize work and degrade responsiveness.

Preferred structure:
- UI-facing state: `@MainActor`
- IO / compute: background actors or isolated services
- Explicit concurrency boundaries (`Task`, `TaskGroup`) with minimal shared state
