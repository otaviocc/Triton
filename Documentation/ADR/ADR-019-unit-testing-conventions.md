# ADR-019: Unit Testing Conventions for Repositories, Services and View Models

**Status:** Accepted

**Date:** 2026-12-20

**Context:**

Most repositories, services and view models had no unit tests. The few feature tests that existed did not agree on how to build their dependencies or how to wait for asynchronous work:

- `PicsTests` and parts of `WordwrapTests` built their dependencies from the Mother Objects used by previews ([ADR-016](ADR-016-swiftui-previews-with-mother-objects.md)). Those fakes do nothing and record nothing, so a test could not assert what a view model asked its repository to do.
- `WordwrapRepositoryTests` waited for the repository's observation task with fixed `Task.sleep` calls, and `UploadViewModelTests` had its own private polling helper.
- Repositories and services are actors that start observation tasks in their initialisers and talk through `AsyncStream`s ([ADR-011](ADR-011-actor-isolation-for-repository-concurrency.md), [ADR-013](ADR-013-repository-caching-and-streaming-patterns.md)), so a test has to wait for work it cannot await directly.

I needed one pattern that every feature package can copy when it adds tests. `PURLsTests` is the pilot.

**Decision:**

Each layer is tested through its public protocol and factory, with hand-written test doubles for the layer below. Tests use Swift Testing and wait by polling a condition, never by sleeping for a fixed time.

### Targets and Files

- One `<Feature>Tests` target per feature package, depending on the feature target (`PURLsTests` depends on `PURLs`). The layer targets come in through it, so the tests import `PURLsRepository`, `PURLsPersistenceService` and `PURLsNetworkService` directly.
- One test file per type under test, named `<Type>Tests.swift`: `PURLsNetworkServiceTests`, `PURLsPersistenceServiceTests`, `PURLsRepositoryTests`, `PURLsAppViewModelTests`, `PURLsListViewModelTests`, `AddPURLViewModelTests`.
- `@testable import` only for a module whose internal types or initialisers the test needs; every other module is imported plainly. The view model tests use `@testable import PURLs` because the view models are internal. `UpdateCheckEnvironmentTests` uses `@testable import UpdateCheck` for the same reason: `UpdateCheckEnvironment` is internal. `PURLsNetworkServiceTests` and `PURLsRepositoryTests` use `@testable import PURLsNetworkService` to build `PURLResponse` values with its internal memberwise initialiser; the repository tests import `PURLsRepository` plainly. `PastebinTests` does the same for `PasteResponse`. `WebResponse`, `NowResponse` and `EntryResponse` have public initialisers, so `WebpageTests`, `NowTests` and `WeblogTests` import their network service plainly.
- A suite that would go over SwiftLint's length limits is split into `<Type>Tests+<Concern>.swift` files, each an `extension` of the same suite: `PURLsRepositoryTests+Stream.swift`, `PastebinRepositoryTests+Stream.swift` and `WeblogRepositoryTests+Mutations.swift`. The builders and the `Operation` enum then sit in plain, internal extensions in `<Type>Tests.swift`, under `// MARK: - Operation` and `// MARK: - Builders`, so the other files of the suite can use them. Every split file wraps its contents in the same `identifier_name` disable and enable as the main file. No test file disables any other SwiftLint rule.
- Every package test target is listed in the test action of the `OMG` scheme (`OMG.xcodeproj/xcshareddata/xcschemes/OMG.xcscheme`). `ArchiverTests` in Utilities exists but holds only an empty suite. `AccountUpdateTests` depends on the four AccountUpdate layer targets, because the package has no feature target. Route is the only package without a test target.

```
PURLs/Tests/PURLsTests/
├── AddPURLViewModelTests.swift
├── AddPURLViewModelTests+AddressesPicker.swift
├── AddPURLViewModelTests+Session.swift
├── AddPURLViewModelTests+Submit.swift
├── PURLsAppViewModelTests.swift
├── PURLsListViewModelTests.swift
├── PURLsNetworkServiceTests.swift
├── PURLsPersistenceServiceTests.swift
├── PURLsRepositoryTests.swift
├── PURLsRepositoryTests+Stream.swift
├── Wait.swift
└── Stubs/
    ├── PURLsNetworkServiceProtocolMock.swift
    └── PURLsRepositoryProtocolMock.swift
```

