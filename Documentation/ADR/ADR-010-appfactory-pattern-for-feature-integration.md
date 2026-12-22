# ADR-010: AppFactory Pattern for Feature Integration

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

With a modular architecture where each feature is a separate package, I needed a consistent way to integrate features into the main application. The key challenges were:

1. **Encapsulation:** Feature internals (view models, repositories, services) should remain private
2. **Dependency injection:** Features need various dependencies from the main app
3. **Multiple entry points:** Features may provide main views, scenes, and settings views
4. **SwiftUI integration:** Need to provide both views and scenes (WindowGroup, etc.)
5. **Testability:** Dependencies should be injectable

**Decision:**

I adopted the AppFactory pattern where each feature package exposes a single public factory class with up to three standardized methods:

1. **`makeAppView()`** - Creates the main feature view for display in the main content area
2. **`makeScene()`** - Returns the feature's window scenes (WindowGroup), which stay internal to the module
3. **`makeSettingsView()`** - Creates the feature's settings view

Factories receive dependencies via their initializer and internally manage a feature-specific Environment that handles further dependency resolution.

**Implementation Pattern:**

```swift
public final class StatusAppFactory {

    private let environment: StatusEnvironment

    public init(
        sessionService: any SessionServiceProtocol,
        authSessionService: any AuthSessionServiceProtocol,
        networkClient: NetworkClientProtocol,
        clipboardService: any ClipboardServiceProtocol
    ) {
        environment = .init(
            sessionService: sessionService,
            authSessionService: authSessionService,
            networkClient: networkClient,
            clipboardService: clipboardService
        )
    }

    @MainActor
    @ViewBuilder
    public func makeAppView() -> some View {
        let viewModelFactory = environment.viewModelFactory

        StatusApp(
            viewModel: viewModelFactory.makeStatusAppViewModel(),
            listViewModel: viewModelFactory.makeStatusListViewModel()
        )
        .modelContainer(environment.modelContainer)
    }

    @MainActor
    @ViewBuilder
    public func makeSettingsView() -> some View {
        let viewModel = environment.viewModelFactory
            .makeStatusSettingsViewModel()

        StatusSettingsView(
            viewModel: viewModel
        )
        .modelContainer(environment.modelContainer)
    }

    @MainActor
    public func makeScene() -> some Scene {
        ComposeStatusScene(environment: environment)
    }
}
```

**View Models Are Built in the Factory:**

`makeAppView()` builds every view model the feature's root view needs and passes them to its initializer. The root view (`StatusApp`, internal to the package) holds them in `@State` and hands them down to its child views.

- A list feature gets two view models: the app view model (address, loading state, toolbar state) and one list view model that all rows share. Charms gets a third, `CharmodexViewModel`, for its catalogue tab.
- Views do not build view models in `body`, and they do not read a view model factory from the SwiftUI environment. No feature defines a `viewModelFactory` environment key.
- In the features that store data in SwiftData, the factory injects the container with `.modelContainer(environment.modelContainer)`, so views can use `@Query`.
- Window scenes are the exception: a scene such as `ComposeStatusScene` receives the feature `Environment` and builds its editor view model from `environment.viewModelFactory` when the window opens.

**Which Features Expose What:**

| Factory | `makeAppView()` | `makeScene()` | `makeSettingsView()` |
|---|---|---|---|
| `StatusAppFactory`, `PicsAppFactory` | yes | yes | yes |
| `PURLsAppFactory`, `NowAppFactory`, `WebpageAppFactory`, `WeblogAppFactory`, `PastebinAppFactory`, `WordwrapAppFactory`, `CharmsAppFactory` | yes | yes | no |
| `AccountAppFactory`, `AuthAppFactory` | yes | no | no |
| `SidebarAppFactory` | `makeAppView(selection:)` | no | no |
| `UpdateCheckAppFactory` | yes | no | no |
| `AccountUpdateAppFactory` | no | no | no |

`SidebarAppFactory.makeAppView(selection:)` takes a binding to the selected feature. `UpdateCheckAppFactory.makeAppView()` returns the new version notice, which is empty when the app is up to date ([ADR-021](ADR-021-launch-time-update-check-against-github-releases.md)). `AccountUpdateAppFactory` has no UI: its only entry point is `makeAccountUpdateService()`, which returns the service that keeps account data up to date.

**Integration with TritonEnvironment:**

```swift
struct TritonEnvironment: TritonEnvironmentProtocol {

    var statusAppFactory: StatusAppFactory {
        container.resolve()
    }

    private let container = DependencyContainer()

    init(...) {
        container.register(
            type: StatusAppFactory.self,
            allocation: .static
        ) { container in
            StatusAppFactory(
                sessionService: container.resolve(),
                authSessionService: container.resolve(),
                networkClient: container.resolve(),
                clipboardService: container.resolve()
            )
        }
    }
}
```

**Integration with the App Target:**

- `TritonApp` adds each feature's `makeScene()` to its scene list, next to the main `TritonScene`.
- `DetailView` switches over the selected `RouteFeature` and returns the matching factory's `makeAppView()`.
- `TritonScene` puts `SidebarAppFactory.makeAppView(selection:)` in the sidebar column and, on macOS, `UpdateCheckAppFactory.makeAppView()` in its bottom inset above the network activity bar.
- `SettingsView` shows the features' `makeSettingsView()` results.

**Why Factories Over Direct Instantiation:**

1. **Encapsulation:** Keeps views, view models, repositories, and internal dependencies internal to the package
2. **Single public interface:** Only the factory is public, everything else in the feature target is internal
3. **Dependency coordination:** Factory manages complex dependency graphs internally
4. **Consistent integration:** All features integrate the same way
5. **Swappable environment:** The app target depends on `TritonEnvironmentProtocol`, and each environment with layer targets has an initializer that takes its layer factories as protocols
6. **Lazy initialization:** Features only initialize when actually used

**Consequences:**

### Positive

- **Clear boundaries:** Features expose minimal public API surface
- **Consistent pattern:** All features integrate identically
- **Dependency management:** Complex graphs handled internally by each feature
- **Flexibility:** Features can evolve internals without affecting main app
- **Few integration points:** The app target only calls the factory methods
- **SwiftUI native:** Returns proper SwiftUI types (some View, some Scene)

### Negative

- **Boilerplate:** Each feature needs a factory class
- **Indirect access:** Can't directly instantiate feature components
- **Factory proliferation:** One factory per feature adds code

### Neutral

- **Learning curve:** Team members need to understand factory pattern
- **Factory responsibilities:** Ongoing decisions about what belongs in factory vs environment

**Method Contracts:**

- **`makeAppView()`** - Required for every feature that has a screen. Returns the main feature view with its view models already built, marked @MainActor
- **`makeScene()`** - OPTIONAL: Returns scenes for auxiliary windows, marked @MainActor
- **`makeSettingsView()`** - OPTIONAL: Returns settings view when feature has preferences, marked @MainActor

**Related Decisions:**

- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - Factories are part of feature structure
- [ADR-008: MicroContainer for Dependency Injection](ADR-008-microcontainer-for-dependency-injection.md) - Factories registered in container
- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - Factories are integration layer
- [ADR-021: Launch-Time Update Check Against GitHub Releases](ADR-021-launch-time-update-check-against-github-releases.md) - `UpdateCheckAppFactory` and its place in the sidebar

**Notes:**

The AppFactory pattern provides a clean, consistent way to integrate modular features while maintaining strong encapsulation. It's the primary public interface for each feature package.
