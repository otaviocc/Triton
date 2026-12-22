# ADR-022: Shared Test Doubles in TestSupport Targets

**Status:** Accepted

**Date:** 2026-12-21

**Context:**

[ADR-019](ADR-019-unit-testing-conventions.md) put every test double in the `Stubs/` folder of the test target that uses it. Once every package had a test target, four Mocks had been written again in almost every one of them:

- `SessionServiceProtocolMock` and `AuthSessionServiceProtocolMock`, for the shared session services
- `ClipboardServiceProtocolMock`, for the view models that copy
- `NetworkClientProtocolMock`, for every network service test

The copies had drifted apart. `NetworkClientProtocolMock` was keyed by method and path in some targets and by path alone in others, and each copy added its own mix of `setFailing(_:for:)`, `setResponse(_:for:)` and `stopFailing(_:)`. Only the Auth copy recorded query items, and only the Weblog copy kept a `Data` body as it was. The observer counters clashed: the AccountUpdate copy of `AuthSessionServiceProtocolMock` used `loginStateObserverCount` for the streams still live, while the StatusTests copy used the same name for every stream ever opened, and the Account and Sidebar copies kept their live counts under separate `active…` names. A change to one of these protocols meant editing up to thirteen files.

Most other Mocks, such as a feature's network service and repository Mocks, are used by one test target only, and sharing them would buy nothing.

**Decision:**

A Mock that more than one test target needs lives in a `TestSupport` library target and is written once. A Mock that one test target needs stays in that target's `Stubs/` folder.

### 1. Where a shared Mock lives

- **Beside its protocol:** the TestSupport target sits in the package that owns the protocol and depends only on the target that declares it. `SessionServiceTestSupport` in `Packages/SessionService` depends on `SessionServiceInterface`, `AuthSessionServiceTestSupport` in `Packages/AuthSession` on `AuthSessionServiceInterface`, and `ClipboardServiceTestSupport` in `Packages/Utilities` on `ClipboardService`.
- **External protocols get their own local package:** `NetworkClientProtocol` belongs to MicroClient, an external package, so its Mock cannot sit beside it. `Packages/MicroClientTestSupport` is a local infrastructure package with one target, `MicroClientTestSupport`, that depends only on MicroClient.
- **One Mock per target, named after its protocol's module:** each TestSupport target holds one public `<Protocol>Mock`, and its name is the protocol's module or service followed by `TestSupport`. The Mock's type, initialisers and the members tests use are `public`.
- **Exposed as a product:** each TestSupport target has a `.library` product of the same name, so other packages can depend on it.

### 2. Who may depend on it

- Only test targets depend on a TestSupport product. No library target, and so nothing the app links, lists one.
- A test target lists exactly the TestSupport products it imports: `.product(name: "SessionServiceTestSupport", package: "SessionService")`, or `"MicroClientTestSupport"` after declaring the local package.
- A TestSupport target depends on no feature package and on no other TestSupport target.

### 3. When a Mock moves

A Mock moves to a TestSupport target when a second test target needs it, and not before. A Mock used by one test target stays in its `Stubs/` folder, even when it implements a shared protocol. At the time of writing, only the four Mocks above are shared. `Wait.swift` is not a Mock and stays copied in each test target that waits ([ADR-019](ADR-019-unit-testing-conventions.md)).

### 4. One behaviour for every user

A shared Mock carries the union of what its users need, so no test target needs a variant:

- `NetworkClientProtocolMock` is keyed by `Endpoint` (an `HTTPMethod` and a path), takes `responses: [Endpoint: Data]`, `failingEndpoints: Set<Endpoint>` and, for an endpoint that throws an error of its own instead of `Failure`, `failures: [Endpoint: any Error]` in its initialiser, and changes them later through `setResponse(_:for:)` and `setFailing(_:for:)`. It records each request's method, path, query items and body, keeping a `Data` body as it is and JSON-encoding any other.
- Observer counters follow one convention on `SessionServiceProtocolMock` and `AuthSessionServiceProtocolMock`. `<x>ObserverCount` counts the streams ever created and never goes down, so a test can wait for a subscription. `active<X>ObserverCount` counts the streams that have not ended, so a test can wait for a released object to stop observing.