`PURLsTests` gets the session, auth session, clipboard and network client Mocks from the `SessionServiceTestSupport`, `AuthSessionServiceTestSupport`, `ClipboardServiceTestSupport` and `MicroClientTestSupport` products ([ADR-022](ADR-022-shared-test-doubles-in-test-support-targets.md)).

### Test Doubles

Doubles are named `<Protocol>Mock` after the protocol they implement, one per file. A Mock used by one test target lives in that target's `Stubs/` folder. A Mock that several test targets use lives once in a `TestSupport` target ([ADR-022](ADR-022-shared-test-doubles-in-test-support-targets.md)): `SessionServiceProtocolMock`, `AuthSessionServiceProtocolMock`, `ClipboardServiceProtocolMock` and `NetworkClientProtocolMock`. Mocks are separate from the `Fixtures/` Mothers: a Mother gives a preview realistic data, a Mock lets a test control behaviour and inspect what happened.

A Mock implements its protocol and adds only the capabilities its tests need:

- **Recording what it was asked:** `PURLsNetworkServiceProtocolMock` and `PURLsRepositoryProtocolMock` record an `Equatable` `Call` enum, so one `#expect(mock.calls == [...])` checks the order and the arguments. `NetworkClientProtocolMock` records a `requests` array of method, path, query items and body. `ClipboardServiceProtocolMock` records `copiedStrings`.
- **Failing on demand:** a network service or repository Mock takes `failingMethods`, `shouldFail` or a mix, as below, and `NetworkClientProtocolMock` takes a set of failing endpoints. Each throws a nested `Failure` that the test names in `#expect(throws:)`. The session, auth session, clipboard, `AuthPersistenceServiceProtocolMock`, `PicsAltTextServiceProtocolMock` and layer factory Mocks never fail.
  - To fail one method and let the others succeed, a Mock takes `failingMethods`, a set of its nested `Method` enum, and each `Call` maps to its `Method` through a `method` property. Every network service Mock does this except Pics and Auth: PURLs, Webpage, Now, Pastebin, Weblog, Status, Wordwrap, Charms, AccountUpdate and UpdateCheck. So do the PURLs, Pics, Status and UpdateCheck repository Mocks. The Pics and Auth network service Mocks, the Webpage, Now, Pastebin, Weblog and Wordwrap repository Mocks, and `AccountUpdatePersistenceServiceProtocolMock` take `shouldFail`, which fails every method. `CharmsRepositoryProtocolMock` takes `shouldFail` or `failingCalls`, a set of whole `Call`s.
  - To fail with an error the code under test handles by type, a Mock also takes the error to throw: `failures: [Method: any Error]` on `CharmsNetworkServiceProtocolMock`, `error` on `CharmsRepositoryProtocolMock` and `failures: [Endpoint: any Error]` on `NetworkClientProtocolMock`. The Charms repository and view model tests pass `rejected(message:)` this way, and `CharmsNetworkServiceTests+Failures.swift` passes the `NetworkClientError` that carries the server's message.
  - A test that needs a failure to start or stop part-way changes it on the Mock. `StatusNetworkServiceProtocolMock` has `setFailing(_:for:)`, and its tests both start and stop a failure with it. The AccountUpdate Mocks and `UpdateCheckNetworkServiceProtocolMock`, whose tests only stop a failure, have `stopFailing` instead: `AccountUpdateNetworkServiceProtocolMock.stopFailing(_:)` and `UpdateCheckNetworkServiceProtocolMock.stopFailing(_:)` take a `Method`, and `AccountUpdatePersistenceServiceProtocolMock.stopFailing()` takes nothing. Both Charms Mocks have a `stopFailing()` that takes nothing too.
  - `NetworkClientProtocolMock`, in `MicroClientTestSupport`, is keyed by method and path, so a GET and a POST on the same path can answer and fail apart, as Weblog's `fetchWeblogEntry` and `updateWeblogEntry` do on `/address/{address}/weblog/entry/{id}`. It takes `responses: [Endpoint: Data]`, `failingEndpoints: Set<Endpoint>` for endpoints that throw `Failure`, and `failures: [Endpoint: any Error]` for endpoints that throw an error of their own, where `Endpoint` holds an `HTTPMethod` and a path, and answers `{}` for an endpoint with no response. `setResponse(_:for:)` changes a response after the initialiser, and `setFailing(_:for:)` makes an endpoint throw `Failure` or stops any failure; the PURLs, Webpage, Now, Pastebin and Wordwrap network service tests use them to stop a failure or swap a response part-way. It records the `queryItems` of each request, and keeps a body that is already `Data` as it is instead of JSON-encoding it. Every network service test uses this one Mock: PURLs, Webpage, Now, Pastebin, Weblog, Status, Wordwrap, Charms, Pics, Auth, AccountUpdate and UpdateCheck.
