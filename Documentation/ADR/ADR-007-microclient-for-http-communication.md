# ADR-007: MicroClient for HTTP Communication

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

When designing the networking layer for the OMG application, I needed to choose an HTTP client library. The options included:

1. **URLSession directly:** Apple's native networking, but requires significant boilerplate
2. **Alamofire:** Popular third-party library with extensive features
3. **MicroClient:** Lightweight Swift-first HTTP client I built on top of URLSession

Key considerations:

- **Simplicity:** Needed clean API for straightforward HTTP requests
- **Modern Swift:** Should work naturally with async/await
- **Type safety:** Compile-time safety for requests and responses
- **Control:** Ability to customize exactly for this application's needs
- **Boilerplate reduction:** Less code than raw URLSession

**Decision:**

I chose to build and use MicroClient as the HTTP communication library for the OMG application. It provides a clean, type-safe API built on top of URLSession without the complexity of larger networking frameworks, tailored specifically to my needs.

**Key Implementation Patterns:**

1. **OMGAPIFactory:** Builds the configured MicroClient `NetworkClient` for the omg.lol API (base URL, coders, logger, interceptors)
2. **Request factories:** One type per feature in the OMGAPI package (`PURLsRequestFactory`, `StatusRequestFactory`, and so on) creates typed `NetworkRequest` values. They are enums, except `AuthRequestFactory`, a struct that holds the OAuth configuration
3. **Request/Response models:** DTOs defined in OMGAPI package
4. **NetworkService layer:** Each feature's NetworkService runs requests through `NetworkClientProtocol`
5. **Async/await:** All network calls use async/await for clean asynchronous code
6. **Interceptors:** `BearerAuthorizationInterceptor` adds the access token, read through a token provider closure
7. **Decorators:** The app wraps the omg.lol client in `NetworkClientProtocol` decorators from OMGAPI, composed in `TritonEnvironment` through their `NetworkClientProtocol` extension methods, the last call outermost: `ActivityTrackingNetworkClient` (`trackingActivity(in:)`), outermost, reports in-flight requests to `NetworkActivityMonitor` for the sidebar's activity bar, and `UnauthorizedResponseNetworkClient` (`reportingUnauthorizedResponses(tokenProvider:onUnauthorized:)`) reports any 401 to a request sent with a token, passing the token it read, and `AuthSessionService.invalidateAccessToken(_:)` logs out only if that token is still current ([ADR-023](ADR-023-forced-logout-on-unauthorized-response.md)). The GitHub client is not wrapped
8. **One API package per remote service:** The GitHub REST API has its own package, GitHubAPI, shaped like OMGAPI: `GitHubAPIFactory` builds an unauthenticated `NetworkClient` for `https://api.github.com` with no interceptors, `ReleasesRequestFactory` creates the requests, and `LatestReleaseResponse` is the DTO. Only `UpdateCheckNetworkService` uses it ([ADR-021](ADR-021-launch-time-update-check-against-github-releases.md))

**Example Usage:**

```swift
// In OMGAPI - a request factory creates typed requests
public enum PURLsRequestFactory {

    public static func makeAllPURLsRequest(
        address: String
    ) -> NetworkRequest<VoidRequest, PURLsResponse> {
        .init(
            path: "/address/\(address)/purls",
            method: .get
        )
    }
}

// In NetworkService - executes requests
actor PURLsNetworkService: PURLsNetworkServiceProtocol {

    private let networkClient: NetworkClientProtocol

    private func fetchPURLs(
        address: String
    ) async throws -> [PURLResponse] {
        let request = PURLsRequestFactory.makeAllPURLsRequest(
            address: address
        )

        let response = try await networkClient.run(
            request
        )

        return response.value.response.purls.map(PURLResponse.init)
    }
}
```

**Consequences:**

### Positive

- **Clean API:** Simpler than raw URLSession, focused on actual needs
- **Type safety:** Request and response types checked at compile time via `NetworkRequest<Request, Response>`
- **Async/await native:** Built for modern Swift concurrency
- **Lightweight:** Minimal dependency footprint
- **Full control:** Can evolve the library alongside the application
- **Tailored design:** API shaped exactly for this application's patterns
- **Flexible:** Can add interceptors for auth, logging, etc.

### Negative

- **Maintenance responsibility:** I maintain the library
- **Documentation:** Need to document patterns for my future reference
- **External use consideration:** Library evolved alongside this specific application

### Neutral

- **Dependency management:** External dependency, but under my control
- **Feature scope:** Only implements features needed by this application

**Integration with Architecture:**

- **OMGAPI package:** Contains OMGAPIFactory, the request factories and all request/response DTOs for the omg.lol API
- **GitHubAPI package:** Contains GitHubAPIFactory, `ReleasesRequestFactory` and `LatestReleaseResponse` for the GitHub REST API
- **NetworkService layer:** Each feature's NetworkService depends on OMGAPI and uses MicroClient. `UpdateCheckNetworkService` depends on GitHubAPI instead
- **Repository coordination:** Repositories consume NetworkService protocols
- **Error handling:** Network errors propagate as thrown errors through the repository to the view model. The exception is the refetch after a mutation the server accepted, which is best-effort and swallows its error (see ADR-013). `UpdateAvailableViewModel` drops a failed update check and shows nothing (see ADR-021). A 401 from omg.lol still propagates, and also logs the user out (see ADR-023). When the server refuses to give a charm with a message meant for the user, `CharmsNetworkService` turns the client's error into `CharmsNetworkServiceError.rejected(message:)`, `CharmsRepository` rethrows it as `CharmsRepositoryError.rejected(message:)`, and `GiveCharmViewModel` shows the message in the window

**Related Decisions:**

- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - MicroClient used in NetworkService layer
- [ADR-004: Migration from Combine to Async/Await](ADR-004-migration-from-combine-to-async-await.md) - MicroClient built with async/await support
- [ADR-012: DTO-Based Data Flow](ADR-012-dto-based-data-flow.md) - Request/response models in OMGAPI
- [ADR-021: Launch-Time Update Check Against GitHub Releases](ADR-021-launch-time-update-check-against-github-releases.md) - The second API package, GitHubAPI
- [ADR-023: Forced Logout on an Unauthorized omg.lol Response](ADR-023-forced-logout-on-unauthorized-response.md) - The 401 decorator on the omg.lol client

**Notes:**

Building MicroClient gave me full control over the networking layer's API design and allowed me to create a library that fits perfectly with the application's architecture and patterns. The `NetworkRequest<Request, Response>` type provides compile-time safety for API calls.
