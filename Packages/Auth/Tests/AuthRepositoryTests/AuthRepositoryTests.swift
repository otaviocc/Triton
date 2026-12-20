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

// swiftlint:disable identifier_name

import AuthRepository
import Foundation
import Testing

struct AuthRepositoryTests {

    @Test(arguments: [
        "omg://authenticate?code=auth-code&state=issued-state",
        "omg://authenticate/callback?state=issued-state&code=auth-code",
        "omg://authenticate?code=auth-code&code=other-code&state=issued-state"
    ])
    func `It should exchange the first code of the pending login's callback, store the token and clear the login`(
        url: String
    ) async throws {
        // Given
        let url = try #require(URL(string: url))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )
        _ = await repository.makeAuthorizationURL()

        // When
        try await repository.handleDeepLinkURL(url)

        // Then
        #expect(
            networkService.calls == [
                .authorizationURL(state: "issued-state"),
                .accessToken(code: "auth-code")
            ],
            "It should exchange the first code query item once, whatever the path or the order of the query items"
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should store the token the network service returned, and nothing else"
        )
        await #expect(
            throws: AuthCallbackError.noPendingLogin,
            "It should have cleared the pending login, so the same callback is not accepted again"
        ) {
            try await repository.handleDeepLinkURL(url)
        }
    }

    @Test(arguments: [
        ("omg", "OMG://AUTHENTICATE?code=auth-code&state=issued-state"),
        ("omg", "Omg://Authenticate?code=auth-code&state=issued-state"),
        ("OMG", "omg://authenticate?code=auth-code&state=issued-state")
    ])
    func `It should compare the scheme and the host case-insensitively`(
        redirectScheme: String,
        url: String
    ) async throws {
        // Given
        let url = try #require(URL(string: url))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            redirectScheme: redirectScheme
        )
        _ = await repository.makeAuthorizationURL()

        // When
        try await repository.handleDeepLinkURL(url)

        // Then
        #expect(
            networkService.calls.last == .accessToken(code: "auth-code"),
            "It should exchange the code whatever the case of the scheme and the host"
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should store the exchanged token"
        )
    }

    @Test
    func `It should issue a different, URL-safe state for each login with the real generator`() async throws {
        // Given
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = AuthRepositoryFactory().makeAuthRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            redirectScheme: "omg"
        )

        // When
        let firstURL = try #require(await repository.makeAuthorizationURL())
        let secondURL = try #require(await repository.makeAuthorizationURL())

        // Then
        let issuedStates = networkService.calls.compactMap { call -> String? in
            guard case let .authorizationURL(state) = call else { return nil }
            return state
        }
        try #require(issuedStates.count == 2, "It should ask for one authorization URL per login")
        #expect(
            issuedStates[0] != issuedStates[1],
            "It should issue a new state for each login"
        )
        #expect(
            [stateValue(of: firstURL), stateValue(of: secondURL)] == issuedStates,
            "It should return the authorization URL that carries the issued state"
        )
        #expect(
            issuedStates.allSatisfy { state in
                state.count == 43 && state.unicodeScalars.allSatisfy(Self.urlSafeCharacters.contains)
            },
            "It should issue 256 random bits as unpadded base64url"
        )
        try await repository.handleDeepLinkURL(
            #require(URL(string: "omg://authenticate?code=auth-code&state=\(issuedStates[1])"))
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should accept the callback carrying the latest issued state"
        )
    }

    @Test
    func `It should start no login when the authorization URL cannot be built`() async {
        // Given
        let networkService = AuthNetworkServiceProtocolMock(buildsAuthorizationURL: false)
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        // When
        let url = await repository.makeAuthorizationURL()

        // Then
        #expect(
            url == nil,
            "It should return no URL"
        )
        await #expect(
            throws: AuthCallbackError.noPendingLogin,
            "It should leave no pending login, so even a callback with the generated state is rejected"
        ) {
            try await repository.handleDeepLinkURL(
                #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
            )
        }
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not exchange a code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
    }

    @Test
    func `It should propagate the network error and store nothing when the exchange fails`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        let networkService = AuthNetworkServiceProtocolMock(shouldFail: true)
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )
        _ = await repository.makeAuthorizationURL()

        // When
        await #expect(
            throws: AuthNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [
                .authorizationURL(state: "issued-state"),
                .accessToken(code: "auth-code")
            ],
            "It should have attempted the exchange once"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not store or remove a token after a failed exchange"
        )
    }

    @Test
    func `It should store a token directly without calling the network`() async {
        // Given
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        // When
        await repository.storeToken(accessToken: "manual-token")

        // Then
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "manual-token")],
            "It should forward the token to the persistence service once"
        )
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network service"
        )
    }

    @Test
    func `It should return the stored access token`() async throws {
        // Given
        let persistenceService = AuthPersistenceServiceProtocolMock(accessToken: "stored-token")
        let repository = makeRepository(persistenceService: persistenceService)

        // When
        let accessToken = try await repository.accessToken()

        // Then
        #expect(
            accessToken == "stored-token",
            "It should return the token the persistence service holds"
        )
        #expect(
            persistenceService.calls == [.fetchAccessToken],
            "It should only fetch the token"
        )
    }

    @Test
    func `It should throw a missing token error when no token is stored`() async {
        // Given
        let persistenceService = AuthPersistenceServiceProtocolMock(accessToken: nil)
        let repository = makeRepository(persistenceService: persistenceService)

        // When
        await #expect(
            throws: AuthRepositoryError.missingToken,
            "It should throw missingToken"
        ) {
            try await repository.accessToken()
        }

        // Then
        #expect(
            persistenceService.calls == [.fetchAccessToken],
            "It should only fetch the token, without removing or storing one"
        )
    }

    @Test
    func `It should remove the access token`() async {
        // Given
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        // When
        await repository.removeAccessToken()

        // Then
        #expect(
            persistenceService.calls == [.removeAccessToken],
            "It should ask the persistence service to remove the token once"
        )
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network service"
        )
    }
}

// MARK: - Builders

extension AuthRepositoryTests {

    static let urlSafeCharacters = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    )

    func makeRepository(
        networkService: AuthNetworkServiceProtocolMock = AuthNetworkServiceProtocolMock(),
        persistenceService: AuthPersistenceServiceProtocolMock = AuthPersistenceServiceProtocolMock(),
        redirectScheme: String? = "omg"
    ) -> any AuthRepositoryProtocol {
        AuthRepositoryFactory().makeAuthRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            redirectScheme: redirectScheme,
            stateGenerator: OAuthStateGeneratorProtocolMock(state: "issued-state")
        )
    }

    func stateValue(
        of url: URL
    ) -> String? {
        URLComponents(url: url, resolvingAgainstBaseURL: true)?
            .queryItems?
            .first { $0.name == "state" }?
            .value
    }
}

// swiftlint:enable identifier_name