- **Thread safety where the protocol is `Sendable`:** most Mocks are `final class`es that keep their state in a `Mutex` from `Synchronization`. `NetworkClientProtocolMock` is an `actor` instead. `ClipboardServiceProtocol` is not `Sendable`, so its Mock is a plain class with no lock.
- **Driving streams from the test:** `PURLsNetworkServiceProtocolMock.emit(_:)` yields a `FetchedPURLs` into the stream the repository observes, so the test picks the address each list was fetched for. The other stream features' Mocks do the same with their `Fetched…` type. `SessionServiceProtocolMock.setSelectedAddress(_:)` and `AuthSessionServiceProtocolMock.logOut()` broadcast to every observer. Weblog uses the direct style of [ADR-013](ADR-013-repository-caching-and-streaming-patterns.md), so `WeblogNetworkServiceProtocolMock` has no stream: it takes in its initialiser the `entries` that `fetchWeblogEntries(for:)` returns.
- **Holding a call in flight** when a test needs to see the state while work is pending: `PURLsRepositoryProtocolMock(suspendsCalls: true)` parks each call on a continuation until `resumeSuspendedCalls()`. Every repository Mock that a view model test uses has this, except `UpdateCheckRepositoryProtocolMock`: `UpdateAvailableViewModel` has no state while a check is pending. `PicsNetworkServiceProtocolMock` has it too, so a repository test can change the session address while a fetch is in flight, and so does `UpdateCheckNetworkServiceProtocolMock`, so `UpdateCheckRepositoryTests` can start several checks while the first is in flight, and `CharmsNetworkServiceProtocolMock`, so `CharmsRepositoryTests+Artwork.swift` can ask for artwork whose request is in flight.
- **Acting during a call:** `WeblogNetworkServiceProtocolMock` takes a `whileFetchingEntries` closure that runs inside `fetchWeblogEntries(for:)`. `WeblogRepositoryTests` uses it to change the session address mid-fetch.
- **Controlling generated values:** `OAuthStateGeneratorProtocolMock` returns a fixed `state`, and `AuthNetworkServiceProtocolMock(buildsAuthorizationURL: false)` makes `authorizationURL(state:)` return `nil`, so `AuthRepositoryTests` can check each callback rule of [ADR-020](ADR-020-oauth-callback-validation.md).
- **Standing in for a layer factory:** only the environment tests of UpdateCheck and Charms use factory Mocks. `UpdateCheckNetworkServiceFactoryProtocolMock` returns the network service Mock it was given and records a `Call` for each `makeUpdateCheckNetworkService(networkClient:)`, so `UpdateCheckEnvironmentTests` can hand the environment a network service Mock and check that the environment asked for the service once. `CharmsNetworkServiceFactoryProtocolMock` does the same for `CharmsEnvironmentTests`. `CharmsPersistenceServiceFactoryProtocolMock` only returns the in-memory persistence service it was given, because `CharmsEnvironment` asks its factory for one on disk.

```swift
final class PURLsNetworkServiceProtocolMock: PURLsNetworkServiceProtocol {

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchPURLs
        case addPURL
        case deletePURL
    }

    enum Call: Equatable {

        case fetchPURLs(address: String)
        case addPURL(address: String, name: String, url: String)
        case deletePURL(address: String, name: String)

        var method: Method {
            // ...
        }
    }

    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])
    private let purls = AsyncStream<FetchedPURLs>.makeStream()

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // ...

    func emit(
        _ fetched: FetchedPURLs
    ) {
        purls.continuation.yield(fetched)
    }
}
```