**Consequences:**

### Positive

- **One copy to change:** A protocol change updates one Mock instead of one per test target
- **No drift:** Every test target gets the same keys, failure controls, recorded fields and counters
- **Layering still enforced:** TestSupport products appear only in `.testTarget` dependency lists, so SPM keeps them out of the app ([ADR-002](ADR-002-layered-architecture-and-dependency-direction.md))

### Negative

- **More package wiring:** Each test target that uses a shared Mock declares the product, and the network service tests also declare the `MicroClientTestSupport` package
- **Public test code:** Shared Mocks need `public` declarations, and their nested types need public initialisers, which a `Stubs/` Mock does not
- **A package that is only for tests:** `MicroClientTestSupport` exists only because MicroClient is external

### Neutral

- **Two homes for doubles:** Contributors look in a TestSupport target for a shared Mock and in `Stubs/` for the rest
- **A shared Mock grows:** It carries capabilities that only some of its users need

**Related Decisions:**

- [ADR-019: Unit Testing Conventions for Repositories, Services and View Models](ADR-019-unit-testing-conventions.md) - The Mock conventions the shared Mocks follow
- [ADR-001: Modular Architecture with Swift Package Manager](ADR-001-modular-architecture-with-spm.md) - The local packages, now including `MicroClientTestSupport`
- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - Dependency lists in `Package.swift` keep test code out of the app
- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - Package layout and the infrastructure packages
- [ADR-007: MicroClient for HTTP Communication](ADR-007-microclient-for-http-communication.md) - The external protocol `NetworkClientProtocolMock` implements
- [ADR-009: Protocol-First Repository and Service Boundaries](ADR-009-protocol-first-repository-and-service-boundaries.md) - Mocks implement the public protocols

**Conflicts with Accepted ADRs:**

This ADR changes where [ADR-019](ADR-019-unit-testing-conventions.md) put the shared doubles. Alongside it, the accepted ADRs were changed as follows:

- **ADR-019:** the Test Doubles section, the PURLs file tree, the description of `NetworkClientProtocolMock`, the observer counters, the "Duplicated doubles" and "Mocks follow the protocols" consequences and the Notes on the per-layer Auth and Status targets now describe the shared Mocks.
- **ADR-003:** the `Tests/` comment in the Package Structure Pattern and the list of infrastructure packages.
- **ADR-001:** the package count.
- **ADR-016:** the "Integration with Testing" section no longer says every Mock is in a test target's `Stubs/` folder.

**Notes:**

The four shared Mocks are used by these test targets:

| TestSupport target | Package | Test targets |
|---|---|---|
| `SessionServiceTestSupport` | SessionService | `AccountTests`, `AccountUpdateTests`, `CharmsTests`, `NowTests`, `PastebinTests`, `PicsTests`, `PURLsTests`, `StatusTests`, `WeblogTests`, `WebpageTests`, `WordwrapTests` |
| `AuthSessionServiceTestSupport` | AuthSession | `AccountUpdateTests`, `AuthPersistenceServiceTests`, `CharmsTests`, `NowTests`, `PastebinTests`, `PicsTests`, `PURLsTests`, `SidebarTests`, `StatusPersistenceServiceTests`, `StatusRepositoryTests`, `StatusTests`, `WeblogTests`, `WebpageTests`, `WordwrapTests` |
| `ClipboardServiceTestSupport` | Utilities | `CharmsTests`, `PastebinTests`, `PicsTests`, `PURLsTests`, `StatusTests`, `WeblogTests`, `WordwrapTests` |
| `MicroClientTestSupport` | MicroClientTestSupport | `AccountUpdateTests`, `AuthNetworkServiceTests`, `CharmsTests`, `NowTests`, `PastebinTests`, `PicsTests`, `PURLsTests`, `StatusNetworkServiceTests`, `UpdateCheckTests`, `WeblogTests`, `WebpageTests`, `WordwrapTests` |

`OMGAPITests` keeps its own `GatedNetworkClient` and `StubNetworkClient` in `Stubs/`: they are different doubles, used by that target only.
