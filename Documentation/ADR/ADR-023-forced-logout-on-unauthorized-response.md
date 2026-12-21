# ADR-023: Forced Logout on an Unauthorized omg.lol Response

**Status:** Accepted

**Date:** 2026-12-21

**Context:**

When the user revokes the app's access on omg.lol, the stored access token stops working and every omg.lol request fails with HTTP 401. Nothing in the app reacted to that: the token stayed in the keychain, `AuthSessionService` still reported the user as logged in, the SwiftData stores kept the old account's data, and each screen showed its own network error.

The app needed one place that sees every omg.lol response. A MicroClient response interceptor cannot be that place: in MicroClient 0.0.28, `NetworkClient` throws `NetworkClientError.unacceptableStatusCode` for a non-2xx status before the response interceptors run, so an interceptor never sees a 401. The shared omg.lol client was already wrapped in a `NetworkClientProtocol` decorator, `ActivityTrackingNetworkClient` ([ADR-007](ADR-007-microclient-for-http-communication.md)), which every feature receives through the container ([ADR-008](ADR-008-microcontainer-for-dependency-injection.md)).

A 401 can also arrive late. A request sent with the old token can fail after the user has logged out and in again, and it must not end the new session.

**Decision:**

Any 401 from omg.lol to a request sent with the current access token logs the user out, silently, through the normal logout path.

1. **The decorator:** `UnauthorizedResponseNetworkClient`, a public struct in OMGAPI, conforms to `NetworkClientProtocol` and wraps another client. It takes a `tokenProvider` and an `onUnauthorized` closure. Before each request it reads the token; if the request throws `NetworkClientError.unacceptableStatusCode` with status 401 and a token was read, it calls `onUnauthorized(token)`. It always rethrows the original error, so the network service, repository and view model see the failure as before.
2. **Compare-and-clear:** `AuthSessionServiceProtocol.invalidateAccessToken(_:)` logs out only when the token it is given is still the current one, by calling `setAccessToken(nil)`. A 401 for a stale token, or one that arrives while logged out, changes nothing.
3. **The normal logout path:** `setAccessToken(nil)` clears the keychain, emits `false` to login state observers and a logout event, so each SwiftData PersistenceService clears its store ([ADR-013](ADR-013-repository-caching-and-streaming-patterns.md)), `AccountUpdatePersistenceService` calls `sessionService.clearSession()` to clear the stored account and selected address, and the view models that observe login state (`AuthAppViewModel`, `SidebarViewModel`, `StatusAppViewModel`) switch to their logged-out state, as on any other logout.
4. **Silent:** The app shows no alert or message for a forced logout.
5. **Composition in the app target:** The decorators are composed once, where `TritonEnvironment` registers the static `NetworkClientProtocol`, through the `NetworkClientProtocol` extension method OMGAPI declares beside each decorator, which wraps the receiver and returns the decorator; the last call is outermost: `<OMGAPIFactory client>.reportingUnauthorizedResponses(tokenProvider: ..., onUnauthorized: ...).trackingActivity(in: ...)`. The app target is the only place that knows both OMGAPI and `AuthSessionServiceProtocol`, so the decorator takes closures instead of depending on AuthSession. Features keep receiving one `any NetworkClientProtocol` and do not know which decorators it has. A new cross-cutting behaviour for every omg.lol request is another decorator, with its own extension method, added to this chain, not a change in the features.
6. **omg.lol only:** The GitHub client from `GitHubAPIFactory` is unauthenticated and is not wrapped ([ADR-021](ADR-021-launch-time-update-check-against-github-releases.md)).

**Consequences:**

### Positive

- **No zombie session:** A revoked token logs the user out on the first failed request, and the old account's cached data is removed.
- **One place:** No feature handles 401 itself; the rule applies to every omg.lol request, present and future.
- **Safe against late responses:** Compare-and-clear means an in-flight request from an earlier session cannot log out a newer one.
- **Testable without a server:** `UnauthorizedResponseNetworkClientTests` drives the decorator with a stub client, and `AuthSessionServiceTests` covers the current, stale and logged-out cases of `invalidateAccessToken(_:)`.

### Negative

- **Any 401 counts:** omg.lol answering 401 to the current token for a reason other than revocation also logs the user out.
- **Silent:** The user finds themselves logged out with no explanation of why.
- **The token is read twice:** `BearerAuthorizationInterceptor` and the decorator each read the token through their own provider. If the token changes between the two reads, the decorator may hold a different token than the request carried; compare-and-clear then makes the 401 a no-op instead of a wrong logout.

### Neutral

- **Errors still propagate:** The request that got the 401 still throws, so the screen that sent it may show its error as the app switches to its logged-out state.
- **Order of decorators:** `ActivityTrackingNetworkClient` is outermost, its `trackingActivity(in:)` the last call in the chain, so the activity bar counts the request until the decorator below it has called `onUnauthorized` and rethrown.

**Related Decisions:**

- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - The app target composes the client; OMGAPI does not depend on AuthSession
- [ADR-007: MicroClient for HTTP Communication](ADR-007-microclient-for-http-communication.md) - The shared omg.lol client and its decorators
- [ADR-008: MicroContainer for Dependency Injection](ADR-008-microcontainer-for-dependency-injection.md) - Where the decorated client is registered
- [ADR-013: Repository Caching and Streaming Patterns](ADR-013-repository-caching-and-streaming-patterns.md) - Stores are cleared on the logout event
- [ADR-020: Accept Only the OAuth Callback of a Login the App Started](ADR-020-oauth-callback-validation.md) - The other end of the session: how a token is accepted

**Notes:**

If a later MicroClient lets response interceptors see non-2xx responses, the 401 check could move into an interceptor configured by `OMGAPIFactory`, but it would still need the token the request was sent with for compare-and-clear.