### What Each Layer's Tests Use

| Under test | Built with | Doubles |
|---|---|---|
| Network service | `PURLsNetworkServiceFactory().makePURLsNetworkService(networkClient:)` | `NetworkClientProtocolMock` returning canned JSON per method and path |
| Persistence service | `PURLsPersistenceServiceFactory().makePURLsPersistenceService(inMemory: true, authSessionService:)` | `AuthSessionServiceProtocolMock` |
| Repository | `PURLsRepositoryFactory().makePURLsRepository(...)` with a real in-memory persistence service | `PURLsNetworkServiceProtocolMock`, `AuthSessionServiceProtocolMock`, `SessionServiceProtocolMock` |
| View models | Their initialisers | `PURLsRepositoryProtocolMock`, `SessionServiceProtocolMock`, `AuthSessionServiceProtocolMock`, `ClipboardServiceProtocolMock` |
| Feature environment (UpdateCheck) | `UpdateCheckEnvironment(networkServiceFactory:repositoryFactory:networkClient:currentVersion:)` with the real `UpdateCheckRepositoryFactory` | `UpdateCheckNetworkServiceFactoryProtocolMock`, `UpdateCheckNetworkServiceProtocolMock`, `NetworkClientProtocolMock` |
| Feature environment (Charms) | The `CharmsEnvironment` initialiser that takes the layer factories, with the real `CharmsRepositoryFactory` and a real in-memory persistence service | `CharmsNetworkServiceFactoryProtocolMock`, `CharmsPersistenceServiceFactoryProtocolMock`, `CharmsNetworkServiceProtocolMock`, and the four shared Mocks |

Real actors are always built through their public factories, the same way the feature environment builds them, never by naming the internal implementation. Three suites break this rule. In each, the public factory hard-codes something the test has to replace, and the suite reaches the internal type through `@testable import`:

- `PicsAltTextServiceTests` builds `UnavailablePicsAltTextService()` in two tests. `PicsAltTextServiceFactory` picks between `PicsAltTextService` and `UnavailablePicsAltTextService` by OS availability, so it cannot produce the unavailable service on a machine that supports the model.
- `SessionServiceTests`, which predates this ADR, builds the internal `SessionService` actor. It passes archivers backed by an `InMemoryFileManager`, because `SessionServiceFactory.makeSessionService()` creates archivers on the real file system.
- `ShortcutsServiceTests`, which predates this ADR, builds the internal `ShortcutsService(notificationCenter:)` with a notification centre Mock. `ShortcutsServiceFactory.makeShortcutsService()` passes `NotificationCenter.default`.

Persistence is always in memory, and tests assert on the stored models by fetching from the container's `mainContext`. The exception is a schema change ([ADR-006](ADR-006-swift-data-over-core-data.md)). `WordwrapEntryTests`, `WeblogTagTests` and `PicsPersistenceServiceTests+Migration.swift` write a store in the old shape to a temporary file, using nested copies of the old `@Model`s, and open it with a `ModelContainer` and a `ModelConfiguration(url:)` of their own, without going through the factory. Each removes its files when it finishes.

The Auth and AccountUpdate persistence services keep no SwiftData store: they write through the auth session and session services. Their repository tests therefore use `AuthPersistenceServiceProtocolMock` and `AccountUpdatePersistenceServiceProtocolMock`, and their persistence service tests check what was written to the session Mocks. `AccountUpdateServiceTests` builds the whole AccountUpdate stack through `AccountUpdateAppFactory(...).makeAccountUpdateService()`, with only `NetworkClientProtocolMock` and the session Mocks below it.

The editor view model tests in Webpage, Now and Weblog need a refetch that fails after a publish that succeeds. These repositories refetch inside the mutation, and their repository Mocks take only `shouldFail`, which would fail the publish too. So three tests build the real repository through its factory, with in-memory persistence and a network service Mock that has `failingMethods: [.fetchWebpage]`, `[.fetchNowPage]` or `[.fetchWeblogEntries]`:

