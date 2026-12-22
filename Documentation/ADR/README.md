# Architecture Decision Records (ADRs)

This directory contains Architecture Decision Records for the OMG application. These documents capture important architectural decisions, their context, and consequences.

## What is an ADR?

An Architecture Decision Record (ADR) is a document that captures an important architectural decision made along with its context and consequences. This helps understand why certain decisions were made and provides guidance for future development.

## ADR Format

Each ADR follows this structure:

- **Status:** Accepted, Proposed, Deprecated, or Superseded
- **Date:** When the decision was made
- **Context:** The situation and requirements that led to the decision
- **Decision:** What was decided and key principles
- **Consequences:** Positive, negative, and neutral outcomes
- **Related Decisions:** Links to related ADRs
- **Notes:** Additional context or implementation details

## Core Architecture ADRs

### [ADR-001: Modular Architecture with Swift Package Manager](ADR-001-modular-architecture-with-spm.md)
Decision to use Swift Package Manager for modularizing the codebase into discrete, maintainable packages with clear dependency boundaries.

### [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md)
Establishes the strict layered architecture with one-way dependency flow from Views → ViewModels → Repositories → Network and Persistence Services → Shared Services → Foundation Modules.

### [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md)
Defines how features are organized as complete vertical slices with their own layers, and how they integrate with the main application through AppFactory patterns.

## Technology Decisions

### [ADR-004: Migration from Combine to Async/Await](ADR-004-migration-from-combine-to-async-await.md)
Migration from Combine to async/await in services and repositories for cleaner asynchronous code and better integration with modern Swift concurrency.

### [ADR-005: Adoption of Swift Observation Framework](ADR-005-adoption-of-swift-observation-framework.md)
Adoption of Swift's @Observable macro to replace ObservableObject and @Published in view models, completing the removal of Combine from the UI layer.

### [ADR-006: Swift Data over Core Data](ADR-006-swift-data-over-core-data.md)
Migration from Core Data to Swift Data to eliminate excessive boilerplate for the application's straightforward data models. Schema changes must let automatic migration open existing stores (defaults for new attributes, `originalName` for renamed ones), proven by an on-disk test.

### [ADR-007: MicroClient for HTTP Communication](ADR-007-microclient-for-http-communication.md)
Use of MicroClient, a custom-built lightweight HTTP client, for all API communication with type-safe request/response patterns, through one API package per remote service (OMGAPI for omg.lol, GitHubAPI for GitHub).

### [ADR-008: MicroContainer for Dependency Injection](ADR-008-microcontainer-for-dependency-injection.md)
Use of MicroContainer (DependencyContainer), a custom-built lightweight DI container, for managing dependencies and factory registration throughout the application.

## Design Patterns

### [ADR-009: Protocol-First Repository and Service Boundaries](ADR-009-protocol-first-repository-and-service-boundaries.md)
Use of public protocols to define repository and service contracts, with Sendable conformance for concurrency safety. Only protocols are documented; implementations remain internal.

### [ADR-010: AppFactory Pattern for Feature Integration](ADR-010-appfactory-pattern-for-feature-integration.md)
Standardized factory pattern for feature integration with makeAppView(), makeScene(), and makeSettingsView() methods providing consistent entry points for all features. The factory builds the feature's view models and hands them to its root view.

### [ADR-011: Actor Isolation for Repository and Service Concurrency](ADR-011-actor-isolation-for-repository-concurrency.md)
Use of Swift actors for services and repositories to ensure thread safety and prevent data races while maintaining clean async/await APIs.

## Data Flow

### [ADR-012: DTO-Based Data Flow](ADR-012-dto-based-data-flow.md)
Use of Data Transfer Objects (DTOs) in the OMGAPI and GitHubAPI packages to represent API contracts. Network services map DTOs to their own response models, repositories map those to storable values, and persistence services create the SwiftData models.

### [ADR-013: Repository Caching and Streaming Patterns](ADR-013-repository-caching-and-streaming-patterns.md)
Caching pattern where repositories write every network fetch into SwiftData, through an AsyncStream in most features, under the address the fetch was for, and views read only from SwiftData. Mutations refetch the mutated address best-effort and, where the repository checks login, throw `notLoggedIn` when signed out. The update check repository is outside it (ADR-021).

## UI/UX Patterns

### [ADR-014: SwiftUI-First UI Development](ADR-014-swiftui-first-ui-development.md)
SwiftUI for all UI, with no AppKit or UIKit views, where each view section is its own view struct, leveraging the DesignSystem package for shared components and consistent styling.

