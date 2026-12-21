# ADR-021: Launch-Time Update Check Against GitHub Releases

**Status:** Accepted

**Date:** 2026-12-20

**Context:**

The app is distributed outside the App Store and updated by hand ([ADR-017](ADR-017-direct-distribution-outside-app-store.md)), so users only learn about a new release if they go and look. I wanted the app to tell them, without building an updater:

1. Check GitHub Releases for a version newer than the running one
2. Check once, when the app launches, and not again until the next launch
3. Use the same networking patterns as the rest of the app (MicroClient, a network service, a repository)
4. Unit test the network service, the repository, the view model and the network code

Two accepted decisions did not fit. [ADR-007](ADR-007-microclient-for-http-communication.md) and [ADR-012](ADR-012-dto-based-data-flow.md) assume one remote API, omg.lol, behind the OMGAPI package. [ADR-013](ADR-013-repository-caching-and-streaming-patterns.md) says every repository writes what it fetches into SwiftData and views read only from SwiftData. The latest release is not user content, does not belong to an address, and is only useful while the app is running, so storing it would add a persistence service, a model and a logout cleanup for nothing.

**Decision:**

I added two packages: GitHubAPI, an infrastructure package for the GitHub REST API, and UpdateCheck, a feature package that uses it. The UpdateCheck repository returns its result instead of caching it.

### 1. One API package per remote service

GitHubAPI is shaped like OMGAPI and depends only on MicroClient:

- `GitHubAPIFactory` (behind `GitHubAPIFactoryProtocol`) builds an unauthenticated `NetworkClient` for `https://api.github.com`, with no interceptors
- `ReleasesRequestFactory.makeLatestReleaseRequest(owner:repository:)` creates a GET for `/repos/{owner}/{repository}/releases/latest`, which GitHub answers with the latest release that is neither a draft nor a prerelease
- `LatestReleaseResponse` is the `Decodable, Sendable` DTO, with `tagName`, `name` and `htmlURL`

A future remote service gets its own `<Service>API` package in the same way. An API package depends on no feature and on no other API package, and only NetworkService targets use its response types.

### 2. The UpdateCheck package

UpdateCheck has three targets, `UpdateCheck`, `UpdateCheckRepository` and `UpdateCheckNetworkService`, and no PersistenceService.

- `UpdateCheckNetworkService` asks for the latest release of `otaviocc/Triton` and maps the DTO to its own `ReleaseResponse` (the tag and the release page URL)
- `UpdateCheckRepository` compares the tag with the running version and returns an `AvailableUpdate` (version without a leading `v`, and the release page URL), or `nil` when the app is up to date
- `UpdateAvailableViewModel` holds the result, and `UpdateAvailableView` shows a `Link` to the release page, or nothing

The app target reads the running version with `Bundle.main.shortVersion` (`CFBundleShortVersionString`, or an empty string) and passes it, with a client from `GitHubAPIFactory`, to `UpdateCheckAppFactory(networkClient:currentVersion:)` in `TritonEnvironment`.

### 3. The repository returns its result

`UpdateCheckRepositoryProtocol.checkForUpdate() async throws -> AvailableUpdate?` returns what it found. Nothing is written to SwiftData and nothing is kept across launches.

- **Once per launch:** the first call stores the check in a `Task`, and every later or concurrent call awaits that same task. A failed check is not retried in the same launch: later calls get the same error. The repository is registered `.static` in `UpdateCheckEnvironment`, and `UpdateCheckAppFactory` is registered `.static` in `TritonEnvironment`, so there is one check per process however often the view is built. `UpdateCheckEnvironmentTests` enforces the repository registration: two view models from the same environment cause one fetch
- **When it runs:** `UpdateAvailableView` calls the view model from `.task`, so the check starts when the sidebar first appears, at launch
- **Failures are silent:** the view model drops the error with `try?` and shows nothing
- **Version comparison:** `ReleaseVersion` accepts an optional leading `v` followed by dot-separated whole numbers, and treats missing components as zero (`1.9` equals `1.9.0`). A version it cannot read, such as `2.0.0-beta`, `nightly` or an empty string, on either side, means no update is shown

This exception covers data that is not user content, does not belong to an address, and does not need to survive a relaunch or be readable offline. Anything else a repository fetches still goes through SwiftData as [ADR-013](ADR-013-repository-caching-and-streaming-patterns.md) describes.

### 4. Where the notice appears

On macOS, `TritonScene` puts `UpdateCheckAppFactory.makeAppView()` in the sidebar's bottom inset, above the network activity bar, inside `#if os(macOS)`. UpdateCheck has no route and no `DetailView` entry. The notice only links to the release page in the browser. The app does not download or install anything.

**Consequences:**

### Positive

- **Users hear about releases:** A newer release shows up in the sidebar the first time the app launches after it is published
- **No new dependency:** The check uses MicroClient and MicroContainer like every other feature, with no updater framework
- **No credentials:** The GitHub endpoint needs no token, so nothing is added to `Config/Triton.xcconfig`
- **Testable:** Each layer is behind a protocol and built through a factory, so `UpdateCheckTests` and `GitHubAPITests` follow [ADR-019](ADR-019-unit-testing-conventions.md)

### Negative

- **An exception to the caching pattern:** Contributors have to know that UpdateCheck returns its result while every omg.lol repository caches
- **No retry:** If the app launches offline or GitHub fails, there is no notice until the next launch
- **Tag format matters:** A release tag that is not plain numbers (with an optional `v`) never produces a notice
- **Unauthenticated rate limit:** GitHub allows 60 unauthenticated requests per hour per IP address. One request per launch stays well under it
- **One request to GitHub on every launch:** The user's IP address reaches GitHub each time the app starts

### Neutral

- **No dismissal:** The notice cannot be dismissed or snoozed. It goes away when the user installs the release and relaunches
- **macOS only:** iOS builds register the factory but never show the notice

**Related Decisions:**

- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - UpdateCheck as a feature package without a persistence layer
- [ADR-007: MicroClient for HTTP Communication](ADR-007-microclient-for-http-communication.md) - GitHubAPI follows the OMGAPI pattern
- [ADR-010: AppFactory Pattern for Feature Integration](ADR-010-appfactory-pattern-for-feature-integration.md) - `UpdateCheckAppFactory` and where `TritonScene` shows it
- [ADR-012: DTO-Based Data Flow](ADR-012-dto-based-data-flow.md) - The DTO and response model mapping, which stops at the repository here
- [ADR-013: Repository Caching and Streaming Patterns](ADR-013-repository-caching-and-streaming-patterns.md) - The caching pattern this repository does not follow
- [ADR-017: Direct Distribution Outside App Store](ADR-017-direct-distribution-outside-app-store.md) - Updates stay manual
- [ADR-019: Unit Testing Conventions for Repositories, Services and View Models](ADR-019-unit-testing-conventions.md) - How the UpdateCheck and GitHubAPI tests are built

**Notes:**

Triton's tags have no `v` prefix (`1.8.0`). The comparison accepts one anyway, in case the tag format changes.

The GitHub client is not wrapped in `ActivityTrackingNetworkClient`, so the launch check does not show in the network activity bar.