- `It should dismiss when the refetch fails after a successful publish` in `WebpageTests`
- `It should dismiss when the refetch fails after a successful update` in `NowTests`
- `It should dismiss when the refetch fails after a successful publish` in `WeblogTests`

These are the only view model tests that use a real repository. In Pics and Status the view model refetches by itself, so `PicsRepositoryProtocolMock(failingMethods: [.fetchAddressPictures])` and `StatusRepositoryProtocolMock(failingMethods: [.fetchStatuses])` are enough. `fetchAddressPictures(address:)` is the `Call` the Pics Mock records for `fetchPictures(for:)`, so a test can check which address was refetched.

A submitting view model ([ADR-005](ADR-005-adoption-of-swift-observation-framework.md)) has two tests for a repeated submit, in the same shape in every feature except one variant noted below:

- **While in flight:** a repository Mock with `suspendsCalls: true` that fails the mutation (`shouldFail: true`, or `failingMethods` with the mutation). The test submits, waits for the first call, submits again and resumes. It then submits a third time with new input and expects exactly two calls: the first and the retry after the failure. `It should ignore a second submit while the entry is being published` in `WeblogTests` is one.
- **After success:** a plain repository Mock. The test submits, waits for `shouldDismiss`, submits again and expects the Mock to hold one call. Every suite also reads `isSubmitting` right after the second submit and expects it to be `false`. `It should ignore a submit after the entry has been published` is one. Wordwrap's two tests (`It should ignore a submit once the entry has been created` and `It should ignore a submit once the entry has been updated`) work differently. A second view model shares the same Mock and submits after the ignored submit. The test waits for it to dismiss and expects two calls: the first view model's and the second's. The second call shows that nothing came in between.

`WeblogRepositoryTests` fills the in-memory store through the persistence service before it builds the repository (`makeRepository(networkService:authSessionService:sessionService:seeding:)`). Its repository stores the fetched entries before `fetchEntries()` returns, so these tests wait only for the repository to be released.

When the same guard or error path applies to every operation of a type, the test is parameterised over an `Operation` enum with one case per operation and an `expectedCall` for the `Call` the operation should record: `@Test(arguments: Operation.allCases)` in `PURLsRepositoryTests`, `PastebinRepositoryTests`, `CharmsRepositoryTests`, `CharmsNetworkServiceTests`, `WeblogRepositoryTests`, `WeblogNetworkServiceTests`, `PicsNetworkServiceTests` and `AccountUpdateNetworkServiceTests`, and `Operation.mutations` for the create, update and delete cases in `WeblogRepositoryTests+Mutations.swift`. The suites run the operation in different ways. The PURLs, Pastebin, Charms and Pics enums have a `perform(on:)` method, and `WeblogRepositoryTests`, `WeblogNetworkServiceTests` and `AccountUpdateNetworkServiceTests` have a `perform(_:on:)` builder. The network service enums give the failing request instead of an `expectedCall`: an `endpoint` in Weblog, Charms, Pics and AccountUpdate.

### Waiting for Asynchronous Work

Each feature package test target that waits for asynchronous work has a `Wait.swift` with one `@MainActor` helper that polls a condition every millisecond and records an issue at the caller's location if the condition is not met within the timeout (five seconds by default). It returns instead of throwing, so the assertions after it still run and report. The three Auth test targets, `StatusNetworkServiceTests` and `DesignSystemTests` await everything directly and have no `Wait.swift`.

```swift
@MainActor
func wait(
    timeout: Duration = .seconds(5),
    sourceLocation: SourceLocation = #_sourceLocation,
    until condition: @MainActor () -> Bool
) async {
    let deadline = ContinuousClock.now.advanced(by: timeout)

    while !condition() {
        guard ContinuousClock.now < deadline else {
            Issue.record(
                "Timed out after \(timeout) waiting for the condition",
                sourceLocation: sourceLocation
            )
            return
        }

        try? await Task.sleep(for: .milliseconds(1))
    }
}
```

