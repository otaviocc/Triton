# ADR-020: Accept Only the OAuth Callback of a Login the App Started

**Status:** Proposed

**Date:** 2026-12-20

**Context:**

Signing in uses the omg.lol OAuth authorization-code flow. The app opens the authorize URL in the browser, and omg.lol redirects back to `<scheme>://authenticate?code=…`, where the scheme comes from `OMGLOL_REDIRECT_URI` ([ADR-018](ADR-018-per-machine-signing-via-xcconfig.md)). `LoginView` receives that URL through `.onOpenURL` and passes it to `LoginViewModel.handleDeeplinkURL(_:)`. The view model calls `AuthRepository.handleDeepLinkURL(_:)` with `try?`, and the repository exchanges the code for an access token and stores it.

The repository used to exchange the `code` of any URL it was given. The authorize URL carried no `state`, so the app could not tell its own callback from a URL that another app or a web page opened. That URL could replay an old callback, or sign the user in to an account they did not choose. The login view model also built the authorize URL itself, from `AuthRequestFactory`, so nothing recorded that a login had started.

**Decision:**

`AuthRepository` owns the whole login attempt and accepts a callback only if it belongs to the attempt in progress.

1. **Starting a login:** `LoginViewModel.makeCodeRequestURL()` calls `AuthRepositoryProtocol.makeAuthorizationURL()`. The repository asks its `OAuthStateGeneratorProtocol` for a new `state` (32 random bytes, base64url without padding, from `SecureOAuthStateGenerator`), builds the URL through `AuthNetworkServiceProtocol.authorizationURL(state:)`, which adds `state` to the query, and keeps the value as the pending state. A new login replaces the previous pending state. If the URL cannot be built, the method returns `nil` and stores nothing, so the state it generated is never accepted.
2. **Checking a callback:** `handleDeepLinkURL(_:)` checks, in this order, and throws the matching `AuthCallbackError` at the first failure:
   - the scheme matches `OAuthClientConfiguration.redirectScheme`, ignoring case (`invalidScheme`, also when no scheme is configured),
   - the host is `authenticate`, ignoring case (`invalidHost`),
   - a login is pending (`noPendingLogin`),
   - `state` is present and non-empty (`missingState`),
   - `state` equals the pending state, compared in constant time (`stateMismatch`),
   - `code` is present and non-empty (`missingCode`).
3. **One callback per login:** The pending state is cleared once a callback's `state` matches, before the code is checked or exchanged. A replayed callback then fails with `noPendingLogin`. A callback with the wrong scheme, host or state leaves the pending login in place, so the real callback can still arrive.
4. **Errors:** `AuthCallbackError` is a public, `Equatable` enum in `AuthRepository`. A failed token exchange still propagates the network error, and nothing is stored. `LoginViewModel` ignores a rejected callback (`try?`), so the user stays on the login screen.

The redirect scheme reaches the repository through `AuthRepositoryFactory.makeAuthRepository(networkService:persistenceService:redirectScheme:)`, which `AuthEnvironment` calls with `oauthConfiguration.redirectScheme`. The overload that also takes `stateGenerator:` is for tests, which pass `OAuthStateGeneratorProtocolMock` to get a known state.

**Consequences:**

### Positive

- **Only solicited callbacks sign in:** A URL that the app did not ask for, or that answers an older attempt, cannot sign the user in or replace the token.
- **Testable:** Every rejection is a typed error, and the state generator can be replaced, so `AuthRepositoryTests+Rejections.swift` covers each rule without a browser.
- **One owner:** The login attempt lives in the repository actor. The view model no longer touches `AuthRequestFactory`.

### Negative

- **In-memory state:** The pending state lives only in the repository. If the app quits between opening the browser and receiving the callback, the callback is rejected and the user signs in again.
- **Silent rejection:** The login view shows nothing when a callback is rejected.

### Neutral

- **A failed code still ends the attempt:** A callback with the right state but an empty `code` consumes the pending state, so the user starts the login again.

**Related Decisions:**

- [ADR-018: Per-Machine Signing and OAuth Credentials via xcconfig](ADR-018-per-machine-signing-via-xcconfig.md) - Where the redirect URI and its scheme come from
- [ADR-009: Protocol-First Repository and Service Boundaries](ADR-009-protocol-first-repository-and-service-boundaries.md) - `AuthRepositoryProtocol` and `OAuthStateGeneratorProtocol` are the public seams
- [ADR-011: Actor Isolation for Repository and Service Concurrency](ADR-011-actor-isolation-for-repository-concurrency.md) - The pending state is actor-isolated
- [ADR-019: Unit Testing Conventions for Repositories, Services and View Models](ADR-019-unit-testing-conventions.md) - How the rejection tests are built

**Notes:**

The checks follow the `state` parameter of RFC 6749, section 10.12. PKCE is not used.
