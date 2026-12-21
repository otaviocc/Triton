# ADR-008: MicroContainer for Dependency Injection

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

With a modular architecture using multiple packages, I needed a dependency injection solution to wire up the application. The options included:

1. **Manual dependency injection:** Pass dependencies through initializers (simple but verbose)
2. **SwiftUI @Environment:** Good for view-level DI but limited to SwiftUI context
3. **Third-party DI frameworks:** Swinject, Resolver, etc. (feature-rich but complex)
4. **MicroContainer:** Lightweight DI container I built for this purpose

Key considerations:

- **Simplicity:** Needed straightforward registration and resolution
- **Type safety:** Compile-time safety where possible
- **Factory pattern support:** Factories are the primary integration pattern
- **Lifecycle management:** Support for singleton (.static) vs transient instances
- **Minimal overhead:** Lightweight solution without complex features

**Decision:**

I chose to build and use MicroContainer (exposed as `DependencyContainer`) as the dependency injection solution for the OMG application. It provides a simple, type-safe API for registering and resolving dependencies, tailored to the application's factory-based architecture.

**Key Implementation Patterns:**

1. **TritonEnvironment:** Main app environment manages the root `DependencyContainer`
2. **Feature environments:** Each feature's `Environment` owns its own private `DependencyContainer`
3. **Registration:** Dependencies registered with type, allocation strategy, and factory closure
4. **Resolution:** Simple `container.resolve()` with type inference
5. **Allocation:** `.static` keeps one instance for the container's lifetime, `.dynamic` runs the factory closure on every resolve
6. **Dependency chains:** Container passed to factory closures for resolving dependencies

**Example Usage:**

```swift
// Main environment setup
struct TritonEnvironment: TritonEnvironmentProtocol {

    // Computed properties resolve from container
    var authSessionService: any AuthSessionServiceProtocol {
        container.resolve()
    }

    var statusAppFactory: StatusAppFactory {
        container.resolve()
    }

    private let container = DependencyContainer()

    init(
        authSessionServiceFactory: any AuthSessionServiceFactoryProtocol,
        sessionServiceFactory: any SessionServiceFactoryProtocol,
        networkClient: any OMGAPIFactoryProtocol,
        shortcutsServiceFactory: any ShortcutsServiceFactoryProtocol,
        clipboardServiceFactory: any ClipboardServiceFactoryProtocol,
        gitHubAPIFactory: any GitHubAPIFactoryProtocol,
        currentVersion: String
    ) {
        // Register core service with singleton allocation
        container.register(
            type: (any AuthSessionServiceProtocol).self,
            allocation: .static
        ) { _ in
            authSessionServiceFactory.makeAuthSessionService()
        }

        // Register with dependency resolution
        container.register(
            type: (any NetworkClientProtocol).self,
            allocation: .static
        ) { container in
            let authSessionService = container.resolve() as any AuthSessionServiceProtocol
            let client = networkClient.makeOMGAPIClient {
                await authSessionService.accessToken
            }

            let unauthorizedResponseClient = UnauthorizedResponseNetworkClient(
                client: client,
                tokenProvider: {
                    await authSessionService.accessToken
                },
                onUnauthorized: { token in
                    await authSessionService.invalidateAccessToken(token)
                }
            )

            return ActivityTrackingNetworkClient(
                client: unauthorizedResponseClient,
                monitor: container.resolve()
            )
        }

        // Register feature factory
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

`TritonEnvironment` also has a parameterless `init()` that passes the real factories, and `Bundle.main.shortVersion` as the current version, to the initializer above.

**Inside a Feature:**

A feature environment registers what the app injected, then its own layers and its `ViewModelFactory`. The `ViewModelFactory` receives the container and resolves each view model's dependencies from it:

```swift
final class ViewModelFactory: Sendable {

    private let container: DependencyContainer

    @MainActor
    func makePURLsListViewModel() -> PURLsListViewModel {
        .init(
            repository: container.resolve(),
            clipboardService: container.resolve()
        )
    }
}
```

**Consequences:**

### Positive

- **Simple API:** Easy to understand registration and resolution
- **Type safety:** Type-based resolution with compiler support
- **Lightweight:** Minimal overhead and complexity
- **Full control:** Can evolve alongside the application's needs
- **Factory-friendly:** Natural fit for factory-based architecture
- **Allocation control:** Explicit `.static` or `.dynamic` on every registration
- **Testability:** Environments take their service factories as protocols, so other implementations can be registered

### Negative

- **Maintenance responsibility:** I maintain the library
- **Limited features:** No advanced DI features (property injection, circular dependency detection, etc.)
- **Manual registration:** Need to explicitly register all dependencies
- **No automatic cleanup:** Need to manage lifecycles manually

### Neutral

- **Learning curve:** Need to understand container patterns
- **Feature scope:** Only implements features needed by this application
- **Dependency management:** External dependency, but under my control

**Integration with Architecture:**

- **TritonEnvironment:** Root environment in main app with `DependencyContainer`
- **Feature environments:** One private container per feature, holding its layers and `ViewModelFactory`
- **Registration pattern:** Init methods register all dependencies with allocation strategy
- **Resolution pattern:** Computed properties use `container.resolve()` for lazy access
- **Factory dependencies:** Factories receive resolved dependencies via initializers
- **Views:** Views never touch a container. The AppFactory and scenes get view models from the `ViewModelFactory` and pass them in

**Related Decisions:**

- [ADR-001: Modular Architecture with Swift Package Manager](ADR-001-modular-architecture-with-spm.md) - Container wires together modular packages
- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - Each feature's AppFactory resolved from container
- [ADR-010: AppFactory Pattern for Feature Integration](ADR-010-appfactory-pattern-for-feature-integration.md) - Factories use container for dependency resolution

**Notes:**

Building MicroContainer gave me a dependency injection solution that fits perfectly with the factory-based architecture. The `DependencyContainer` provides just enough DI functionality with explicit allocation control and type-safe resolution.