The condition is something observable: a recorded call, a view model property, the rows in the store, or a released `weak` reference. When a test needs to know that the code under test has *seen* an event that leaves no trace (a stream value it is expected to ignore), the Mock counts how often a property was read and the test waits on the counter: `AuthSessionServiceProtocolMock.isLoggedInReadCount`.

```swift
networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog"]))
networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog"]))
await wait { authSessionService.isLoggedInReadCount >= 2 }
```

The logged-out skip tests in the `+Stream.swift` files of `PURLsRepositoryTests`, `WebpageRepositoryTests`, `NowRepositoryTests`, `PastebinRepositoryTests` and `WordwrapRepositoryTests` all do this: they emit twice and wait for two reads. `CharmsRepositoryTests+Stream.swift` emits three values and waits for three reads. The stream repositories no longer read the session address ([ADR-013](ADR-013-repository-caching-and-streaming-patterns.md)), so there is no no-address skip test. Instead, each of these suites checks that a list is stored under its fetched address even when the session has no address, or in Charms after the session moved to another address.

When the code under test subscribes to a stream from a task it starts on its own, a test must wait for the subscription before it sends an event or changes a value the stream carries. Otherwise the event is lost, or, because the session and auth session Mocks replay the current value to each new observer, the observer starts from the changed value and the test never sees the change happen. Each Mock counts its observers, and the test waits for the count before it acts. `AuthSessionServiceProtocolMock.logoutObserverCount` counts the calls to `observeLogoutEvents()`, and `PURLsPersistenceServiceTests` waits for it before calling `logOut()`:

```swift
await wait { authSessionService.logoutObserverCount == 1 }

authSessionService.logOut()
```

The other counters work the same way: `addressObserverCount`, `sessionObserverCount` and `accountObserverCount` on `SessionServiceProtocolMock`, and `loginStateObserverCount` on `AuthSessionServiceProtocolMock`. Each `<x>ObserverCount` counts the streams ever created and never goes down. Beside them, `activeAccountObserverCount` and `activeAddressObserverCount` on `SessionServiceProtocolMock` and `activeLoginStateObserverCount` on `AuthSessionServiceProtocolMock` count the streams that have not ended, and go down when a stream ends, so a test can also wait for a released object to stop observing. `AccountTests` and `SidebarTests` wait on them for their view models, and `AccountUpdateRepositoryTests` and `AccountUpdateServiceTests` wait for `activeLoginStateObserverCount == 0` after the repository or service is released.

### Test Style

- Swift Testing (`import Testing`, `@Test`, `#expect`), not XCTest. A test type is a `struct`, marked `@MainActor` when it touches view models or a `ModelContainer`'s `mainContext`.
- Test names are raw identifiers that read as a sentence: ``func `It should fetch the PURLs of the current address`()``. Files wrap the type in `// swiftlint:disable identifier_name` / `// swiftlint:enable identifier_name`.
- Bodies are split with `// Given`, `// When` and `// Then`.
- Every `#expect` carries a message saying what should be true.
- Varying inputs use `@Test(arguments:)` instead of copied tests.
- A defect in production code that a test confirms but the same change does not fix is marked, not hidden: the failing `#expect` goes inside `withKnownIssue("...")` with a message naming the defect, next to a check that shows what actually happens. When the defect is fixed, the known issue starts failing and the wrapper is removed. No test uses it at the time of writing. The last one, for `WordwrapEntry.updated` reading back as zero, went away when the property became `updatedAt`.
- Builders for the type under test and its inputs are private, under `// MARK: - Private`: either `private func`s at the end of the test struct, as in the view model, network service and persistence service tests, or a `private extension` on the test type, as in `WeblogNetworkServiceTests`. `PURLsNetworkServiceTests`, `WebpageNetworkServiceTests`, `NowNetworkServiceTests`, `PicsNetworkServiceTests`, `AccountUpdateNetworkServiceTests` and `UpdateCheckNetworkServiceTests` put their endpoint builders in a `private extension NetworkClientProtocolMock.Endpoint`, under its own `// MARK: - Private` after the test struct, so a test writes `.fetch("alice")`. `CharmsNetworkServiceTests`, a split suite, declares static constants such as `.catalogue` in an internal extension of the same type. The other network service suites do not: `AuthNetworkServiceTests`, `StatusNetworkServiceTests`, `PastebinNetworkServiceTests` and `WeblogNetworkServiceTests` write endpoints such as `.init(method: .get, path: "/oauth")` inline, and `WordwrapNetworkServiceTests` declares static `Endpoint` constants such as `entriesEndpoint` inside the test struct. Builders for the type under test give their dependencies default arguments for the common case, so a test passes only what it varies: `makeViewModel(repository:clipboardService:)` in `PURLsListViewModelTests` defaults both. Input builders such as `makePURLResponse(name:)` take only what varies. A suite split across files is the exception: its builders are internal, as described under Targets and Files.

