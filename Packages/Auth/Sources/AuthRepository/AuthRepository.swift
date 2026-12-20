// MIT License
//
// Copyright (c) 2026 Otávio Cordeiro
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import AuthNetworkService
import AuthPersistenceService
import Foundation

/// Errors that can occur during authentication repository operations.
///
/// This enumeration defines the specific error cases that can arise when
/// working with authentication tokens and repository operations.
public enum AuthRepositoryError: Error {

    /// Indicates that no access token is available when one is required.
    ///
    /// This error is thrown when attempting to retrieve an access token
    /// but none has been stored, typically indicating the user is not
    /// authenticated or the token has been removed/expired.
    case missingToken
}

/// A repository protocol for managing authentication flow and token storage.
///
/// This protocol defines the interface for coordinating the complete authentication
/// process, from handling OAuth callbacks through secure token storage. It manages
/// the integration between network-based authentication operations and secure local
/// token persistence.
///
/// The repository handles the OAuth "authorization code" flow where users are redirected
/// to an external authentication provider, then redirected back to the application with
/// an authorization code that must be exchanged for an access token. It also provides
/// secure storage and retrieval of access tokens using the device's Keychain.
///
/// The repository follows the repository pattern, abstracting the complexities of
/// OAuth flows and secure storage to provide a clean interface for authentication
/// management throughout the application.
public protocol AuthRepositoryProtocol: Sendable {

    /// Starts a login attempt and returns the authorization URL to open in the browser.
    ///
    /// Each call issues a new `state` value and makes it the only one a callback is accepted
    /// with, replacing the value of any earlier attempt. The value is held in memory only.
    ///
    /// - Returns: The authorization URL, or `nil` if it cannot be built, in which case no attempt is started.
    func makeAuthorizationURL() async -> URL?

    /// Handles OAuth callback URLs containing authorization codes.
    ///
    /// This method processes deep link URLs that result from OAuth authentication flows.
    /// When users complete authentication with the external provider, they are redirected
    /// back to the application with a URL containing an authorization code. This method:
    ///
    /// 1. Checks that the scheme is the configured redirect scheme and the host is
    ///    `authenticate`, both compared case-insensitively
    /// 2. Checks that a login attempt is pending and that the callback's `state` equals its own
    /// 3. Consumes the pending `state`, so a callback is accepted at most once, then checks
    ///    that the callback has a non-empty `code`
    /// 4. Exchanges the code for an access token via the network service
    /// 5. Securely stores the access token using the persistence service
    ///
    /// Every rejected URL, including one that is not an authentication callback at all, throws
    /// an `AuthCallbackError` before any network call or storage. Only a callback whose `state`
    /// matches consumes the pending attempt; every earlier rejection leaves it in place.
    ///
    /// - Parameter url: The deep link URL containing the OAuth authorization code.
    /// - Throws: `AuthCallbackError` when the URL is rejected, or the network service's error if the exchange fails.
    func handleDeepLinkURL(
        _ url: URL
    ) async throws

    /// Stores an access token securely.
    ///
    /// This method provides a direct way to store an access token, typically used
    /// in scenarios where a token is obtained through means other than the standard
    /// OAuth deep link flow (such as manual token entry or alternative authentication methods).
    ///
    /// The token is stored securely using the same mechanism as tokens obtained
    /// through the OAuth flow, ensuring consistent security practices.
    ///
    /// - Parameter accessToken: The access token to store securely.
    func storeToken(
        accessToken: String
    ) async

    /// Retrieves the currently stored access token.
    ///
    /// This method returns the access token that was previously stored through
    /// authentication flows. The token can be used for authenticated API requests.
    ///
    /// - Returns: The stored access token.
    /// - Throws: `AuthRepositoryError.missingToken` if no token is available.
    func accessToken() async throws -> String

    /// Removes the stored access token and logs out the user.
    ///
    /// This method securely removes the access token from storage, effectively
    /// logging out the user. After calling this method, subsequent calls to
    /// `accessToken()` will throw `AuthRepositoryError.missingToken` until
    /// the user authenticates again.
    ///
    /// This operation also triggers logout events for components that observe
    /// authentication state changes.
    func removeAccessToken() async
}

actor AuthRepository: AuthRepositoryProtocol {

    // MARK: - Properties

    private let networkService: AuthNetworkServiceProtocol
    private let persistenceService: AuthPersistenceServiceProtocol
    private let redirectScheme: String?
    private let stateGenerator: any OAuthStateGeneratorProtocol
    private var pendingState: String?

    // MARK: - Lifecycle

    init(
        networkService: AuthNetworkServiceProtocol,
        persistenceService: AuthPersistenceServiceProtocol,
        redirectScheme: String?,
        stateGenerator: any OAuthStateGeneratorProtocol
    ) {
        self.networkService = networkService
        self.persistenceService = persistenceService
        self.redirectScheme = redirectScheme
        self.stateGenerator = stateGenerator
    }

    // MARK: - Public

    func makeAuthorizationURL() async -> URL? {
        let state = stateGenerator.makeState()

        guard let url = networkService.authorizationURL(state: state) else { return nil }

        pendingState = state

        return url
    }

    func handleDeepLinkURL(
        _ url: URL
    ) async throws {
        let components = URLComponents(
            url: url,
            resolvingAgainstBaseURL: true
        )

        guard let redirectScheme,
              let scheme = components?.scheme,
              scheme.lowercased() == redirectScheme.lowercased()
        else {
            throw AuthCallbackError.invalidScheme
        }

        guard components?.host?.lowercased() == "authenticate" else {
            throw AuthCallbackError.invalidHost
        }

        guard let expectedState = pendingState else {
            throw AuthCallbackError.noPendingLogin
        }

        guard let state = queryValue(named: "state", in: components), !state.isEmpty else {
            throw AuthCallbackError.missingState
        }

        guard constantTimeEquals(state, expectedState) else {
            throw AuthCallbackError.stateMismatch
        }

        pendingState = nil

        guard let code = queryValue(named: "code", in: components), !code.isEmpty else {
            throw AuthCallbackError.missingCode
        }

        let accessToken = try await networkService.accessToken(
            code: code
        )

        await persistenceService.storeAccessToken(
            value: accessToken
        )
    }

    func storeToken(
        accessToken: String
    ) async {
        await persistenceService.storeAccessToken(
            value: accessToken
        )
    }

    func accessToken() async throws -> String {
        guard let accessToken = await persistenceService.fetchAccessToken() else {
            throw AuthRepositoryError.missingToken
        }

        return accessToken
    }

    func removeAccessToken() async {
        await persistenceService.removeAccessToken()
    }

    // MARK: - Private

    private func queryValue(
        named name: String,
        in components: URLComponents?
    ) -> String? {
        components?.queryItems?
            .first { $0.name == name }?
            .value
    }

    private func constantTimeEquals(
        _ lhs: String,
        _ rhs: String
    ) -> Bool {
        let lhsBytes = Array(lhs.utf8)
        let rhsBytes = Array(rhs.utf8)

        guard lhsBytes.count == rhsBytes.count else { return false }

        let difference = zip(lhsBytes, rhsBytes).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) }

        return difference == 0
    }
}
