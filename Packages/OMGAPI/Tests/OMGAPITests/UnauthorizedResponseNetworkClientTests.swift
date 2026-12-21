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

import Foundation
import MicroClient
import Testing
@testable import OMGAPI

struct UnauthorizedResponseNetworkClientTests {

    // MARK: - Properties

    private let request = NetworkRequest<VoidRequest, VoidResponse>(method: .get)
    private let recorder = UnauthorizedTokenRecorder()

    // MARK: - Tests

    @Test
    func `It should report the token and rethrow the error when a request with a token gets a 401`() async {
        // Given
        let client = makeClient(token: "token", error: statusCodeError(401))

        // When
        let error = await #expect(throws: NetworkClientError.self) {
            try await client.run(request)
        }

        // Then
        #expect(
            statusCode(of: error) == 401,
            "It should rethrow the original 401 error"
        )
        #expect(
            await recorder.tokens == ["token"],
            "It should report the token once"
        )
    }

    @Test
    func `It should not report anything when a request without a token gets a 401`() async {
        // Given
        let client = makeClient(token: nil, error: statusCodeError(401))

        // When
        let error = await #expect(throws: NetworkClientError.self) {
            try await client.run(request)
        }

        // Then
        #expect(
            statusCode(of: error) == 401,
            "It should rethrow the original 401 error"
        )
        #expect(
            await recorder.tokens.isEmpty,
            "It should not report a missing token"
        )
    }

    @Test(arguments: [403, 500])
    func `It should not report anything when a request gets another status code`(
        code: Int
    ) async {
        // Given
        let client = makeClient(token: "token", error: statusCodeError(code))

        // When
        let error = await #expect(throws: NetworkClientError.self) {
            try await client.run(request)
        }

        // Then
        #expect(
            statusCode(of: error) == code,
            "It should rethrow the original error"
        )
        #expect(
            await recorder.tokens.isEmpty,
            "It should not report a non-401 status code"
        )
    }

    @Test
    func `It should not report anything when a request fails without a status code`() async {
        // Given
        let client = makeClient(token: "token", error: NetworkClientError.malformedURL)

        // When
        let error = await #expect(throws: NetworkClientError.self) {
            try await client.run(request)
        }

        // Then
        #expect(
            isMalformedURL(error),
            "It should rethrow the original error"
        )
        #expect(
            await recorder.tokens.isEmpty,
            "It should not report a non-HTTP error"
        )
    }

    @Test
    func `It should return the response and not report anything when a request succeeds`() async throws {
        // Given
        let expectedResponse = URLResponse()
        let client = UnauthorizedResponseNetworkClient(
            client: StubNetworkClient(response: expectedResponse),
            tokenProvider: { "token" },
            onUnauthorized: { [recorder] in await recorder.record($0) }
        )

        // When
        let response = try await client.run(request)

        // Then
        #expect(
            response.response === expectedResponse,
            "It should return the wrapped client's response"
        )
        #expect(
            await recorder.tokens.isEmpty,
            "It should not report a successful request"
        )
    }

    @Test
    func `It should wrap the receiver when built with reportingUnauthorizedResponses`() async {
        // Given
        let client = StubNetworkClient(error: statusCodeError(401))
            .reportingUnauthorizedResponses(
                tokenProvider: { "token" },
                onUnauthorized: { [recorder] in await recorder.record($0) }
            )

        // When
        let error = await #expect(throws: NetworkClientError.self) {
            try await client.run(request)
        }

        // Then
        #expect(
            statusCode(of: error) == 401,
            "It should rethrow the receiver's 401 error"
        )
        #expect(
            await recorder.tokens == ["token"],
            "It should report the token when the receiver gets a 401"
        )
    }

    // MARK: - Private

    private func makeClient(
        token: String?,
        error: any Error
    ) -> UnauthorizedResponseNetworkClient {
        UnauthorizedResponseNetworkClient(
            client: StubNetworkClient(error: error),
            tokenProvider: { token },
            onUnauthorized: { [recorder] in await recorder.record($0) }
        )
    }

    private func statusCodeError(
        _ statusCode: Int
    ) -> NetworkClientError {
        .unacceptableStatusCode(
            statusCode: statusCode,
            response: URLResponse(),
            data: nil
        )
    }

    private func statusCode(
        of error: NetworkClientError?
    ) -> Int? {
        guard case let .unacceptableStatusCode(statusCode, _, _) = error else {
            return nil
        }

        return statusCode
    }

    private func isMalformedURL(
        _ error: NetworkClientError?
    ) -> Bool {
        guard case .malformedURL = error else {
            return false
        }

        return true
    }
}

// MARK: - UnauthorizedTokenRecorder

private actor UnauthorizedTokenRecorder {

    // MARK: - Properties

    private(set) var tokens: [String] = []

    // MARK: - Public

    func record(
        _ token: String
    ) {
        tokens.append(token)
    }
}
