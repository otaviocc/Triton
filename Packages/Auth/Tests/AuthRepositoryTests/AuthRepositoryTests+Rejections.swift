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

extension AuthRepositoryTests {

    @Test(arguments: [
        "https://authenticate?code=auth-code&state=issued-state",
        "omgx://authenticate?code=auth-code&state=issued-state",
        "authenticate?code=auth-code&state=issued-state"
    ])
    func `It should reject a URL with another scheme and keep the pending login`(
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
        await #expect(
            throws: AuthCallbackError.invalidScheme,
            "It should throw invalidScheme"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not exchange a code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
        try await repository.handleDeepLinkURL(
            #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should still accept the pending login's callback afterwards"
        )
    }

    @Test
    func `It should reject every callback when no redirect scheme is configured`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            redirectScheme: nil
        )
        _ = await repository.makeAuthorizationURL()

        // When
        await #expect(
            throws: AuthCallbackError.invalidScheme,
            "It should throw invalidScheme"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not exchange a code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
    }

    @Test(arguments: [
        "omg://login?code=auth-code&state=issued-state",
        "omg://authenticate.example?code=auth-code&state=issued-state",
        "omg:authenticate?code=auth-code&state=issued-state",
        "omg:///authenticate?code=auth-code&state=issued-state"
    ])
    func `It should reject a URL with another host`(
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
        await #expect(
            throws: AuthCallbackError.invalidHost,
            "It should throw invalidHost"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not exchange a code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
    }

    @Test(arguments: [
        "omg://authenticate?state=issued-state",
        "omg://authenticate?state=issued-state&code"
    ])
    func `It should reject a callback without a code`(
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
        await #expect(
            throws: AuthCallbackError.missingCode,
            "It should throw missingCode"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not attempt an exchange"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
    }

    @Test
    func `It should reject a callback with an empty code`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?state=issued-state&code="))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )
        _ = await repository.makeAuthorizationURL()

        // When
        await #expect(
            throws: AuthCallbackError.missingCode,
            "It should treat an empty code as missing"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not attempt an exchange"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
    }

    @Test(arguments: [
        "omg://authenticate?code=auth-code",
        "omg://authenticate?code=auth-code&state",
        "omg://authenticate?code=auth-code&state="
    ])
    func `It should reject a callback without a state and keep the pending login`(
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
        await #expect(
            throws: AuthCallbackError.missingState,
            "It should throw missingState"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not exchange the code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
        try await repository.handleDeepLinkURL(
            #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should still accept the pending login's callback afterwards"
        )
    }

    @Test(arguments: [
        "omg://authenticate?code=auth-code&state=other-state",
        "omg://authenticate?code=auth-code&state=issued-statf",
        "omg://authenticate?code=auth-code&state=ISSUED-STATE",
        "omg://authenticate?code=auth-code&state=issued-state-and-more"
    ])
    func `It should reject a callback with another state and keep the pending login`(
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
        await #expect(
            throws: AuthCallbackError.stateMismatch,
            "It should throw stateMismatch"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [.authorizationURL(state: "issued-state")],
            "It should not exchange the code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
        try await repository.handleDeepLinkURL(
            #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should still accept the pending login's callback afterwards"
        )
    }

    @Test
    func `It should reject a replayed callback`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )
        _ = await repository.makeAuthorizationURL()
        try await repository.handleDeepLinkURL(url)

        // When
        await #expect(
            throws: AuthCallbackError.noPendingLogin,
            "It should throw noPendingLogin for the second delivery"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls == [
                .authorizationURL(state: "issued-state"),
                .accessToken(code: "auth-code")
            ],
            "It should exchange the code only for the first delivery"
        )
        #expect(
            persistenceService.calls == [.storeAccessToken(value: "token-for-auth-code")],
            "It should store a token only once"
        )
    }

    @Test
    func `It should reject a callback when no login was started`() async throws {
        // Given
        let url = try #require(URL(string: "omg://authenticate?code=auth-code&state=issued-state"))
        let networkService = AuthNetworkServiceProtocolMock()
        let persistenceService = AuthPersistenceServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        // When
        await #expect(
            throws: AuthCallbackError.noPendingLogin,
            "It should throw noPendingLogin"
        ) {
            try await repository.handleDeepLinkURL(url)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not exchange the code"
        )
        #expect(
            persistenceService.calls.isEmpty,
            "It should not touch the stored token"
        )
    }
}

// swiftlint:enable identifier_name