### [ADR-015: Context Menu Sharing Patterns](ADR-015-context-menu-sharing-patterns.md)
Standardized context menu structure for content items, built as one view struct per menu, using native ShareLink for external sharing, with consistent ordering of edit, copy, share, and delete actions.

### [ADR-016: SwiftUI Previews with Mother Objects](ADR-016-swiftui-previews-with-mother-objects.md)
Use of Mother Object pattern for creating reusable fixtures for SwiftUI Previews, enabling rapid UI development with realistic data. Unit tests use Mocks instead (ADR-019).

## Distribution

### [ADR-017: Direct Distribution Outside App Store](ADR-017-direct-distribution-outside-app-store.md)
Decision to distribute the application directly outside the Mac App Store, as a `.zip` on GitHub Releases and a Homebrew cask, prioritizing development velocity and cost efficiency while maintaining security through code signing and notarization. Updates stay manual; the app only tells the user a newer release exists.

### [ADR-021: Launch-Time Update Check Against GitHub Releases](ADR-021-launch-time-update-check-against-github-releases.md)
Decision to check GitHub Releases once per launch through a new GitHubAPI package and an UpdateCheck feature whose repository returns its result instead of caching it in SwiftData, and to show a link to a newer release at the bottom of the macOS sidebar, without downloading or installing it.

## Build Configuration

### [ADR-018: Per-Machine Signing and OAuth Credentials via xcconfig](ADR-018-per-machine-signing-via-xcconfig.md)
Decision to drive `DEVELOPMENT_TEAM`, the bundle-identifier prefix, and the omg.lol OAuth credentials from `Config/Triton.xcconfig` with an optional gitignored local override, so the app can be built under different developer accounts without editing tracked files.

## Testing

### [ADR-019: Unit Testing Conventions for Repositories, Services and View Models](ADR-019-unit-testing-conventions.md)
Decision to unit test repositories, services and view models with one `<Feature>Tests` target per package and one Swift Testing file per type, `<Protocol>Mock` doubles separate from the preview Mothers, in `Stubs/` when one target uses them and in TestSupport targets when several do (ADR-022), real actors built through their factories with in-memory persistence, and a polling `wait` helper instead of fixed sleeps. Piloted in `PURLsTests` and followed in `WebpageTests`, `NowTests`, `WeblogTests`, `PastebinTests`, `PicsTests`, `WordwrapTests`, `CharmsTests`, `AccountUpdateTests`, `AccountTests`, `SidebarTests`, `DesignSystemTests` and `UpdateCheckTests`, and in Status and Auth with one test target per layer.

### [ADR-022: Shared Test Doubles in TestSupport Targets](ADR-022-shared-test-doubles-in-test-support-targets.md)
Decision to write a Mock that several test targets use once, as a public type in a `TestSupport` library target beside its protocol (`SessionServiceTestSupport`, `AuthSessionServiceTestSupport`, `ClipboardServiceTestSupport`), or in the local `MicroClientTestSupport` package for the external `NetworkClientProtocol`, that only test targets depend on, while Mocks used by one target stay in its `Stubs/`.

## Security

### [ADR-020: Accept Only the OAuth Callback of a Login the App Started](ADR-020-oauth-callback-validation.md)
Decision that `AuthRepository` issues a per-attempt OAuth `state`, accepts a callback only with the configured scheme, the `authenticate` host, the matching `state` and a non-empty code, consumes the state on match, and reports each rejection as a typed `AuthCallbackError`.

### [ADR-023: Forced Logout on an Unauthorized omg.lol Response](ADR-023-forced-logout-on-unauthorized-response.md)
Decision that a 401 from omg.lol to a request sent with the current access token silently logs the user out through `AuthSessionServiceProtocol.invalidateAccessToken(_:)`, which compares before clearing, detected by the `UnauthorizedResponseNetworkClient` decorator that the app target composes with `ActivityTrackingNetworkClient` around the shared omg.lol client.

## Contributing

When making significant architectural decisions:

1. Create a new ADR using the next available number
2. Follow the established format
3. Link to related ADRs
4. Update this README with the new ADR

## Status Definitions

- **Proposed:** Decision under consideration
- **Accepted:** Decision is approved and implemented
- **Deprecated:** No longer recommended but not yet removed
- **Superseded:** Replaced by another ADR (link to replacement)
