# ADR-003: Feature-Based Package Organization

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

With a modular architecture established via Swift Package Manager, I needed to define how to organize code within each package. The key questions were:

1. What constitutes a "feature" worthy of its own package?
2. How should layers be represented within a feature package?
3. What should be public vs. private in each package?
4. How do features integrate with the main application?

**Decision:**

I adopted a feature-based package organization where each domain feature (Auth, Status, Account, PURLs, Pastebin, etc.) is a separate package with multiple internal targets representing architectural layers. Account is the exception: it has a single target and gets its data from the AccountUpdate package.

**Package Structure Pattern:**

```
FeatureName/
├── Package.swift                       # Dependencies and targets
├── Sources/
│   ├── FeatureName/                    # Main UI and app integration
│   │   ├── Views/                      # All SwiftUI views
│   │   │   ├── App/                    # Root feature view and its view model
│   │   │   └── [Feature Areas]/        # One folder per screen: view, view model, model extensions
│   │   ├── Scenes/                     # Window scenes (WindowGroup), internal to the module
│   │   ├── Factories/                  # AppFactory (public) and ViewModelFactory (internal)
│   │   ├── Environment/                # Feature environment and DI setup
│   │   └── Fixtures/                   # Mother Objects for previews (DEBUG only)
│   ├── FeatureNameRepository/          # Data coordination
│   ├── FeatureNameNetworkService/      # API communication
│   ├── FeatureNamePersistenceService/  # Swift Data storage and @Model types
│   └── FeatureNameService/             # Extra service layer, only where needed (PicsAltTextService)
└── Tests/                              # One folder per test target
    └── FeatureNameTests/
        └── Stubs/                      # <Protocol>Mock doubles only this target uses (ADR-019);
                                        # shared Mocks come from TestSupport products (ADR-022)
```

**Public API Surface:**

Each feature package exposes a minimal public API through its `AppFactory`:

1. `makeAppView()` - Creates the main feature view, with its view models already built
2. `makeScene()` - Returns the feature's window scenes as `some Scene` (when it has any)
3. `makeSettingsView()` - Creates settings views (Status and Pics)

Everything else in the feature target (views, including the root `…App` view, scenes, view models, the environment) is internal to the package. The layer targets expose their protocol, a factory protocol with its implementation, and the model types the layer above needs.

**Feature Environment:**

Each feature has its own `Environment` struct that:
- Owns a private `DependencyContainer` (from MicroContainer) for dependency resolution
- Registers the injected services, the `ViewModelFactory`, and the NetworkService, PersistenceService and Repository built by their layer factories
- Exposes `viewModelFactory`, and `modelContainer` in the nine features that store data in SwiftData
- Is passed to scenes, which use it to build their views and view models
- Has a second initializer that takes the layer factories as protocols, in features that have layer targets (not Account or Sidebar)

**Feature Categories:**

- **Domain Features:** Auth, Account, Status, Now, PURLs, Webpage, Pastebin, Wordwrap, Charms, Weblog, Pics, UpdateCheck
- **Infrastructure Packages:** OMGAPI, GitHubAPI, DesignSystem, SessionService, AuthSession, AccountUpdate, Shortcuts, Route, Sidebar, and MicroClientTestSupport, which only test targets use
- **Utility Packages:** FoundationExtensions, Utilities (the `Archiver` and `ClipboardService` targets)
- **TestSupport targets:** SessionService, AuthSession and Utilities also expose `SessionServiceTestSupport`, `AuthSessionServiceTestSupport` and `ClipboardServiceTestSupport`, each holding a Mock that several test targets share ([ADR-022](ADR-022-shared-test-doubles-in-test-support-targets.md))

**Integration with Main App:**

The main application (`TritonApp`) uses `TritonEnvironment` to resolve all feature factories via MicroContainer. `TritonApp` adds every feature's `makeScene()` to its scene list, and `DetailView` shows the selected feature's `makeAppView()`. UpdateCheck has no route: on macOS, `TritonScene` places its `makeAppView()` at the bottom of the sidebar, above the network activity bar ([ADR-021](ADR-021-launch-time-update-check-against-github-releases.md)). Scenes are internal to feature modules and receive the feature `Environment` to build views.

**Consequences:**

### Positive

- **Feature isolation:** Each feature is self-contained with clear boundaries
- **Parallel development:** Features can evolve independently without conflicts
- **Selective testing:** Can test individual features without loading others
- **Clear ownership:** Each feature package owns its complete vertical slice
- **Reduced coupling:** Features cannot access each other's internals
- **Minimal public API:** Only integration points are exposed, reducing breaking changes

### Negative

- **Package proliferation:** Many packages to navigate (mitigated by clear naming)
- **Cross-feature sharing:** Shared functionality must be extracted to infrastructure packages
- **Discovery:** Finding code requires knowing which feature it belongs to

### Neutral

- **Feature granularity:** Judgment calls about feature boundaries (e.g., should PURLs and Status be one package?)
- **Shared UI components:** Decision about when to move components to DesignSystem vs. keeping them in features

**Related Decisions:**

- [ADR-001: Modular Architecture with Swift Package Manager](ADR-001-modular-architecture-with-spm.md) - Enables package-based organization
- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - Layers within packages
- [ADR-010: AppFactory Pattern for Feature Integration](ADR-010-appfactory-pattern-for-feature-integration.md) - How features expose themselves

**Notes:**

This structure was designed from the start to support clean feature boundaries and vertical slice architecture. Each package represents a complete feature with all its layers.
