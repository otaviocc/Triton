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

import AuthNetworkService
import Foundation
import MicroClient
import MicroClientTestSupport
import OMGAPI
import Testing

struct AuthNetworkServiceTests {

    @Test
    func `It should exchange the code for the access token`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/oauth"): makeAccessTokenData(
                    accessToken: "access-token",
                    tokenType: "Bearer",
                    scope: "everything"
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let accessToken = try await networkService.accessToken(code: "auth-code")

        // Then
        #expect(
            accessToken == "access-token",
            "It should return the access token of the response, not its token type or scope"
        )
        #expect(
            await networkClient.requests == [
                .init(
                    method: .get,
                    path: "/oauth",
                    queryItems: [
                        .init(name: "client_id", value: "client-id"),
                        .init(name: "client_secret", value: "client-secret"),
                        .init(name: "redirect_uri", value: "omg://authenticate"),
                        .init(name: "code", value: "auth-code"),
                        .init(name: "scope", value: "everything")
                    ],
                    body: nil
                )
            ],
            "It should send one GET to /oauth with the client credentials, redirect URI, code and scope, and no body"
        )
    }

    @Test
    func `It should build the authorization URL with the given state without calling the client`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock()
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let url = try #require(
            networkService.authorizationURL(state: "login-state"),
            "It should build a URL"
        )

        // Then
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: true))
        #expect(
            components.host == "home.omg.lol" && components.path == "/oauth/authorize",
            "It should point at the omg.lol authorize endpoint"
        )
        #expect(
            components.queryItems == [
                .init(name: "client_id", value: "client-id"),
                .init(name: "scope", value: "everything"),
                .init(name: "redirect_uri", value: "omg://authenticate"),
                .init(name: "response_type", value: "code"),
                .init(name: "state", value: "login-state")
            ],
            "It should send the client id, scope, redirect URI, response type and the given state, and no secret"
        )
        #expect(
            await networkClient.requests.isEmpty,
            "It should not send any request"
        )
    }

    @Test
    func `It should throw when the client fails`() async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            failingEndpoints: [.init(method: .get, path: "/oauth")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let exchange = { try await networkService.accessToken(code: "auth-code") }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await exchange()
        }
    }

    // MARK: - Private

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any AuthNetworkServiceProtocol {
        AuthNetworkServiceFactory().makeAuthNetworkService(
            networkClient: networkClient,
            requestFactory: AuthRequestFactory(
                configuration: OAuthClientConfiguration(
                    id: "client-id",
                    secret: "client-secret",
                    redirectURI: "omg://authenticate"
                )
            )
        )
    }

    private func makeAccessTokenData(
        accessToken: String,
        tokenType: String,
        scope: String
    ) -> Data {
        Data(
            #"{"access_token":"\#(accessToken)","token_type":"\#(tokenType)","scope":"\#(scope)"}"#.utf8
        )
    }
}

// swiftlint:enable identifier_name
