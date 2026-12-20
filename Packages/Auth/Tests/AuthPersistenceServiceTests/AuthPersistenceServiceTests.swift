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

import AuthPersistenceService
import Testing

struct AuthPersistenceServiceTests {

    @Test(arguments: [nil, "stored-token"])
    func `It should fetch the access token of the session`(
        sessionToken: String?
    ) async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock(accessToken: sessionToken)
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        // When
        let accessToken = await persistenceService.fetchAccessToken()

        // Then
        #expect(
            accessToken == sessionToken,
            "It should return the token the session holds, or nil when it holds none"
        )
        #expect(
            authSessionService.setAccessTokenCalls.isEmpty,
            "It should not write to the session when fetching"
        )
    }

    @Test
    func `It should store the access token in the session`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        // When
        await persistenceService.storeAccessToken(value: "new-token")

        // Then
        #expect(
            authSessionService.setAccessTokenCalls == ["new-token"],
            "It should set the given token on the session once"
        )
        #expect(
            await persistenceService.fetchAccessToken() == "new-token",
            "It should fetch back the stored token"
        )
    }

    @Test
    func `It should replace the stored access token`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock(accessToken: "old-token")
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        // When
        await persistenceService.storeAccessToken(value: "new-token")

        // Then
        #expect(
            await persistenceService.fetchAccessToken() == "new-token",
            "It should fetch the latest stored token, not the earlier one"
        )
    }

    @Test
    func `It should clear the access token of the session when removing it`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock(accessToken: "stored-token")
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        // When
        await persistenceService.removeAccessToken()

        // Then
        #expect(
            authSessionService.setAccessTokenCalls == [nil],
            "It should set a nil token on the session once, leaving logout events to the session"
        )
        #expect(
            await persistenceService.fetchAccessToken() == nil,
            "It should fetch no token after removing it"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock
    ) -> any AuthPersistenceServiceProtocol {
        AuthPersistenceServiceFactory().makeAuthPersistenceService(
            authSessionService: authSessionService
        )
    }
}

// swiftlint:enable identifier_name