**Consequences:**

### Positive

- **Behaviour is visible:** Call-recording Mocks let view model and repository tests assert what was asked of the layer below, not only what came out.
- **Real wiring is covered:** Building actors through their public factories exercises the same initialisers and observation tasks the app runs.
- **No timing guesses:** Polling a condition finishes as soon as the work is done and fails with a located issue instead of hanging or flaking on a slow machine.
- **Copyable:** Most feature packages have the same shape of repository, network and persistence services and view models, so the PURLs files map closely onto them. Packages that differ (Pics with `PicsAltTextService`, AccountUpdate with `AccountUpdateService` and no feature UI target, Auth and Status with one test target per layer) need adapting.

### Negative

- **Duplicated helper:** `Wait.swift` is copied in each test target that waits. The Mocks that several targets use are shared instead ([ADR-022](ADR-022-shared-test-doubles-in-test-support-targets.md)).
- **Mocks follow the protocols:** A protocol change means updating its Mock: once in its TestSupport target for a shared Mock, or in the one `Stubs/` folder that holds it.
- **Two kinds of double:** Contributors have to know when to reach for a Mother and when for a Mock.

### Neutral

- **Polling cost:** A one-millisecond poll is cheap but not free; the timeout only matters when a test is already failing.

**Related Decisions:**

- [ADR-011: Actor Isolation for Repository and Service Concurrency](ADR-011-actor-isolation-for-repository-concurrency.md) - Why tests wait instead of awaiting directly
- [ADR-013: Repository Caching and Streaming Patterns](ADR-013-repository-caching-and-streaming-patterns.md) - The stream-to-SwiftData flow repository tests drive
- [ADR-016: SwiftUI Previews with Mother Objects](ADR-016-swiftui-previews-with-mother-objects.md) - Mothers are for previews; tests use Mocks
- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - Its package layout shows `Fixtures/` for previews and `Stubs/` for tests
- [ADR-009: Protocol-First Repository and Service Boundaries](ADR-009-protocol-first-repository-and-service-boundaries.md) - Mocks implement the public protocols
- [ADR-006: Swift Data over Core Data](ADR-006-swift-data-over-core-data.md) - The schema change rule behind the on-disk migration tests
- [ADR-020: Accept Only the OAuth Callback of a Login the App Started](ADR-020-oauth-callback-validation.md) - The callback rules `AuthRepositoryTests` covers
- [ADR-022: Shared Test Doubles in TestSupport Targets](ADR-022-shared-test-doubles-in-test-support-targets.md) - Where the Mocks that several test targets use live

**Conflicts with Accepted ADRs:**

This ADR contradicted the accepted decisions that Mothers serve both previews and unit tests. With this ADR accepted, those ADRs were changed as follows:

- **ADR-016** frames the Mother Object pattern as the source of fixtures for previews *and* tests throughout: the Context ("Be reusable across previews and tests"), the Decision ("fixtures used in SwiftUI Previews and unit tests"), the Benefits ("Same fixtures used in previews and tests", "Uniform test data across features"), the Positive consequences ("Same code for previews and tests"), the "Integration with Testing" section ("Unit tests use the same Mothers") and the Notes. That framing is now previews only, and the "Integration with Testing" section points here.
- **ADR-003**, in the Package Structure Pattern: the `Fixtures/` comment "Mother Objects for previews and tests" is now previews only, and `Tests/` shows the `Stubs/` folder.
- **ADR-009**, under Integration with Architecture: "Previews and tests: Mother Objects return fakes that conform to the protocols" is split into Mothers for previews and Mocks for tests.

