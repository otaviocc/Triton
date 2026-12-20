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
        "omg://authenticate?code=auth-code",
        "https://authenticate/callback?state=xyz&code=auth-code",
        "omg://authenticate?code=auth-code&code=other-code"
    ])
    func `It should exchange the first code of an authenticate URL and store the token`(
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

        // When
        try await repository.handleDeepLinkURL(url)

        // Then
        #expect(
            networkService.calls == [.accessToken(code: "auth-code")],
            "It should exchange the first code query item once, whatever the scheme, path or other query items"
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should store the token the network service returned, and nothing else"
        )
    }

    @Test(arguments: [
        "omg://login?code=auth-code",
        "omg://authenticate",
        "omg://authenticate?state=xyz",
        "omg://authenticate?code",
        "omg:authenticate?code=auth-code"
    ])
    func `It should ignore a URL that is not an authenticate callback with a code`(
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

        // When
        try await repository.handleDeepLinkURL(url)

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without exchanging a code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should return without touching the stored token"
        )
    }

    @Test
    func `It should exchange an empty code`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?code="))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        // When
        try await repository.handleDeepLinkURL(url)

        // Then
        #expect(
            networkService.calls == [.accessToken(code: "")],
            "It should treat an empty code value as present and exchange it"
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-")],
            "It should store the token returned for the empty code"
        )
    }

    @Test
    func `It should propagate the network error and store nothing when the exchange fails`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?code=auth-code"))
        let networkService = AuthNetworkServiceProtocolMock(shouldFail: true)
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        // When
        await #expect(
            throws: AuthNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.accessToken(code: "auth-code")],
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
        let persistenceService = AuthPersistenceServiceProtocolMock(accessToken: "stored-token")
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

// MARK: - Private

private extension AuthRepositoryTests {

    func makeRepository(
        networkService: AuthNetworkServiceProtocolMock = AuthNetworkServiceProtocolMock(),
        persistenceService: AuthPersistenceServiceProtocolMock = AuthPersistenceServiceProtocolMock()
    ) -> any AuthRepositoryProtocol {
        AuthRepositoryFactory().makeAuthRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )
    }
}

// swiftlint:enable identifier_name
