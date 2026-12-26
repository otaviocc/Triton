# ADR-005: Adoption of Swift Observation Framework

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

After migrating services and repositories from Combine to async/await (ADR-004), the UI layer still used Combine's ObservableObject protocol with @Published properties for view-viewmodel binding. Apple introduced the Observation framework with the @Observable macro as a modern replacement.

Key considerations:

1. **Simpler syntax:** @Observable eliminates boilerplate (@Published, objectWillChange)
2. **Better performance:** Fine-grained observation tracks only accessed properties
3. **Reduced dependencies:** No need for Combine in view models
4. **Language-level support:** @Observable is a Swift macro, not a framework feature
5. **SwiftUI integration:** Native support in SwiftUI for @Observable types

**Decision:**

I migrated all view models from ObservableObject + @Published to @Observable. This completed the removal of Combine from the codebase.

**Migration Pattern:**

**Before (Combine):**
```swift
final class StatusViewModel: ObservableObject {
    @Published var statuses: [Status] = []
    @Published var isLoading = false

    private var cancellables = Set<AnyCancellable>()

    func loadStatuses() {
        isLoading = true
        repository.fetchStatuses()
            .sink { [weak self] completion in
                self?.isLoading = false
            } receiveValue: { [weak self] statuses in
                self?.statuses = statuses
            }
            .store(in: &cancellables)
    }
}
```

**After (Observation):**

The Combine example above is a sketch of the old shape. This is a current view model, shortened:

```swift
@MainActor
@Observable
final class PURLsAppViewModel {

    private(set) var address: Address = .notSet
    private(set) var disableAddButton = true
    private(set) var isLoading = false

    private let sessionService: any SessionServiceProtocol
    private let repository: any PURLsRepositoryProtocol

    @ObservationIgnored private var observationTask: Task<Void, Never>?

    func fetchPURLs() {
        Task { [weak self] in
            guard let self else { return }

            isLoading = true

            defer {
                Task { [weak self] in
                    self?.isLoading = false
                }
            }

            try? await repository.fetchPURLs()
        }
    }
}
```

The view model does not hold the PURLs themselves. List views read them from SwiftData with `@Query` (see ADR-013).

**Conventions:**

- **`@MainActor @Observable final class`:** Every view model that holds UI state.
- **`private(set)` state:** Views read state and call methods. Only properties bound to controls, such as text fields, are settable.
- **Dependencies are `private let`:** Observation does not track constants, so they need no annotation.
- **`@ObservationIgnored`:** Used for stored `var`s that must not trigger view updates. These are mostly `Task` handles, plus a few private caches and flags the view never reads.
- **Stored, not computed, derived state:** A value derived from several properties, such as an editor's `isSubmitDisabled`, is a stored property updated in `didSet`. A view that reads it re-runs only when the result changes.
- **One submit at a time:** An editor or composer that submits to a repository guards its submit method with `guard !isSubmitting, !shouldDismiss else { return }` and sets `isSubmitting = true` before starting its `Task`. A second tap while the request is in flight, or after it succeeded and the sheet is dismissing, does nothing, whether or not the view disabled the button. A failed submit resets `isSubmitting` in a `defer`, so the user can retry. All twelve submitting view models follow this, from `AddPURLViewModel` to `PostStatusViewModel`.
- **A picked address outlives session broadcasts:** A composer with an address picker keeps the user's pick apart from the session's address, so `selectedAddress` follows the session until the user picks, stays on the pick while the account lists it, and follows the session again when the account no longer lists it or after sign-out, as in `AddPURLViewModel`.
- **No address, no submit:** A composer with an address picker keeps `isSubmitDisabled` true while `selectedAddress` is empty, and its submit method reads `selectedAddress` into a constant before starting its `Task`, as in `AddPURLViewModel`.
- **Not everything is `@Observable`:** A view model with no UI state is a plain `@MainActor final class`. The shared list view models, such as `PURLsListViewModel`, only hold dependencies and row actions.

**Consequences:**

### Positive

- **Less boilerplate:** No @Published, no Combine imports, no AnyCancellable storage
- **Better performance:** SwiftUI only observes accessed properties, not the entire object
- **Clearer code:** Direct property access instead of publisher chains
- **Natural async integration:** Works seamlessly with async/await in repositories
- **Compile-time safety:** @Observable provides type-safe observation
- **Removed Combine dependency:** UI layer no longer needs Combine framework

### Negative

- **Migration effort:** Requires rewriting all view models
- **Learning curve:** Understanding when to use @ObservationIgnored
- **Breaking changes:** View models are no longer ObservableObject instances

### Neutral

- **Different patterns:** Some Combine patterns (like debouncing) need alternative implementations
- **Observation scope:** Need to understand observation tracking to avoid over-observation

**Migration Strategy:**

The migration was done incrementally:

1. Started with simpler view models with fewer properties
2. Replaced ObservableObject conformance with @Observable macro
3. Removed @Published from properties
4. Converted Combine publisher chains to async/await calls
5. Removed AnyCancellable storage
6. Added @ObservationIgnored to dependencies and computed properties
7. Updated views to work with @Observable (mostly automatic)

**Related Decisions:**

- [ADR-004: Migration from Combine to Async/Await](ADR-004-migration-from-combine-to-async-await.md) - Repositories already using async/await enabled smooth integration
- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - ViewModels remain in UI layer with same responsibilities

**Notes:**

This migration completed the transition away from Combine throughout the entire codebase. The Observation framework provides a modern, performant, and simpler approach to reactive UI updates in SwiftUI.