**Notes:**

`PURLsTests` is the pilot; the other feature packages are expected to follow it. `WebpageTests`, `NowTests`, `WeblogTests` and `PastebinTests` have since followed it, with the variations recorded above, such as split suites and `Operation`-parameterised tests in Weblog and Pastebin and a Weblog repository with no stream. PURLs itself later moved to method-and-path keys and `failingMethods`. `PicsTests`, `WordwrapTests`, the Status test targets and the Auth test targets have since moved to the same Mocks and factories, and those that wait (`PicsTests`, `WordwrapTests`, `StatusPersistenceServiceTests`, `StatusRepositoryTests` and `StatusTests`) to the same `wait` helper; the fixed sleeps in `WordwrapRepositoryTests` and the private polling helper in `UploadViewModelTests` are gone. At the time of writing, some older tests still build their dependencies from Mothers: the alt text tests in `UploadViewModelTests` (`PicsAltTextServiceMother`), two tests in `CreateEntryViewModelTests` and one in `WordwrapAppViewModelTests` (`WordwrapRepositoryMother`, `AuthSessionServiceMother`), one test in `EntriesListViewModelTests` (`EntriesListViewModelMother`) and `AuthSessionServiceTests` (`KeychainStoreMother`). `PicsTests` also takes image data from `DataMother`. Auth and Status still split their tests into one target per layer: `AuthNetworkServiceTests`, `AuthPersistenceServiceTests` and `AuthRepositoryTests`, and `StatusNetworkServiceTests`, `StatusPersistenceServiceTests` and `StatusRepositoryTests`, with `StatusTests` for the Status view models and `StatusQuoteTests`. Only `AuthRepositoryTests`, `StatusRepositoryTests` and `StatusTests` have a `Stubs/` folder; the others take all their Mocks from TestSupport products.

`AccountUpdateTests`, `AccountTests`, `SidebarTests` and `DesignSystemTests` now hold tests too. `AccountUpdateTests` covers the network service, persistence service, repository and `AccountUpdateService` in one target. `AccountTests` and `SidebarTests` test their view models against session Mocks, `SidebarTests` also tests `SidebarItem`, and `DesignSystemTests` tests `ComposerTagsViewModel`, `EmojiPickerViewModel` and the charm artwork parser, which need no doubles.

`UpdateCheckTests` covers the network service, repository, view model and environment of UpdateCheck in one target, and its repository tests check the version comparison through `checkForUpdate()`, because `ReleaseVersion` is internal. `UpdateCheckEnvironmentTests` and `CharmsEnvironmentTests` are the only environment suites. `UpdateCheckEnvironmentTests` builds `UpdateCheckEnvironment` through the initializer that takes the layer factories, makes two view models from `viewModelFactory`, runs both checks, and expects one fetch and one call to the factory Mock. That guards the `.static` registration of the repository, which keeps the update check to one per launch ([ADR-021](ADR-021-launch-time-update-check-against-github-releases.md)). `CharmsEnvironmentTests` guards the `.static` Charms repository the same way: two view models ask for the same artwork, and it expects one request and one call to the network service factory Mock ([ADR-013](ADR-013-repository-caching-and-streaming-patterns.md)). `GitHubAPITests` tests `GitHubAPIFactory` and `ReleasesRequestFactory`, as `OMGAPITests` does for its factories, and decodes a sample GitHub payload into `LatestReleaseResponse`. It uses no doubles.

Four pieces have no seam a test can control and are left untested:

- The 30-second refetch in `StatusRepository` and the one-hour refetch in `AccountUpdateRepository`. Each builds its own `AsyncTimerSequence` on the continuous clock.
- The available path of `PicsAltTextService`, which calls `SystemLanguageModel.default` directly. `PicsAltTextServiceTests` covers only the factory and the unavailable service.
- The failure to load the emoji list in `EmojiPickerViewModel`, which reads `Emojis.json` from `Bundle.designSystem` in a private static method and drops the error with `try?`.
